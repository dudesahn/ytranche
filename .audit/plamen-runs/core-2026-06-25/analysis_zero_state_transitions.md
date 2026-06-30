# Breadth Agent B4 - zero_state_transitions

[ZS-1] Empty tranche can accumulate controller-owned assets and hand them to the first depositor

Severity: High

Why it matters:
`TrancheController` lets any registered tranche participate in profit allocation even when its share supply is still zero. Once that profit is realized by `report()`, the tranche has positive controller-side assets but no shares outstanding. The inherited Yearn TokenizedStrategy mint path prices the first deposit at `1:1` whenever `totalSupply == 0`, ignoring the pre-existing assets. That lets the first depositor capture assets that were assigned before they joined.

Code path:
- Registration starts every tranche at `baselineAssets = 0` / `pendingExcess = 0`, but does not tie registration to nonzero supply or principal: `src/TrancheController.sol:188-203`.
- Profit settlement allocates `pendingExcess` purely by `excessShareBps`, with no check that the tranche has deposits or shares: `src/TrancheController.sol:497-515`.
- `report()` realizes that pending amount into `baselineAssets`, again with no supply check: `src/TrancheController.sol:447-455`.
- `liveAssets()` then reports positive assets for the tranche: `src/TrancheController.sol:316-319`.
- The inherited strategy conversion logic returns `assets` when `totalSupply == 0`, i.e. first-deposit PPS is forced to 1 even if `totalAssets > 0`: `lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183`.
- The test helper explicitly reports every tranche after settlement, including empty ones: `src/test/utils/Setup.sol:261-270`.

Exploit sketch:
1. A tranche is registered with nonzero `excessShareBps` but still has `totalSupply == 0`.
2. The system realizes profit in the main vault.
3. `settle()` assigns that tranche a positive `pendingExcess` anyway.
4. Keeper calls `report()` on all tranches, moving the empty tranche's `pendingExcess` into `baselineAssets`.
5. An attacker makes the first deposit into that tranche.
6. Because `totalSupply == 0`, the strategy mints shares `1:1` against the deposit instead of charging for the pre-existing baseline.
7. The attacker now owns 100% of the shares backing both their deposit and the previously assigned tranche assets, and can withdraw both.

Concrete protocol-specific example:
- In the default config, E has `60%` excess share and is often left with zero supply in tests.
- After a profitable `settle()` + `_reportTranches()`, E can hold realized baseline without any holder.
- The first post-report E depositor inherits that value for free.

Impact:
- Unbacked transfer of realized tranche profit to the first depositor of an empty tranche.
- Governance can also register a brand-new tranche before a profitable settlement and strand or redirect future excess into a zero-supply bucket.
- This is a genuine zero-state capture condition, not just a bookkeeping oddity, because the external share pricing logic explicitly special-cases zero supply.

Recommended fix directions:
- Do not allocate `pendingExcess` to tranches with `totalSupply == 0`, or with zero economically active principal.
- Alternatively, block `report()` / `realizeExcess()` for zero-supply tranches.
- Alternatively, seed empty tranches with non-redeemable minimum shares before any profit can be assigned, so first-deposit PPS is not forced to `1`.

[ZS-2] Expired cooldowns become stale for redemption but still keep transfer locks alive

Severity: Low

Why it matters:
The cooldown state machine treats an expired record as stale for withdrawals, but `_preTransferHook()` still treats the same record as active because it only checks `cooldown.shares > 0`. Once the withdrawal window has elapsed, the user cannot redeem, yet the cooled shares remain non-transferable until the user sends an extra `cancelCooldown()` or `startCooldown()` transaction.

Code path:
- Withdrawal gating correctly expires the record after `windowEnd`: `src/LockedTrancheStrategy.sol:137-145`.
- `startCooldown()` writes a single `(cooldownEnd, windowEnd, shares)` record: `src/LockedTrancheStrategy.sol:156-169`.
- `_preTransferHook()` blocks transfers whenever `cooldown.shares != 0`, but never checks whether `block.timestamp > windowEnd`: `src/LockedTrancheStrategy.sol:213-231`.
- Existing tests only assert stale records block redemption, not that they release transferability: `src/test/Cooldown.t.sol:76-85`.

User-visible failure mode:
1. User starts cooldown on some shares.
2. User misses the withdrawal window.
3. `availableWithdrawLimit()` goes to `0`, so the record is stale for redeem/withdraw.
4. The same record still reduces `nonCooldownShares` in `_preTransferHook()`.
5. Transfers keep reverting with `Cannot transfer shares in cooldown` until the user manually clears or overwrites the record.

Impact:
- Unexpected transfer denial after the cooldown is no longer usable for redemption.
- Operational friction for users and integrators that assume stale cooldowns are inert.
- If management temporarily disables cooldowns by setting `cooldownDuration = 0`, then later re-enables them, old stale records can start blocking transfers again because `_preTransferHook()` resumes enforcing based only on stored `shares`.

Recommended fix directions:
- Treat expired cooldowns as inactive in `_preTransferHook()` by returning early when `block.timestamp > cooldown.windowEnd`.
- Optionally auto-delete stale records when read or when a transfer/withdraw path encounters them.

Additional analysis notes:
- Empty reserve-vault handling itself is mostly defensive: `reserveAssets()` returns `0` when `reserveVault == address(0)` (`src/TrancheController.sol:338-341`), and loss settlement only tries to draw reserve when `reserveAssets() > 0`.
- Newly registered tranches with zero baseline do not self-accrue value from target rate alone; the unsafe transition is specifically the combination of zero supply + profit allocation + realization into baseline.
