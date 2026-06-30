# Finding Mapping

Each finding from inventory and chain-summary live rows is assigned a terminal status: canonical, absorbed duplicate, standalone hypothesis, or reviewed-but-not-promoted.

| Finding ID | Hypothesis ID | Mapping Status | Notes |
|---|---|---|---|
| INV-001 | H-12 | GROUPED | Reserve-draw telemetry omission grouped with tranche-level settlement telemetry gaps. |
| INV-002 | H-01 | GROUPED | Zero-supply capture is a boundary case of stale/unpriced pending value. |
| INV-003 | H-03 | GROUPED | Inventory anchor for immutable tranche governance after handoff. |
| INV-004 | H-01 | GROUPED | Canonical inventory statement of stale-NAV dilution. |
| INV-005 | H-07 | STANDALONE | Distinct exploit path: withdrawal ordering bypasses intended seniority during unsettled loss windows. |
| INV-006 | H-04 | STANDALONE | Separate admin-plane drift from immutable hook governance. |
| INV-007 | H-15 | STANDALONE | View-surface liquidity semantics issue. |
| INV-008 | H-13 | STANDALONE | Emergency wrapper logging issue. |
| INV-009 | H-02 | GROUPED | Inventory anchor for retroactive unsettled-profit reassignment. |
| INV-010 | H-11 | STANDALONE | Factory fee-recipient dead configuration. |
| INV-011 | H-12 | GROUPED | Same settlement telemetry surface as INV-001. |
| INV-012 | H-05 | GROUPED | Reserve backing counted before executable draw is proven. |
| INV-013 | H-05 | GROUPED | Main-vault pause/shutdown is a branch of the same reserve-deliverability defect. |
| INV-014 | H-14 | STANDALONE | Silent priority rewiring is distinct from other logging issues. |
| INV-015 | H-08 | GROUPED | Canonical inventory statement for cooldown expiry mismatch. |
| INV-016 | H-16 | STANDALONE | Silent future-default changes at factory level. |
| INV-017 | H-17 | STANDALONE | Nominal cooldown-value surface, not the same bug as cooldown expiry mismatch. |
| INV-018 | H-09 | GROUPED | Shared ingress headroom accounting bug. |
| INV-19 | H-01 | ABSORBED_DUPLICATE | Promoted depth supplement duplicate of stale pending-excess pricing. |
| INV-22 | H-05 | ABSORBED_DUPLICATE | Mechanical reserve-deliverability duplicate of INV-012/013. |
| INV-23 | H-06 | GROUPED | Inventory supplement for batch helper rollback. |
| DT-1 | H-01 | ABSORBED_DUPLICATE | Token-flow proof for stale pending-excess pricing. |
| DT-2 | H-05 | ABSORBED_DUPLICATE | Token-flow proof for reserve-deliverability mismatch. |
| DT-3 | H-08 | ABSORBED_DUPLICATE | Token-flow proof for cooldown expiry mismatch. |
| DT-4 | H-09 | ABSORBED_DUPLICATE | Token-flow proof for direct-deposit ingress exhaustion. |
| DEPTH-STATE-1 | H-01 | ABSORBED_DUPLICATE | State-trace confirmation of stale pricing. |
| DEPTH-STATE-2 | H-02 | ABSORBED_DUPLICATE | State-trace confirmation of mutable unsettled-PnL map. |
| DEPTH-STATE-3 | H-03 | ABSORBED_DUPLICATE | State-trace confirmation of stale hook governance. |
| DEPTH-STATE-4 | H-05 | ABSORBED_DUPLICATE | State-trace confirmation of reserve-deliverability gap. |
| DEPTH-STATE-5 | H-08 | ABSORBED_DUPLICATE | State-trace confirmation of cooldown expiry mismatch. |
| DEPTH-EDGE-1 | H-01 | ABSORBED_DUPLICATE | Zero-supply profit capture is the strongest boundary for H-01. |
| DEPTH-EDGE-2 | H-08 | ABSORBED_DUPLICATE | Edge-case confirmation of H-08. |
| C-EDGE-1 | H-01 | ABSORBED_COMPOUND | Combination amplifier, not a separate root cause. |
| EXT-001 | H-06 | ABSORBED_DUPLICATE | External-interaction proof for batch-helper rollback. |
| EXT-002 | H-05 | ABSORBED_DUPLICATE | External-interaction proof for reserve-deliverability gap. |
| VS-001 | H-01 | CANONICAL | Canonical merged statement for stale pending-excess pricing and zero-supply capture. |
| VS-002 | H-02 | CANONICAL | Canonical merged statement for mutable unsettled-profit allocation. |
| VS-003 | H-03 | CANONICAL | Canonical merged statement for immutable tranche hook governance. |
| VS-004 | H-05 | CANONICAL | Canonical merged statement for reserve executable-deliverability mismatch. |
| VS-005 | H-06 | CANONICAL | Canonical merged statement for helper atomicity rollback risk. |
| VS-006 | H-08 | CANONICAL | Canonical merged statement for cooldown expiry mismatch. |
| VS-007 | H-09 | CANONICAL | Canonical merged statement for direct-deposit ingress exhaustion. |
| SGI-1 | H-01 | ABSORBED_DUPLICATE | Semantic-gap duplicate of stale pending-excess pricing. |
| BSA-001 | H-10 | STANDALONE | Live blind-spot finding; not absorbed because the fix is bounds enforcement on narrowing casts. |
| Hook bucket keying candidate | NONE | REVIEWED_NO_LIVE_FINDING | Local caller-keying remained internally consistent; no standalone exploit path beyond dependency drift. |
| Withdraw deliverability candidate | H-15 | REVIEWED_EXISTING_COVERAGE | Covered by controller liquidity-surface semantics; not promoted to a new exploit finding. |
| Cooldown nominal value candidate | H-17 | REVIEWED_EXISTING_COVERAGE | UX/integration warning only. |
| Authority boundary candidate | H-03 | REVIEWED_EXISTING_COVERAGE | Same stale-governance root cause already canonicalized in H-03. |
| Yearn withdraw-limit mirror candidate | NONE | REVIEWED_UNRESOLVED_DEPENDENCY | Upstream semantic-drift risk exists, but local code review did not produce a new live finding. |

## Unmapped SAFE Rows

| Row | Status | Reason |
|---|---|---|
| SAFE-001 | SAFE_NOT_MAPPED | Controller write-site completeness check; no bug produced. |
| SAFE-002 | SAFE_NOT_MAPPED | Reserve sentinel predicates aligned locally. |
| SAFE-003 | SAFE_NOT_MAPPED | Hook bucket metering remained caller-keyed in local paths. |
| SAFE-004 | SAFE_NOT_MAPPED | Cooldown record write sites were complete. |
