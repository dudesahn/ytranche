# Human Pages Clean-Room Variant Analysis

This pass searched only source and clean-room inputs for sibling instances of each validated or plausible root cause.

## Search ledger

1. `rg -n "_grantTwoStepRole|PENDING_DEFAULT_ADMIN_ROLE|PENDING_GOVERNANCE_ROLE|GOVERNANCE_ROLE" src/periphery/Authorizer.sol`
2. `rg -n "address public immutable GOVERNANCE|function setHook|new TrancheStrategy|new LockedTrancheStrategy" src/TrancheStrategy.sol src/LockedTrancheStrategy.sol src/TrancheFactory.sol script/Deploy.s.sol`
3. `rg -n "pendingExcess|realizeExcess|settle\\(|withdrawFromTranche|withdrawCap|startCooldown|report\\(" src README.md script/Deploy.s.sol`
4. `rg -n "performanceFeeRecipient|setPerformanceFeeRecipient|setProfitMaxUnlockTime|setPerformanceFee\\(|_configureStrategy|newTrancheStrategy|newLockedTrancheStrategy" src lib/tokenized-strategy/src script/Deploy.s.sol`
5. `rg -n "setReserveVault|withdrawReserve|_drawReserveToMain|reserveVault\\.redeem|reserveDepositInProgress|reserveAssets" src README.md`

## Finding-by-finding variants

### HP-SAC-01: pending core-role handoff can install a third party and remain pending

- root cause: `_grantTwoStepRole()` revokes `pendingRole` from `account` rather than from `msg.sender`, and never requires `account == msg.sender`: `src/periphery/Authorizer.sol:114-123`
- sibling match: the same helper is used for both `GOVERNANCE_ROLE` and `DEFAULT_ADMIN_ROLE`: `src/periphery/Authorizer.sol:94-100`
- triage: this is not governance-only; it also affects default-admin handoff. The latent account can keep reassigning either core role after nomination.

### TS-GOV-01: immutable tranche governance survives authorizer handoff

- root cause: `TrancheStrategy` stores governance immutably and `setHook()` keys off that slot alone: `src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:77-82`
- sibling matches:
  - both direct deployments in `script/Deploy.s.sol` pass the deploy-time `gov` into all three tranches: `script/Deploy.s.sol:47-51`
  - `TrancheFactory` also hardcodes its immutable `GOVERNANCE` into every newly deployed tranche: `src/TrancheFactory.sol:24`, `src/TrancheFactory.sol:55`, `src/TrancheFactory.sol:74-76`
- triage: the issue applies to every `TrancheStrategy` and `LockedTrancheStrategy` instance deployed through the current constructors, not just A.

### EF-01: junior exit before settlement avoids intended waterfall loss

- root cause: `withdrawFromTranche()` debits only the caller baseline and immediately redeems from the shared vault, while `settle()` is the only place that socializes loss junior-first: `src/TrancheController.sol:413-436`, `src/TrancheController.sol:482-559`
- sibling matches:
  - `Hook.withdrawCap()` ignores tranche coverage and pending unsettled loss: `src/Hook.sol:183-190`
  - README explicitly says withdrawals are not blocked merely because `trancheCoverage` is under water: `README.md:102`
  - both atomic and locked tranches call the same controller withdrawal path: `src/TrancheStrategy.sol:93-95`, `src/LockedTrancheStrategy.sol:130-152`
- triage: A is immediately exposed; B/E are exposed once cooldown has matured.

### EF-02: deposit after settle and before report captures historical pending excess

- root cause: `settle()` assigns profit to `pendingExcess`, but live NAV excludes it until `report()` calls `realizeExcess()`: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-514`, `src/TrancheStrategy.sol:101-106`
- sibling matches:
  - `Keeper.settleAndReport()` narrows but does not eliminate the gap because users can front-run the keeper tx in mempool: `src/periphery/Keeper.sol:19-26`
  - any keeper may also call bare `settle()` without reporting: `src/TrancheController.sol:482`
  - any tranche with positive `excessShareBps` is in scope
- triage: the current deploy script assigns excess shares to B and E, but the PoC shows the pattern also applies to any atomic tranche if governance sets its excess share positive.

### EF-03: empty excess tranche first depositor captures prior realized excess

- root cause: `settle()` can assign positive `pendingExcess` to a tranche with zero supply, and `report()` then realizes that value into baseline before any shares exist: `src/TrancheController.sol:497-514`, `src/TrancheController.sol:447-457`
- sibling matches:
  - all registered tranches participate in settlement loops regardless of current total supply: `src/TrancheController.sol:488-514`
  - newly registered or freshly factory-deployed excess tranches are especially likely to hit this state
- triage: applies to any tranche with `excessShareBps > 0` and near-zero or zero supply at settlement time.

### TF-01: factory-created tranches retain upstream fee and unlock defaults

- root cause: `_configureStrategy()` applies keeper, emergency admin, and pending management only; it never applies `performanceFeeRecipient`, `setPerformanceFee(0)`, or `setProfitMaxUnlockTime(0)`: `src/TrancheFactory.sol:97-100`
- sibling matches:
  - both `newTrancheStrategy()` and `newLockedTrancheStrategy()` call the same helper: `src/TrancheFactory.sol:50-57`, `src/TrancheFactory.sol:64-80`
  - the deployment script explicitly normalizes those settings after direct deployment, which is strong evidence that the defaults are not intended for production here: `script/Deploy.s.sol:59-70`
  - upstream TokenizedStrategy sets `profitMaxUnlockTime = 10 days` and requires a nonzero `performanceFeeRecipient`: `lib/tokenized-strategy/src/TokenizedStrategy.sol:466-489`
- triage: every factory-created tranche inherits the same mismatch until management manually fixes it.

### DG-01: reserve adapter can block loss settlement

- root cause: `setReserveVault()` only checks same-asset compatibility, but `_drawReserveToMain()` assumes synchronous successful `redeem()` and redeposit: `src/TrancheController.sol:220-227`, `src/TrancheController.sol:574-584`
- sibling matches:
  - any reserve with pause, blacklist, async redemption, or custom revert conditions can trigger the same failure mode
  - the only alternate escape hatch is governance moving reserve shares out with `withdrawReserve()`, which itself depends on reserve share transfers still working: `src/TrancheController.sol:284-287`
- triage: this is adapter-compatibility/liveness, not a pure internal bug. It remains reportable because the contract accepts unsupported reserve behavior without stronger validation.

## Non-reportable sibling ideas rejected

- direct donation into the controller-owned main-vault position was not retained as a standalone finding; it is cost-negative by itself
- fee-on-transfer / rebasing asset incompatibility was left out of the normalized findings because the clean-room run did not establish a non-standard production asset in scope
