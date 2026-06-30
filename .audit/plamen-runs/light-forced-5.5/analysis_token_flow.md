# Token Flow Analysis

Local-only review. Network/MCP unavailable: [MCP: TIMEOUT].

## Scope and flow summary

Reviewed token/accounting paths across:

- `TrancheController.depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `settle`, `_drawReserveToMain`
- `TrancheStrategy` / `LockedTrancheStrategy` deposit, withdraw, report, cooldown, and share-transfer hooks
- `Hook` deposit/withdraw caps and Yearn V3 hook surfaces
- `VaultV3WithdrawLimit` queue/loss mirroring

Primary value-flow model observed:

1. User deposits into a tranche strategy.
2. Strategy calls `controller.depositFromTranche`, which accrues baseline, increments `baselineAssets`, and deposits underlying into the Yearn V3 main vault.
3. `settle()` compares accrued tranche claims against `vaultAssets()` only, assigns profit to `pendingExcess`, and uses reserve plus junior-first loss absorption on deficits.
4. `report()` realizes `pendingExcess` into tranche baseline through `realizeExcess()`.
5. Withdrawals redeem from the main vault only; reserve is never a direct redemption source.

## Candidate findings

### [TF-1] Tranche deposit caps ignore already-assigned `pendingExcess`, allowing post-settlement dilution and cap overshoot

- Affected files/functions:
  - `src/Hook.sol:176-180`
  - `src/Hook.sol:298-302`
  - `src/TrancheStrategy.sol:136-138`
  - `src/TrancheController.sol:322-325`
  - `src/TrancheController.sol:447-455`

- Trace:
  - A tranche deposit limit is enforced through `Hook.depositCap(tranche)`.
  - `depositCap()` calls `_vaultDepositLimit(_tranche)`.
  - `_vaultDepositLimit()` uses `IVault(_target).totalAssets()` as the current assets for the tranche bucket.
  - For tranche strategies, `totalAssets()` resolves to `CONTROLLER.liveAssets(address(this))` via `_strategyTotalAssets()`.
  - `liveAssets()` explicitly excludes `pendingExcess`; `pendingExcess` is only pulled into baseline later by `realizeExcess()` during `report()`.

- Consequence:
  - After `settle()` assigns profit to `pendingExcess` but before `report()` realizes it, the tranche still appears smaller than its true assigned claim for deposit-cap purposes.
  - New users can deposit against the stale lower NAV, then participate in the already-assigned profit once `report()` runs.
  - The configured tranche deposit ceiling can also be exceeded by up to the unrealized `pendingExcess` amount during this window.

- Impact:
  - Economic dilution of existing holders around settle/report ordering.
  - Deposit-limit enforcement is weaker than documented during the pending-excess window.

- Likelihood:
  - Medium. This window exists by design between keeper settlement and tranche reports, and the repo’s own docs claim tranche limits count live assets plus pending excess, which the implementation does not currently do.

### [TF-2] Main-vault direct-deposit gate does not block deposits whose receiver is the controller

- Affected files/functions:
  - `src/Hook.sol:196-208`
  - `src/Hook.sol:227-244`

- Trace:
  - `available_deposit_limit()` returns unlimited access for `receiver == controller` only during reserve top-up.
  - Outside reserve top-up, the gate condition is `if (_receiver != address(CONTROLLER) && !open && !allowed[_receiver]) return 0;`.
  - That means any direct main-vault deposit naming the controller as receiver bypasses the `open` / `allowed` gate entirely.

- Consequence:
  - A third party can mint Yearn shares directly to the controller even when direct deposits are meant to be closed.
  - This is a forced-donation path rather than theft, but it is still an authority-boundary bypass and can perturb settlement timing, cap usage, and waterfall accounting.

- Impact:
  - Low to medium. The attacker spends real assets, so this is not a free extraction path, but it defeats the stated “main-vault direct deposit gating” model and creates an unplanned accounting injection path.

- Likelihood:
  - Medium. The path is simple if the underlying vault exposes standard `deposit(assets, receiver)` semantics.

## No-issue / consistency notes

### Withdraw loss routing is internally consistent

- `src/TrancheController.sol:413-436` accrues first, debits tranche baseline by requested claim amount, redeems only what the Yearn vault can actually deliver, and transfers actual received assets back to the tranche.
- This intentionally pushes unrealized vault loss onto the redeemer instead of socializing it through reserve or other tranches.
- Tests in `src/test/Tranche.t.sol` and `src/test/Hook.t.sol` cover this behavior and match the implementation.

### Reserve is correctly excluded as a direct redemption source

- `Hook.withdrawCap()` uses `CONTROLLER.vaultMaxWithdraw()` only.
- `withdrawFromTranche()` redeems from the main vault only.
- Reserve support enters only in `settle()` via `_drawReserveToMain()`.
- This matches the stated design, though it means “covered” tranches can still face low live withdraw capacity until settlement replenishes the vault.

### Cooldown share lifecycle looks coherent

- `LockedTrancheStrategy.startCooldown()` records one overwriteable share bucket.
- `availableWithdrawLimit()` only unlocks matured, in-window cooled shares and values them with current tranche PPS.
- `_postWithdrawHook()` burns down or deletes cooled shares on redemption.
- `_preTransferHook()` blocks transfers of cooled shares.
- I did not find a path that lets a user redeem or transfer more than their non-cooled balance through local code analysis.

### Yearn V3 withdraw-limit mirroring is locally consistent with intended semantics

- `VaultV3WithdrawLimit.maxWithdraw()` mirrors queue walking, current debt, strategy withdraw limits, and unrealized-loss rounding.
- The local tests explicitly compare it against the vault’s `maxWithdraw` behavior under both normal and unrealized-loss conditions.
- Residual risk remains dependency-side: if the integrated VaultV3 semantics differ from the mirrored revision, the hook can drift, but I did not find an internal arithmetic bug in the mirror itself.

### Reserve ERC4626 draw path is robust to normal rounding, but still assumes synchronous redeemability

- `_drawReserveToMain()` redeems shares, measures actual received assets, and only reduces remaining loss by the measured amount.
- This is the right pattern for handling rounding and fee-like slippage from the reserve vault.
- Remaining dependency assumption: the reserve must remain synchronously redeemable enough for settlement to complete without unexpected revert behavior.
