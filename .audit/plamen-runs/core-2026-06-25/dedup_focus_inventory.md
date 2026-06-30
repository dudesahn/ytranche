# Dedup Focus Inventory

This bounded file contains the full finding bodies for the IDs referenced by `dedup_candidate_pairs.md`. Use it for semantic review before falling back to the full inventory.

### Finding [INV-001]: Automatic reserve consumption during loss settlement is not emitted
**Severity**: High
**Location**: src/TrancheController.sol:523-529, src/TrancheController.sol:574-585
**Preferred Tag**: observability
**Source IDs**: EV-3, CC-03
**Verdict**: INFO
**Root Cause**: _drawReserveToMain() performs economically material reserve redemption and redeposit steps without any controller-level event describing the draw.
**Description**: The loss path can redeem reserve-vault shares and redeposit assets into the main vault before tranche losses are applied, but the only settlement event is the aggregate Settled(pnl). There is no canonical record of how much reserve support was requested, how many reserve shares were redeemed, or how much loss remained for tranche debiting afterward.
**Impact**: Off-chain accounting and incident response cannot distinguish reserve-covered loss from tranche-borne loss without combining storage reads and external vault logs; the missing telemetry is especially material because reserve draw is a first-loss backstop.

### Finding [INV-002]: Empty tranches can accumulate realized assets and hand them to the first depositor
**Severity**: High
**Location**: src/TrancheController.sol:188-203, src/TrancheController.sol:447-455, lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183
**Preferred Tag**: zero-state
**Source IDs**: ZS-1, CC-17
**Verdict**: CONFIRMED
**Root Cause**: Profit allocation and realization do not require nonzero tranche supply, while the inherited ERC4626 first-deposit path mints at 1:1 whenever totalSupply == 0 regardless of pre-existing assets.
**Description**: A registered tranche with zero shares can still receive pendingExcess, have it realized into baselineAssets by report(), and end up with controller-owned assets but no holders. The first depositor then mints as if the tranche had zero pre-existing assets and becomes sole owner of both their deposit and the already-realized balance.
**Impact**: Previously assigned tranche profit can be transferred for free to the first depositor of an empty tranche, creating a concrete zero-state capture condition with direct economic loss to the intended recipients.

### Finding [INV-004]: Post-settlement deposits mint against stale NAV and capture already-earned pending excess
**Severity**: High
**Location**: src/TrancheController.sol:447-457, src/TrancheController.sol:497-518, src/TrancheStrategy.sol:97-106
**Preferred Tag**: accounting
**Source IDs**: EA-2, TA-1, TF-1, CC-10
**Verdict**: CONFIRMED
**Root Cause**: settle() records profit as pendingExcess, but tranche share pricing and deposit-cap logic continue to use liveAssets() / totalAssets() that exclude that value until a later report().
**Description**: The controller already treats pendingExcess as part of the tranche claim for settlement and loss allocation, but ERC4626 mint pricing still reads the smaller pre-report NAV. A depositor entering after settle() but before report() can therefore mint shares at a stale price and then share in profit that was economically earned by the pre-settlement cohort once realizeExcess() moves the pending amount into baseline.
**Impact**: Incumbent profitable-tranche holders are diluted whenever deposits land between settle() and tranche report(), and the severity scales with keeper lag or any operational path that leaves those calls non-atomic.

### Finding [INV-005]: Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage
**Severity**: High
**Location**: src/TrancheController.sol:363-380, src/TrancheController.sol:413-436, src/Hook.sol:183-189
**Preferred Tag**: accounting
**Source IDs**: EA-1, CC-09
**Verdict**: CONFIRMED
**Root Cause**: Withdrawal gating is based on the caller tranche's rate bucket and aggregate main-vault deliverability, not on tranche coverage or configured seniority.
**Description**: trancheCoverage() models senior-first protection across the full backing set, including reserve, but the actual withdrawal path never consults those coverage numbers. A tranche with positive baseline can redeem shared main-vault liquidity ahead of settlement even when it is already economically under-covered, so in a stress window the effective priority becomes who redeems first rather than the configured waterfall order.
**Impact**: Junior or equity holders can front-run senior holders and extract shared liquidity before the keeper settles losses, weakening or outright bypassing the intended senior-protection semantics during operational delay.

### Finding [INV-007]: Controller solvency views expose main-vault NAV as if it were current executable liquidity
**Severity**: Medium
**Location**: src/TrancheController.sol:328-380, src/Hook.sol:183-190
**Preferred Tag**: accounting
**Source IDs**: RT-2, CC-14
**Verdict**: INFO
**Root Cause**: The controller's user-facing solvency and coverage surfaces are built on convertToAssets(balanceOf(controller)), while actual withdrawals are governed by maxRedeem, hook caps, and realized redeem proceeds.
**Description**: The system deliberately separates valuation from deliverability, but backingAssets() and trancheCoverage() still look like live liquidity surfaces to integrators. Under queue throttling, shutdown, or loss-bearing redemptions, controller-held Yearn shares can retain nominal NAV while immediate user exits are materially smaller or slower than those views imply.
**Impact**: Integrators and monitoring can misread solvency telemetry as exit capacity and understate operational stress; the residual effect is a semantic/liquidity-surface mismatch rather than a standalone exploit.

### Finding [INV-009]: Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit
**Severity**: Medium
**Location**: src/TrancheController.sol:188-213, src/TrancheController.sol:244-252, src/TrancheController.sol:497-518
**Preferred Tag**: accounting
**Source IDs**: TA-2, CC-16
**Verdict**: CONFIRMED
**Root Cause**: Profit is allocated using the tranche list and excessShareBps that exist at settlement time, but governance can change those parameters without a mandatory settlement checkpoint.
**Description**: Unlike target-rate updates, excess-share changes do not checkpoint prior accrual, and governance can also insert a new tranche with chosen priority and excess share before the next delayed settlement. Because settle() measures all accumulated vault PnL since the last checkpoint in one shot, configuration changes made just before settlement can redirect profit that was economically earned under the prior allocation map.
**Impact**: Governance or operations can retroactively reassign unsettled profit across tranches, breaking cohort fairness and allowing newly inserted or repriced tranches to capture value that should only have been distributed prospectively.

### Finding [INV-011]: Profit settlement omits tranche-level unfreeze and pending excess events
**Severity**: Medium
**Location**: src/TrancheController.sol:447-457, src/TrancheController.sol:482-518
**Preferred Tag**: observability
**Source IDs**: EV-2, CC-02
**Verdict**: INFO
**Root Cause**: The profit path in settle() updates tranche-local frozen and pendingExcess state but emits only the aggregate Settled(int256 pnl) event.
**Description**: On profitable settlement, the controller clears tranche.frozen for recovering tranches and credits tranche-specific pendingExcess balances. Neither state transition is surfaced with tranche-granular events, unlike manual unfreeze(), so a log consumer cannot tell which tranches resumed accrual or how profit was staged before later report() calls realize it.
**Impact**: Monitoring cannot reconstruct tranche-level recovery and unsettled profit allocation across the settle() to report() window from protocol logs alone; this degrades operational visibility but does not by itself change balances.

### Finding [INV-012]: Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce
**Severity**: Medium
**Location**: src/TrancheController.sol:216-229, src/TrancheController.sol:338-341, src/TrancheController.sol:523-529
**Preferred Tag**: accounting
**Source IDs**: EX-2, RT-1, TF-2, CC-12
**Verdict**: CONFIRMED
**Root Cause**: The controller values reserve shares using convertToAssets(balanceOf) and treats that amount as first-loss capital, but setReserveVault() only enforces same-asset compatibility and never enforces synchronous, full redeemability.
**Description**: The reserve layer is accounted as immediately realizable backing in reserveAssets(), backingAssets(), and trancheCoverage(), while the actual loss path can only redeem whatever maxRedeem and previewWithdraw deliver at runtime. A same-asset ERC4626 with cooldowns, partial liquidity, throttles, or fees can therefore be admitted even though the controller's own solvency surfaces assume its reported asset value is instantly usable during settlement.
**Impact**: Tranche losses can be pushed downstream earlier than the controller's coverage views suggest, and in hard-fail cases settlement can stall even while the reserve still reports positive value, making reserve-backed solvency materially overstated.

### Finding [INV-013]: Reserve-backed loss settlement fails when the main Yearn vault is paused or shut down
**Severity**: Medium
**Location**: src/TrancheController.sol:523-529, src/TrancheController.sol:574-585
**Preferred Tag**: integration
**Source IDs**: EA-3, EX-1, CC-11
**Verdict**: CONFIRMED
**Root Cause**: Reserve support is implemented as reserve redemption followed by a fresh main-vault deposit(), so settlement hard-depends on the upstream Yearn vault still accepting deposits.
**Description**: During the loss path, _drawReserveToMain() redeems reserve-vault shares and immediately tries to deposit the received assets into the main vault. If Yearn has been paused or shut down, that deposit path is disabled, so settle() reverts exactly when reserve support is most needed and loss accounting cannot progress through the intended reserve-first waterfall.
**Impact**: Emergency lifecycle changes can make negative-PnL periods un-settleable, leaving freeze state, pending excess, and tranche loss recognition stale while reserve assets remain unusable as a backstop during the incident.

### Finding [INV-014]: Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority
**Severity**: Medium
**Location**: src/TrancheController.sol:181-213
**Preferred Tag**: observability
**Source IDs**: EV-1, CC-01
**Verdict**: INFO
**Root Cause**: registerTrancheAt() mutates incumbent priority ordering but only emits a single registration event for the new tranche, with no event stream for shifted incumbents or full post-operation ordering.
**Description**: Inserting a tranche in the middle of the waterfall shifts every tranche at or after _index one rung more junior, which changes loss ordering, coverage precedence, and excess distribution priority. The controller emits only TrancheRegistered(_tranche, _index, ...), so an indexer replaying logs alone cannot reconstruct which existing tranches changed priority after the insertion.
**Impact**: Off-chain risk systems and monitoring that rely on first-party logs can mis-state tranche seniority and reserve coverage order after governance reorders the waterfall; the issue is an observability blind spot rather than a direct on-chain exploit.

### Finding [INV-015]: Expired cooldown records stop being withdrawable but continue to lock transfers
**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:137-145, src/LockedTrancheStrategy.sol:213-231
**Preferred Tag**: cooldown
**Source IDs**: ZS-2, CC-18
**Verdict**: CONFIRMED
**Root Cause**: Withdrawal logic treats cooldown records as stale after windowEnd, but _preTransferHook() only checks whether cooldown.shares is nonzero and ignores expiry.
**Description**: Once a user misses the withdrawal window, availableWithdrawLimit() correctly falls to zero, but the stale cooldown record still reduces transferable shares and keeps _preTransferHook() reverting with Cannot transfer shares in cooldown. The user must spend an extra transaction to clear or overwrite the record even though it is no longer valid for withdrawal.
**Impact**: Users can lose transferability after their cooldown has already expired, creating persistent friction and stale-state lockups; the residual effect is operational denial of transferability rather than direct value theft.

### Finding [INV-017]: Locked cooldown buckets expose nominal asset value that is not guaranteed cash deliverability
**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:130-145, src/LockedTrancheStrategy.sol:156-167
**Preferred Tag**: cooldown
**Source IDs**: RT-3, CC-15
**Verdict**: INFO
**Root Cause**: Matured cooldowns store share counts and surface eligibility in asset terms via convertToAssets, even though final redemption still depends on hook caps, Yearn deliverability, and realized redeem proceeds.
**Description**: startCooldown() snapshots cooled shares, and after maturity availableWithdrawLimit() converts those shares to assets before min-ing with the hook cap. That surfaced asset amount is only a nominal estimate because the actual cash path is still bounded by main-vault redeemability and can return less than the cooled bucket's nominal asset value.
**Impact**: Frontends and workflows can overread cooldown readiness as a guaranteed withdrawal amount when it only signals temporal eligibility; the residual risk is misleading UX and integration assumptions during stress.

### Finding [INV-20]: Post-settlement deposits can capture pending excess that share pricing excludes
**Source IDs**: [VS-001]
**Severity**: High
**Location**: src/TrancheController.sol:322-356, src/TrancheController.sol:447-457, src/TrancheController.sol:497-514, src/TrancheStrategy.sol:97-106
**Preferred Tag**: CODE-TRACE
**Confidence**: n/a
**Primary Artifact**: validation_sweep_findings.md
**Dedup Signal**: [LIKELY-DUP of "Pre-settlement redemptions bypass tranche seniority and let " location overlap]

**Description**: Severity: High Verdict: CONFIRMED Consolidates: DT-1, DEPTH-STATE-1, DEPTH-EDGE-1, INV-002, INV-004

### Finding [INV-21]: Excess-share changes and tranche insertion can retroactively redirect unsettled profit
**Source IDs**: [VS-002]
**Severity**: Medium
**Location**: src/TrancheController.sol:181-213, src/TrancheController.sol:244-252, src/TrancheController.sol:482-518
**Preferred Tag**: CODE-TRACE
**Confidence**: n/a
**Primary Artifact**: validation_sweep_findings.md
**Dedup Signal**: [LIKELY-DUP of "Empty tranches can accumulate realized assets and hand them " location overlap]

**Description**: Severity: Medium Verdict: CONFIRMED Consolidates: DEPTH-STATE-2, INV-009, C-EDGE-1

### Finding [INV-22]: Reserve backing value is counted without enforcing executable settlement deliverability
**Source IDs**: [VS-004]
**Severity**: Medium
**Location**: src/TrancheController.sol:220-227, src/TrancheController.sol:338-346, src/TrancheController.sol:523-529, src/TrancheController.sol:574-585
**Preferred Tag**: CODE-TRACE
**Confidence**: n/a
**Primary Artifact**: validation_sweep_findings.md
**Dedup Signal**: [LIKELY-DUP of "Excess-share updates and tranche insertion can retroactively" location overlap]

**Description**: Severity: Medium Verdict: CONFIRMED Consolidates: DT-2, DEPTH-STATE-4, EXT-002, INV-012, INV-013
