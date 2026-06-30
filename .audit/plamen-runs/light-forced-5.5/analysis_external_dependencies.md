# External dependency analysis

[EX-1] `maxWithdraw()` can overstate withdrawable assets under Yearn loss semantics because ytranche caps against lenient `maxRedeem`, while the upstream strategy `withdraw()` path defaults to `maxLoss = 0`.

- Affected code:
  - `src/Hook.sol:183-190` uses `CONTROLLER.vaultMaxWithdraw()` as the tranche-wide exit cap.
  - `src/TrancheController.sol:333-336` computes that cap as `VAULT.convertToAssets(VAULT.maxRedeem(address(this)))`.
  - `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620` shows the 3-arg `withdraw()` overload defaults to `withdraw(..., maxLoss = 0)`.
  - `src/TrancheController.sol:428-436` may redeem fewer assets than requested from the Yearn vault and forwards only what was actually received.
- Why this matters:
  - Yearn V3 `maxRedeem(owner)` is a lenient, redeem-oriented view; it does not model the stricter `withdraw(..., maxLoss = 0)` default used by the upstream TokenizedStrategy withdraw overload.
  - If the main vault can service a redemption only by realizing loss, `ITrancheStrategy.maxWithdraw(owner)` can still return a positive amount, because the hook/controller path only checks the lenient deliverable cap.
  - The subsequent `withdraw(assets, receiver, owner)` can then revert inside the inherited TokenizedStrategy loss check, even though `assets <= maxWithdraw(owner)` passed.
- Impact: Medium. This is a standards/integration hazard rather than direct theft, but it breaks ERC4626-style assumptions for routers, frontends, and keepers that rely on `maxWithdraw()` being a truthful upper bound for the standard withdraw overload.
- Likelihood: Medium. The code intentionally supports lossy Yearn exits, and the mismatch is reachable whenever the main vault has unrealized or realized withdrawal loss instead of pure illiquidity.

[EX-2] Per-tranche deposit ceilings do not include controller `pendingExcess` until `report()` runs, so the settle/report gap can admit deposits above the intended cap.

- Affected code:
  - `src/Hook.sol:176-180` computes tranche deposit headroom from `_vaultDepositLimit(_tranche)`.
  - `src/Hook.sol:266-276` uses `IVault(_target).totalAssets()` as the current assets for the limit calculation.
  - `src/TrancheController.sol:349-357` treats `pendingExcess` as part of the tranche claim at settlement/accounting time.
  - `src/test/Hook.t.sol:82-101` explicitly demonstrates that after `_settle()` but before `_reportTranches()`, `totalAssets()` excludes `pendingExcess` and `maxDeposit()` remains materially higher.
- Why this matters:
  - The docs and economic model treat pending excess as already belonging to the tranche economically, but the Hook meters deposits against ERC4626 `totalAssets()` on the tranche contract.
  - Until the tranche calls `report()` and realizes the excess into baseline assets, the cap logic lags the controller state.
  - With atomic `Keeper.settleAndReport()` this window is minimized, but the controller also exposes standalone `settle()`, and any failed/partial report sequence leaves a real gap where new deposits can exceed the configured tranche ceiling by up to `pendingExcess`.
- Impact: Medium. This weakens a risk-control boundary exactly around the settle/report ordering the system relies on.
- Likelihood: Medium. Normal keeper flow reduces the window, but the behavior is already codified in tests, so it is not hypothetical.

Notes / dependency preconditions reviewed

- Reserve ERC4626 integration is intentionally trust-heavy. `setReserveVault()` in `src/TrancheController.sol:220-227` only enforces same-asset compatibility; it does not verify synchronous redeemability, honest `previewWithdraw/maxRedeem` behavior, or loss-free semantics. Given `fundReserve()` and `_drawReserveToMain()` depend on those behaviors, governance must only wire a low-risk, synchronously redeemable vault here.
- Factory-deployed tranches require an explicit management acceptance step. `src/TrancheFactory.sol:54-80` only calls `setPendingManagement`, and the tests in `src/test/TrancheFactory.t.sol:43-79` call `acceptManagement()` manually afterward. Until that happens, upstream `onlyManagement` surfaces remain stuck on the factory contract.
- Hook bucket keying itself looks locally consistent. `post_deposit`/`post_withdraw` meter `msg.sender`, which matches the Yearn-vault and tranche reuse model, and the reserve bypass is narrowly gated by `receiver == controller && reserveDepositInProgress`.
- No local permit-specific integration was found in scope. The system relies on plain ERC20 approvals plus OZ `SafeERC20.forceApprove`, so there is no extra EIP-2612-specific assumption to audit here.
