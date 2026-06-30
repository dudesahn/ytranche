# Zero State Return Analysis

## Scope and Method

Reviewed the EVM zero-state-return surface for the in-scope production contracts:

- `src/TrancheController.sol`
- `src/TrancheStrategy.sol`
- `src/LockedTrancheStrategy.sol`
- `src/Hook.sol`
- `src/libraries/VaultV3WithdrawLimit.sol`
- `src/periphery/Keeper.sol`

Focus was on return-to-zero share supply, residual controller accounting, first depositor re-entry, zero/default state behavior, bucket initialization, reserve draw/settle paths, and locked cooldown state at zero totals. Dependency source was read only where needed to confirm Yearn TokenizedStrategy ERC4626 conversion/report semantics.

## Findings

### [ZS-1] Zero-supply tranche can leave `pendingExcess` for the next depositor to capture

**Severity**: High

**Locations**:

- `src/TrancheController.sol:323-325` exposes `pendingExcess` separately from live NAV.
- `src/TrancheController.sol:352-357` includes `pendingExcess` in settlement claims.
- `src/TrancheController.sol:447-455` moves all caller `pendingExcess` into `baselineAssets` during `realizeExcess()`.
- `src/TrancheStrategy.sol:97-106` reports tranche total assets from `CONTROLLER.liveAssets(address(this))` and realizes excess only during report.
- `src/periphery/Keeper.sol:19-25` shows `settle()` and per-tranche `report()` are separate keeper actions, though batch execution is available.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:958-962` and `984-992` confirm first deposits mint at 1:1 when realized supply is zero.

**Issue**:

`pendingExcess` is a claim assigned to a tranche during profitable settlement, but it is intentionally excluded from that tranche's live `totalAssets()` until `report()` calls `realizeExcess()`. A tranche can return to `totalSupply == 0` after settlement but before report. In that state, the controller may still hold `tranches[tranche].pendingExcess > 0` while the Yearn TokenizedStrategy share supply is zero and tranche live NAV is zero or only the remaining baseline.

On the next deposit, TokenizedStrategy conversion uses the tranche's current total assets. Because `TrancheStrategy._strategyTotalAssets()` returns only `CONTROLLER.liveAssets(address(this))`, the pending excess is invisible to the deposit conversion. With zero supply, TokenizedStrategy falls back to 1:1 share minting. A later `report()` then calls `CONTROLLER.realizeExcess()`, moving the stale pending excess into `baselineAssets`; the new depositor now owns the shares that receive the previously assigned profit.

**Concrete path**:

1. Tranche has existing holders and a non-zero `excessShareBps`.
2. Keeper calls `TrancheController.settle()` after main-vault profit. The profit path assigns `share = excess * tranche.excessShareBps / MAX_BPS` into `tranche.pendingExcess`.
3. The tranche has not yet called `report()`, so `pendingExcess` is not included in `TrancheStrategy.totalAssets()`.
4. Existing holders withdraw/redeem their full live balance. `withdrawFromTranche()` only debits `baselineAssets`; it does not clear or realize `pendingExcess`.
5. The tranche share supply returns to zero while controller `pendingExcess` remains positive.
6. An attacker deposits a small amount. With zero supply and pending excess invisible to total assets, shares are minted 1:1.
7. Keeper or the attacker if keeper-authorized triggers `report()`. `_harvestAndReport()` calls `realizeExcess()`, which sets `pendingExcess = 0` and adds it to `baselineAssets`.
8. The attacker owns the post-reset share supply and captures the stale pending excess.

**Impact**:

The last pre-reset holders can lose profit that settlement had already assigned to their tranche, and the first post-reset depositor can receive an unearned windfall. This is not merely a UI stale-accounting issue: `totalClaims()` treats `pendingExcess` as a real tranche claim, but the withdrawal/share conversion path can leave that claim behind when supply returns to zero.

**Why zero-state specific**:

With non-zero supply, eventual `report()` realizes pending excess into assets backing the existing share base. The problematic state is the return to `totalSupply == 0` before realization, because the next depositor recreates first-depositor conditions against a dirty controller ledger.

**Recommended fix**:

Make one invariant true: if a tranche has `pendingExcess > 0`, either supply cannot return to zero without realizing/allocating it, or new deposits cannot mint against a NAV that excludes it.

Practical options:

- Include `pendingExcess` in the tranche's user-facing conversion NAV when `totalSupply == 0`, or more generally in a preview path used for deposits.
- Force/report-realize `pendingExcess` before withdrawals that would burn the remaining supply.
- Block deposits into a zero-supply tranche while `pendingExcess > 0` until a keeper report clears it.
- On full supply exit, transfer or realize pending excess to the exiting holders rather than leaving it in controller state.

## No-Finding Notes and Residual Risk

### Controller baseline zero return

`depositFromTranche(0)` and `withdrawFromTranche(0)` return early, but those are internal strategy hook paths and do not by themselves create a stale accounting claim. `withdrawFromTranche()` caps debits to `baselineAssets`, so baseline can return to exactly zero without underflow. The residual issue is specifically that `pendingExcess` is outside this debit path.

### Reserve zero state

`reserveAssets()` returns zero when no reserve vault is configured and otherwise converts current controller reserve shares. `_drawReserveToMain()` uses `maxRedeem` and `previewWithdraw` with share-exact redemption, which limits full-drain rounding reverts. I did not identify a direct reserve zero-return capture path in local code, assuming the configured reserve is a synchronous same-asset ERC4626 as documented. Non-standard reserve behavior remains an external-precondition risk.

### Locked cooldown at zero totals

`LockedTrancheStrategy.availableWithdrawLimit()` returns zero for no cooldown, unmatured cooldown, or expired window, and uses `TokenizedStrategy.convertToAssets(cooldown.shares)` for matured buckets. Burned shares reduce or delete the cooldown bucket. I did not find a concrete zero-total cooldown path that unlocks value by itself. Residual risk remains around one-bucket overwrite and stale cooldown UX, but that is not a zero-state-return finding here.

### Hook bucket initialization

Hook deposit and withdraw rate buckets default to zero available capacity. Window rollover from default `windowStart == 0` resets `used` and keeps capacity bounded by configured `rateLimit`. This is a conservative zero-default behavior, not a zero-state-return bypass.
