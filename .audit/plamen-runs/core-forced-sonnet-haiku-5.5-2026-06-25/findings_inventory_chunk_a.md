## Source Summary

| Source File | Source Findings / IDs | Consolidation Notes |
|---|---:|---|
| `analysis_event_correctness.md` | 5: EV-1, EV-2, EV-3, EV-4, EV-5 | Preserved as CC-01 through CC-05 because each covers a distinct event-state gap. |
| `analysis_semi_trusted_roles.md` | 3: STR-1, STR-2, STR-3 | STR-1 merged with SAF-1 and ZS-1 into CC-06; STR-2 is CC-07; STR-3 merged with MIG-1 into CC-08. |
| `analysis_economic_design_audit.md` | 2: EDA-1, EDA-2 | Preserved as CC-09 and CC-10. |
| `analysis_external_precondition_audit.md` | 2 no-confirmed reviews: EPA-1, EPA-2 | Captured as informational coverage in CC-11. |
| `analysis_temporal_parameter_staleness.md` | 2: TPS-1, TPS-2 | Preserved as CC-12 and CC-13. |
| `analysis_integration_hazard_research.md` | 1: IHR-1 | Preserved as CC-14. |
| `analysis_migration_analysis.md` | 1: MIG-1 | Deduplicated into CC-08 with STR-3. |
| `analysis_share_allocation_fairness.md` | 1: SAF-1 | Deduplicated into CC-06 with STR-1 and ZS-1. |
| `analysis_token_flow_tracing.md` | 1: TF-1 | Preserved as CC-15. |
| `analysis_zero_state_return.md` | 1: ZS-1 | Deduplicated into CC-06 with STR-1 and SAF-1 as the zero-supply variant. |
| **Total** | **19 upstream IDs / 15 CC findings** | All upstream source IDs are represented exactly once in a CC detail block or listed above as deduplicated into that CC finding. |

## Master Table

| CC ID | Title | Source IDs | Severity | Verdict | Location | Preferred Tag |
|---|---|---|---|---|---|---|
| CC-01 | Profitable settlement clears frozen flags without an unfreeze event | EV-1 | Low | CONFIRMED | `src/TrancheController.sol:497-515` | Event Correctness |
| CC-02 | Reserve draw during loss settlement is silent while `Settled(pnl)` reports pre-draw PnL | EV-2 | Low | CONFIRMED | `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`, `src/TrancheController.sol:562` | Event Correctness |
| CC-03 | Cooldown withdrawals mutate cooldown records without update or cancel events | EV-3 | Low | CONFIRMED | `src/LockedTrancheStrategy.sol:196-210` | Event Correctness |
| CC-04 | Hook rolling bucket consumption is not emitted | EV-4 | Low | CONFIRMED | `src/Hook.sol:222-259`, `src/Hook.sol:276-285` | Event Correctness |
| CC-05 | Factory future-deployment authority and config changes are silent | EV-5 | Low | CONFIRMED | `src/TrancheFactory.sol:89-95` | Event Correctness |
| CC-06 | Pending excess excluded from share pricing lets late or first deposits capture settled profit | STR-1, SAF-1, ZS-1 | High | CONFIRMED | `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:97-106`, `src/periphery/Keeper.sol:19-26` | Share Allocation |
| CC-07 | Management can manually unfreeze loss-hit tranches without recovery checks | STR-2 | Medium | CONFIRMED | `src/TrancheController.sol:256-263`, `src/TrancheController.sol:593` | Semi-Trusted Roles |
| CC-08 | Dust reserve-share transfers can repeatedly block reserve-vault migration | STR-3, MIG-1 | Medium | PARTIAL | `src/TrancheController.sol:220-227`, `src/TrancheController.sol:280-288` | Migration |
| CC-09 | Junior tranches can withdraw before settlement and bypass the loss waterfall | EDA-1 | High | CONFIRMED | `src/TrancheController.sol:413-437`, `src/TrancheController.sol:482-562` | Economic Design |
| CC-10 | Partial excess-share configurations recycle unallocated profit into recipients | EDA-2 | Medium | CONFIRMED | `src/TrancheController.sol:245-252`, `src/TrancheController.sol:482-518`, `src/TrancheController.sol:352-357` | Economic Design |
| CC-11 | Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit | EPA-1, EPA-2 | Informational | INFO | `src/TrancheController.sol:220-227`, `src/TrancheController.sol:574-585`, `src/Hook.sol:183-189` | External Preconditions |
| CC-12 | Existing cooldowns keep stale duration and window policy after management changes | TPS-1 | Low | PARTIAL | `src/LockedTrancheStrategy.sol:107-118`, `src/LockedTrancheStrategy.sol:156-169` | Temporal Staleness |
| CC-13 | Changing the global rate-limit window reinterprets active hook buckets | TPS-2 | Low | PARTIAL | `src/Hook.sol:125-129`, `src/Hook.sol:267-285` | Temporal Staleness |
| CC-14 | Pending excess is excluded from tranche aggregate deposit caps until report | IHR-1 | Medium | CONFIRMED | `src/Hook.sol:176-180`, `src/Hook.sol:298-302`, `src/TrancheController.sol:322-357` | Integration Hazard |
| CC-15 | Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit | TF-1 | Medium | CONFIRMED | `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-346` | Token Flow |

## Per-Finding Detail

### Finding [CC-01]: Profitable settlement clears frozen flags without an unfreeze event

**Source IDs**: EV-1
**Severity**: Low
**Location**: `src/TrancheController.sol:497-515`
**Preferred Tag**: Event Correctness
**Verdict**: CONFIRMED
**Root Cause**: The profit branch in `settle()` clears `tranche.frozen` directly, while only the manual `unfreeze()` path emits `TrancheFrozenSet(false)`.
**Description**: A prior loss can emit `TrancheFrozenSet(tranche, true)`, but a later profitable settlement can auto-unfreeze the same tranche without a corresponding false event. Event consumers can observe freeze but miss the automatic thaw.
**Impact**: Indexers, frontends, and accounting watchers can keep displaying or acting on stale frozen state even though target accrual has resumed on-chain. The issue is operational and monitoring-focused rather than direct fund loss.

### Finding [CC-02]: Reserve draw during loss settlement is silent while `Settled(pnl)` reports pre-draw PnL

**Source IDs**: EV-2
**Severity**: Low
**Location**: `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`, `src/TrancheController.sol:562`
**Preferred Tag**: Event Correctness
**Verdict**: CONFIRMED
**Root Cause**: `settle()` emits the original main-vault PnL, while `_drawReserveToMain()` has no event for requested reserve draw, shares redeemed, or assets received.
**Description**: Negative settlement can be partially or fully covered by reserve assets, reducing tranche losses, but the reserve movement is not visible in protocol events. Observers see `Settled(pnl)` using pre-reserve PnL and may see smaller `TrancheLoss` events without an explicit reserve attribution.
**Impact**: Off-chain accounting cannot reconcile reserve depletion and residual tranche losses from protocol events alone. This can misclassify reserve-supported losses as unexplained drift or make reserve monitoring incomplete.

### Finding [CC-03]: Cooldown withdrawals mutate cooldown records without update or cancel events

**Source IDs**: EV-3
**Severity**: Low
**Location**: `src/LockedTrancheStrategy.sol:196-210`
**Preferred Tag**: Event Correctness
**Verdict**: CONFIRMED
**Root Cause**: `_postWithdrawHook()` deletes or decrements `cooldowns[_owner]` after withdrawals, but only cooldown start and explicit cancel paths are evented.
**Description**: Full cooldown consumption deletes the record and partial consumption reduces cooled shares. Neither mutation emits an event indicating remaining cooled shares or cooldown completion.
**Impact**: Event-derived cooldown trackers can overstate available cooled shares or show a cooldown as active after it was consumed. On-chain checks still enforce cooldown state, so the impact is stale UX and lifecycle accounting.

### Finding [CC-04]: Hook rolling bucket consumption is not emitted

**Source IDs**: EV-4
**Severity**: Low
**Location**: `src/Hook.sol:222-259`, `src/Hook.sol:276-285`
**Preferred Tag**: Event Correctness
**Verdict**: CONFIRMED
**Root Cause**: Hook setters emit configuration changes, but `_consume()` silently resets bucket windows and updates `used`.
**Description**: Deposit and withdrawal post hooks mutate rolling buckets keyed by `msg.sender`. Bucket availability drives `depositCap()`, `withdrawCap()`, and Yearn hook limits, but consumption and resets are not evented.
**Impact**: Rate-limit watchers cannot reconstruct active headroom from events, which can lead to stale displayed limits or missed capacity changes. On-chain enforcement remains intact.

### Finding [CC-05]: Factory future-deployment authority and config changes are silent

**Source IDs**: EV-5
**Severity**: Low
**Location**: `src/TrancheFactory.sol:89-95`
**Preferred Tag**: Event Correctness
**Verdict**: CONFIRMED
**Root Cause**: `setAddresses()` updates future deployment management, fee recipient, and keeper values without emitting an event.
**Description**: Factory deployment events do not include all strategy authority/configuration values, and later changes to those values are not emitted. Registry consumers cannot observe changes to future deployment parameters through events.
**Impact**: Indexers and deployment monitors can miss authority/config changes for future tranches. The setter is privileged, so impact is monitoring and governance transparency rather than an untrusted exploit.

### Finding [CC-06]: Pending excess excluded from share pricing lets late or first deposits capture settled profit

**Source IDs**: STR-1, SAF-1, ZS-1
**Severity**: High
**Location**: `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:97-106`, `src/periphery/Keeper.sol:19-26`
**Preferred Tag**: Share Allocation
**Verdict**: CONFIRMED
**Root Cause**: Profitable `settle()` records tranche profit in `pendingExcess`, but tranche ERC4626 pricing uses `liveAssets()` and excludes that pending value until `report()` realizes it.
**Description**: A keeper can call standalone `settle()` without immediate tranche reports. During the gap, new deposits mint against NAV that omits already-settled profit, then share pro rata in that profit after `report()`. If supply returns to zero before report, the next depositor can mint at first-depositor pricing and capture stale pending excess.
**Impact**: Value already earned by pre-settlement holders can be redistributed to post-settlement depositors or a first depositor after zero-supply reset. Damage is bounded by pending excess, deposit caps, rate limits, and available capital, but it breaks settled-profit ownership and can be economically material.

### Finding [CC-07]: Management can manually unfreeze loss-hit tranches without recovery checks

**Source IDs**: STR-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:256-263`, `src/TrancheController.sol:593`
**Preferred Tag**: Semi-Trusted Roles
**Verdict**: CONFIRMED
**Root Cause**: `unfreeze(address)` clears `frozen` and resets accrual timing unconditionally, unlike the automatic unfreeze path that requires a profitable settlement.
**Description**: After a loss freezes an affected tranche, management can restart target accrual before the main vault has recovered. The unfrozen tranche then accrues new claim value from a reduced baseline without a solvency check.
**Impact**: Premature unfreeze can create unfunded target accrual that is later funded from shared assets or pushed through the next settlement waterfall. Risk is bounded by trusted management authority, target rate, elapsed time, withdrawal caps, and vault liquidity.

### Finding [CC-08]: Dust reserve-share transfers can repeatedly block reserve-vault migration

**Source IDs**: STR-3, MIG-1
**Severity**: Medium
**Location**: `src/TrancheController.sol:220-227`, `src/TrancheController.sol:280-288`
**Preferred Tag**: Migration
**Verdict**: PARTIAL
**Root Cause**: `setReserveVault()` requires the old reserve share balance to be zero, while `withdrawReserve()` and pointer update are separate operations and old ERC4626 shares can be transferred directly to the controller.
**Description**: Governance must sweep old reserve shares before rotating the reserve vault. If an attacker holds old reserve shares, they can transfer dust to the controller between sweep and rotation, making the zero-balance precondition fail and forcing another sweep.
**Impact**: Reserve migration or emergency reserve offboarding can be delayed while the attacker can source old reserve shares and front-run or otherwise interleave with non-atomic governance execution. The impact is blocked if governance batches sweep and pointer update atomically, which is why this remains partial/preconditioned.

### Finding [CC-09]: Junior tranches can withdraw before settlement and bypass the loss waterfall

**Source IDs**: EDA-1
**Severity**: High
**Location**: `src/TrancheController.sol:413-437`, `src/TrancheController.sol:482-562`
**Preferred Tag**: Economic Design
**Verdict**: CONFIRMED
**Root Cause**: The priority loss waterfall is applied only in `settle()`, while tranche withdrawals redeem shared vault assets without checking current waterfall coverage or unsettled losses.
**Description**: If Yearn vault value drops before keeper settlement, junior or equity users can withdraw from their own baseline while shared vault liquidity remains. Later settlement starts the loss waterfall from the remaining claims, so already-withdrawn junior claims no longer absorb the loss.
**Impact**: Junior holders can externalize reflected but unsettled losses to senior tranches. The maximum damage depends on unsettled loss size, junior withdrawable baseline, hook limits, cooldown maturity, and Yearn liquidity.

### Finding [CC-10]: Partial excess-share configurations recycle unallocated profit into recipients

**Source IDs**: EDA-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:245-252`, `src/TrancheController.sol:482-518`, `src/TrancheController.sol:352-357`
**Preferred Tag**: Economic Design
**Verdict**: CONFIRMED
**Root Cause**: Unallocated positive PnL remains in the main vault but is not tracked as a liability or protocol surplus included in `totalClaims()`.
**Description**: When aggregate `excessShareBps` is below 100%, only the configured fraction is moved to `pendingExcess`; the remainder stays in vault assets. Because allocated pending excess is included in future claims but unallocated surplus is not, repeated settlements reclassify the remainder as fresh PnL and allocate another fraction.
**Impact**: Configurations intended to leave some profit unassigned can eventually allocate nearly all of it to configured recipients over repeated settlements. Keeper timing can accelerate the drift, so economic intent diverges from configured aggregate shares.

### Finding [CC-11]: Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit

**Source IDs**: EPA-1, EPA-2
**Severity**: Informational
**Location**: `src/TrancheController.sol:220-227`, `src/TrancheController.sol:574-585`, `src/Hook.sol:183-189`
**Preferred Tag**: External Preconditions
**Verdict**: INFO
**Root Cause**: The protocol intentionally relies on standard-token, synchronous same-asset ERC4626 reserve, and Yearn V3 semantics that are only partially enforceable locally.
**Description**: The external-precondition review found that reserve under-delivery is measured by balance delta and remaining loss still flows through the waterfall, while Yearn withdrawal shortfalls are passed through TokenizedStrategy max-loss handling. No concrete local exploit was confirmed, but compatibility assumptions remain material.
**Impact**: Residual impact is deployment and integration risk: paused, async, fee-bearing, or behaviorally divergent reserves can reduce or block reserve support, and deployed Yearn semantic drift can affect quotes or liveness. The reviewed local code did not show these assumptions causing silent theft or an accounting bypass by themselves.

### Finding [CC-12]: Existing cooldowns keep stale duration and window policy after management changes

**Source IDs**: TPS-1
**Severity**: Low
**Location**: `src/LockedTrancheStrategy.sol:107-118`, `src/LockedTrancheStrategy.sol:156-169`
**Preferred Tag**: Temporal Staleness
**Verdict**: PARTIAL
**Root Cause**: `startCooldown()` stores absolute `cooldownEnd` and `windowEnd` timestamps, and completion checks those stored values instead of current policy.
**Description**: Management changes to `cooldownDuration` or `withdrawalWindow` affect only new cooldowns. Existing cooldowns can remain shorter, longer, wider, or narrower than the current policy depending on the direction of the change.
**Impact**: Incident-response tightening may not apply to pending exits, and user relief from shortened cooldowns may require cancel/restart. The impact is bounded by trusted management, the 30-day maximum cooldown, and user ability to cancel, so this is a policy-staleness issue rather than direct fund loss.

### Finding [CC-13]: Changing the global rate-limit window reinterprets active hook buckets

**Source IDs**: TPS-2
**Severity**: Low
**Location**: `src/Hook.sol:125-129`, `src/Hook.sol:267-285`
**Preferred Tag**: Temporal Staleness
**Verdict**: PARTIAL
**Root Cause**: Buckets store `windowStart` and `used`, but the window length is a single mutable global value that is applied retroactively to active buckets.
**Description**: Shortening `rateLimitWindow` can make an exhausted bucket refill earlier than intended under the old window. Lengthening it can keep a partially used bucket constrained longer than expected.
**Impact**: Active deposit and withdrawal capacity can change abruptly after management updates, affecting both tranche and main-vault buckets. The impact is throughput-policy confusion and operational risk, not a direct bypass of on-chain bucket enforcement.

### Finding [CC-14]: Pending excess is excluded from tranche aggregate deposit caps until report

**Source IDs**: IHR-1
**Severity**: Medium
**Location**: `src/Hook.sol:176-180`, `src/Hook.sol:298-302`, `src/TrancheController.sol:322-357`
**Preferred Tag**: Integration Hazard
**Verdict**: CONFIRMED
**Root Cause**: Tranche aggregate deposit caps use `IVault(_tranche).totalAssets()`, which maps to controller `liveAssets()` and excludes `pendingExcess`.
**Description**: After profitable settlement, a tranche can have claim value in `pendingExcess` while `depositCap()` still calculates headroom against live assets only. Users can deposit into apparent headroom before report; after report realizes pending excess, assets can exceed the configured aggregate cap.
**Impact**: Tranche size and exposure can exceed management's aggregate cap by up to the unrealized pending excess. This weakens risk controls and is most relevant when settlement and report are not atomic or reports are delayed.

### Finding [CC-15]: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit

**Source IDs**: TF-1
**Severity**: Medium
**Location**: `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-346`
**Preferred Tag**: Token Flow
**Verdict**: CONFIRMED
**Root Cause**: The main-vault hook bypasses closed/allow-list gating when the receiver is the controller, without requiring the sender to be the controller, and controller vault-share accounting is balance-based.
**Description**: A third party can deposit into the Yearn main vault with `receiver = controller`. The hook allows the receiver bypass needed for legitimate controller flows, the controller receives vault shares, and later `settle()` treats the added backing as profit.
**Impact**: The actor donates value rather than stealing it, but they can consume the main-vault deposit bucket, inject untracked profit, and potentially trigger the profit branch that auto-unfreezes tranches. This can disturb accounting state and operational controls without going through tranche deposit paths.
