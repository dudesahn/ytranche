# External Precondition Audit

Scope: in-scope production contracts only. Reviewed `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, `Hook`, `VaultV3WithdrawLimit`, local interfaces, prior non-analysis scratchpad artifacts, README, x-ray notes, and local vendored Yearn/OZ interface semantics. Network and MCP access were not used.

## Executive Result

No concrete externally-triggerable issue was confirmed from local source review.

The code intentionally relies on a narrow integration envelope:

- underlying `ASSET` is a standard ERC20 compatible with SafeERC20, non-rebasing, and not fee-on-transfer;
- main vault is Yearn V3 with the configured `Hook` wired as deposit/withdraw hook;
- reserve vault is same-asset, synchronous, redeemable ERC4626, and not an async/timelocked/fee-on-withdraw wrapper;
- Yearn V3 `convertToAssets`, `maxRedeem`, `previewWithdraw`, `redeem`, `totalIdle`, strategy queue, `maxLoss`, pause, and shutdown behavior match the local Yearn V3 implementation vendored under `lib/`.

Those preconditions are material but not, by themselves, exploitable bugs in the scoped contracts when governance wires the intended Yearn and reserve dependencies.

## Interface-Level Requirement Inference

| External function called | Parameters passed | Likely preconditions inferred from interface/local implementation | Protocol validates? |
|---|---:|---|---|
| `ASSET.safeTransferFrom(msg.sender, controller, amount)` in `fundReserve` | user-supplied amount | ERC20 must transfer exactly `amount`, or reserve `deposit(amount)` may fail/underfund; caller must approve controller. | Approval handled by ERC20 revert. Exact-transfer token behavior is assumed, not normalized. |
| `reserveVault.asset()` in `setReserveVault` | new reserve vault | Must return underlying asset and not revert. | Yes, same-asset check at `TrancheController.sol:220-223`. |
| `reserveVault.deposit(amount, controller)` in `fundReserve` | exact user amount | Reserve must accept exact amount, mint shares to controller, be synchronous, and not charge behavior that breaks `convertToAssets(balanceOf(controller))`. | Partially. Same-asset checked only when set; no runtime `maxDeposit`, share return, or balance-delta check. |
| `reserveVault.convertToAssets(balanceOf(controller))` in views/settlement | controller reserve shares | Must be non-reverting ERC4626 estimate; controller treats this as reserve asset capacity. | Assumed. Generic ERC4626 allows fees/limits to differ from convert estimates. |
| `reserveVault.maxRedeem(controller)` + `previewWithdraw(amount)` + `redeem(shares, controller, controller)` in loss settlement | `min(maxRedeem, previewWithdraw(lossSlice))` | Reserve must synchronously redeem shares for underlying; `previewWithdraw` must round up; `redeem` must not be async, timelocked, or fee-surprising beyond measured received amount. | Partially. Received balance delta is measured, so less-than-expected receipts reduce remaining loss correctly. Reverts block settlement. |
| `VAULT.deposit(amount, controller)` in tranche deposit/reserve draw | exact received/claimed amount | Yearn main vault must accept controller deposits, hook must allow receiver `controller`, asset allowance must be valid, and vault shares must reflect `convertToAssets`. | Partially. Controller pre-approves vault; Hook allows controller receiver except configured main-vault cap. Deposit return shares are not checked. |
| `VAULT.convertToAssets(VAULT.balanceOf(controller))` | controller vault shares | Must be Yearn V3 NAV estimate for controller-held shares; unsolicited vault-share transfers to controller must be economically intended as donations. | Assumed. Direct share donations increase `vaultAssets`/PnL by design. |
| `VAULT.maxRedeem(controller)` and `VAULT.previewWithdraw(amount)` in `withdrawFromTranche` | controller shares / requested claim | Must reflect Yearn V3 withdraw queue and hook limits. `maxRedeem` default max-loss behavior in local Yearn allows losses for redeem. | Partially. Hook bounds user-facing withdrawals via mirrored liquidity, and tranche TokenizedStrategy `maxLoss` reverts if actual loss exceeds user tolerance. |
| `VAULT.redeem(shares, controller, controller)` | computed shares | Must return underlying synchronously; Yearn losses may cause received assets below requested claim. | Protocol measures received assets and passes shortfall through tranche TokenizedStrategy loss accounting. |
| `VaultV3WithdrawLimit.maxWithdraw(VAULT, owner, maxLoss, strategies)` from Hook | Yearn-supplied owner/maxLoss/queue | Strategy queue must already be resolved by Yearn; strategies must be active and implement Yearn TokenizedStrategy semantics for `maxRedeem`, `convertToAssets`, `balanceOf`. | Mirrors local Yearn V3 code. Mismatch risk remains if deployed Yearn implementation diverges. |
| `hook.post_deposit` / `hook.post_withdraw` from tranche strategies | inherited Yearn strategy flow params | Hook bucket keying assumes `msg.sender` is the tranche strategy for tranche flows. | Yes for local call path: strategies call hook directly, so bucket key is tranche address. |
| Yearn main-vault `available_deposit_limit` / `available_withdraw_limit` / post hooks | Yearn calls into Hook | Hook assumes `msg.sender == VAULT` for main-vault bucket consumption and reserve-bypass detection. | Requires Yearn vault hook wiring. Not enforceable by Hook alone because buckets are intentionally keyed by caller. |

## Return Value Consumption

| External call | Return type | How protocol uses return | Failure mode if return unexpected |
|---|---|---|---|
| `reserveVault.asset()` | `address` | Compared to `ASSET` before accepting new reserve vault. | Revert blocks configuration; false same-asset return from malicious reserve is governance/trusted-dependency risk. |
| `reserveVault.deposit()` | `uint256 shares` | Ignored. Reserve assets later inferred from `balanceOf` and `convertToAssets`. | If share mint is zero/fee-heavy but call succeeds, `ReserveFunded(amount)` can overstate economic reserve contribution; settlement still uses actual share value. |
| `reserveVault.convertToAssets()` | `uint256 assets` | Used by `reserveAssets`, `backingAssets`, `trancheCoverage`, and loss reserve draw sizing. | Overstatement causes settlement to attempt a reserve draw; actual balance delta is measured, so remaining loss is still applied to tranches unless redeem reverts. Persistent overstatement affects read views. |
| `reserveVault.maxRedeem()` | `uint256 shares` | Upper bound on reserve shares to redeem during loss settlement. | Zero/low value makes reserve unavailable and passes loss to tranches; revert blocks settlement. |
| `reserveVault.previewWithdraw()` | `uint256 shares` | Desired shares for asset target, then min with `maxRedeem`. | If preview underestimates, reserve draw receives less and remaining loss is applied to tranches; if preview/redeem mismatch reverts, settlement is blocked. |
| `reserveVault.redeem()` | `uint256 assets` | Return value ignored; actual underlying received measured by balance delta. | Non-standard return does not matter. Non-standard transfer/rebase semantics can skew balance-delta accounting. |
| `VAULT.deposit()` | `uint256 shares` | Ignored; subsequent NAV comes from `balanceOf`/`convertToAssets`. | Deposit fees or fewer shares immediately appear as vault PnL/loss at settlement. This is an external precondition of chosen Yearn vault. |
| `VAULT.convertToAssets()` | `uint256 assets` | Core PnL/NAV input for `vaultAssets` and `vaultMaxWithdraw`. | Any Yearn accounting/report staleness directly affects settlement timing and tranche waterfall, but this is the intended integration model. |
| `VAULT.maxRedeem()` | `uint256 shares` | Used by controller withdraw and `vaultMaxWithdraw`. | Over/understated value affects available withdrawal views or amount attempted; Yearn redeem and tranche `maxLoss` provide final write-path checks. |
| `VAULT.previewWithdraw()` | `uint256 shares` | Used to cap shares redeemed for a requested tranche claim. | Rounding mismatch may redeem less/more than expected. Received amount is measured and passed to user; transaction reverts if tranche-level `maxLoss` is exceeded. |
| `VAULT.redeem()` | `uint256 assets` | Return ignored; actual received measured by underlying balance delta. | Lossy redemption is treated as user withdrawal loss by TokenizedStrategy. Revert blocks the withdrawal without partial local state. |
| `VaultV3WithdrawLimit.maxWithdraw()` | `uint256 assets` | Hook returns min with main-vault withdraw bucket. | Mismatch from actual Yearn implementation can over-advertise or under-advertise exits. Local mirror matches vendored Yearn V3 math at reviewed call sites. |

## State Dependency Mapping

| Protocol state | Depends on external state | External state can change without protocol knowledge? | Assessment |
|---|---|---|---|
| `baselineAssets` on deposits | Asset transfer exactness and Yearn deposit acceptance | Yes, token/vault can change behavior only if dependency is non-standard or governance/emergency changes vault state. | Standard-token and Yearn-deposit assumptions are required. Failed external calls revert local state. |
| `baselineAssets` on withdrawals | Yearn redeem deliverability, loss, pause, hooks, strategy queue | Yes, Yearn reports, strategy losses, pause/shutdown, queue composition can change. | User-facing write path measures actual received and TokenizedStrategy enforces caller `maxLoss`. Views can become stale between quote and execution. |
| `pendingExcess` and settlement PnL | `VAULT.convertToAssets(balanceOf(controller))` | Yes, Yearn share price, reports, strategy debt/loss, and unsolicited vault shares can change. | This is the intended accounting oracle. Keeper timing around Yearn reports remains economically sensitive. |
| `reserveAssets` and loss absorption | Reserve `balanceOf`, `convertToAssets`, `maxRedeem`, `previewWithdraw`, `redeem` | Yes, reserve PPS, caps, pause/shutdown, async withdraw state, and share donations can change. | Same-asset synchronous redeemable reserve is a critical deployment precondition. Actual draw uses balance delta, so underdelivery becomes remaining loss unless redeem reverts. |
| Hook deposit buckets and aggregate caps | `IVault(target).totalAssets()` for tranche or main vault | Yes, Yearn/tranche totalAssets can change from reports, donations, and settlement. | Caps are throughput policy, not solvency accounting. External state drift can make a quote stale but write hooks enforce current bucket state. |
| Hook withdraw buckets and caps | Main-vault withdraw queue, strategy `maxRedeem`, `convertToAssets`, `isPaused`, and hook wiring | Yes. | Local mirror avoids recursive Yearn `maxRedeem`; residual risk is version drift from deployed Yearn V3. |
| Locked cooldown withdrawability | TokenizedStrategy `convertToAssets(cooldown.shares)`, shutdown state, hook withdraw cap | Yes, tranche share price and shutdown can change while cooldown matures. | Expected behavior. Cooled shares remain economically active; external Yearn liquidity/loss can still prevent or reduce redemption within the window. |

## Concrete Finding Review

### [EPA-1] No confirmed issue: reserve draw under-delivery is accounted, but reserve compatibility is a deployment precondition

`TrancheController.setReserveVault` only checks `asset() == ASSET` and empty old reserve shares. Loss settlement then sizes reserve support with `reserveAssets()` and `_drawReserveToMain`, but the draw path measures actual underlying received after `redeem` and only subtracts that amount from the loss before applying junior-to-senior tranche debits.

Relevant paths:

- `setReserveVault`: same-asset validation only.
- `reserveAssets`: `convertToAssets(balanceOf(controller))`.
- `settle`: `fromReserve = min(loss, reserveAssets())`, then `loss -= min(loss, drawn)`.
- `_drawReserveToMain`: `sharesToRedeem = min(maxRedeem, previewWithdraw(amount))`, `redeem`, measure `ASSET.balanceOf` delta, deposit only `received`.

Result: a fee-bearing, capped, paused, or partially illiquid reserve can reduce usable reserve support or block settlement if it reverts, but a non-reverting under-delivery does not let tranches avoid loss. The remaining shortfall is still applied through the waterfall. This is therefore not a confirmed accounting exploit; it is a high-importance integration constraint.

### [EPA-2] No confirmed issue: Yearn withdraw loss/liquidity changes are bounded by measured receipts and TokenizedStrategy max-loss checks

`Hook.withdrawCap` and `LockedTrancheStrategy.availableWithdrawLimit` are view-time caps. They can become stale if Yearn strategy liquidity, losses, queue, pause, or shutdown changes before execution. The write path, however, redeems Yearn shares, measures the underlying received by balance delta, transfers only the received amount back to the tranche strategy, and lets Yearn TokenizedStrategy treat any shortfall as withdrawal loss subject to the caller's `maxLoss`.

Relevant paths:

- `Hook.withdrawCap`: min of tranche bucket and `CONTROLLER.vaultMaxWithdraw()`.
- `TrancheController.withdrawFromTranche`: debit claim, redeem min of Yearn `maxRedeem` and `previewWithdraw`, measure received assets.
- `TokenizedStrategy._withdraw`: after `_freeFunds`, if idle is less than requested, computes loss and reverts when loss exceeds `maxLoss`.

Result: a stale or optimistic view quote can make a transaction revert, or require user-approved loss tolerance, but local source review did not show a path where this bypasses TokenizedStrategy loss protection or silently creates extra tranche claim value.

## Residual Risk Notes

- [EPA-R1] The Hook's main-vault bucket correctness depends on the deployed Yearn vault using this Hook as its deposit and withdraw hook. `post_deposit`/`post_withdraw` intentionally key buckets by `msg.sender`; a miswired main vault or governance hook rotation changes policy enforcement.
- [EPA-R2] `vaultMaxWithdraw()` uses Yearn `maxRedeem` default behavior, which in local Yearn V3 allows redeem losses by default. This is suitable for bounding "redeemable with loss tolerance" rather than strictly "loss-free deliverable" liquidity. The actual user write path still reverts if the tranche caller's `maxLoss` is too low.
- [EPA-R3] Direct transfers of Yearn main-vault shares or reserve-vault shares to the controller affect `vaultAssets()` or `reserveAssets()` because accounting is balance-based. This appears donation-like and intentional, but it can change settlement PnL/coverage outside explicit protocol entry points.
- [EPA-R4] Fee-on-transfer or rebasing underlying assets are not normalized. Deposits generally revert or produce immediate PnL drift; redeem paths use balance deltas but still assume `ASSET.balanceOf` has ordinary ERC20 semantics.
- [EPA-R5] Async ERC4626 reserve vaults, pre-request withdrawal vaults, timelocked reserves, or reserves whose `previewWithdraw`/`maxRedeem` can materially diverge from same-transaction `redeem` behavior are incompatible with the settlement reserve role.

## Methodology Checklist

| Section | Required | Completed? |
|---|---|---|
| Interface-Level Requirement Inference | YES | Y |
| Return Value Consumption | YES | Y |
| State Dependency Mapping | YES | Y |

Findings written: 0 confirmed.
