# Integration Hazard Research

## Scope and Method

Reviewed in-scope production contracts only:

- `src/TrancheController.sol`
- `src/TrancheStrategy.sol`
- `src/LockedTrancheStrategy.sol`
- `src/Hook.sol`
- `src/libraries/VaultV3WithdrawLimit.sol`
- relevant in-scope interfaces/periphery for call flow context

Used shared Plamen artifacts (`recon_summary.md`, `attack_surface.md`, `design_context.md`) plus project docs (`README.md`, `x-ray/x-ray.md`, `x-ray/entry-points.md`). Did not read other `analysis_*.md` files. Network and MCP use were excluded.

Primary integration focus areas checked:

- Yearn V3 vault deposit/redeem, max-redeem, hook, and report surfaces.
- Tranche `settle() -> report() -> realizeExcess()` accounting timing.
- ERC4626 reserve conversion/redeem assumptions.
- Hook bucket keying and aggregate cap semantics.
- Locked tranche cooldown interaction with Yearn TokenizedStrategy views.
- Operational mismatch between docs and code.

## Findings

### [IHR-1] Pending excess is excluded from tranche aggregate deposit caps until report, allowing caps to be exceeded across settle/report timing

**Severity:** Medium

**Affected code:**

- `src/Hook.sol:176-180` computes a tranche deposit cap through `_vaultDepositLimit(_tranche)`.
- `src/Hook.sol:298-302` computes aggregate headroom as `depositLimits[_target] - IVault(_target).totalAssets()`.
- `src/TrancheStrategy.sol:97-99` makes the tranche strategy `totalAssets()` source `CONTROLLER.liveAssets(address(this))`.
- `src/TrancheController.sol:322-325` explicitly keeps `pendingExcess` outside live NAV.
- `src/TrancheController.sol:349-357` treats `liveAssets + pendingExcess` as the tranche's full claim.
- `src/TrancheController.sol:447-457` moves `pendingExcess` into baseline only when the tranche reports.

**Issue:**

The README states that tranche aggregate deposit limits "count live assets plus pending excess." The code does not enforce that. `Hook._vaultDepositLimit(_tranche)` reads `IVault(_tranche).totalAssets()`, which for a tranche strategy comes from `_strategyTotalAssets()` and returns only `CONTROLLER.liveAssets(address(this))`. By design, `pendingExcess` is excluded from live assets until `report()` calls `realizeExcess()`.

This creates an integration hazard between:

1. `settle()`, which can assign profit into `pendingExcess`;
2. `depositCap()`, which continues to calculate tranche aggregate headroom against live assets only;
3. user deposits, which can fill the apparent headroom while pending excess is still unrealized;
4. `report()`, which later realizes pending excess and pushes the tranche above its intended aggregate cap.

**Concrete scenario:**

1. Management sets `depositLimits[tranche] = 1,000`.
2. The tranche has `liveAssets = 900` and `pendingExcess = 0`.
3. A profitable `settle()` assigns `pendingExcess = 80`.
4. The tranche's full claim is now `980`, but `Hook.depositCap(tranche)` still sees `IVault(tranche).totalAssets() == 900`.
5. A user can deposit up to `100` before the next tranche `report()`.
6. After `report()` realizes the `80` pending excess, tranche assets/claim become `1,080`, exceeding the configured aggregate cap by `80`.

**Impact:**

The aggregate tranche deposit cap can be bypassed by up to the unrealized `pendingExcess` amount for that tranche. This weakens operational risk controls that are meant to bound tranche size, exposure, or demand while profits are waiting to be reported. The impact is most relevant when keepers call `settle()` without immediately reporting every tranche, when a tranche report reverts or is delayed, or when users deposit in the interval between settlement and reporting.

This does not directly steal funds, but it can invalidate cap-based risk assumptions and can produce materially larger tranche exposure than management configured.

**Likelihood:**

Medium. The code intentionally separates settlement from report realization, and `Keeper.settleAndReport()` is only a helper rather than the only path. A keeper can call `TrancheController.settle()` directly, reports can be delayed, and profitable settlements are expected in normal operation.

**Recommendation:**

Make tranche aggregate cap accounting use the same claim basis documented for risk controls. For tranche targets, `Hook` should compute current assets as `CONTROLLER.liveAssets(_tranche) + CONTROLLER.pendingExcess(_tranche)` instead of `IVault(_tranche).totalAssets()`. The main vault target can continue using `VAULT.totalAssets()`.

Alternatively, if the intended cap is only live ERC4626 NAV, update documentation and operational runbooks to state that pending excess is deliberately excluded until report.

## Reviewed Areas Without Concrete Finding

### Yearn V3 withdraw-limit mirror

`VaultV3WithdrawLimit.maxWithdraw()` closely mirrors the vendored Yearn V3 `_max_withdraw` queue flow: paused vault returns zero, owner shares are converted down to assets, idle is counted first, strategies are checked for activation, current debt bounds requested withdrawal, unrealized loss is assessed, strategy `maxRedeem(vault)` bounds realizable withdrawal, and `maxLoss` can stop the loop. I did not find a code-backed divergence in this pass. Residual risk remains because this library must match the exact deployed Yearn V3 vault revision and queue behavior.

### Hook bucket keying

`Hook.post_deposit()` and `Hook.post_withdraw()` intentionally key buckets by `msg.sender`. For tranche flows, `msg.sender` is the tranche strategy because the inherited strategy hook calls `hook.post_*`; for main vault flows, `msg.sender` is the Yearn vault. Direct third-party calls only consume the caller's own bucket. This appears internally consistent. Residual operational risk is hook rotation or Yearn vault misconfiguration, where the expected caller identity no longer matches configured buckets.

### Reserve ERC4626 assumptions

The controller verifies reserve `asset()` equality on configuration and uses `convertToAssets(balanceOf(controller))`, `maxRedeem`, `previewWithdraw`, and share-exact `redeem()` during loss settlement. No direct bug was confirmed locally. Residual integration risk remains for nonstandard, fee-taking, paused, async, or withdrawal-limited ERC4626 reserves; those can cause settlement reserve draws to deliver less than `reserveAssets()` suggested or revert.

### Locked tranche cooldown integration

The locked strategy's one-bucket-per-user cooldown model matches the documentation. Matured withdrawal headroom is the min of hook withdrawal capacity and `TokenizedStrategy.convertToAssets(cooldown.shares)`, and burned shares reduce the cooldown bucket. No concrete issue was found in the integration logic reviewed here.
