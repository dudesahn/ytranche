## Source Summary

| Input File | Source IDs | Disposition | Source Count |
| --- | --- | --- | ---: |
| `analysis_event_observability.md` | EV-1, EV-2, EV-3, EV-4, EV-5 | Kept as CC-01 through CC-05 | 5 |
| `analysis_access_control_roles.md` | AC-1, AC-2, AC-3 | Kept as CC-06 through CC-08 | 3 |
| `analysis_economic_vault_accounting.md` | EA-1, EA-2, EA-3 | EA-1 kept as CC-09; EA-2 deduplicated into CC-10; EA-3 deduplicated into CC-11 | 3 |
| `analysis_external_yearn_preconditions.md` | EX-1, EX-2, EX-3 | EX-1 deduplicated into CC-11; EX-2 deduplicated into CC-12; EX-3 kept as CC-13 | 3 |
| `analysis_receipt_token_surfaces.md` | RT-1, RT-2, RT-3 | RT-1 deduplicated into CC-12; RT-2 kept as CC-14; RT-3 kept as CC-15 | 3 |
| `analysis_temporal_allocation_state.md` | TA-1, TA-2 | TA-1 deduplicated into CC-10; TA-2 kept as CC-16 | 2 |
| `analysis_token_flow_accounting.md` | TF-1, TF-2 | TF-1 deduplicated into CC-10; TF-2 deduplicated into CC-12 | 2 |
| `analysis_zero_state_transitions.md` | ZS-1, ZS-2 | Kept as CC-17 and CC-18 | 2 |
| **Total** | **23 upstream source IDs** | **18 local CC findings after shard-local deduplication** | **23** |

## Master Table

| CC ID | Title | Source IDs | Severity | Location | Preferred Tag | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| CC-01 | Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority | EV-1 | Medium | `src/TrancheController.sol:181-213` | observability | INFO |
| CC-02 | Profit settlement omits tranche-level unfreeze and pending excess events | EV-2 | Medium | `src/TrancheController.sol:447-457`, `src/TrancheController.sol:482-518` | observability | INFO |
| CC-03 | Automatic reserve consumption during loss settlement is not emitted | EV-3 | High | `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585` | observability | INFO |
| CC-04 | Emergency wrapper executes critical actions without canonical protocol logs | EV-4 | Medium | `src/periphery/EmergencyAdmin.sol:34-58` | observability | INFO |
| CC-05 | Factory default-operator changes for future tranche deployments are silent | EV-5 | Low | `src/TrancheFactory.sol:89-95` | observability | INFO |
| CC-06 | Governance handoff leaves live tranche hook rotation under the old governor | AC-1 | High | `src/periphery/Authorizer.sol:91-127`, `src/TrancheStrategy.sol:60-80`, `src/TrancheFactory.sol:50-85` | access-control | CONFIRMED |
| CC-07 | Tranche-local Yearn management stays outside central Authorizer control | AC-2 | High | `src/TrancheStrategy.sol:109-113`, `src/LockedTrancheStrategy.sol:107-118`, `lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579` | access-control | CONFIRMED |
| CC-08 | Factory performance fee recipient configuration is dead and new tranches default fees to the factory | AC-3 | Medium | `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:89-100` | configuration | CONFIRMED |
| CC-09 | Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage | EA-1 | High | `src/TrancheController.sol:363-380`, `src/TrancheController.sol:413-436`, `src/Hook.sol:183-189` | accounting | CONFIRMED |
| CC-10 | Post-settlement deposits mint against stale NAV and capture already-earned pending excess | EA-2, TA-1, TF-1 | High | `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106` | accounting | CONFIRMED |
| CC-11 | Reserve-backed loss settlement fails when the main Yearn vault is paused or shut down | EA-3, EX-1 | Medium | `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585` | integration | CONFIRMED |
| CC-12 | Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce | EX-2, RT-1, TF-2 | Medium | `src/TrancheController.sol:216-229`, `src/TrancheController.sol:338-341`, `src/TrancheController.sol:523-529` | accounting | CONFIRMED |
| CC-13 | Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure | EX-3 | Low | `src/Hook.sol:176-180`, `src/Hook.sol:298-302` | integration | CONFIRMED |
| CC-14 | Controller solvency views expose main-vault NAV as if it were current executable liquidity | RT-2 | Medium | `src/TrancheController.sol:328-380`, `src/Hook.sol:183-190` | accounting | INFO |
| CC-15 | Locked cooldown buckets expose nominal asset value that is not guaranteed cash deliverability | RT-3 | Low | `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-167` | cooldown | INFO |
| CC-16 | Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit | TA-2 | Medium | `src/TrancheController.sol:188-213`, `src/TrancheController.sol:244-252`, `src/TrancheController.sol:497-518` | accounting | CONFIRMED |
| CC-17 | Empty tranches can accumulate realized assets and hand them to the first depositor | ZS-1 | High | `src/TrancheController.sol:188-203`, `src/TrancheController.sol:447-455`, `lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183` | zero-state | CONFIRMED |
| CC-18 | Expired cooldown records stop being withdrawable but continue to lock transfers | ZS-2 | Low | `src/LockedTrancheStrategy.sol:137-145`, `src/LockedTrancheStrategy.sol:213-231` | cooldown | CONFIRMED |

## Per-Finding Detail

### Finding [CC-01]: Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority

**Source IDs**: EV-1
**Severity**: Medium
**Location**: `src/TrancheController.sol:181-213`
**Preferred Tag**: observability
**Verdict**: INFO
**Root Cause**: `registerTrancheAt()` mutates incumbent priority ordering but only emits a single registration event for the new tranche, with no event stream for shifted incumbents or full post-operation ordering.
**Description**: Inserting a tranche in the middle of the waterfall shifts every tranche at or after `_index` one rung more junior, which changes loss ordering, coverage precedence, and excess distribution priority. The controller emits only `TrancheRegistered(_tranche, _index, ...)`, so an indexer replaying logs alone cannot reconstruct which existing tranches changed priority after the insertion.
**Impact**: Off-chain risk systems and monitoring that rely on first-party logs can mis-state tranche seniority and reserve coverage order after governance reorders the waterfall; the issue is an observability blind spot rather than a direct on-chain exploit.

### Finding [CC-02]: Profit settlement omits tranche-level unfreeze and pending excess events

**Source IDs**: EV-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:482-518`
**Preferred Tag**: observability
**Verdict**: INFO
**Root Cause**: The profit path in `settle()` updates tranche-local `frozen` and `pendingExcess` state but emits only the aggregate `Settled(int256 pnl)` event.
**Description**: On profitable settlement, the controller clears `tranche.frozen` for recovering tranches and credits tranche-specific `pendingExcess` balances. Neither state transition is surfaced with tranche-granular events, unlike manual `unfreeze()`, so a log consumer cannot tell which tranches resumed accrual or how profit was staged before later `report()` calls realize it.
**Impact**: Monitoring cannot reconstruct tranche-level recovery and unsettled profit allocation across the `settle()` to `report()` window from protocol logs alone; this degrades operational visibility but does not by itself change balances.

### Finding [CC-03]: Automatic reserve consumption during loss settlement is not emitted

**Source IDs**: EV-3
**Severity**: High
**Location**: `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`
**Preferred Tag**: observability
**Verdict**: INFO
**Root Cause**: `_drawReserveToMain()` performs economically material reserve redemption and redeposit steps without any controller-level event describing the draw.
**Description**: The loss path can redeem reserve-vault shares and redeposit assets into the main vault before tranche losses are applied, but the only settlement event is the aggregate `Settled(pnl)`. There is no canonical record of how much reserve support was requested, how many reserve shares were redeemed, or how much loss remained for tranche debiting afterward.
**Impact**: Off-chain accounting and incident response cannot distinguish reserve-covered loss from tranche-borne loss without combining storage reads and external vault logs; the missing telemetry is especially material because reserve draw is a first-loss backstop.

### Finding [CC-04]: Emergency wrapper executes critical actions without canonical protocol logs

**Source IDs**: EV-4
**Severity**: Medium
**Location**: `src/periphery/EmergencyAdmin.sol:34-58`
**Preferred Tag**: observability
**Verdict**: INFO
**Root Cause**: `EmergencyAdmin` forwards high-impact calls to arbitrary vault and strategy targets but emits no wrapper-level events for the invoked action, target, or parameters.
**Description**: `pauseVault`, `shutdownVault`, `shutdownStrategy`, `emergencyWithdraw`, and `zeroMaxDebtForStrategy` are among the most sensitive operational controls in the system. Because the wrapper accepts arbitrary targets and exposes no consistent event surface, protocol-specific monitoring must infer operator intent from heterogeneous downstream Yearn events instead of a canonical protocol log.
**Impact**: Incident monitoring and forensic reconstruction become brittle during emergencies because the protocol has no first-party event stream for its own wrapper-driven interventions; the effect is operational, not a direct authorization bypass.

### Finding [CC-05]: Factory default-operator changes for future tranche deployments are silent

**Source IDs**: EV-5
**Severity**: Low
**Location**: `src/TrancheFactory.sol:89-95`
**Preferred Tag**: observability
**Verdict**: INFO
**Root Cause**: `setAddresses()` mutates factory defaults for future strategy deployments without emitting any event describing the old and new values.
**Description**: The factory can change `management`, `performanceFeeRecipient`, and `keeper` defaults that will apply to later tranche deployments, but deployment-time events do not surface those defaults and `setAddresses()` emits nothing. Observers therefore cannot reconstruct the effective operator configuration timeline for future deployments from factory logs alone.
**Impact**: Auditing and deployment-canonicality checks become weaker because two otherwise similar factory deployments can inherit different silent defaults; this is an observability and governance-traceability issue rather than direct fund risk.

### Finding [CC-06]: Governance handoff leaves live tranche hook rotation under the old governor

**Source IDs**: AC-1
**Severity**: High
**Location**: `src/periphery/Authorizer.sol:91-127`, `src/TrancheStrategy.sol:60-80`, `src/TrancheFactory.sol:50-85`
**Preferred Tag**: access-control
**Verdict**: CONFIRMED
**Root Cause**: Governance transfer updates `Authorizer` roles, but each tranche stores an immutable `GOVERNANCE` address that independently controls `setHook()` and is never rotated as part of the handoff.
**Description**: Protocol-wide governance checks flow through `Authorizer.isAuthorized(...)`, yet live tranche hook rotation is guarded only by `require(msg.sender == GOVERNANCE)` on a tranche-local immutable set at construction time. After an `Authorizer` governance transfer, the new governor becomes the protocol superuser for contracts that consult `Authorizer`, but the old governor still exclusively controls `setHook()` on every existing tranche and can repoint tranche policy to an arbitrary `IHook`.
**Impact**: Governance handoff is incomplete and a stale or compromised former governor retains ongoing power over deposit and withdraw policy on live tranches, creating a durable authority-boundary break with direct operational and economic consequences.

### Finding [CC-07]: Tranche-local Yearn management stays outside central Authorizer control

**Source IDs**: AC-2
**Severity**: High
**Location**: `src/TrancheStrategy.sol:109-113`, `src/LockedTrancheStrategy.sol:107-118`, `lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579`
**Preferred Tag**: access-control
**Verdict**: CONFIRMED
**Root Cause**: Yearn `onlyManagement` governs many tranche-critical mutators independently of the protocol `Authorizer`, creating a second admin plane that can drift from central governance.
**Description**: Tranche-local management can transfer management, rotate keeper and emergency admin, change performance-fee routing, edit deposit allowlists, disable health checks, and modify locked-tranche cooldown parameters without consulting `Authorizer`. Once a tranche’s local Yearn management diverges from protocol governance, `GOVERNANCE_ROLE` has no override path against those `onlyManagement` controls.
**Impact**: A compromised or offboarded local manager can keep changing tranche gating, cooldown behavior, emergency wiring, and fee routing even after the protocol believes management moved centrally, so privilege audits must inspect every tranche’s local Yearn state rather than the shared registry alone.

### Finding [CC-08]: Factory performance fee recipient configuration is dead and new tranches default fees to the factory

**Source IDs**: AC-3
**Severity**: Medium
**Location**: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:89-100`
**Preferred Tag**: configuration
**Verdict**: CONFIRMED
**Root Cause**: The factory stores a `performanceFeeRecipient` setting but never applies it during tranche deployment, leaving the Yearn default fee recipient as the deploying factory contract.
**Description**: New strategies initialize with `msg.sender` as management, keeper, and performance fee recipient. `_configureStrategy()` rewires keeper and pending management but never calls the Yearn setter for performance fee recipient, so fresh tranches boot with fee routing pointed at the factory until some later tranche-local management action corrects it.
**Impact**: Fee-recipient authority is misconfigured at deployment time and can silently accrue fees to the factory instead of the intended treasury if management never accepts control or forgets to update the recipient.

### Finding [CC-09]: Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage

**Source IDs**: EA-1
**Severity**: High
**Location**: `src/TrancheController.sol:363-380`, `src/TrancheController.sol:413-436`, `src/Hook.sol:183-189`
**Preferred Tag**: accounting
**Verdict**: CONFIRMED
**Root Cause**: Withdrawal gating is based on the caller tranche’s rate bucket and aggregate main-vault deliverability, not on tranche coverage or configured seniority.
**Description**: `trancheCoverage()` models senior-first protection across the full backing set, including reserve, but the actual withdrawal path never consults those coverage numbers. A tranche with positive baseline can redeem shared main-vault liquidity ahead of settlement even when it is already economically under-covered, so in a stress window the effective priority becomes who redeems first rather than the configured waterfall order.
**Impact**: Junior or equity holders can front-run senior holders and extract shared liquidity before the keeper settles losses, weakening or outright bypassing the intended senior-protection semantics during operational delay.

### Finding [CC-10]: Post-settlement deposits mint against stale NAV and capture already-earned pending excess

**Source IDs**: EA-2, TA-1, TF-1
**Severity**: High
**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106`
**Preferred Tag**: accounting
**Verdict**: CONFIRMED
**Root Cause**: `settle()` records profit as `pendingExcess`, but tranche share pricing and deposit-cap logic continue to use `liveAssets()` / `totalAssets()` that exclude that value until a later `report()`.
**Description**: The controller already treats `pendingExcess` as part of the tranche claim for settlement and loss allocation, but ERC4626 mint pricing still reads the smaller pre-report NAV. A depositor entering after `settle()` but before `report()` can therefore mint shares at a stale price and then share in profit that was economically earned by the pre-settlement cohort once `realizeExcess()` moves the pending amount into baseline.
**Impact**: Incumbent profitable-tranche holders are diluted whenever deposits land between `settle()` and tranche `report()`, and the severity scales with keeper lag or any operational path that leaves those calls non-atomic.

### Finding [CC-11]: Reserve-backed loss settlement fails when the main Yearn vault is paused or shut down

**Source IDs**: EA-3, EX-1
**Severity**: Medium
**Location**: `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`
**Preferred Tag**: integration
**Verdict**: CONFIRMED
**Root Cause**: Reserve support is implemented as reserve redemption followed by a fresh main-vault `deposit()`, so settlement hard-depends on the upstream Yearn vault still accepting deposits.
**Description**: During the loss path, `_drawReserveToMain()` redeems reserve-vault shares and immediately tries to deposit the received assets into the main vault. If Yearn has been paused or shut down, that deposit path is disabled, so `settle()` reverts exactly when reserve support is most needed and loss accounting cannot progress through the intended reserve-first waterfall.
**Impact**: Emergency lifecycle changes can make negative-PnL periods un-settleable, leaving freeze state, pending excess, and tranche loss recognition stale while reserve assets remain unusable as a backstop during the incident.

### Finding [CC-12]: Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce

**Source IDs**: EX-2, RT-1, TF-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:216-229`, `src/TrancheController.sol:338-341`, `src/TrancheController.sol:523-529`
**Preferred Tag**: accounting
**Verdict**: CONFIRMED
**Root Cause**: The controller values reserve shares using `convertToAssets(balanceOf)` and treats that amount as first-loss capital, but `setReserveVault()` only enforces same-asset compatibility and never enforces synchronous, full redeemability.
**Description**: The reserve layer is accounted as immediately realizable backing in `reserveAssets()`, `backingAssets()`, and `trancheCoverage()`, while the actual loss path can only redeem whatever `maxRedeem` and `previewWithdraw` deliver at runtime. A same-asset ERC4626 with cooldowns, partial liquidity, throttles, or fees can therefore be admitted even though the controller’s own solvency surfaces assume its reported asset value is instantly usable during settlement.
**Impact**: Tranche losses can be pushed downstream earlier than the controller’s coverage views suggest, and in hard-fail cases settlement can stall even while the reserve still reports positive value, making reserve-backed solvency materially overstated.

### Finding [CC-13]: Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure

**Source IDs**: EX-3
**Severity**: Low
**Location**: `src/Hook.sol:176-180`, `src/Hook.sol:298-302`
**Preferred Tag**: integration
**Verdict**: CONFIRMED
**Root Cause**: Shared tranche deposit limits key off Yearn `totalAssets()` for the main vault rather than controller-owned assets or controller-issued shares.
**Description**: If the main vault is left open or allow-listed for direct deposits, unrelated third-party Yearn deposits can fill the aggregate vault asset ceiling used by `_vaultDepositLimit(address(VAULT))`. Because those deposits do not increase controller NAV, tranche deposit capacity can drop to zero without any corresponding increase in protocol exposure.
**Impact**: External vault users can fail-closed the tranche system’s ingress capacity and deny new tranche deposits purely through Yearn-side activity, creating an availability hazard rather than direct fund loss.

### Finding [CC-14]: Controller solvency views expose main-vault NAV as if it were current executable liquidity

**Source IDs**: RT-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:328-380`, `src/Hook.sol:183-190`
**Preferred Tag**: accounting
**Verdict**: INFO
**Root Cause**: The controller’s user-facing solvency and coverage surfaces are built on `convertToAssets(balanceOf(controller))`, while actual withdrawals are governed by `maxRedeem`, hook caps, and realized redeem proceeds.
**Description**: The system deliberately separates valuation from deliverability, but `backingAssets()` and `trancheCoverage()` still look like live liquidity surfaces to integrators. Under queue throttling, shutdown, or loss-bearing redemptions, controller-held Yearn shares can retain nominal NAV while immediate user exits are materially smaller or slower than those views imply.
**Impact**: Integrators and monitoring can misread solvency telemetry as exit capacity and understate operational stress; the residual effect is a semantic/liquidity-surface mismatch rather than a standalone exploit.

### Finding [CC-15]: Locked cooldown buckets expose nominal asset value that is not guaranteed cash deliverability

**Source IDs**: RT-3
**Severity**: Low
**Location**: `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-167`
**Preferred Tag**: cooldown
**Verdict**: INFO
**Root Cause**: Matured cooldowns store share counts and surface eligibility in asset terms via `convertToAssets`, even though final redemption still depends on hook caps, Yearn deliverability, and realized redeem proceeds.
**Description**: `startCooldown()` snapshots cooled shares, and after maturity `availableWithdrawLimit()` converts those shares to assets before min-ing with the hook cap. That surfaced asset amount is only a nominal estimate because the actual cash path is still bounded by main-vault redeemability and can return less than the cooled bucket’s nominal asset value.
**Impact**: Frontends and workflows can overread cooldown readiness as a guaranteed withdrawal amount when it only signals temporal eligibility; the residual risk is misleading UX and integration assumptions during stress.

### Finding [CC-16]: Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit

**Source IDs**: TA-2
**Severity**: Medium
**Location**: `src/TrancheController.sol:188-213`, `src/TrancheController.sol:244-252`, `src/TrancheController.sol:497-518`
**Preferred Tag**: accounting
**Verdict**: CONFIRMED
**Root Cause**: Profit is allocated using the tranche list and `excessShareBps` that exist at settlement time, but governance can change those parameters without a mandatory settlement checkpoint.
**Description**: Unlike target-rate updates, excess-share changes do not checkpoint prior accrual, and governance can also insert a new tranche with chosen priority and excess share before the next delayed settlement. Because `settle()` measures all accumulated vault PnL since the last checkpoint in one shot, configuration changes made just before settlement can redirect profit that was economically earned under the prior allocation map.
**Impact**: Governance or operations can retroactively reassign unsettled profit across tranches, breaking cohort fairness and allowing newly inserted or repriced tranches to capture value that should only have been distributed prospectively.

### Finding [CC-17]: Empty tranches can accumulate realized assets and hand them to the first depositor

**Source IDs**: ZS-1
**Severity**: High
**Location**: `src/TrancheController.sol:188-203`, `src/TrancheController.sol:447-455`, `lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183`
**Preferred Tag**: zero-state
**Verdict**: CONFIRMED
**Root Cause**: Profit allocation and realization do not require nonzero tranche supply, while the inherited ERC4626 first-deposit path mints at `1:1` whenever `totalSupply == 0` regardless of pre-existing assets.
**Description**: A registered tranche with zero shares can still receive `pendingExcess`, have it realized into `baselineAssets` by `report()`, and end up with controller-owned assets but no holders. The first depositor then mints as if the tranche had zero pre-existing assets and becomes sole owner of both their deposit and the already-realized balance.
**Impact**: Previously assigned tranche profit can be transferred for free to the first depositor of an empty tranche, creating a concrete zero-state capture condition with direct economic loss to the intended recipients.

### Finding [CC-18]: Expired cooldown records stop being withdrawable but continue to lock transfers

**Source IDs**: ZS-2
**Severity**: Low
**Location**: `src/LockedTrancheStrategy.sol:137-145`, `src/LockedTrancheStrategy.sol:213-231`
**Preferred Tag**: cooldown
**Verdict**: CONFIRMED
**Root Cause**: Withdrawal logic treats cooldown records as stale after `windowEnd`, but `_preTransferHook()` only checks whether `cooldown.shares` is nonzero and ignores expiry.
**Description**: Once a user misses the withdrawal window, `availableWithdrawLimit()` correctly falls to zero, but the stale cooldown record still reduces transferable shares and keeps `_preTransferHook()` reverting with `Cannot transfer shares in cooldown`. The user must spend an extra transaction to clear or overwrite the record even though it is no longer valid for withdrawal.
**Impact**: Users can lose transferability after their cooldown has already expired, creating persistent friction and stale-state lockups; the residual effect is operational denial of transferability rather than direct value theft.
