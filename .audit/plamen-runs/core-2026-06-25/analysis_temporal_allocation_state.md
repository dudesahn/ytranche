# Breadth Agent B5: temporal_allocation_state

[TA-1] Late deposits into a tranche can capture already-earned `pendingExcess` if `settle()` and `report()` are decoupled
Severity: High

Why it happens
- A tranche's ERC4626 share price is sourced from `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-99`), and `liveAssets()` explicitly excludes `pendingExcess` (`src/TrancheController.sol:322-325`).
- `settle()` books excess profit into `tranche.pendingExcess` without moving it into live NAV (`src/TrancheController.sol:497-515`). The tests confirm this intended gap: after settlement, B's `liveAssets` stays flat while `pendingExcess` is positive until `report()` runs (`src/test/Invariants.t.sol:164-181`).
- Deposits remain open during that gap. On deposit, the controller only accrues baseline and adds new principal (`src/TrancheController.sol:391-401`), so the new entrant mints against a share price that does not yet include the already-earned pending profit.
- When the next `report()` runs, `realizeExcess()` moves the entire pending amount into baseline (`src/TrancheController.sol:447-457`), and `_harvestAndReport()` immediately returns the higher asset base (`src/TrancheStrategy.sol:101-106`). The just-minted shares now participate pro rata in profit that was earned before they entered.

Impact
- A user who deposits after `settle()` but before that tranche's `report()` can buy in at a stale PPS and receive a share of profit that should belong only to the pre-settlement cohort.
- The effect scales with keeper lag. The longer `pendingExcess` stays unrealized, the larger the stale-pricing window.
- This is especially visible on locked tranches because withdrawals are time-gated, but deposits are still atomic, so fresh capital can enter during the stale-NAV interval while incumbents cannot necessarily exit symmetrically.

Concrete sequence
1. B has existing holders.
2. Keeper calls `settle()`, which writes B's profit into `pendingExcess` but leaves `liveAssets(B)` unchanged.
3. A new depositor mints B shares using the old `liveAssets(B)` price.
4. Keeper later calls `report()` on B.
5. `pendingExcess` is realized into baseline, raising PPS for all shares, including the late depositor's.

Why this is a fairness bug rather than merely delayed accounting
- The system intentionally defers recognition of excess for unlock accounting, but it does not quarantine deposits during that delay.
- That means settlement-time profit allocation and share issuance are not cohort-consistent: the economic recipient set at `settle()` can be expanded by later deposits before `report()` finalizes NAV.

Mitigation ideas
- Force `settle()` and all tranche `report()` calls to be atomic from the protocol's supported keeper path, and treat standalone `settle()` as unsafe operationally.
- Alternatively, include `pendingExcess` in mint pricing while still excluding it from withdrawable assets, or pause deposits on tranches with nonzero `pendingExcess`.

[TA-2] Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit
Severity: Medium

Why it happens
- Settlement allocates profit using the tranche list and `excessShareBps` values that exist at the instant `settle()` runs (`src/TrancheController.sol:501-513`).
- Unlike `setTrancheTargetBps()`, which checkpoints old accrual before changing the target (`src/TrancheController.sol:232-241`), `setTrancheExcessShareBps()` performs no checkpointing at all (`src/TrancheController.sol:244-252`).
- `registerTrancheAt()` can also insert a new tranche with a chosen priority and excess share immediately before the next settlement (`src/TrancheController.sol:188-213`). Tests confirm insertion changes future waterfall ordering without any intermediate settlement checkpoint (`src/test/Registry.t.sol:26-37`, `65-89`).
- `settle()` measures all accumulated vault PnL since the prior settlement in one shot (`src/TrancheController.sol:482-495`). Therefore any profit that accrued before the governance change is still distributed using the new excess-share map and new participant set.

Impact
- Governance can increase a tranche's `excessShareBps`, reduce another tranche's share, or insert a new tranche with nonzero excess share immediately before a delayed settlement and thereby redirect profit that was economically earned under the prior configuration.
- This is not limited to malicious governance. Any operational delay between economic performance and `settle()` makes configuration changes temporally non-neutral.
- The issue is amplified when total excess shares are temporarily below 100%. The contract explicitly leaves the remainder inside the vault to "surface again on the next settlement as profit" (`src/TrancheController.sol:517-518`), so later excess-share changes can capture historical leftovers that no tranche was supposed to receive at the time they were generated.

Concrete sequence
1. Existing tranches earn profit in the main vault, but keeper has not settled yet.
2. Governance calls `setTrancheExcessShareBps()` or `registerTrancheAt()`.
3. Keeper later calls `settle()`.
4. The entire accumulated profit since the last settlement is allocated under the new shares/order, even though part or all of that profit was generated before the change.

Why this matters for tranche-cohort fairness
- Targets are time-checkpointed on update, but excess recipients are not.
- As a result, the protocol mixes two time domains: target accrual is assigned based on when it accrued, while excess allocation is assigned based on whichever configuration happens to exist when the keeper eventually settles.
- That breaks the expectation that inserted or repriced tranches only participate prospectively.

Mitigation ideas
- Require a settlement checkpoint before allowing `excessShareBps` changes or new-tranche insertion with nonzero excess share.
- If insertion without checkpointing must remain possible, new tranches should start with zero excess share until a post-checkpoint activation step.

Additional analysis
- Freeze/unfreeze timing appears internally consistent. `settle()` accrues everyone first, then freezes loss-absorbing tranches (`src/TrancheController.sol:488-491`, `531-558`), so no tranche misses already-earned target accrual at the loss boundary. Management `unfreeze()` also resets `lastAccrual` (`src/TrancheController.sol:255-263`), preventing back-accrual across a frozen interval.
- Reserve-assisted losses are also temporally coherent in the controller: reserve draw happens before tranche debits (`src/TrancheController.sol:523-529`), and only any shortfall spills junior-first into `pendingExcess` then baseline (`src/TrancheController.sol:531-558`). I did not find a code path where the timing of reserve redemption itself changes which tranche cohort absorbs a realized loss.
- Locked-tranche cooldown state is economically stale by design rather than obviously unsafe. `availableWithdrawLimit()` prices cooled shares off current `convertToAssets(cooldown.shares)` (`src/LockedTrancheStrategy.sol:130-145`), and `startCooldown()` stores only share counts plus absolute timestamps (`src/LockedTrancheStrategy.sol:156-169`). This can force users to restart cooldowns if keeper/report timing leaves value stranded in still-pending excess, but that behavior is downstream of [TA-1] rather than a separate accounting bug in the cooldown logic itself.
