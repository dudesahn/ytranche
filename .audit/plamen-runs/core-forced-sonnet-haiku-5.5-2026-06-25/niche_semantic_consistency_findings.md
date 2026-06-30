# Semantic Consistency Niche Audit Findings

Agent: Semantic Consistency niche agent, Plamen Phase 4b  
Mode: core  
Scope: cross-contract consistency of config variables, formulas, units, and magic numbers in `src/TrancheController.sol`, `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`, `src/Hook.sol`, `src/libraries/VaultV3WithdrawLimit.sol`, interfaces, and relevant tests.

Input note: `.scratchpad/constraint_variables.md` was requested but is absent from the scratchpad. Constraint variables were reconstructed from `.scratchpad/state_variables.md`, `.scratchpad/function_list.md`, setters, constants, and source usage.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SC-1 | `TrancheController.vaultMaxWithdraw` / `Hook.withdrawCap` / `TrancheStrategy.availableWithdrawLimit` | Tranche withdrawal caps inherit VaultV3 `maxRedeem` full-loss semantics while `withdraw` paths default to zero max loss. | Live | Low | Main vault has unrealised strategy loss or loss-constrained withdrawal path; user or integrator relies on `maxWithdraw` / `availableWithdrawLimit`. | Preview/cap can overstate zero-loss `withdraw` amount, causing revert or requiring users to switch to explicit loss-tolerant `redeem`. |

## Findings

### [SC-1] Tranche withdraw cap uses full-loss `maxRedeem` semantics while `withdraw` defaults to zero loss

Severity: Low  
Consistency Type: FORMULA_DRIFT  
Locations:
- `src/TrancheController.sol:334-335`
- `src/Hook.sol:183-190`
- `src/TrancheStrategy.sol:148-158`
- `lib/yearn-vaults-v3/contracts/VaultV3.vy:2087-2125`
- `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:36-76`
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1133-1179`

Evidence:

```solidity
function vaultMaxWithdraw() external view returns (uint256) {
    return VAULT.convertToAssets(VAULT.maxRedeem(address(this)));
}
```

```solidity
function withdrawCap(address _tranche) external view returns (uint256) {
    return _min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw());
}
```

```solidity
function availableWithdrawLimit(address) public view virtual override returns (uint256) {
    return hook.withdrawCap(address(this));
}
```

VaultV3 makes `maxWithdraw(owner)` default to `max_loss = 0`, but `maxRedeem(owner)` defaults to `max_loss = MAX_BPS`:

```vyper
def maxWithdraw(owner: address, max_loss: uint256 = 0, strategies: DynArray[address, MAX_QUEUE] = []) -> uint256:
    return self._max_withdraw(owner, max_loss, strategies)

def maxRedeem(owner: address, max_loss: uint256 = MAX_BPS, strategies: DynArray[address, MAX_QUEUE] = []) -> uint256:
    return min(self._convert_to_shares(self._max_withdraw(owner, max_loss, strategies), Rounding.ROUND_DOWN), self.balance_of[owner])
```

The tranche strategy's inherited `withdraw(assets, receiver, owner)` defaults to `maxLoss = 0`, while `redeem(shares, receiver, owner)` defaults to `MAX_BPS`:

```solidity
function withdraw(uint256 assets, address receiver, address owner) external virtual returns (uint256 shares) {
    return withdraw(assets, receiver, owner, 0);
}

function redeem(uint256 shares, address receiver, address owner) external virtual returns (uint256) {
    return redeem(shares, receiver, owner, MAX_BPS);
}
```

Impact example:

1. Controller owns main-vault shares accounting for 100 assets.
2. A Yearn strategy has an unrealised 10 asset loss, so a full-loss-tolerant redeem can burn enough vault shares but only return 90 assets.
3. `TrancheController.vaultMaxWithdraw()` asks `VAULT.maxRedeem(controller)` with VaultV3's default full-loss tolerance and converts those shares back to 100 accounted assets.
4. `Hook.withdrawCap(tranche)` and the tranche's `maxWithdraw(user)` can therefore expose 100 assets of headroom.
5. A user calling tranche `withdraw(100, user, user)` follows TokenizedStrategy's zero-loss default. The controller's main-vault `redeem` may return only 90, after which TokenizedStrategy enforces `maxLoss = 0` and reverts with `too much loss`.

This does not let users steal funds because the outer revert rolls back the controller debit and vault redeem. It is still a semantic drift between the cap formula and the execution formula: the published asset cap is a full-loss/redeem cap, while the default `withdraw` path is a zero-loss asset withdrawal. Integrators that treat `maxWithdraw` as an executable zero-loss amount can hit avoidable reverts during unrealised-loss windows.

Recommended remediation:

Use a controller cap that matches the loss semantics of the asset-withdraw path, or expose/document separate caps. The closest semantic mirror is to use VaultV3's `maxWithdraw(address(controller), 0, resolvedQueue)`-style formula for zero-loss tranche asset withdrawals, while retaining the current full-loss path for `redeem` if loss-tolerant redemptions are intended.

## CHECK 1: Config Variable Unit Consistency

### Enumerated Targets

1. `TrancheController.WAD` and `targetRatePerSecondWad`.
2. `TrancheController.MAX_BPS` and `excessShareBps`.
3. `VaultV3WithdrawLimit.MAX_BPS` and `_maxLoss`.
4. `Hook.rateLimitWindow`, `Bucket.used`, `Bucket.windowStart`, and `Bucket.rateLimit`.
5. `Hook.depositLimits`, `depositRateLimit`, and `withdrawRateLimit`.
6. `LockedTrancheStrategy.cooldownDuration`, `withdrawalWindow`, `MAX_COOLDOWN_DURATION`, and `MIN_WITHDRAWAL_WINDOW`.
7. `LockedTrancheStrategy.cooldowns[user].shares`.

### Processing

1. DONE. Controller stores annual target input as BPS and converts it once to per-second WAD: `(_bps * 1e18) / (10_000 * 31_556_952)`. Live accrual divides by WAD. No second consumer treats `targetRatePerSecondWad` as BPS.
2. DONE. Controller `excessShareBps` is consistently bounded and consumed with `MAX_BPS = 10_000`; registration, setter validation, sum exclusion, and settlement share distribution use the same denominator.
3. DONE. VaultV3WithdrawLimit uses `MAX_BPS = 10_000` for `_maxLoss`, matching VaultV3's `MAX_BPS` loss checks and tests passing `10_000` for full loss tolerance.
4. DONE. Hook window values are seconds: constructor `1 hours`, setters accept seconds, comparisons use `block.timestamp`, and stored `windowStart` is `uint64` timestamp.
5. DONE. Hook deposit and withdraw limits are asset units. `post_deposit` / `post_withdraw` consume `_assets`; `depositCap` and `withdrawCap` return asset caps; strategy `availableDepositLimit` / `availableWithdrawLimit` also expect asset caps.
6. DONE. Locked cooldown variables are seconds. Constructor and setters use `30 days` / `1 days` bounds and `block.timestamp + duration/window`.
7. DONE. Locked cooldown bucket is shares. `startCooldown` checks `_shares <= balanceOf`, transfer gate compares share amounts, and withdraw limit converts cooled shares to assets before minning with Hook asset cap.

Coverage gate: 7 enumerated / 7 processed.

## CHECK 2: Formula Semantic Drift

### Enumerated Targets

1. Controller live NAV accrual vs report realization: `_liveAssetsView`, `_accrue`, `TrancheStrategy._strategyTotalAssets`, `_harvestAndReport`, `realizeExcess`.
2. Controller backing/claim formulas: `backingAssets`, `totalClaims`, `trancheCoverage`, settlement PnL.
3. Deposit cap formulas: `TrancheStrategy.availableDepositLimit`, `Hook.depositCap`, `Hook.available_deposit_limit`, `_vaultDepositLimit`.
4. Withdraw cap formulas: `TrancheStrategy.availableWithdrawLimit`, `LockedTrancheStrategy.availableWithdrawLimit`, `Hook.withdrawCap`, `Hook.available_withdraw_limit`, `TrancheController.vaultMaxWithdraw`.
5. Rate-limit rollover formulas: `_rateLimitAvailable` and `_consume`.
6. Locked cooldown formulas: `availableWithdrawLimit`, `startCooldown`, `_postWithdrawHook`, `_preTransferHook`.
7. VaultV3 withdraw-limit mirror: `VaultV3WithdrawLimit.maxWithdraw` vs VaultV3 `_max_withdraw` and loss assessment.
8. Reserve draw / tranche withdraw share-exact redemption: `withdrawFromTranche` and `_drawReserveToMain`.

### Processing

1. DONE. Live NAV excludes `pendingExcess`; `_harvestAndReport` first calls `realizeExcess`, then returns `_strategyTotalAssets`. This is semantically consistent with controller comments and tests asserting pending excess remains out of live NAV until reports.
2. DONE. `backingAssets` includes main vault plus reserve; `totalClaims` and `trancheCoverage` include live NAV plus pending excess; settlement computes PnL against main-vault NAV only, then uses reserve only as loss backstop. This distinction is documented and internally consistent.
3. DONE. Deposit caps consistently use asset units and min per-tranche headroom with shared main-vault ingress headroom. Reserve deposits bypass the main-vault hook limit only while `reserveDepositInProgress` is true.
4. DONE with finding SC-1. Asset caps are consistently asset-denominated, but `Hook.withdrawCap` for tranche exits uses controller `vaultMaxWithdraw()`, which derives from VaultV3 `maxRedeem` default full-loss semantics. This can drift from default zero-loss `withdraw` execution.
5. DONE. View and stateful rate-limit functions use identical rollover condition `block.timestamp >= windowStart + rateLimitWindow`; stateful path resets `windowStart` and `used`, then bounds `used + assets <= rateLimit`.
6. DONE. Cooldown withdrawal availability converts cooled shares to assets and mins against Hook cap. Burned shares decrement cooled shares after the base post-withdraw hook consumes asset rate limits. Transfer guard compares transfer amount to non-cooled shares. No unit drift found.
7. DONE. `VaultV3WithdrawLimit` mirrors the upstream VaultV3 formulas: owner max assets, idle-first, queue iteration, current debt, unrealised-loss rounding up, strategy withdraw limit adjustment, max-loss break, and paused return. The local tests compare hook result to `mainVault.maxWithdraw` under normal throttling, empty queue, paused vault, and unrealised loss.
8. DONE. Both controller redemption paths use share-exact redemption with `min(maxRedeem, previewWithdraw(amount))` and transfer actual received assets. This is consistent for reserve draw and tranche withdrawal, with the reserve only used during settlement.

Coverage gate: 8 enumerated / 8 processed.

## CHECK 3: Magic Number Consistency

### Enumerated Targets

1. `1e18` / `WAD`.
2. `10_000` / BPS denominator.
3. `31_556_952` / seconds per year.
4. `1 hours` default rate-limit window.
5. `30 days` maximum cooldown duration.
6. `1 days` minimum withdrawal window.
7. Zero-as-disabled semantics for Hook limits and cooldown duration.
8. `uint128` storage width for rate buckets and cooled shares.

### Processing

1. DONE. `1e18` appears as named `WAD` in controller and tests; controller WAD use is confined to per-second rate conversion and live accrual.
2. DONE. Production BPS denominators are named `MAX_BPS = 10_000` in controller and VaultV3WithdrawLimit. Test setup mirrors the same value. No production `10000` / `100_000` drift found.
3. DONE. `31_556_952` is named `SECONDS_PER_YEAR` in controller and tests. The annual-rate conversion uses this single denominator. No alternate production year constant found.
4. DONE. Hook default `rateLimitWindow = 1 hours` is a named state config after construction and all consumers use the stored value. No competing production window literal found.
5. DONE. Locked strategy `MAX_COOLDOWN_DURATION = 30 days` is used by constructor and setter. No competing maximum cooldown literal found.
6. DONE. Locked strategy `MIN_WITHDRAWAL_WINDOW = 1 days` is used by constructor and setter. No competing minimum withdrawal-window literal found.
7. DONE. Hook's zero limit means zero allowed for deposit limits and rate limits; locked strategy's zero cooldown means cooldown disabled. These are different semantic roles and not reused through shared setters.
8. DONE. Hook stores `used` and `rateLimit` as `uint128` and accepts `uint128` rate-limit setters; locked cooldown stores shares as `uint128` after requiring a live balance. No cross-contract magic-number drift, though very large share balances beyond `uint128` would revert on `startCooldown` due Solidity checked casts.

Coverage gate: 8 enumerated / 8 processed.

## SAFE Coverage Reviews

### Controller Live / Backing Accounting

Reviewed `liveAssets`, `pendingExcess`, `vaultAssets`, `reserveAssets`, `backingAssets`, `totalClaims`, `trancheCoverage`, `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `settle`, `_liveAssetsView`, and `_accrue`.

SAFE conclusions:
- Live NAV and total claim intentionally differ: live NAV excludes pending excess, while settlement claims and coverage include pending excess.
- Settlement compares main-vault NAV against claims, then separately draws reserve on loss. This avoids treating reserve funding as tranche profit.
- Loss order is semantically stable: reserve first, then tranches from junior to senior, pending excess before baseline.
- `realizeExcess` is only callable by registered tranches and accrues before moving pending excess to baseline, preserving target accrual ordering.

### Strategy TotalAssets / Report Realization

Reviewed `TrancheStrategy._strategyTotalAssets`, `_harvestAndReport`, BaseHooks report path, TokenizedStrategy total-assets simulation, and Keeper `settleAndReport`.

SAFE conclusions:
- Strategy `totalAssets` reads controller live assets and therefore avoids surfacing chunky `pendingExcess` before report.
- Report realization explicitly calls `CONTROLLER.realizeExcess()` before returning current strategy total assets, aligning TokenizedStrategy report accounting with controller pending-excess realization.
- Keeper settles first, then reports every tranche in priority order. No cross-contract unit mismatch found in report realization.

### Locked Cooldown Withdraw Limits

Reviewed `cooldownDuration`, `withdrawalWindow`, `startCooldown`, `availableWithdrawLimit`, `_postWithdrawHook`, `_preTransferHook`, and cooldown tests.

SAFE conclusions:
- Cooldown state stores shares and only converts to assets at the final withdraw-limit comparison.
- Locked strategy correctly mins cooldown-available assets with Hook's asset cap.
- Transfers are blocked only for shares currently in cooldown, and burned shares reduce the cooldown bucket after withdrawal.
- Disabled cooldown and shutdown both fall back to base Hook cap, matching documented behavior.

### Hook Caps

Reviewed `depositCap`, `withdrawCap`, `available_deposit_limit`, `available_withdraw_limit`, `post_deposit`, `post_withdraw`, `_rateLimitAvailable`, `_consume`, `_depositLimitAvailable`, and `_vaultDepositLimit`.

SAFE conclusions:
- Deposit limit and rate-limit values are consistently asset-denominated.
- Per-tranche deposits are bounded by both tranche-level and main-vault-level headroom.
- Reserve settlement deposits bypass Hook limits only under the controller's explicit in-progress flag.
- Direct main-vault withdrawals use the full VaultV3 mirror library and honor owner, max-loss, queue, pause, idle, strategy liquidity, and unrealised-loss semantics.

### VaultV3WithdrawLimit Mirror Formulas

Reviewed local mirror against upstream VaultV3 `_max_withdraw` and `_assess_share_of_unrealised_losses`.

SAFE conclusions:
- The mirror uses the same BPS denominator, same idle-first flow, same queue iteration, same current debt cap, same strategy max-redeem conversion, same proportional unrealised-loss reduction under strategy limits, same max-loss break condition, and same loss round-up guard.
- Tests assert equality against `mainVault.maxWithdraw` for strategy limit throttling, resolved queue behavior, paused vault behavior, and unrealised-loss behavior.
- No magic-number drift or rounding-direction drift found in the mirror itself.

## Coverage Assertion

CHECK 1: 7 / 7 entities processed.  
CHECK 2: 8 / 8 entities processed.  
CHECK 3: 8 / 8 entities processed.

DONE: 1 consistency issue found - 0 unit mismatches, 1 formula drift, 0 magic number inconsistencies
