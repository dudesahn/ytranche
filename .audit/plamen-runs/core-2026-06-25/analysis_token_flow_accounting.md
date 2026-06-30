# Token Flow Accounting Analysis

[TF-1] Post-settlement deposits can mint against stale tranche NAV and capture already-earned `pendingExcess`

Severity: High

Relevant code:
- `TrancheController.settle()` books tranche profit into `pendingExcess` without moving it into `baselineAssets` yet ([src/TrancheController.sol:497-515](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:497)).
- The tranche ERC4626 NAV surface is only `CONTROLLER.liveAssets(address(this))`, which excludes `pendingExcess` until `report()` calls `realizeExcess()` ([src/TrancheStrategy.sol:97-106](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheStrategy.sol:97)).
- Hook deposit caps for each tranche also use `IVault(_target).totalAssets()`, so they intentionally inherit the same stale value ([src/Hook.sol:176-180](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:176), [src/Hook.sol:298-302](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/Hook.sol:298)).
- ERC4626 deposits mint shares from the strategy’s current `totalAssets` (`_convertToShares`), after only checking `_maxDeposit` ([FlatTokenizedStrategy.sol:1819-1842](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:1819), [FlatTokenizedStrategy.sol:2170-2183](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2170)).

Why this matters:
- `settle()` treats `pendingExcess` as part of the tranche claim for solvency and loss allocation (`totalClaim += baselineAssets + pendingExcess`), so economically that value already belongs to incumbent holders ([src/TrancheController.sol:487-495](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:487)).
- But until `report()` runs, both share pricing and tranche deposit-cap enforcement still look at the smaller `liveAssets()` / `totalAssets()` figure.
- That opens a keeper-timing window where a new depositor can enter after profit has been assigned but before the tranche reports it, receiving shares at a discount to the tranche’s true economic claim.

Concrete path:
1. A tranche has `baselineAssets = 100`, `pendingExcess = 20`, `totalSupply = 100`.
2. `settle()` has already assigned the 20 excess, so incumbent holders economically own a 120-asset claim.
3. Before `report()`, `TrancheStrategy.totalAssets()` still returns only 100.
4. A new depositor adds 10 assets and receives `10 * 100 / 100 = 10` shares instead of the ~8.33 shares they would receive if the already-earned excess were included.
5. When `report()` later calls `realizeExcess()`, the 20 pending assets are moved into baseline ([src/TrancheController.sol:447-457](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:447)). The new depositor now participates in profit that was earned before they entered.

Impact:
- Existing holders are diluted by any deposit that lands between `settle()` and tranche `report()`.
- The hook’s aggregate tranche deposit limit can be bypassed by exactly the same hidden `pendingExcess` amount. The repo has a test that codifies this behavior: with `pendingExcess = 0.63e18`, `maxDeposit` still exposes that headroom until reporting ([src/test/Hook.t.sol:82-101](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/test/Hook.t.sol:82)).
- Because `Keeper.settleAndReport()` is only a helper and `settle()` remains callable on its own, the protocol cannot rely on atomic settle+report ordering to eliminate this window.

Assessment:
- This is not just a UI/view inconsistency. `pendingExcess` is already used as a real claim for waterfall math and loss absorption, but new share issuance ignores it.
- The issue is strongest whenever reporting is delayed, skipped for one tranche, or intentionally disabled by ops. It also becomes more severe when tranche profit-unlock time is configured to `0`, because the later report immediately exposes the captured gain instead of amortizing it.

Recommendation:
- Include `pendingExcess` in tranche deposit pricing and tranche-level cap accounting, or hard-require same-transaction settle+report before allowing deposits.
- If `pendingExcess` must remain excluded from user NAV for unlock semantics, track a separate “deposit pricing assets” value that includes it even while `totalAssets()` does not.

[TF-2] Reserve loss absorption trusts `convertToAssets()` but only realizes what `maxRedeem`/`previewWithdraw` can actually deliver

Severity: Medium

Relevant code:
- Governance can set any same-asset ERC4626 as reserve; the only enforced property is `asset()` equality ([src/TrancheController.sol:216-229](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:216)).
- The code comments explicitly assume a synchronously redeemable reserve, but that requirement lives only in the interface comment, not in enforcement ([src/interfaces/IReserveVault.sol:4-13](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/interfaces/IReserveVault.sol:4)).
- Reserve accounting uses `convertToAssets(balanceOf(controller))` as the reserve value ([src/TrancheController.sol:338-341](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:338)).
- During loss settlement, the controller first decides how much loss the reserve should absorb from that view (`fromReserve = min(loss, reserveAssets())`), then actually redeems only `min(maxRedeem, previewWithdraw(fromReserve))` shares and subtracts only the assets truly received ([src/TrancheController.sol:523-529](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:523), [src/TrancheController.sol:574-585](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheController.sol:574)).

Why this matters:
- `reserveAssets()` is treated as economically available first-loss capital, but `_drawReserveToMain()` only realizes what the reserve vault will redeem right now.
- If the reserve vault has withdrawal fees, a redeem throttle, asynchronous redemptions, a cooldown, or any other difference between “reported assets” and “deliverable assets”, the shortfall is immediately pushed into tranche `pendingExcess` / `baselineAssets` in the same settlement call.
- Since any absorbing tranche is frozen on that loss, a reserve misconfiguration can also halt target accrual for junior tranches even when the reserve still reports positive value.

Concrete divergence:
1. Suppose `reserveAssets()` reports 10 because `convertToAssets(balanceOf)` marks shares at 1:1.
2. A 10-asset system loss occurs, so `settle()` expects the reserve to absorb it entirely.
3. But if `maxRedeem(controller)` only allows 6 assets worth of shares, or `previewWithdraw(10)` plus redeem fees only returns 6 assets, `_drawReserveToMain()` deposits only 6 back into the main vault.
4. The remaining 4 assets of loss then spill into tranche claims immediately in reverse priority order, even though the reserve still reports residual value.

Impact:
- Tranche holders can absorb loss earlier than intended by the waterfall design.
- Junior tranches can be frozen and debited even though the reserve appears solvent under `convertToAssets`.
- The system’s solvency/coverage views can overstate the amount of reserve support that is actually redeemable in a settlement-time stress event.

Assessment:
- This is a real accounting boundary issue, not just “trusted governance can misconfigure things”. The code explicitly models the reserve as a live first-loss buffer, but it validates only same-asset semantics and never validates redeemability semantics.
- The mismatch becomes especially dangerous because the loss path is synchronous: a single bad reserve-vault configuration permanently transfers part of reserve-backed losses onto tranche holders.

Recommendation:
- Restrict reserves to vaults whose immediately deliverable amount can be queried and enforced, or validate at set time that `maxRedeem` / `previewRedeem` / `previewWithdraw` semantics are compatible with the controller’s assumptions.
- Safer settlement logic would size reserve support by currently deliverable assets, not by `convertToAssets(balanceOf)` alone.
