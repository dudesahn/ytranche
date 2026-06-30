### Flag Disposition Table
| # | Flag Type | Variable | Location | Disposition | If BENIGN: Defense (file:line) | If EXPLOITABLE: Finding ID |
|---|-----------|----------|----------|-------------|-------------------------------|---------------------------|
| 1 | SYNC_GAP | `pendingExcess` / `baselineAssets` | `TrancheController.settle` profit path | EXPLOITABLE | - | SGI-1 |
| 2 | SYNC_GAP | `cooldowns[user].shares` / live share balance | `LockedTrancheStrategy` cooldown lifecycle | BENIGN | `LockedTrancheStrategy.sol:228` bounds locked shares by live balance on transfer; `LockedTrancheStrategy.sol:144` converts current stored shares only | - |
| 3 | ACCUMULATION_EXPOSURE | `baselineAssets` | `_liveAssetsView` formula | BENIGN | `TrancheController.sol:391`, `TrancheController.sol:413`, `TrancheController.sol:447`, and `TrancheController.sol:482` checkpoint or settle before value-changing effects | - |
| 4 | CONDITIONAL | `baselineAssets` cap | `withdrawFromTranche`: `CONDITIONAL(_amount > baselineAssets)` | BENIGN | `TrancheController.sol:421` caps requested debit to current accrued baseline before subtracting at `TrancheController.sol:426` | - |
| 5 | CONDITIONAL | `baselineAssets` early return | `withdrawFromTranche`: `CONDITIONAL(_amount == 0)` | BENIGN | `TrancheController.sol:414` skips a zero request; `TrancheController.sol:425` skips only after cap makes debit zero | - |
| 6 | CONDITIONAL | `pendingExcess` / `baselineAssets` | `realizeExcess`: `CONDITIONAL(realized > 0)` | EXPLOITABLE | - | SGI-1 |
| 7 | CONDITIONAL | `pendingExcess` | `settle` profit path: `CONDITIONAL(share > 0)` | BENIGN | `TrancheController.sol:511` computes a positive tranche share; zero-share tranches are configured not to receive excess | - |
| 8 | CONDITIONAL | `pendingExcess` | `settle` loss path: `CONDITIONAL(fromPending > 0)` | BENIGN | `TrancheController.sol:540` computes min(loss, pending); no pending means there is no pending claim to burn | - |
| 9 | CONDITIONAL | `baselineAssets` | `settle` loss path: `CONDITIONAL(fromBaseline > 0)` | BENIGN | `TrancheController.sol:546` computes min(loss, baseline); no baseline means there is no realized claim to burn | - |
| 10 | CONDITIONAL | `frozen` | `settle` profit path: `CONDITIONAL(tranche.frozen)` | BENIGN | README documents profitable settle as an unfreeze transition at `README.md:81`; test covers it at `Invariants.t.sol:271` | - |
| 11 | CONDITIONAL | `frozen` | `settle` loss path: `CONDITIONAL(absorbed > 0)` | BENIGN | `TrancheController.sol:552` freezes only a tranche that actually absorbed pending or baseline loss | - |
| 12 | CONDITIONAL | `reserveDepositInProgress` | `_drawReserveToMain`: `CONDITIONAL(received > 0)` | BENIGN | `TrancheController.sol:581` sets sentinel only around nonzero internal deposit; Solidity revert rolls back both writes | - |
| 13 | CONDITIONAL | `depositRateLimit[target].used/windowStart` | `_consume`: `CONDITIONAL(block.timestamp >= windowStart + rateLimitWindow)` | BENIGN | `_rateLimitAvailable` applies the same virtual reset at `Hook.sol:267`; `_consume` materializes it at `Hook.sol:277` | - |
| 14 | CONDITIONAL | `depositRateLimit[address(VAULT)]` reserve bypass | `post_deposit`: reserve sentinel tuple | BENIGN | `Hook.sol:235` requires `msg.sender == VAULT`, controller sender/receiver, and live controller flag | - |
| 15 | CONDITIONAL | `withdrawRateLimit[target].used/windowStart` | `_consume`: `CONDITIONAL(block.timestamp >= windowStart + rateLimitWindow)` | BENIGN | `_rateLimitAvailable` and `_consume` share identical rollover condition at `Hook.sol:267` and `Hook.sol:277` | - |
| 16 | CONDITIONAL | `cooldowns[user].shares` | `_postWithdrawHook`: `CONDITIONAL(_shares >= cooldown.shares)` | BENIGN | `LockedTrancheStrategy.sol:206` deletes the bucket once burned shares cover all cooled shares | - |
| 17 | CONDITIONAL | `cooldowns[user].shares` | `_postWithdrawHook`: `CONDITIONAL(_shares < cooldown.shares)` | BENIGN | `LockedTrancheStrategy.sol:209` decrements the remaining cooled shares on partial consumption | - |
| 18 | LIFECYCLE_GAP | `pendingExcess` | deferred settlement profit lifecycle | EXPLOITABLE | - | SGI-1 |
| 19 | LIFECYCLE_GAP | `depositRateLimit[target].used/windowStart` | lazy rolling-window reset | BENIGN | `Hook.sol:267` treats stale storage as zero-used after rollover before every availability read | - |
| 20 | LIFECYCLE_GAP | `withdrawRateLimit[target].used/windowStart` | lazy rolling-window reset | BENIGN | `Hook.sol:211` mins virtual rollover capacity with actual Yearn/controller liquidity | - |
| 21 | CLUSTER_GAP | Tranche claim accounting | `baselineAssets`, `pendingExcess`, `lastAccrual`, `frozen` | EXPLOITABLE | - | SGI-1 |
| 22 | CLUSTER_GAP | Reserve bridge | `reserveVault`, `reserveDepositInProgress` | BENIGN | `Hook.sol:196` and `Hook.sol:235` both require the controller sentinel for reserve bypass | - |
| 23 | CLUSTER_GAP | Deposit gating and throughput | `open`, `allowed`, `depositLimits`, `depositRateLimit` | BENIGN | `Hook.sol:196` gates direct main-vault deposits and `TrancheStrategy.sol:136` separately gates tranche deposits | - |
| 24 | CLUSTER_GAP | Withdraw throughput and queue mirroring | `withdrawRateLimit`, Yearn withdraw capacity | BENIGN | `Hook.sol:183` and `Hook.sol:211` min rate buckets with deliverable vault/controller liquidity | - |
| 25 | CLUSTER_GAP | Cooldown lifecycle | `cooldownDuration`, `withdrawalWindow`, `cooldowns[user]` | BENIGN | Comments document overwrite/stale-window semantics at `LockedTrancheStrategy.sol:20`; tests cover overwrite at `Cooldown.t.sol:56` | - |

### Target Enumeration and Coverage
SYNC_GAP targets:
1. `pendingExcess` / `baselineAssets` split until `realizeExcess/report` - DONE, exploitable as SGI-1.
2. `cooldowns[user].shares` / live tranche share balance - DONE, benign because transfer and withdraw availability re-read live balance/current conversion.

ACCUMULATION_EXPOSURE targets:
1. `baselineAssets + baselineAssets * targetRatePerSecondWad * dt / WAD` using user-sized principal and `block.timestamp - lastAccrual` - DONE, benign because deposits/withdraws/reports/settles checkpoint before the controlled state change.

CONDITIONAL write targets:
1. `withdrawFromTranche`: `_amount > baselineAssets` cap - DONE, benign cap.
2. `withdrawFromTranche`: `_amount == 0` early return - DONE, benign no-op path.
3. `realizeExcess`: `realized > 0` - DONE, exploitable only when paired with delayed report after settlement, SGI-1.
4. `settle`: `share > 0` pending-profit write - DONE, benign for zero-share tranches.
5. `settle`: `fromPending > 0` pending-loss write - DONE, benign no-op when no pending claim exists.
6. `settle`: `fromBaseline > 0` baseline-loss write - DONE, benign no-op when no baseline claim exists.
7. `settle`: `tranche.frozen` profit unfreeze write - DONE, benign intended lifecycle transition.
8. `settle`: `absorbed > 0` freeze write - DONE, benign freezes exactly loss-absorbing tranches.
9. `_drawReserveToMain`: `received > 0` sentinel write - DONE, benign nonzero bridge-only sentinel.
10. `_consume`: bucket rollover condition for deposits - DONE, benign lazy reset.
11. `post_deposit`: reserve bypass tuple - DONE, benign tight identity/sentinel bypass.
12. `_consume`: bucket rollover condition for withdrawals - DONE, benign lazy reset.
13. `_postWithdrawHook`: `_shares >= cooldown.shares` delete path - DONE, benign full consumption.
14. `_postWithdrawHook`: `_shares < cooldown.shares` decrement path - DONE, benign partial consumption.

CLUSTER/LIFECYCLE targets:
1. Tranche claim accounting / pending-excess lifecycle - DONE, exploitable as SGI-1.
2. Reserve bridge - DONE, benign.
3. Deposit gating and throughput - DONE, benign except it composes as an SGI-1 precondition when caps permit entry.
4. Withdraw throughput and queue mirroring - DONE, benign.
5. Cooldown lifecycle - DONE, benign.

Coverage gate: 25 table rows, 25 dispositioned, 0 pending.

### Findings

#### [SGI-1] Deposits between `settle()` and `report()` can buy into already-assigned pending excess

- Gap Type: SYNC_GAP + CONDITIONAL_SKIP + LIFECYCLE_GAP / CLUSTER_GAP
- Source Annotation: `SYNC_GAP by design until realizeExcess/report: reads of liveAssets intentionally ignore value that totalClaims and trancheCoverage include.`
- Source Annotation: `realizeExcess zeroes it ... CONDITIONAL(realized > 0)`
- Source Annotation: `LIFECYCLE_GAP for downstream inspection only` on `pendingExcess`
- Investigation Result: EXPLOITABLE.

Mechanism:
`settle()` first accrues all tranches and compares main-vault NAV against `baselineAssets + pendingExcess` at `TrancheController.sol:485` through `TrancheController.sol:495`. On profit, it writes each tranche's profit slice to `pendingExcess` at `TrancheController.sol:511` through `TrancheController.sol:514`, but does not add that value to `baselineAssets`. The tranche's ERC4626 NAV source is still `CONTROLLER.liveAssets(address(this))` via `TrancheStrategy.sol:97` through `TrancheStrategy.sol:99`, and `liveAssets` returns `_liveAssetsView(tranche)` without `pendingExcess` at `TrancheController.sol:316` through `TrancheController.sol:319`.

The intended correction is `report()`: `_harvestAndReport()` calls `CONTROLLER.realizeExcess()` at `TrancheStrategy.sol:101` through `TrancheStrategy.sol:106`, and `realizeExcess()` moves `pendingExcess` into `baselineAssets` at `TrancheController.sol:451` through `TrancheController.sol:455`. The correction is conditional: when `realized == 0`, the function returns before the paired zero/add write. That is safe for zero pending value, but when a keeper has called `settle()` and not yet reported, `realized > 0` remains pending until some later authorized report.

Concrete stale-read consequence:
Use the repository's own invariant-test numbers. After B has `20e18` principal and one year of 4.25% target accrual, profit settlement records `0.63e18` B pending excess while live B NAV remains about `20.85e18`; the test asserts both at `Invariants.t.sol:164` through `Invariants.t.sol:181`.

If an attacker deposits `20.85e18` into B before B's `report()`:
- Pricing reads `liveAssets(B) = 20.85e18`, not `20.85e18 + 0.63e18`.
- The attacker mints about the same number of shares as the pre-existing B supply.
- A later report realizes the old `0.63e18` pending excess into baseline at `TrancheController.sol:454` and `TrancheController.sol:455`.
- The attacker now owns about half of the shares over a `21.48e18 + 20.85e18` baseline and captures about `0.315e18` of profit that was already assigned to prior B holders before the attacker entered.

Staleness window and self-correction:
The stale window can last more than one block and is unbounded until the tranche reports. `Keeper.settleAndReport()` closes the window by calling `CONTROLLER.settle()` then every tranche `report()` in one transaction at `Keeper.sol:19` through `Keeper.sol:25`, and tests confirm it clears all pending excess at `Keeper.t.sol:40` through `Keeper.t.sol:60`. However, `TrancheController.settle()` is itself externally callable by any `KEEPER_ROLE` holder at `TrancheController.sol:482`, so a keeper or operational flow can perform settlement without the batch helper. During that interval, ordinary deposit paths can use the stale `liveAssets` value if tranche/main-vault caps permit entry.

Permanent damage:
Yes. Once the attacker mints shares against the stale NAV, later realization distributes the previously assigned pending excess across the enlarged share base. Reporting corrects storage going forward but cannot restore the old holders' diluted profit without an external compensating transfer.

Mitigations present:
The batch helper is a strong operational mitigation but not a contract-level invariant. Deposit caps, rate limits, and tranche-level gates can reduce or eliminate the entry size, but they are configurable and not tied to `pendingExcess > 0`. There is no code path that automatically blocks deposits into a tranche with positive pending excess or forces report atomically after standalone `settle()`.

Precondition check:
The vulnerable precondition is positive `pendingExcess` plus a delay before `report()`. The main establishing code path is profitable `settle()` at `TrancheController.sol:497` through `TrancheController.sol:514`. `realizeExcess()` cannot establish positive pending excess; it only clears and realizes it. Loss settlement can reduce pending excess at `TrancheController.sol:540` through `TrancheController.sol:543`. Constructor/registration initializes it to zero at `TrancheController.sol:195` through `TrancheController.sol:202`. No separate positive-pending establishment path was found.

Severity: Medium. The value at risk can exceed 1% of a tranche's pending profit and can be material, but exploitation requires positive settlement profit, a non-atomic settle/report operational path or keeper behavior, and available deposit capacity during the stale window.

### Non-Issue Conclusions

- Flag 2, cooldown shares vs live balance: SAFE. Deposits after cooldown do not make the old cooled bucket unsafe; `_preTransferHook` computes non-cooled shares from current balance at `LockedTrancheStrategy.sol:228` through `LockedTrancheStrategy.sol:231`, and `availableWithdrawLimit` converts only stored cooled shares at current PPS at `LockedTrancheStrategy.sol:137` through `LockedTrancheStrategy.sol:145`.
- Flag 3, target-rate accumulation: SAFE. A user can choose deposit size and wait, but deposits call `_accrue` before adding principal at `TrancheController.sol:391` through `TrancheController.sol:397`; withdrawals call `_accrue` before debit at `TrancheController.sol:413` through `TrancheController.sol:426`; rate changes call `_accrue` before changing the rate at `TrancheController.sol:234` through `TrancheController.sol:240`; settlement accrues every tranche before PnL at `TrancheController.sol:485` through `TrancheController.sol:495`.
- Flags 4 and 5, withdraw cap/zero skip: SAFE. The stale path is conservative: zero or fully depleted baseline means no claim is debited and no assets are withdrawn; consumers see unchanged or reduced claim, not an inflated one.
- Flags 7 through 11, settle conditionals: SAFE. Zero `share`, `fromPending`, `fromBaseline`, or `absorbed` means there is no economic value to write; profitable auto-unfreeze is documented at `README.md:81` through `README.md:82` and tested at `Invariants.t.sol:271` through `Invariants.t.sol:291`.
- Flags 12, 14, and 22, reserve bridge: SAFE. The bypass is live only while `_drawReserveToMain` sets `reserveDepositInProgress` around the internal `VAULT.deposit` at `TrancheController.sol:581` through `TrancheController.sol:584`; the hook checks receiver and flag for availability at `Hook.sol:196` through `Hook.sol:200` and additionally checks `msg.sender`, sender, receiver, and flag for post-deposit metering at `Hook.sol:235` through `Hook.sol:240`.
- Flags 13, 15, 19, and 20, lazy rate-limit resets: SAFE. Stale storage is interpreted consistently: reads virtually set `used = 0` after rollover at `Hook.sol:267` through `Hook.sol:273`, and stateful consumption materializes the same reset before adding new usage at `Hook.sol:277` through `Hook.sol:284`.
- Flags 16, 17, and 25, cooldown lifecycle: SAFE. Full consumption deletes the bucket and partial consumption decreases only shares at `LockedTrancheStrategy.sol:202` through `LockedTrancheStrategy.sol:210`; keeping timestamps fixed preserves the original cooldown/window for the remaining cooled shares. Overwrite semantics are documented at `LockedTrancheStrategy.sol:20` through `LockedTrancheStrategy.sol:27` and covered by `Cooldown.t.sol:56` through `Cooldown.t.sol:67`.
- Flag 23, deposit gating cluster: SAFE as a standalone cluster. Direct main-vault deposits are gated at `Hook.sol:196` through `Hook.sol:208`; tranche deposits are separately gated by the inherited tranche health check and then capped by `TrancheStrategy.sol:136` through `TrancheStrategy.sol:138`. This cluster composes with SGI-1 only when it permits entry during positive pending excess.
- Flag 24, withdraw throughput cluster: SAFE. Tranche withdraw cap uses the lesser of bucket headroom and controller vault deliverability at `Hook.sol:183` through `Hook.sol:189`; direct vault withdraw availability uses the lesser of bucket headroom and Yearn queue deliverability at `Hook.sol:211` through `Hook.sol:219`.

## Chain Summary (MANDATORY)
| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SGI-1 | `TrancheController.sol:511`, `TrancheStrategy.sol:97`, `TrancheController.sol:451` | Profitable `settle()` assigns `pendingExcess` while ERC4626 deposit pricing reads `liveAssets` that excludes it until later `report()`. | EXPLOITABLE | Medium | Positive pending excess plus non-atomic settle/report window plus deposit capacity | Old holders' already-assigned profit is diluted to entrants who deposit before realization |
