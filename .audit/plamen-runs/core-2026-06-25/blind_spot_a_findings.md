# Blind Spot Scanner A Findings - Tokens and Parameters

Mode: core
Language: evm
Scope: production source only; excluded `lib/`, `out/`, `cache/`, and `src/test/` except for coverage awareness.
Network/MCP: `[MCP: TIMEOUT]` - direct code analysis only.

## Live Findings

### BSA-001 - Locked cooldown records silently truncate oversized share counts and withdrawal windows

Severity: Low

Location:
- `src/LockedTrancheStrategy.sol:114-118`
- `src/LockedTrancheStrategy.sol:156-169`

Root Cause:
`withdrawalWindow` is only lower-bounded and `_shares` is only checked against the caller's live balance, but `startCooldown()` stores `windowEnd` as `uint64` and `shares` as `uint128` through explicit downcasts.

Evidence:
- `setWithdrawalWindow()` accepts any `_newWithdrawalWindow >= MIN_WITHDRAWAL_WINDOW` with no upper bound at `src/LockedTrancheStrategy.sol:114-118`.
- `startCooldown()` computes `windowEnd = cooldownEnd + withdrawalWindow` in `uint256` at `src/LockedTrancheStrategy.sol:163-164`, then stores `uint64(windowEnd)` at `src/LockedTrancheStrategy.sol:166-167`.
- `startCooldown()` checks `_shares > 0` and `_shares <= bal` at `src/LockedTrancheStrategy.sol:156-161`, then stores `uint128(_shares)` at `src/LockedTrancheStrategy.sol:166-167`.
- `availableWithdrawLimit()` later trusts the stored `cooldown.windowEnd` and `cooldown.shares` for maturity and asset conversion at `src/LockedTrancheStrategy.sol:137-145`.
- `_preTransferHook()` later trusts the stored `cooldown.shares` to decide how many shares are locked at `src/LockedTrancheStrategy.sol:223-231`.

Impact:
If management configures a withdrawal window above the `uint64` timestamp range, new cooldown records can expire immediately or at an unintended time after truncation. If a holder with more than `type(uint128).max` shares starts cooldown for an oversized amount, the stored cooled share count truncates, potentially recording fewer locked shares than requested or even zero. In both cases, user-visible cooldown availability and transfer locks diverge from the parameters accepted by the contract.

Preconditions:
- For timestamp truncation: management sets or deploys a locked tranche with an extremely large `withdrawalWindow`.
- For share truncation: a user balance can exceed `type(uint128).max` shares and calls `startCooldown()` with an oversized `_shares` value.

Recommended Remediation:
Add explicit upper bounds before storage:
- require `cooldownEnd + withdrawalWindow <= type(uint64).max`;
- require `_shares <= type(uint128).max`.

## SAFE Coverage Reviews

### SAFE-001 - ERC20 return values use SafeERC20 on local transfers

Verdict: SAFE under standard SafeERC20-compatible token behavior.

Evidence:
- Controller imports and applies `SafeERC20` at `src/TrancheController.sol:4` and `src/TrancheController.sol:36`.
- Tranche deposits use `ASSET.safeTransferFrom()` before main-vault deposit at `src/TrancheController.sol:400-401`.
- Tranche withdrawals use `ASSET.safeTransfer()` after balance-delta redemption accounting at `src/TrancheController.sol:432-436`.
- Reserve funding uses `ASSET.safeTransferFrom()` and `forceApprove()` at `src/TrancheController.sol:273-275`.
- Reserve share sweeps use `IERC20(address(reserveVault)).safeTransfer()` at `src/TrancheController.sol:286`.

Residual Risk:
SafeERC20 handles non-returning or boolean-returning ERC20s, but it does not normalize fee-on-transfer or rebasing semantics. Those remain deployment preconditions rather than locally enforced behavior.

### SAFE-002 - Token decimals are not mixed across accounting domains

Verdict: SAFE under the same-asset deployment invariant.

Evidence:
- Controller stores one immutable `ASSET` for the system at `src/TrancheController.sol:103-107` and initializes it once at `src/TrancheController.sol:141-150`.
- Reserve vault rotation requires `IERC4626(_newReserveVault).asset() == address(ASSET)` at `src/TrancheController.sol:220-223`.
- Main-vault and reserve accounting use ERC4626 asset-denominated conversions, not cross-token decimal scaling: `vaultAssets()` at `src/TrancheController.sol:328-331`, `vaultMaxWithdraw()` at `src/TrancheController.sol:333-336`, and `reserveAssets()` at `src/TrancheController.sol:338-342`.
- Target-rate math is unitless over asset units and WAD rates at `src/TrancheController.sol:593-619`.

Residual Risk:
No `decimals()` normalization is present or needed as long as every configured vault is same-asset and every tranche uses the same underlying asset units. A mismatched main vault asset is not locally checked in the controller constructor.

### SAFE-003 - Fee-on-transfer, rebasing, and donation behavior is not normalized but is a documented precondition

Verdict: SAFE only for conventional, non-fee-on-transfer, non-rebasing underlying assets.

Evidence:
- Tranche deposits credit `baselineAssets += _amount`, then pull and deposit `_amount` at `src/TrancheController.sol:391-401`; there is no received-amount delta normalization on ingress.
- Reserve funding transfers and deposits the requested `_amount` at `src/TrancheController.sol:271-277`; it does not compare pre/post controller or reserve share balances.
- Redemption paths do use balance deltas for outgoing value: tranche withdrawals at `src/TrancheController.sol:432-436` and reserve draws at `src/TrancheController.sol:577-583`.
- Direct donations to the main vault are intentionally interpreted as vault PnL at settlement through `pnl = vaultAssets() - totalClaim` at `src/TrancheController.sol:494-519`.

Residual Risk:
With a fee-on-transfer underlying, ingress can revert or over-credit accounting if another idle balance covers the shortfall. With rebasing assets, controller baselines do not rebase with token balances. This is not separately reported as a live finding because the shared design context treats conventional ERC20 behavior as a precondition.

### SAFE-004 - ERC4626 reserve share/assets conversion avoids asset-exact withdraw rounding in settlement

Verdict: SAFE for synchronously redeemable, honest ERC4626 reserves.

Evidence:
- Reserve vaults must expose the same asset at `src/TrancheController.sol:220-223`.
- Reserve value is read by `convertToAssets(balanceOf(controller))` at `src/TrancheController.sol:338-342`.
- Loss settlement caps the requested reserve draw to `reserveAssets()` at `src/TrancheController.sol:523-528`.
- `_drawReserveToMain()` uses `previewWithdraw(_amount)` to estimate needed shares but redeems shares via `redeem()` rather than using asset-exact `withdraw()`, avoiding full-drain asset-exact rounding reverts at `src/TrancheController.sol:574-579`.
- The actual absorbed amount is reduced by the received asset delta at `src/TrancheController.sol:527-528` and `src/TrancheController.sol:577-583`.

Residual Risk:
Same-asset is enforced, but synchronous redeemability, no fees, and honest conversion behavior are not enforced on-chain. Those assumptions are already captured in the inventory reserve findings.

### SAFE-005 - Yearn V3 withdraw-limit mirror is locally bounded by controller deliverability for tranche exits

Verdict: SAFE locally, dependency-sensitive externally.

Evidence:
- Tranche `availableWithdrawLimit()` returns `hook.withdrawCap(address(this))` at `src/TrancheStrategy.sol:148-158`.
- `Hook.withdrawCap()` mins the tranche bucket with `CONTROLLER.vaultMaxWithdraw()` at `src/Hook.sol:183-190`.
- `vaultMaxWithdraw()` converts the controller's `VAULT.maxRedeem(address(this))` into assets at `src/TrancheController.sol:333-336`.
- Actual tranche withdrawal uses `min(VAULT.maxRedeem(controller), VAULT.previewWithdraw(_amount))` and balance-delta delivery at `src/TrancheController.sol:430-436`.
- Main-vault hook withdrawals use the local Yearn queue mirror at `src/Hook.sol:211-219` and `src/libraries/VaultV3WithdrawLimit.sol:17-70`.

Residual Risk:
The local mirror still depends on deployed Yearn V3 queue and loss semantics matching `VaultV3WithdrawLimit`. That dependency drift risk is already known in shared context.

### SAFE-006 - Admin economic parameters are bounded where arithmetic requires it

Verdict: SAFE for arithmetic integrity; governance can still choose economically aggressive values.

Evidence:
- Total `excessShareBps` is capped at `MAX_BPS` on registration and update at `src/TrancheController.sol:188-198` and `src/TrancheController.sol:244-252`.
- Target-rate changes accrue under the old rate before updating at `src/TrancheController.sol:232-241`.
- `_targetBps` is a `uint16` input and `_bpsToPerSecondWad()` converts it without overflow-prone scaling at `src/TrancheController.sol:617-620`.
- Cooldown duration is capped to `MAX_COOLDOWN_DURATION` at construction and update at `src/LockedTrancheStrategy.sol:95` and `src/LockedTrancheStrategy.sol:107-112`.
- Withdrawal window has a minimum bound at `src/LockedTrancheStrategy.sol:96` and `src/LockedTrancheStrategy.sol:114-118`, but its missing maximum is reported as BSA-001.

Residual Risk:
Governance can still lower rates, raise rates, or alter excess shares around settlement timing. Those economic timing issues are already represented in the inventory.

### SAFE-007 - Zero and dust token/share operations generally short-circuit or round through ERC4626 primitives

Verdict: SAFE except for the truncation case reported in BSA-001.

Evidence:
- Zero tranche deposit and withdrawal amounts return early at `src/TrancheController.sol:391-392` and `src/TrancheController.sol:413-414`.
- Reserve funding rejects zero amounts at `src/TrancheController.sol:270-277`.
- Reserve sweeps reject zero shares and zero receiver at `src/TrancheController.sol:284-288`.
- `realizeExcess()` returns early when no pending excess exists at `src/TrancheController.sol:447-457`.
- `startCooldown()` rejects zero shares at `src/LockedTrancheStrategy.sol:156-158`.
- Settlement profit shares can round to zero for tiny excess amounts, but the remainder stays in the main vault by design at `src/TrancheController.sol:510-518`.

Residual Risk:
Dust-sized target accrual, excess allocation, and ERC4626 conversion can round down. No additional value-creating path was found beyond known zero-supply/pending-excess inventory issues and BSA-001's explicit downcasts.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| BSA-001 | `src/LockedTrancheStrategy.sol:114-118`, `src/LockedTrancheStrategy.sol:156-169` | Unbounded `withdrawalWindow` and `_shares` are stored through narrowing casts into cooldown records. | Live | Low | Trusted-operator misconfiguration or oversized share balance | Cooldown timing/share lock state diverges from accepted parameters |
| SAFE-001 | `src/TrancheController.sol:400`, `src/TrancheController.sol:436` | Local ERC20 transfers use SafeERC20 wrappers. | SAFE | Informational | Standard SafeERC20-compatible token | Transfer return-value handling does not create a local issue |
| SAFE-002 | `src/TrancheController.sol:220-223`, `src/TrancheController.sol:328-346` | Accounting uses one same-asset unit and ERC4626 asset conversions. | SAFE | Informational | Same-asset vault configuration | No decimals normalization mismatch found |
| SAFE-003 | `src/TrancheController.sol:391-401`, `src/TrancheController.sol:271-277` | Ingress uses requested amounts, so nonstandard token behavior is a deployment precondition. | SAFE | Informational | Conventional non-rebasing, non-fee-on-transfer asset | No additional live issue under stated precondition |
| SAFE-004 | `src/TrancheController.sol:523-528`, `src/TrancheController.sol:574-583` | Reserve settlement uses share-exact redeem and received-asset delta. | SAFE | Informational | Honest synchronous same-asset ERC4626 reserve | Rounding does not overstate actual reserve draw locally |
| SAFE-005 | `src/Hook.sol:183-190`, `src/TrancheController.sol:430-436` | Tranche exits are capped by controller max redeem and balance-delta delivery. | SAFE | Informational | Yearn V3 semantics match local assumptions | No local withdraw-limit overdelivery found |
| SAFE-006 | `src/TrancheController.sol:188-198`, `src/LockedTrancheStrategy.sol:95-118` | Arithmetic-sensitive economic params are mostly bounded; missing window upper bound is BSA-001. | SAFE | Informational | Trusted governance/management | No additional parameter arithmetic issue found |
| SAFE-007 | `src/TrancheController.sol:391-457`, `src/LockedTrancheStrategy.sol:156-169` | Zero/dust paths mostly short-circuit or rely on ERC4626 rounding. | SAFE | Informational | Standard ERC4626 rounding and conventional asset units | No extra dust exploit found |

## Coverage Notes

- Checked token decimals/normalization: no decimals reads; all accounting is raw same-asset units. Evidence: `src/TrancheController.sol:103-107`, `src/TrancheController.sol:220-223`, `src/TrancheController.sol:328-346`.
- Checked ERC20 return values: local transfers and approvals use SafeERC20 wrappers. Evidence: `src/TrancheController.sol:36`, `src/TrancheController.sol:150`, `src/TrancheController.sol:273-286`, `src/TrancheController.sol:400-436`.
- Checked fee-on-transfer/rebasing ingress: no normalization on deposit/fund requested amounts; treated as a conventional-token precondition rather than a new live issue. Evidence: `src/TrancheController.sol:391-401`, `src/TrancheController.sol:271-277`.
- Checked unsolicited transfers/donations: main-vault donations surface as settlement PnL by design; direct controller idle balances are not counted in `vaultAssets()` or `reserveAssets()`. Evidence: `src/TrancheController.sol:328-346`, `src/TrancheController.sol:494-519`.
- Checked ERC4626 reserve share/assets conversions: reserve uses `convertToAssets(balanceOf)` for views and share-exact `redeem()` for draws. Evidence: `src/TrancheController.sol:338-342`, `src/TrancheController.sol:574-583`.
- Checked Yearn V3 vault limits and withdraw-limit mirroring: tranche exits use controller `maxRedeem`/`previewWithdraw`; main-vault hook uses `VaultV3WithdrawLimit`. Evidence: `src/TrancheController.sol:333-336`, `src/TrancheController.sol:430-436`, `src/Hook.sol:211-219`, `src/libraries/VaultV3WithdrawLimit.sol:17-70`.
- Checked admin/user parameter bounds: found missing upper bounds before cooldown downcasts in BSA-001; excess-share and cooldown-duration bounds otherwise present. Evidence: `src/TrancheController.sol:188-198`, `src/TrancheController.sol:244-252`, `src/LockedTrancheStrategy.sol:95-118`, `src/LockedTrancheStrategy.sol:156-169`.
- Checked setter regression below accumulated state: target-rate setter accrues before update; excess-share setter does not checkpoint settlement and is already captured in inventory. Evidence: `src/TrancheController.sol:232-252`.
- Checked tranche ratios/waterfall parameters: total excess share cap enforced; priority insertion has known observability/timing inventory coverage. Evidence: `src/TrancheController.sol:188-213`, `src/TrancheController.sol:606-614`.
- Checked report/settle parameters: no external amount parameters in `settle()` or `realizeExcess()`; split pending-excess lifecycle already inventory-covered. Evidence: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:482-563`.
- Checked cooldown durations and share locks: found BSA-001 downcasts; stale expired lock behavior is already inventory-covered. Evidence: `src/LockedTrancheStrategy.sol:107-145`, `src/LockedTrancheStrategy.sol:156-231`.
- Checked zero/dust/rounding cases affecting token/share/tranche accounting: early returns and zero guards are present; profit-share dust remainder remains in the main vault by design. Evidence: `src/TrancheController.sol:391-392`, `src/TrancheController.sol:413-425`, `src/TrancheController.sol:447-457`, `src/TrancheController.sol:510-518`.

