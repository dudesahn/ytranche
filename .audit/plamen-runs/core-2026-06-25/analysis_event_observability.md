# Breadth Phase B6 - Event Observability

[EV-1] Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority
- Severity: Medium
- Location: `src/TrancheController.sol:181-213`
- Why it matters: `registerTrancheAt()` does more than add a new tranche. The loop at lines 206-211 shifts every existing tranche at or after `_index` one rung more junior, which directly changes loss absorption order, coverage ordering, and future excess distribution precedence. However, the contract emits only a single `TrancheRegistered(_tranche, _index, ...)` event for the newcomer at line 213.
- Observability gap: No event is emitted for the shifted incumbents, and there is no post-operation snapshot of `tranchesByPriority`. An indexer that consumes logs only cannot tell which previously registered tranches changed priority, even though those reordered priorities are economically material.
- Impact: Off-chain risk systems can misprice seniority, reserve coverage, and junior-first loss routing after governance inserts a tranche into the middle of the waterfall. Historical replay from events alone is insufficient.
- Recommendation: Emit an explicit priority-change event for every tranche whose index changes, or emit one canonical event carrying the full ordered tranche list after any insertion.

[EV-2] Profit settlements silently unfreeze tranches and silently assign pending excess per tranche
- Severity: Medium
- Location: `src/TrancheController.sol:482-518`, `src/TrancheController.sol:447-457`
- Why it matters: In the profitable path, `settle()` clears `tranche.frozen` at lines 505-508 and credits each tranche's `pendingExcess` at lines 510-514, but it emits only the aggregate `Settled(int256 pnl)` event at line 562. There is no `TrancheFrozenSet(..., false)` emission in this path, unlike manual `unfreeze()` at lines 256-263, and there is no event for per-tranche pending-excess assignment.
- Observability gap: Until each tranche later calls `realizeExcess()`, the only first-party settlement log is a single system-wide PnL number. Log consumers cannot determine which frozen tranches resumed accrual, which tranches received how much pending excess, or whether some profit remained undistributed because total `excessShareBps` is below `MAX_BPS`.
- Impact: This creates a blind window exactly across the `settle()` -> `report()` boundary highlighted in the audit scope. Monitoring cannot reconstruct tranche-level reserve coverage recovery, target-accrual reactivation, or pending profit inventory from events alone.
- Recommendation: Emit tranche-granular settlement outcome events on the profit path, including at minimum tranche address, unfreeze status change, and pending-excess delta.

[EV-3] Automatic reserve consumption during loss settlement is not emitted anywhere
- Severity: High
- Location: `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`
- Why it matters: The loss path may pull assets out of the reserve vault and redeposit them into the main vault before tranche losses are applied. This is the protocol's first-loss backstop, so reserve depletion is economically critical. Yet `_drawReserveToMain()` performs the reserve redeem and main-vault redeposit with no controller event describing requested reserve support, redeemed shares, or received assets.
- Observability gap: The controller emits `ReserveFunded` for manual top-ups and `ReserveSwept` for governance withdrawals, but it emits nothing for automatic reserve draws during `settle()`. `Settled(pnl)` alone does not reveal how much loss was covered by reserve versus pushed into tranche claims.
- Impact: Off-chain accounting cannot reconstruct reserve runway, settlement-time loss absorption source, or whether a tranche loss occurred only after partial reserve exhaustion without reading storage and external vault logs together.
- Recommendation: Emit a dedicated reserve-draw event carrying requested assets, redeemed shares, and actual assets received/deposited into the main vault.

[EV-4] Emergency operations are executed through a silent wrapper with no first-party action logs
- Severity: Medium
- Location: `src/periphery/EmergencyAdmin.sol:34-58`
- Why it matters: `pauseVault`, `shutdownVault`, `shutdownStrategy`, `emergencyWithdraw`, and `zeroMaxDebtForStrategy` can all trigger emergency or shutdown behavior on arbitrary vault/strategy targets passed by the caller. These are among the most operationally sensitive actions in the system.
- Observability gap: `EmergencyAdmin` emits no events at all. Even if some downstream Yearn targets emit their own logs, this wrapper does not produce a canonical protocol-side record of which emergency action was invoked, against which target, and with what amount/strategy parameters. Because the contract accepts arbitrary target addresses, relying on heterogeneous downstream events weakens monitoring and incident response.
- Impact: Protocol-specific alerting cannot reliably track emergency interventions from a single event surface, and correlating intent across target-specific logs becomes brittle during incidents.
- Recommendation: Emit one event per emergency action with caller, target, and amount/strategy details.

[EV-5] Factory deployment configuration changes for future tranches are silent at the factory layer
- Severity: Low
- Location: `src/TrancheFactory.sol:89-95`
- Why it matters: `setAddresses()` updates `management`, `performanceFeeRecipient`, and `keeper` for all future deployments. Those values affect who can manage newly created tranche strategies and who receives strategy fees.
- Observability gap: The function mutates all three factory defaults without emitting any factory event. The deploy events at lines 60 and 83-85 show the hook/governance/controller used for a specific deployment, but they do not include the current `management`, `keeper`, or `performanceFeeRecipient` defaults that were silently changed beforehand.
- Impact: Observers cannot audit the effective deployment configuration timeline from factory logs alone, which weakens canonicality checks for permissionless deployments and makes it harder to explain why two otherwise similar factory-created tranches came out with different operator settings.
- Recommendation: Emit a factory-config-updated event containing old/new management, keeper, and performance-fee-recipient values.
