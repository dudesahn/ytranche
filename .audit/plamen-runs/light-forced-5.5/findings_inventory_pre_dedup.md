# Finding Inventory

Generated mechanically from `findings_inventory_chunk_*.md` to avoid
LLM merge truncation. Source IDs are preserved for parity checks.

## Summary

| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 1 |
| Medium | 9 |
| Low | 2 |
| Informational | 0 |
| Total | 12 |

## Findings

### Finding [INV-001]: Governance handoff does not migrate tranche hook authority
**Severity**: High
**Location**: src/TrancheStrategy.sol:46-47, src/TrancheStrategy.sol:60-80, src/TrancheFactory.sol:23-25, src/TrancheFactory.sol:50-76, src/periphery/Authorizer.sol:52-78, src/periphery/Authorizer.sol:93-127
**Preferred Tag**: access-control
**Source IDs**: MG-1, CC-09
**Verdict**: CONFIRMED
**Root Cause**: Tranches store an immutable GOVERNANCE address for setHook() authorization instead of consulting the shared Authorizer governance role that supports handoff.
**Description**: After an Authorizer governance rotation, the new governor controls shared controller, hook, and emergency permissions, but already-deployed tranches still accept hook rotations from the old immutable governance address. The factory also passes its immutable governance address into future tranches, extending the split authority model.
**Impact**: A retired governance key can retain permanent control over tranche hook policy, including deposit and withdraw gating for user-facing tranches. This can freeze flows, bypass intended policy, or desynchronize tranches from the canonical authority model after a governance migration.

### Finding [INV-002]: A tranche manager can break the shared settleAndReport() automation path
**Severity**: Medium
**Location**: src/periphery/Keeper.sol:19-28, lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406, lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855, src/TrancheFactory.sol:97-101
**Preferred Tag**: operational-dos
**Source IDs**: AC-2, CC-05
**Verdict**: CONFIRMED
**Root Cause**: Keeper.settleAndReport() depends on each tranche's Yearn-local keeper authorization, but tranche management can rotate a tranche keeper away from the batch keeper after deployment.
**Description**: The helper first calls controller.settle() and then blindly reports all tranches in one transaction. If any tranche no longer authorizes the batch Keeper as a local keeper, the report call reverts and the whole transaction rolls back, including the settlement.
**Impact**: A semi-trusted tranche manager can disrupt the canonical one-shot maintenance flow for all tranches. Operators can still use lower-level fallback calls from authorized accounts, so the blocked impact is automation and operational availability rather than permanent accounting failure.

### Finding [INV-003]: Factory operator migration is split from Authorizer and can seed stale tranche config
**Severity**: Medium
**Location**: src/TrancheFactory.sol:26-28, src/TrancheFactory.sol:89-101, src/periphery/Authorizer.sol:52-72
**Preferred Tag**: migration
**Source IDs**: MG-2, CC-10
**Verdict**: CONFIRMED
**Root Cause**: The factory keeps separate management and keeper deployment defaults and gates updates with factory-local management, rather than sourcing those values from Authorizer.
**Description**: Rotating MANAGEMENT_ROLE in the shared Authorizer does not rotate the factory manager or its stored deployment defaults. Future tranches can therefore be deployed with stale pending-management, keeper, and fee-recipient wiring until the factory-local state is separately migrated.
**Impact**: Operational handoffs can be completed only partially, causing new tranches to inherit stale authority configuration. Governance still decides whether to register new tranches, so the impact is primarily future deployment canonicality and migration safety.

### Finding [INV-004]: Junior holders can exit against stale face-value claims before a loss is settled
**Severity**: Medium
**Location**: src/TrancheController.sol:413-437, src/Hook.sol:183-190, src/TrancheStrategy.sol:148-158, src/TrancheController.sol:482-563
**Preferred Tag**: temporal-accounting
**Source IDs**: TE-1, CC-11
**Verdict**: CONFIRMED
**Root Cause**: Losses are allocated through the tranche waterfall only during settle(), while pre-settlement withdraw limits are based on stale tranche live assets and controller vault withdraw capacity rather than current tranche coverage.
**Description**: If the Yearn vault has recognized a loss but the controller has not settled it, junior tranche holders still see face-value claims from liveAssets(). The withdrawal path debits the exiting tranche baseline and redeems whatever the main vault can deliver before the reverse-priority loss waterfall is applied.
**Impact**: Faster junior redeemers can avoid part of a loss that should be allocated to junior capital, leaving slower holders, senior tranches, or reserve coverage to absorb more of the eventual settlement. The issue creates a run incentive during observable vault stress.

### Finding [INV-005]: Locked cooldown shares are consumed without replayable lifecycle events
**Severity**: Medium
**Location**: src/LockedTrancheStrategy.sol:156-176, src/LockedTrancheStrategy.sol:196-210, src/TrancheStrategy.sol:118-124
**Preferred Tag**: receipt-accounting
**Source IDs**: RE-2, CC-02
**Verdict**: CONFIRMED
**Root Cause**: CooldownStarted and CooldownCancelled cover explicit user actions, but _postWithdrawHook() decrements or deletes cooldowns[_owner].shares after burns without a corresponding cooldown-consumption event.
**Description**: Withdraw and redeem flows burn shares through inherited Yearn strategy logic, then the locked-tranche post-withdraw hook silently reduces the cooled-share bucket. Event-only indexers see the ERC4626/ ERC20 withdrawal events but cannot distinguish full cooldown consumption, partial remaining cooled shares, or deletion through consumption versus manual cancellation.
**Impact**: User-facing locked-share state cannot be safely reconstructed from logs alone. Storage reads recover the current value, but historical replay, time-series reporting, and exit-readiness dashboards can become lossy or incorrect.

### Finding [INV-006]: maxWithdraw() can overstate standard-withdraw success under Yearn loss semantics
**Severity**: Medium
**Location**: src/Hook.sol:183-190, src/TrancheController.sol:333-336, src/TrancheController.sol:428-436, lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620
**Preferred Tag**: erc4626-integration
**Source IDs**: EX-1, CC-08
**Verdict**: CONFIRMED
**Root Cause**: The tranche withdraw cap converts the controller's lenient Yearn maxRedeem() capacity into assets, while the standard inherited withdraw(assets, receiver, owner) path uses Yearn loss semantics that default to maxLoss = 0.
**Description**: ITrancheStrategy.maxWithdraw(owner) can report positive withdraw capacity because the hook/controller checks redeem-oriented deliverability. The actual standard withdraw() call may still revert inside Yearn strategy logic if servicing that amount requires realizing loss beyond the zero-loss default.
**Impact**: Routers, frontends, and keepers relying on maxWithdraw() as an ERC4626-style truthful upper bound can attempt withdrawals that revert. This is an integration and availability hazard rather than direct theft.

### Finding [INV-007]: Pending excess is excluded from tranche NAV and caps between settle() and report()
**Severity**: Medium
**Location**: src/TrancheController.sol:447-457, src/TrancheController.sol:497-518, src/TrancheStrategy.sol:97-106, src/Hook.sol:176-180, src/Hook.sol:298-302
**Preferred Tag**: settle-report-ordering
**Source IDs**: AZ-1, AZ-2, EX-2, FL-2, TE-2, TF-1, CC-07
**Verdict**: CONFIRMED
**Root Cause**: Profitable settle() records tranche profit as pendingExcess, but tranche totalAssets() and hook deposit-cap calculations continue to use liveAssets() until the tranche later calls report() and realizeExcess().
**Description**: A standalone profitable settlement assigns excess to tranches but keeps that amount outside ERC4626 share pricing and deposit-cap metering. Deposits in the gap mint against a lower denominator and later participate pro rata when report() moves the already-assigned pendingExcess into baseline. The same lag means deposit ceilings are computed against a lower current-assets value than the tranche's full economic claim.
**Impact**: Existing holders can be diluted out of profit that was already assigned to them, and configured tranche exposure caps can admit additional deposits by up to the unrealized pending-excess amount. Atomic Keeper.settleAndReport() reduces the window, but the controller exposes standalone settle() and does not enforce same-transaction reports.

### Finding [INV-008]: Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS
**Severity**: Medium
**Location**: src/TrancheStrategy.sol:97-106, src/TrancheController.sol:318-357, src/TrancheController.sol:482-563
**Preferred Tag**: temporal-accounting
**Source IDs**: FL-1, CC-06
**Verdict**: CONFIRMED
**Root Cause**: Tranche share pricing uses controller liveAssets(), while profit already reflected in the external Yearn vault position is not assigned into tranche accounting until the next settle().
**Description**: Before settlement, totalAssets() for each tranche is driven by baseline plus target accrual rather than the controller's current Yearn vault asset value. If Yearn profit has accrued to the controller's vault shares but settle() has not run, a depositor can enter at a stale low tranche PPS and then benefit when the profit is allocated.
**Impact**: Incumbent tranche holders can be diluted by late entrants who time deposits around known vault profit or keeper settlement cadence. The impact is direct economic reallocation of already-earned profit, though it depends on an operational settlement gap.

### Finding [INV-009]: ReserveSwept emits reserve-vault shares as an ambiguous amount
**Severity**: Medium
**Location**: src/TrancheController.sol:280-288, src/TrancheController.sol:338-345
**Preferred Tag**: accounting-events
**Source IDs**: RE-1, CC-01
**Verdict**: CONFIRMED
**Root Cause**: withdrawReserve(uint256 _shares, address _receiver) transfers reserve ERC4626 shares but emits ReserveSwept(receiver, amount) with the share count in a generic amount field, while other controller views value the reserve in underlying-asset units.
**Description**: Reserve sweeps are share-denominated transfers of IERC20(address(reserveVault)), but event consumers receive only an amount field that is easy to interpret as underlying assets. Because reserveAssets() converts reserve shares to assets, local accounting surfaces mix share and asset units unless observers know the event-specific convention.
**Impact**: Off-chain reserve solvency monitoring, migrations, and incident-response dashboards can overstate or understate reserve movement whenever reserve-vault share price is not 1:1. The issue is observational, but it affects economically sensitive reserve accounting.

### Finding [INV-010]: Strategy-local management can sever shared emergency control over a tranche
**Severity**: Medium
**Location**: src/TrancheFactory.sol:97-101, lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843, lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869, src/periphery/EmergencyAdmin.sol:34-58
**Preferred Tag**: access-control
**Source IDs**: AC-1, CC-04
**Verdict**: CONFIRMED
**Root Cause**: The factory installs a shared EmergencyAdmin only at deployment time, while the accepted Yearn strategy-local management can later replace that emergency admin independently.
**Description**: The shared Authorizer and EmergencyAdmin make governance appear to retain emergency control, but each tranche also has a Yearn-local management domain. After the nominated manager accepts management, it can call the inherited emergency-admin setter and point emergency authority away from the shared emergency contract.
**Impact**: Protocol emergency responders can lose pause or emergency-withdraw authority for an individual live tranche. This does not directly transfer funds, but it can materially weaken incident response when a tranche manager is stale, unresponsive, or compromised.

### Finding [INV-011]: Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller
**Severity**: Low
**Location**: src/Hook.sol:196-208, src/Hook.sol:227-244
**Preferred Tag**: access-control
**Source IDs**: TF-2, CC-12
**Verdict**: CONFIRMED
**Root Cause**: The direct main-vault deposit gate only blocks unauthorized deposits when _receiver != address(CONTROLLER), while reserve top-up is separately tracked by reserveDepositInProgress.
**Description**: Outside reserve top-up, any caller can name the controller as the receiver and avoid the open / allowed check for direct main-vault deposits. This mints Yearn shares to the controller despite the intended direct-deposit gating model.
**Impact**: The path is a forced-donation and accounting-injection vector, not a free theft path, because the caller supplies real assets. It can still perturb settlement timing, cap usage, and waterfall accounting in ways the direct-deposit policy intended to prevent.

### Finding [INV-012]: Profit-path auto-unfreeze omits the matching tranche-unfrozen event
**Severity**: Low
**Location**: src/TrancheController.sol:255-263, src/TrancheController.sol:497-515
**Preferred Tag**: accounting-events
**Source IDs**: RE-3, CC-03
**Verdict**: CONFIRMED
**Root Cause**: Manual unfreeze() emits TrancheFrozenSet(_tranche, false), but the profitable settle() branch clears tranche.frozen without emitting the same state-transition event.
**Description**: Frozen status changes tranche receipt-token NAV semantics because live accrual is paused while frozen and resumes once unfrozen. A profitable settle can resume live pricing while event-only observers still believe the tranche is frozen.
**Impact**: Off-chain tranche status and accounting dashboards can diverge from on-chain receipt-token economics after the intended loss-freeze then profit-settle lifecycle. The residual impact is operational and observability-focused rather than direct asset loss.
