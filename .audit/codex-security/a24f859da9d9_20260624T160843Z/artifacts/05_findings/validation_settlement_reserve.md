# Private Validation: Settlement / Reserve Candidates

Scan id: `a24f859da9d9_20260624T160843Z`

Scope owned here: `YTRANCHE-001`, `YTRANCHE-008`.

Method: static validation against the checked-out code, repository docs/comments, discovery artifacts, and existing tests. No target repo files were modified. No shared candidate ledgers were updated. Runtime validation was not repeated because the scan rubric records that `forge test` is blocked in this environment by the missing `vyper` binary required by the Yearn V3 vault FFI setup.

## YTRANCHE-001: Repeated settle calls can allocate retained excess beyond configured excess-share BPS

- Candidate id: `YTRANCHE-001`
- Source id: `CONTROLLER-001`
- Instance key: `economic-accounting:src/TrancheController.sol:511`
- Ledger row: `RW-002`
- Root/control locations: `src/TrancheController.sol:192`, `src/TrancheController.sol:248`, `src/TrancheController.sol:482`, `src/TrancheController.sol:487`, `src/TrancheController.sol:511`, `src/TrancheController.sol:517`
- Validation method: static code trace plus docs/tests review
- Disposition: `suppressed`
- Confidence: medium-high

### Rubric checklist

- [x] Source and preconditions are reachable: a `KEEPER_ROLE` holder can call `settle()`, and the controller allows total configured excess share below `MAX_BPS` through registration/update guards that only enforce `<= MAX_BPS`.
- [ ] Broken control survives counterevidence: the exact retained-remainder behavior is explicitly documented in the implementation rather than accidentally omitted.
- [x] Reachable sink exists: if total excess share is between `1` and `9999`, repeat settlements without new PnL geometrically allocate the retained main-vault surplus into `pendingExcess`.
- [ ] Security impact survives repository intent: the claim depends on treating the unallocated remainder as a durable surplus buffer, but the code comments say it is meant to resurface as later profit.
- [ ] Counterevidence does not defeat the tuple: direct inline comments defeat the "unintended retained excess" premise for this exact instance.

### Evidence observed

The arithmetic path exists. `settle()` accrues all tranches, computes `pnl = vaultAssets() - totalClaim`, and allocates `excess * tranche.excessShareBps / MAX_BPS` to each tranche's `pendingExcess` on the profit path (`src/TrancheController.sol:482-515`). Because `totalClaim` includes `pendingExcess` but not the unallocated remainder, a sub-100% total excess split leaves the remainder as future positive PnL.

However, `src/TrancheController.sol:517-518` explicitly states that any remainder where total `excessShareBps < MAX_BPS` stays in the main vault and "surfaces again on the next settlement as profit." The higher-level settlement comment also says any remainder stays in the main vault (`src/TrancheController.sol:469-474`). That is direct counterevidence to the claim that the behavior is an unintended bypass of the configured share cap.

The README describes `excessShareBps` as the share of profit left after targets (`README.md:43`) and says settlement assigns excess profit by `excessShareBps` (`README.md:74-79`). It does not state that an unallocated remainder is intended to remain permanently unassigned or act as a reserve buffer. The README also says more tranches can be added or inserted while total excess share stays under `10_000` bps (`README.md:153-154`), which confirms sub-100% totals are allowed but does not override the explicit source comment that retained surplus resurfaces.

Existing tests are consistent with suppression, but not independently complete for sub-100% splits. `test_inv_doubleSettle_noDoubleCount` checks the default full-100% setup only (`src/test/Invariants.t.sol:184-197`). `test_deprecateViaZeroRates` confirms a deprecated B tranche receives no excess after zeroing its share, but it does not assert that the unallocated share must remain a permanent buffer (`src/test/Registry.t.sol:91-120`).

### Remaining uncertainty

If product intent is different from the source comment, namely that unallocated surplus should be a durable system buffer and never be allocated by repeated keeper settlement, then the arithmetic would become reportable. On the checked-out evidence, the exact "retained excess resurfacing" instance is intended and should not survive validation as a security finding.

### Minimal next step

No proof step is needed for suppression. If maintainers dispute the inline comment, add a targeted test with total excess share below `MAX_BPS` and assert whether the second `settle()` should or should not increase `pendingExcess`.

## YTRANCHE-008: Settlement can haircut tranches while reserve assets exist but are temporarily non-redeemable

- Candidate id: `YTRANCHE-008`
- Source id: `CONTROLLER-002`
- Instance key: `reserve-accounting:src/TrancheController.sol:525`
- Ledger rows: `RW-009`, `RW-002`
- Root/control locations: `src/TrancheController.sol:220`, `src/TrancheController.sol:339`, `src/TrancheController.sol:523`, `src/TrancheController.sol:531`, `src/TrancheController.sol:574`, `src/TrancheController.sol:578`
- Validation method: static code trace plus docs/tests review
- Disposition: `deferred`
- Confidence: medium for code path if precondition holds; low-medium for reportability against the intended supported reserve model

### Rubric checklist

- [ ] Source and preconditions are fully proven for an intended deployment: the code accepts any same-asset ERC4626 at `setReserveVault`, but the repo also says the reserve vault must be synchronously redeemable and disallows async/delayed redemption.
- [x] Broken control exists if the reserve can be positive-valued but under-redeemable: `reserveAssets()` values shares with `convertToAssets`, while `_drawReserveToMain()` is capped by `maxRedeem` and may draw less than the target.
- [x] Reachable sink exists under that precondition: undrawn loss continues into the tranche loss loop and mutates `pendingExcess`, `baselineAssets`, and `frozen`.
- [x] Security impact exists under that precondition: tranches can be haircut while the controller still owns positive-valued reserve shares, and later reserve redeemability does not automatically restore those same claims because future PnL is computed from `vaultAssets()` only.
- [ ] Counterevidence does not defeat the tuple: repo comments and interface docs make nonredeemable reserves an explicit unsupported or at least unresolved precondition, so this should not be finalized without proving the configured reserve can enter that state.

### Evidence observed

The code path is concrete. `reserveAssets()` returns `reserveVault.convertToAssets(reserveVault.balanceOf(address(this)))` (`src/TrancheController.sol:339-342`). During loss settlement, the controller computes `fromReserve = min(loss, reserveAssets())`, calls `_drawReserveToMain(fromReserve)`, and subtracts only actual `drawn` assets from the loss (`src/TrancheController.sol:523-529`). `_drawReserveToMain()` redeems `min(reserveVault.maxRedeem(address(this)), reserveVault.previewWithdraw(_amount))` shares and measures the actual received balance delta (`src/TrancheController.sol:574-579`). If `convertToAssets(balance) > 0` but `maxRedeem(address(this)) == 0` or materially below `previewWithdraw(_amount)`, the residual loss reaches the reverse-priority tranche haircut loop (`src/TrancheController.sol:531-558`).

The loss is durable under the candidate precondition. The loop debits `pendingExcess` and then `baselineAssets` (`src/TrancheController.sol:540-549`) and freezes any tranche that absorbs loss (`src/TrancheController.sol:552-557`). Remaining reserve shares are still outside the main vault. Future profit/loss settlement uses `vaultAssets()` against tranche claims (`src/TrancheController.sol:494-495`), not `backingAssets()`, so later reserve redeemability is not a direct restoration path for the prior haircut.

Existing tests cover the normal redeemable-reserve case. `test_inv_fullReserveDrainUsesRedeem` proves settlement can drain a standard reserve via `redeem()` even when `withdraw()` is disabled (`src/test/Invariants.t.sol:73-84`). Hook tests show reserve settlement bypasses main-vault deposit limits/rate limits and leaves the reserve reduced by the drawn loss (`src/test/Hook.t.sol:118-142`, `src/test/Hook.t.sol:178-203`). No existing test models a reserve with positive `convertToAssets(balance)` and low or zero `maxRedeem`.

The counterevidence is also strong. The first-party `IReserveVault` interface says the reserve is a same-asset, low-risk, synchronously redeemable ERC4626-style vault and that async or delayed redemption is not allowed (`src/interfaces/IReserveVault.sol:4-5`). The README describes the reserve as a settlement backstop (`README.md:84-85`). The x-ray report records the reserve-vault boundary as external and says ytranche assumes standard ERC4626 behavior and redeemability during settlement (`x-ray/x-ray.md:175-179`). The deploy script comments say `reserveVault` is any same-asset 4626, with examples such as Spark sUSDS or Yearn yvUSDC (`script/Deploy.s.sol:14-20`), but the scan artifacts do not prove a concrete configured reserve can have positive `convertToAssets` while `maxRedeem` is zero or partial.

### Remaining uncertainty

The exact code-level failure mode survives if the supported or deployed reserve can become temporarily under-redeemable due to pause, liquidity limits, rate limits, or asynchronous redemption while still reporting positive `convertToAssets`. Without that deployment fact or a maintainers' statement that such reserves are in scope, the candidate should remain deferred rather than reportable. If maintainers confirm only synchronously redeemable reserves are supported and operationally guaranteed, this row can be suppressed as an unsupported reserve configuration.

### Minimal next step

Validate the actual intended `RESERVE_VAULT` class. If it can return positive `convertToAssets(balanceOf(controller))` while `maxRedeem(controller)` is below the shares needed for `previewWithdraw(loss)`, promote this to reportable. A bounded local proof would use a disposable mock reserve that reports positive assets, returns `maxRedeem == 0` or partial, allows `redeem(0)` or partial redeem, then assert that `settle()` freezes/haircuts a tranche while `controller.reserveAssets() > 0`. That harness was not created here because the user requested no target repo modifications and runtime tests are blocked by missing `vyper`.

## Validation closure table

| ledger row id | instance key | advisory/source reference | seed anchor | root-control file:line | entrypoint/source | sink/control | disposition | counterevidence or proof gap | survives |
|---|---|---|---|---|---|---|---|---|---|
| `RW-002` | `economic-accounting:src/TrancheController.sol:511` | `CONTROLLER-001` / `YTRANCHE-001` | `src/TrancheController.sol:511` | `src/TrancheController.sol:517` | `KEEPER_ROLE` calls repeated `settle()` after positive PnL and sub-100% total excess share | retained main-vault remainder resurfaces as future settlement PnL | `suppressed` | Inline source comments explicitly state the retained remainder resurfaces on the next settlement; README does not establish a durable-buffer requirement | no |
| `RW-009`, `RW-002` | `reserve-accounting:src/TrancheController.sol:525` | `CONTROLLER-002` / `YTRANCHE-008` | `src/TrancheController.sol:525` | `src/TrancheController.sol:574` | `KEEPER_ROLE` settles during loss while reserve shares have positive value but low/zero current redeemability | actual reserve draw is capped by `maxRedeem`; residual loss is booked to tranches | `deferred` | Code path is valid if the reserve can be under-redeemable, but first-party interface/docs require synchronously redeemable reserves and no concrete deployed reserve state proves the precondition | uncertain |
