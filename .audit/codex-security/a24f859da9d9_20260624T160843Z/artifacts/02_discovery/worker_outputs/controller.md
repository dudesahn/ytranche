# Worker output: src/TrancheController.sol

Scan id: `a24f859da9d9_20260624T160843Z`
Worker row ownership: `src/TrancheController.sol`
Disposition: two plausible candidates retained for parent reconciliation.

## Full-file receipts

- Assigned file read in full: `src/TrancheController.sol` lines 1-625.
- Supporting files read in full for source/control/sink context: `src/TrancheStrategy.sol` lines 1-159, `src/Hook.sol` lines 1-308, `src/libraries/VaultV3WithdrawLimit.sol` lines 1-103, `src/interfaces/ITrancheController.sol` lines 1-36, `src/periphery/Keeper.sol` lines 1-30, `src/LockedTrancheStrategy.sol` lines 1-233, `src/TrancheFactory.sol` lines 1-102, `src/periphery/Authorized.sol` lines 1-38, `src/periphery/Authorizer.sol` lines 1-168, `src/periphery/Roles.sol` lines 1-18.
- Supporting tests/deployment read in full: `src/test/Invariants.t.sol` lines 1-301, `src/test/Hook.t.sol` lines 1-372, `src/test/Tranche.t.sol` lines 1-188, `src/test/utils/Setup.sol` lines 1-272, `src/test/Registry.t.sol` lines 1-120, `src/test/Keeper.t.sol` lines 1-62, `script/Deploy.s.sol` lines 1-94, `src/test/mocks/MockReserveVault.sol` lines 1-24, `src/test/mocks/MockStrategy.sol` lines 1-32.
- Dependency snippets read for exact external semantics: `lib/yearn-vaults-v3/contracts/interfaces/IVault.sol` lines 1-262, `lib/yearn-vaults-v3/contracts/VaultV3.vy` lines 560-675, 745-935, and 1870-2135, `lib/tokenized-strategy/src/TokenizedStrategy.sol` lines 580-675 and 1030-1225.
- Scan artifacts read: per-scan threat model, repository coverage ledger, and `deep_review_input.jsonl`.

## Candidate CONTROLLER-001

Title: Repeated `settle()` calls can allocate sub-100% retained excess beyond configured excess-share BPS

Instance key: `economic-accounting:src/TrancheController.sol:511`

Coverage row: `RW-002`

Affected locations:

- `src/TrancheController.sol:482` (`entrypoint/wrapper`): `settle()` is callable by any `KEEPER_ROLE` holder.
- `src/TrancheController.sol:192` and `src/TrancheController.sol:248` (`closest_control`): registration/update only enforce total `excessShareBps <= MAX_BPS`, so a supported configuration can have total excess shares below 100%.
- `src/TrancheController.sol:487-495` (`root_control`): every settlement recomputes `pnl` as current main-vault NAV minus current total claims.
- `src/TrancheController.sol:497-515` (`sink`): the profit path adds `excess * tranche.excessShareBps / MAX_BPS` to each tranche's `pendingExcess`.
- `src/TrancheController.sol:517-518` (`root_control`): the unallocated remainder is intentionally left in the main vault and reappears as profit on the next settlement.
- `src/TrancheController.sol:447-455` (`concrete_implementation`): tranche report realizes pending excess into baseline, but reports are not required for the repeat-settle amplification because `totalClaims()` already includes pending excess.

Attacker source or privileged boundary: a keeper role holder, or any account that receives `KEEPER_ROLE` through management, can call `settle()` repeatedly after positive main-vault PnL. This does not require malicious governance once governance/management has used the supported sub-100% excess-share configuration, including the tested deprecation pattern that zeroes a tranche's excess share.

Broken control or sink: the controller tracks no high-water mark for already measured unallocated surplus and does not require total excess shares to equal `MAX_BPS`. With total excess share `S < MAX_BPS`, the first settlement allocates `S / MAX_BPS` of the surplus, increases total claims by only that amount, and leaves `(MAX_BPS - S) / MAX_BPS` of the same surplus as fresh positive `pnl` for the next settlement.

Impact: a keeper can convert an intended retained surplus or loss buffer into tranche claims. For example, with only E at `6000` BPS, repeated settlements allocate `0.6E + 0.24E + 0.096E + ...`, approaching 100% of the original surplus to E instead of 60%. With B at `4000` BPS and E at `0`, repeated settlements approach 100% of the surplus to B instead of 40%. This can materially transfer value between tranche classes and remove unallocated main-vault surplus that would otherwise absorb future losses before tranche baselines/pending excess are cut.

Closest controls and why incomplete:

- The sum cap at lines 192 and 248 prevents over-100% allocation in a single settlement, but it does not prevent geometric reallocation across multiple settlements when the sum is below 100%.
- `totalClaims()` includes pending excess, so the default 100% configuration has no double-count. That is why `test_inv_doubleSettle_noDoubleCount` passes with the default setup where B+E excess shares equal `10000`. It is not counterevidence for supported sub-100% configurations.
- The deployment script defaults to A=0, B=4000, E=6000, which makes this path dormant at deployment. The controller exposes later `setTrancheExcessShareBps` updates, and `src/test/Registry.t.sol` explicitly tests zeroing B's excess share as a deprecation mechanism.

Candidate-local validation evidence or exact proof gap:

- Code-level arithmetic is sufficient for discovery: after a positive surplus `P` and total configured excess share `S`, the next settlement sees `P * (MAX_BPS - S) / MAX_BPS` as positive `pnl` because total claims increased only by `P * S / MAX_BPS`.
- Existing validation gap: no test covers repeated settlement after `setTrancheExcessShareBps` lowers the total below `MAX_BPS`; the existing double-settle invariant covers only the default full-100% B+E configuration.
- Exact proof gap for validation: add a harness that sets B excess to 0 while E remains 6000, creates profit, calls `settle()` twice without new PnL, and asserts E pending increases on the second settlement.

Attack-path facts:

- Preconditions: positive main-vault PnL, at least one nonzero `excessShareBps`, and total excess BPS in `(0, MAX_BPS)`.
- Required privilege: `KEEPER_ROLE` only for the repeated `settle()` calls. Governance/management must have configured the sub-100% split, but the repo treats that as a supported lifecycle state rather than arbitrary malicious governance.
- Reports do not stop the issue; moving pending excess to baseline keeps the same amount in `totalClaims()`.
- If total excess share is exactly `MAX_BPS`, or if all excess shares are zero, this specific amplification does not occur.

Taxonomy: CWE-682 (Incorrect Calculation).

## Candidate CONTROLLER-002

Title: Settlement can haircut tranches while reserve assets exist but are temporarily non-redeemable

Instance key: `reserve-accounting:src/TrancheController.sol:525`

Coverage rows: `RW-009`, `RW-002`

Affected locations:

- `src/TrancheController.sol:220-227` (`closest_control`): reserve vault configuration checks only same underlying asset and old reserve emptiness.
- `src/TrancheController.sol:339-342` (`root_control`): `reserveAssets()` counts `convertToAssets(balanceOf(controller))` without checking current redeemability.
- `src/TrancheController.sol:523-529` (`sink`): loss settlement computes `fromReserve = min(loss, reserveAssets())`, draws what it can, and subtracts only the actual `drawn` amount from the loss.
- `src/TrancheController.sol:574-579` (`root_control`): `_drawReserveToMain` caps shares by `reserveVault.maxRedeem(controller)` and `previewWithdraw(_amount)`; if `maxRedeem` is zero or partial, `received` can be zero or below `fromReserve`.
- `src/TrancheController.sol:531-558` (`sink`): any remaining loss is immediately booked against tranche pending excess and baselines, freezing affected tranches.

Attacker source or privileged boundary: keeper settlement timing plus an external reserve ERC4626 state where `convertToAssets(balance)` is positive but `maxRedeem(controller)` is zero or materially below the shares needed to withdraw `fromReserve`, for example a paused, rate-limited, or illiquid reserve vault. Governance chooses the reserve vault, but the runtime boundary explicitly relies on external ERC4626 redemption behavior.

Broken control or sink: the stated waterfall says reserve absorbs before tranches, but the code implements "currently redeemable reserve absorbs before tranches" and then permanently books the residual loss against tranches. There is no check that a positive reserve draw target was actually satisfied, and no deferred-loss or restoration mechanism for reserve assets that remain in the reserve vault.

Impact: tranche pending excess or baselines can be cut and frozen even though the controller still owns reserve-vault shares with positive asset value. If the reserve later becomes redeemable, the prior tranche haircut is not automatically restored because future `pnl` is computed from `vaultAssets()` only while reserve assets remain outside `totalClaims()` restoration. This can cause loss of reserve protection and value transfer from affected tranches into unclaimed reserve/surplus.

Closest controls and why incomplete:

- The same-asset check at line 222 prevents an obviously wrong reserve asset, but it does not prove current liquidity or redeemability.
- Subtracting only actual `drawn` at line 528 avoids over-crediting the main vault, but it also allows tranche losses to be crystallized while reserve assets still exist.
- The `redeem`-based draw at lines 574-579 handles asset-exact withdraw rounding and full-drain cases, but does not enforce a minimum draw when `reserveAssets() > 0`.

Candidate-local validation evidence or exact proof gap:

- Code-level path is concrete: positive `reserveAssets()` can produce a positive `fromReserve`, but `_drawReserveToMain` may redeem zero/partial shares because it min-caps by `maxRedeem`, and settlement then books the remaining `loss` to tranches.
- Existing tests cover reserve separation, full reserve drain via `redeem`, reserve migration, reserve clear-to-zero, and reserve bypassing main-vault deposit caps. They do not cover a reserve vault with positive `convertToAssets(balance)` and zero/partial `maxRedeem`.
- Exact proof gap for validation: use a mock ERC4626 with positive controller share balance, `convertToAssets(balance) > 0`, and `maxRedeem(controller) == 0` where `redeem(0, ...)` returns zero. If the chosen real reserve vault reverts instead of returning zero for this state, the impact becomes keeper-triggered settlement DoS rather than tranche haircut; if it returns partial assets, the haircut applies to the undrawn residual.

Attack-path facts:

- Preconditions: positive main-vault loss, positive reserve assets by `convertToAssets`, and reserve-vault current redeemability below the required draw.
- Required privilege: `KEEPER_ROLE` to trigger `settle()` at the bad reserve state. External reserve pause/liquidity can be independent of governance.
- The loss is durable because tranche baseline/pending fields are mutated at lines 540-549 and frozen at line 555; reserve assets are not included in the later profit computation that would restore those same claims.

Taxonomy: CWE-682 (Incorrect Calculation), CWE-703 (Improper Check or Handling of Exceptional Conditions).

## No-candidate and row-closure notes

### RW-001: Registered tranche to controller

No separate candidate from this file. `onlyTranche` at lines 86-89 gates `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` by `tranches[msg.sender].registered`; only governance-gated registration writes `registered=true` at lines 164-203, with duplicate and zero-address checks at lines 188-191. The controller keys accounting to `msg.sender`, so a registered tranche can only credit, debit, or realize its own `Tranche` struct. First-party callers are `TrancheStrategy._deployFunds`, `_freeFunds`, and `_harvestAndReport` at `src/TrancheStrategy.sol:89-106`.

Residual assumption: governance can intentionally register an arbitrary address or wrong implementation, but governance is trusted in the scan threat model and this is not an untrusted bypass of the controller boundary.

### RW-002: Keeper settlement

Candidate `CONTROLLER-001` covers the sub-100% excess-share repeated-settlement path. Apart from that tuple, the file has clear local controls for the default/full-share path: `settle()` accrues every tranche before computing claims at lines 487-492, profit only moves to pending at lines 497-515, losses draw reserve first at lines 523-529, and junior-first loss absorption walks `tranchesByPriority` in reverse at lines 531-558. Existing tests cover default double-settle no double count, reserve-before-pending, pending-before-baseline loss, freeze/unfreeze, and inserted priority order.

### RW-003: External Yearn V3 vault withdraw/deposit boundary

No separate controller candidate. Deposits transfer assets from the registered tranche and deposit exact assets into the immutable main vault at lines 391-402. Withdrawals cap the requested amount by the tranche baseline at lines 421-427, redeem from Yearn using `min(maxRedeem(controller), previewWithdraw(amount))` at lines 430-433, measure actual received assets by balance delta at lines 432-434, and return exactly that amount to the tranche at line 436. `Hook.withdrawCap` uses `controller.vaultMaxWithdraw()` for tranche exits, and direct main-vault withdrawals use `VaultV3WithdrawLimit.maxWithdraw` with the vault-resolved queue and user max-loss. Yearn `redeem` defaults to loss-tolerant, but TokenizedStrategy enforces the user's `maxLoss` after `_freeFunds` returns fewer assets, so a too-lossy controller redemption reverts atomically rather than leaving the vault loss realized.

Residual assumptions are the intended external-protocol assumptions in the threat model: the main vault is a compatible Yearn V3 vault, its hooks are installed, and its queue/maxRedeem/previewWithdraw semantics match the imported interfaces.

### RW-009: Reserve ERC4626 and underlying token

Candidate `CONTROLLER-002` covers non-redeemable or partially redeemable reserve assets during settlement. Other reserve concerns did not produce a separate candidate from this file: `setReserveVault` enforces same underlying asset and prevents rotation while old reserve shares remain at lines 220-227; `reserveAssets()` safely returns zero when no reserve vault is configured at lines 339-342; `withdrawReserve` is governance-gated and transfers reserve shares rather than underlying at lines 284-288; `_drawReserveToMain` measures actual received assets before depositing them into the main vault at lines 574-585; and `reserveDepositInProgress` is set only around the controller's main-vault deposit so the hook bypass is scoped to reserve replenishment.
