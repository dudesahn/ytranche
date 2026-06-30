# Finding Inventory

Generated mechanically from `findings_inventory_chunk_*.md` to avoid
LLM merge truncation. Source IDs are preserved for parity checks.

## Summary

| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 2 |
| Medium | 5 |
| Low | 7 |
| Informational | 1 |
| Total | 15 |

## Findings

### Finding [INV-001]: Junior tranches can withdraw before settlement and bypass the loss waterfall
**Severity**: High
**Location**: src/TrancheController.sol:413-437, src/TrancheController.sol:482-562
**Preferred Tag**: Economic Design
**Source IDs**: EDA-1, CC-09
**Verdict**: CONFIRMED
**Root Cause**: The priority loss waterfall is applied only in settle(), while tranche withdrawals redeem shared vault assets without checking current waterfall coverage or unsettled losses.
**Description**: If Yearn vault value drops before keeper settlement, junior or equity users can withdraw from their own baseline while shared vault liquidity remains. Later settlement starts the loss waterfall from the remaining claims, so already-withdrawn junior claims no longer absorb the loss.
**Impact**: Junior holders can externalize reflected but unsettled losses to senior tranches. The maximum damage depends on unsettled loss size, junior withdrawable baseline, hook limits, cooldown maturity, and Yearn liquidity.

### Finding [INV-002]: Pending excess excluded from share pricing lets late or first deposits capture settled profit
**Severity**: High
**Location**: src/TrancheController.sol:447-457, src/TrancheStrategy.sol:97-106, src/periphery/Keeper.sol:19-26
**Preferred Tag**: Share Allocation
**Source IDs**: STR-1, SAF-1, ZS-1, CC-06
**Verdict**: CONFIRMED
**Root Cause**: Profitable settle() records tranche profit in pendingExcess, but tranche ERC4626 pricing uses liveAssets() and excludes that pending value until report() realizes it.
**Description**: A keeper can call standalone settle() without immediate tranche reports. During the gap, new deposits mint against NAV that omits already-settled profit, then share pro rata in that profit after report(). If supply returns to zero before report, the next depositor can mint at first-depositor pricing and capture stale pending excess.
**Impact**: Value already earned by pre-settlement holders can be redistributed to post-settlement depositors or a first depositor after zero-supply reset. Damage is bounded by pending excess, deposit caps, rate limits, and available capital, but it breaks settled-profit ownership and can be economically material.

### Finding [INV-003]: Dust reserve-share transfers can repeatedly block reserve-vault migration
**Severity**: Medium
**Location**: src/TrancheController.sol:220-227, src/TrancheController.sol:280-288
**Preferred Tag**: Migration
**Source IDs**: STR-3, MIG-1, CC-08
**Verdict**: PARTIAL
**Root Cause**: setReserveVault() requires the old reserve share balance to be zero, while withdrawReserve() and pointer update are separate operations and old ERC4626 shares can be transferred directly to the controller.
**Description**: Governance must sweep old reserve shares before rotating the reserve vault. If an attacker holds old reserve shares, they can transfer dust to the controller between sweep and rotation, making the zero-balance precondition fail and forcing another sweep.
**Impact**: Reserve migration or emergency reserve offboarding can be delayed while the attacker can source old reserve shares and front-run or otherwise interleave with non-atomic governance execution. The impact is blocked if governance batches sweep and pointer update atomically, which is why this remains partial/preconditioned.

### Finding [INV-004]: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit
**Severity**: Medium
**Location**: src/Hook.sol:196-208, src/Hook.sol:227-244, src/TrancheController.sol:328-346
**Preferred Tag**: Token Flow
**Source IDs**: TF-1, CC-15
**Verdict**: CONFIRMED
**Root Cause**: The main-vault hook bypasses closed/allow-list gating when the receiver is the controller, without requiring the sender to be the controller, and controller vault-share accounting is balance-based.
**Description**: A third party can deposit into the Yearn main vault with receiver = controller. The hook allows the receiver bypass needed for legitimate controller flows, the controller receives vault shares, and later settle() treats the added backing as profit.
**Impact**: The actor donates value rather than stealing it, but they can consume the main-vault deposit bucket, inject untracked profit, and potentially trigger the profit branch that auto-unfreezes tranches. This can disturb accounting state and operational controls without going through tranche deposit paths.

### Finding [INV-005]: Management can manually unfreeze loss-hit tranches without recovery checks
**Severity**: Medium
**Location**: src/TrancheController.sol:256-263, src/TrancheController.sol:593
**Preferred Tag**: Semi-Trusted Roles
**Source IDs**: STR-2, CC-07
**Verdict**: CONFIRMED
**Root Cause**: unfreeze(address) clears frozen and resets accrual timing unconditionally, unlike the automatic unfreeze path that requires a profitable settlement.
**Description**: After a loss freezes an affected tranche, management can restart target accrual before the main vault has recovered. The unfrozen tranche then accrues new claim value from a reduced baseline without a solvency check.
**Impact**: Premature unfreeze can create unfunded target accrual that is later funded from shared assets or pushed through the next settlement waterfall. Risk is bounded by trusted management authority, target rate, elapsed time, withdrawal caps, and vault liquidity.

### Finding [INV-006]: Partial excess-share configurations recycle unallocated profit into recipients
**Severity**: Medium
**Location**: src/TrancheController.sol:245-252, src/TrancheController.sol:482-518, src/TrancheController.sol:352-357
**Preferred Tag**: Economic Design
**Source IDs**: EDA-2, CC-10
**Verdict**: CONFIRMED
**Root Cause**: Unallocated positive PnL remains in the main vault but is not tracked as a liability or protocol surplus included in totalClaims().
**Description**: When aggregate excessShareBps is below 100%, only the configured fraction is moved to pendingExcess; the remainder stays in vault assets. Because allocated pending excess is included in future claims but unallocated surplus is not, repeated settlements reclassify the remainder as fresh PnL and allocate another fraction.
**Impact**: Configurations intended to leave some profit unassigned can eventually allocate nearly all of it to configured recipients over repeated settlements. Keeper timing can accelerate the drift, so economic intent diverges from configured aggregate shares.

### Finding [INV-007]: Pending excess is excluded from tranche aggregate deposit caps until report
**Severity**: Medium
**Location**: src/Hook.sol:176-180, src/Hook.sol:298-302, src/TrancheController.sol:322-357
**Preferred Tag**: Integration Hazard
**Source IDs**: IHR-1, CC-14
**Verdict**: CONFIRMED
**Root Cause**: Tranche aggregate deposit caps use IVault(_tranche).totalAssets(), which maps to controller liveAssets() and excludes pendingExcess.
**Description**: After profitable settlement, a tranche can have claim value in pendingExcess while depositCap() still calculates headroom against live assets only. Users can deposit into apparent headroom before report; after report realizes pending excess, assets can exceed the configured aggregate cap.
**Impact**: Tranche size and exposure can exceed management's aggregate cap by up to the unrealized pending excess. This weakens risk controls and is most relevant when settlement and report are not atomic or reports are delayed.

### Finding [INV-008]: Changing the global rate-limit window reinterprets active hook buckets
**Severity**: Low
**Location**: src/Hook.sol:125-129, src/Hook.sol:267-285
**Preferred Tag**: Temporal Staleness
**Source IDs**: TPS-2, CC-13
**Verdict**: PARTIAL
**Root Cause**: Buckets store windowStart and used, but the window length is a single mutable global value that is applied retroactively to active buckets.
**Description**: Shortening rateLimitWindow can make an exhausted bucket refill earlier than intended under the old window. Lengthening it can keep a partially used bucket constrained longer than expected.
**Impact**: Active deposit and withdrawal capacity can change abruptly after management updates, affecting both tranche and main-vault buckets. The impact is throughput-policy confusion and operational risk, not a direct bypass of on-chain bucket enforcement.

### Finding [INV-009]: Cooldown withdrawals mutate cooldown records without update or cancel events
**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:196-210
**Preferred Tag**: Event Correctness
**Source IDs**: EV-3, CC-03
**Verdict**: CONFIRMED
**Root Cause**: _postWithdrawHook() deletes or decrements cooldowns[_owner] after withdrawals, but only cooldown start and explicit cancel paths are evented.
**Description**: Full cooldown consumption deletes the record and partial consumption reduces cooled shares. Neither mutation emits an event indicating remaining cooled shares or cooldown completion.
**Impact**: Event-derived cooldown trackers can overstate available cooled shares or show a cooldown as active after it was consumed. On-chain checks still enforce cooldown state, so the impact is stale UX and lifecycle accounting.

### Finding [INV-010]: Existing cooldowns keep stale duration and window policy after management changes
**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:107-118, src/LockedTrancheStrategy.sol:156-169
**Preferred Tag**: Temporal Staleness
**Source IDs**: TPS-1, CC-12
**Verdict**: PARTIAL
**Root Cause**: startCooldown() stores absolute cooldownEnd and windowEnd timestamps, and completion checks those stored values instead of current policy.
**Description**: Management changes to cooldownDuration or withdrawalWindow affect only new cooldowns. Existing cooldowns can remain shorter, longer, wider, or narrower than the current policy depending on the direction of the change.
**Impact**: Incident-response tightening may not apply to pending exits, and user relief from shortened cooldowns may require cancel/restart. The impact is bounded by trusted management, the 30-day maximum cooldown, and user ability to cancel, so this is a policy-staleness issue rather than direct fund loss.

### Finding [INV-011]: Factory future-deployment authority and config changes are silent
**Severity**: Low
**Location**: src/TrancheFactory.sol:89-95
**Preferred Tag**: Event Correctness
**Source IDs**: EV-5, CC-05
**Verdict**: CONFIRMED
**Root Cause**: setAddresses() updates future deployment management, fee recipient, and keeper values without emitting an event.
**Description**: Factory deployment events do not include all strategy authority/configuration values, and later changes to those values are not emitted. Registry consumers cannot observe changes to future deployment parameters through events.
**Impact**: Indexers and deployment monitors can miss authority/config changes for future tranches. The setter is privileged, so impact is monitoring and governance transparency rather than an untrusted exploit.

### Finding [INV-012]: Hook rolling bucket consumption is not emitted
**Severity**: Low
**Location**: src/Hook.sol:222-259, src/Hook.sol:276-285
**Preferred Tag**: Event Correctness
**Source IDs**: EV-4, CC-04
**Verdict**: CONFIRMED
**Root Cause**: Hook setters emit configuration changes, but _consume() silently resets bucket windows and updates used.
**Description**: Deposit and withdrawal post hooks mutate rolling buckets keyed by msg.sender. Bucket availability drives depositCap(), withdrawCap(), and Yearn hook limits, but consumption and resets are not evented.
**Impact**: Rate-limit watchers cannot reconstruct active headroom from events, which can lead to stale displayed limits or missed capacity changes. On-chain enforcement remains intact.

### Finding [INV-013]: Profitable settlement clears frozen flags without an unfreeze event
**Severity**: Low
**Location**: src/TrancheController.sol:497-515
**Preferred Tag**: Event Correctness
**Source IDs**: EV-1, CC-01
**Verdict**: CONFIRMED
**Root Cause**: The profit branch in settle() clears tranche.frozen directly, while only the manual unfreeze() path emits TrancheFrozenSet(false).
**Description**: A prior loss can emit TrancheFrozenSet(tranche, true), but a later profitable settlement can auto-unfreeze the same tranche without a corresponding false event. Event consumers can observe freeze but miss the automatic thaw.
**Impact**: Indexers, frontends, and accounting watchers can keep displaying or acting on stale frozen state even though target accrual has resumed on-chain. The issue is operational and monitoring-focused rather than direct fund loss.

### Finding [INV-014]: Reserve draw during loss settlement is silent while Settled(pnl) reports pre-draw PnL
**Severity**: Low
**Location**: src/TrancheController.sol:523-529, src/TrancheController.sol:574-585, src/TrancheController.sol:562
**Preferred Tag**: Event Correctness
**Source IDs**: EV-2, CC-02
**Verdict**: CONFIRMED
**Root Cause**: settle() emits the original main-vault PnL, while _drawReserveToMain() has no event for requested reserve draw, shares redeemed, or assets received.
**Description**: Negative settlement can be partially or fully covered by reserve assets, reducing tranche losses, but the reserve movement is not visible in protocol events. Observers see Settled(pnl) using pre-reserve PnL and may see smaller TrancheLoss events without an explicit reserve attribution.
**Impact**: Off-chain accounting cannot reconcile reserve depletion and residual tranche losses from protocol events alone. This can misclassify reserve-supported losses as unexplained drift or make reserve monitoring incomplete.

### Finding [INV-015]: Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit
**Severity**: Informational
**Location**: src/TrancheController.sol:220-227, src/TrancheController.sol:574-585, src/Hook.sol:183-189
**Preferred Tag**: External Preconditions
**Source IDs**: EPA-1, EPA-2, CC-11
**Verdict**: INFO
**Root Cause**: The protocol intentionally relies on standard-token, synchronous same-asset ERC4626 reserve, and Yearn V3 semantics that are only partially enforceable locally.
**Description**: The external-precondition review found that reserve under-delivery is measured by balance delta and remaining loss still flows through the waterfall, while Yearn withdrawal shortfalls are passed through TokenizedStrategy max-loss handling. No concrete local exploit was confirmed, but compatibility assumptions remain material.
**Impact**: Residual impact is deployment and integration risk: paused, async, fee-bearing, or behaviorally divergent reserves can reduce or block reserve support, and deployed Yearn semantic drift can affect quotes or liveness. The reviewed local code did not show these assumptions causing silent theft or an accounting bypass by themselves.

## Depth Promotion Supplement

These findings were produced after the initial inventory phase and promoted mechanically so verification/reporting cannot drop depth-channel outputs.

### Finding [INV-16]: TrancheFactory.setAddresses silently rotates future deployment authorities
**Source IDs**: [EVT-1]
**Severity**: Low
**Location**: src/TrancheFactory.sol:89
**Preferred Tag**: CODE-TRACE
**Confidence**: 0.90
**Primary Artifact**: niche_event_findings.md
**Dedup Signal**: [LIKELY-DUP of "Factory future-deployment authority and config changes are s" location overlap]

**Description**: monitoring and indexing gap for privileged deployment configuration. The issue does not directly change already deployed tranches and does not bypass the msg.sender == management check, so the security impact is limited to observability and delayed detection.

### Finding [INV-17]: Profitable settlement silently unfreezes tranches and records per-tranche pending excess without per-tranche events
**Source IDs**: [EVT-2]
**Severity**: Low
**Location**: src/TrancheController.sol:497
**Preferred Tag**: CODE-TRACE
**Confidence**: 0.90
**Primary Artifact**: niche_event_findings.md
**Dedup Signal**: [LIKELY-DUP of "Profitable settlement clears frozen flags without an unfreez" location overlap]

**Description**: off-chain monitors that track frozen status from events can remain stale after profitable settlement restores accrual. Indexers also cannot derive per-tranche pendingExcess allocations from logs without replaying the full tranche list and BPS configuration.

### Finding [INV-18]: EmergencyAdmin privileged forwards have no local action events
**Source IDs**: [EVT-3, EVT-1, EVT-2]
**Severity**: Low
**Location**: src/periphery/EmergencyAdmin.sol:34
**Preferred Tag**: CODE-TRACE
**Confidence**: 0.90
**Primary Artifact**: niche_event_findings.md

**Description**: incident response and alerting systems must monitor every possible target contract and infer that the yTranche EmergencyAdmin initiated the action. This increases the chance of missed or delayed emergency-operation alerts, especially for emergencyWithdraw where target event semantics were not verified in local source.

### Finding [INV-19]: Settled profit can be captured by deposits before report
**Source IDs**: [VS-002]
**Severity**: High
**Location**: src/TrancheController.sol:497
**Preferred Tag**: - Profitable settlement adds each tranche's share to pendingExcess at src/TrancheController.sol:497-515.
**Confidence**: 0.90
**Primary Artifact**: validation_sweep_findings.md
**Dedup Signal**: [LIKELY-DUP of "Profitable settlement clears frozen flags without an unfreez" location overlap]

**Description**: During the gap after standalone settlement and before tranche reports, deposits mint against live NAV that omits already-settled profit. Those shares later participate when report() realizes the pending value into baseline. If supply reaches zero before report, the next depositor also gets first-depositor pricing against a tranche with stale pending excess.

### Finding [INV-20]: Partial excess-share configs repeatedly recycle unallocated profit
**Source IDs**: [VS-003]
**Severity**: Medium
**Location**: src/TrancheController.sol:245
**Preferred Tag**: - Governance can set each tranche's excess share as long as the aggregate excluding the target remains <= MAX_BPS at src/TrancheController.sol:245-252; there is no requirement that the aggregate equal MAX_BPS.
**Confidence**: 0.90
**Primary Artifact**: validation_sweep_findings.md
**Dedup Signal**: [LIKELY-DUP of "Management can manually unfreeze loss-hit tranches without r" location overlap]

**Description**: When aggregate excess shares are below 100%, "unallocated" surplus remains in the main vault without a separate surplus liability. Because claims exclude that unallocated remainder, repeated settlements reclassify it as new profit and allocate another fraction to configured recipients. This converges toward allocating most or all of an intended reserve/surplus remainder over repeated keeper calls.

### Finding [INV-21]: Cooldown and hook bucket state mutations are not event-complete
**Source IDs**: [VS-005]
**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:169
**Preferred Tag**: - Cooldown start and explicit cancel emit events at src/LockedTrancheStrategy.sol:169 and src/LockedTrancheStrategy.sol:176.
**Confidence**: 0.90
**Primary Artifact**: validation_sweep_findings.md

**Description**: On-chain enforcement is intact, but event-derived frontends and monitors cannot reconstruct remaining cooled shares or rolling rate-limit headroom from protocol events alone. They must poll storage/views, or they can overstate cooldown availability and remaining bucket capacity.
