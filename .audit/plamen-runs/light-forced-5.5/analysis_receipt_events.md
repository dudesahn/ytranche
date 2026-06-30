# Receipt Events Analysis

## Scope

Focus: tranche receipt/share token semantics, cooldown-share lifecycle, reserve ERC4626 receipt accounting, and whether local events are sufficient to reconstruct user-facing share state and controller reserve state without unsafe inference.

## Candidate Findings

### [RE-1] `ReserveSwept` reports reserve-vault shares as an undifferentiated `amount`, which is misleading for asset accounting

- Affected files/functions:
  - `src/TrancheController.sol:280-288`
  - `src/TrancheController.sol:338-345` (`reserveAssets()` values reserve *shares* through `convertToAssets`)
- What happens:
  - `withdrawReserve(uint256 _shares, address _receiver)` transfers ERC4626 reserve shares directly with `IERC20(address(reserveVault)).safeTransfer(_receiver, _shares)`.
  - The emitted event is `ReserveSwept(address indexed receiver, uint256 amount)`, and it logs `_shares` into the generic `amount` field.
  - Elsewhere the controller reasons about the reserve in underlying-asset units via `reserveAssets()`, so off-chain consumers that ingest `ReserveSwept.amount` as reserve assets will mis-state the reserve whenever the ERC4626 share price is not exactly `1:1`.
- Why this matters:
  - Reserve migration and reserve-loss coverage are solvency-sensitive operations. A monitoring system or indexer that reconstructs reserve flows from controller events can under- or over-report the remaining reserve buffer by treating shares as assets.
  - This gets worse over time because reserve share price drift is expected in a yield-bearing ERC4626 vault.
- Impact: Medium. The bug is observational, but it directly affects off-chain solvency/accounting consumers and incident response during reserve rotations.
- Likelihood: High. Every reserve sweep emits this ambiguous value, and the contract itself mixes share-denominated reserve balance with asset-denominated views.

### [RE-2] Locked-tranche cooldown shares are consumed silently after burns, so event-only observers cannot replay the live locked-share state

- Affected files/functions:
  - `src/LockedTrancheStrategy.sol:156-176` (`CooldownStarted`, `CooldownCancelled`)
  - `src/LockedTrancheStrategy.sol:196-210` (`_postWithdrawHook`)
  - `src/TrancheStrategy.sol:118-124` (`post_withdraw` hook call)
  - Dependency semantics: `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41-54,68-77`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1185-1190,2195-2199`
- What happens:
  - Users get explicit events when a cooldown starts or is manually cancelled.
  - But when a locked-tranche withdrawal/redeem burns shares, `_postWithdrawHook` silently decrements `cooldowns[_owner].shares` or deletes the bucket entirely.
  - By inherited flow, the ERC4626 `Withdraw` event and ERC20 burn `Transfer(owner, 0, shares)` are emitted inside the delegatecall before `_postWithdrawHook` runs, so there is no later local event that tells observers how much of the cooldown bucket was consumed.
- Why this matters:
  - Event-only indexers cannot distinguish:
    - a full cooldown consumption from a still-active cooldown after a partial redeem,
    - the remaining cooled-share amount after a partial withdraw,
    - a zeroed bucket caused by consumption versus manual `cancelCooldown()`.
  - That makes it unsafe to derive “locked shares”, “withdrawable cooled shares”, or tranche exit readiness from logs alone. Storage reads can recover the current state, but historical replay and time-series accounting become lossy.
- Impact: Medium. This is an accounting/indexer hazard rather than direct fund loss, but it affects the user-visible lifecycle of locked receipt shares.
- Likelihood: High. Every partial or full redemption from a cooled position hits this path.

### [RE-3] Profit-path auto-unfreeze mutates tranche receipt NAV state without the matching `TrancheFrozenSet(false)` signal

- Affected files/functions:
  - `src/TrancheController.sol:255-263` (`unfreeze`)
  - `src/TrancheController.sol:497-515` (profit branch of `settle`)
- What happens:
  - Manual `unfreeze()` emits `TrancheFrozenSet(_tranche, false)`.
  - The profit branch in `settle()` also clears `tranche.frozen`, but does not emit the same event.
  - Frozen state directly changes tranche receipt-token NAV semantics because `_liveAssetsView()` stops accruing while frozen and resumes accrual once unfrozen.
- Why this matters:
  - A watcher reconstructing tranche state from events can legitimately keep a tranche marked frozen after a profitable settle, even though live share pricing has resumed.
  - That creates a mismatch between on-chain receipt-token economics and off-chain tranche-status/accounting dashboards.
- Impact: Low to Medium. No direct asset loss, but frozen/unfrozen status is economically meaningful for tranche share pricing and operator monitoring.
- Likelihood: Medium. It requires a prior loss freeze followed by a profitable settle, but that is an intended lifecycle.

## Notes / No issue found

- Local event ordering in the scoped contracts is generally sane:
  - `startCooldown`, `cancelCooldown`, `setHook`, reserve setters, and config setters all emit after the state write.
  - `depositFromTranche` / `withdrawFromTranche` do not emit local events, but they do not emit misleading pre-state events either.
- Receipt mint/burn ordering from inherited Yearn strategy flow looks coherent:
  - deposit mints shares before the ERC4626 `Deposit` event (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1115-1121`);
  - withdraw burns shares before the ERC4626 `Withdraw` event (`:1182-1190`);
  - ERC20 `Transfer` mint/burn events are emitted at the actual balance mutation sites (`:2170-2174`, `:2195-2199`).
- Locked-share transfer blocking also looks coherent:
  - `LockedTrancheStrategy._preTransferHook` runs before inherited transfer execution, so cooled shares cannot move without a revert before any ERC20 `Transfer` event is emitted.
- The main problem area is not incorrect event ordering before state changes; it is missing or ambiguous local events on economically meaningful receipt-state transitions.
