# Hypotheses

Final chain-phase grouping for Agent 1. Grouping follows root cause, anti-absorption, and max-5-finding rules. Canonical sweep findings are preferred where depth and inventory duplicated the same issue.

| Hypothesis ID | Severity | Root Cause Hypothesis | Constituent Findings | Why Grouped | Verification Priority |
|---|---|---|---|---|---|
| H-01 | High | Settlement writes economically committed tranche value into `pendingExcess` before tranche share-pricing reads that value, so post-settle entrants can buy stale or zero-supply NAV. | VS-001, INV-002, INV-004, INV-19, SGI-1 | Same fix area (`settle`/`realizeExcess`/share-pricing boundary), same exploit path, zero-supply capture is the strongest boundary of the same stale-pricing defect. | High |
| H-02 | Medium | Unsettled main-vault PnL is allocated by the tranche ordering and `excessShareBps` that exist at settlement time rather than when the PnL was earned. | VS-002, INV-009, DEPTH-STATE-2 | Same writer/reader mismatch around delayed settlement and mutable allocation state. | High |
| H-03 | High | Existing tranches keep immutable hook-governance authority outside Authorizer governance handoff. | VS-003, INV-003, DEPTH-STATE-3 | Same fix required: rotate or indirect tranche hook authority through the live Authorizer plane. | High |
| H-04 | High | Tranche-local Yearn management remains a second long-lived admin plane outside central Authorizer control. | INV-006 | Different fix from H-03: local Yearn management and keeper/emergency wiring must be centralized or synchronized; hook-rotation fix alone does not solve it. | Medium |
| H-05 | Medium | Reserve support is counted as backing before reserve redeemability and main-vault redeposit liveness are proven at settlement time. | VS-004, INV-012, INV-013, INV-22, EXT-002 | Same external-liveness root cause; inventory split into two symptoms but fix is one reserve-deliverability enforcement boundary. | High |
| H-06 | Medium | `Keeper.settleAndReport()` makes controller settlement atomic with every tranche report and inherited health check. | VS-005, INV-23, EXT-001 | Same helper-level liveness defect; fix is to decouple settlement from report success or handle failures explicitly. | High |
| H-07 | High | Pre-settlement withdrawals are bounded by main-vault deliverability instead of waterfall coverage priority, letting fast exits outrun seniority during unsettled loss windows. | INV-005 | Distinct exploit path and fix from H-05/H-15. | High |
| H-08 | Low | Cooldown expiry is not mirrored across withdrawal eligibility and transfer-lock enforcement. | VS-006, INV-015, DEPTH-EDGE-2, DEPTH-STATE-5, DT-3 | Same lifecycle mismatch; depth and inventory are duplicates. | Medium |
| H-09 | Low | Shared tranche ingress headroom keys off whole-vault `totalAssets`, including unrelated direct Yearn deposits. | VS-007, INV-018, DT-4 | Same headroom-accounting bug and same fix area in `Hook._vaultDepositLimit`. | Medium |
| H-10 | Low | Cooldown records store share and time fields through narrowing casts without upper-bound enforcement. | BSA-001 | Separate root cause from H-08; fix is parameter/input bounding, not lifecycle reconciliation. | Low |
| H-11 | Medium | Factory deployment stores a performance-fee recipient configuration that is never applied to new tranches. | INV-010 | Standalone deployment/configuration defect. | Medium |
| H-12 | High | Settlement-side eventing omits economically material reserve and tranche state transitions, forcing off-chain reconstruction of reserve absorption and tranche-level pending/unfreeze changes. | INV-001, INV-011 | Same fix area in settlement telemetry; grouping does not obscure the attack path because both are event-surface omissions in the same lifecycle. | Low |
| H-13 | Medium | Emergency wrapper executes privileged Yearn actions without a canonical protocol-level audit trail. | INV-008 | Different component and fix from H-12. | Low |
| H-14 | Medium | Waterfall-priority rewiring from tranche insertion is not fully reconstructible from protocol events. | INV-014 | Separate event-surface defect with a different fix target than H-12/H-13. | Low |
| H-15 | Medium | Controller-level solvency and coverage views expose nominal NAV as if it were executable liquidity. | INV-007 | Separate read-surface semantics issue; fix differs from H-07 because this is a view/interface problem, not a withdrawal-order exploit. | Low |
| H-16 | Low | Factory changes to future deployment defaults are silent in logs. | INV-016 | Separate deployment-traceability issue. | Low |
| H-17 | Low | Cooldown readiness surfaces nominal asset value that still depends on hook and Yearn deliverability. | INV-017 | Separate UX/integration surface from H-08; fix differs because the cooldown lifecycle itself is working as designed. | Low |

## Compound Paths

| Compound Path | Inputs | Result |
|---|---|---|
| C-1 | H-02 -> H-01 | Governance can retune/inject the future recipient tranche before delayed settlement, then a post-settle entrant captures value through stale or zero-supply pricing. |
| C-2 | H-05 -> H-07 | Reserve backing can be overstated or unavailable while pre-settlement redeemers still extract main-vault liquidity ahead of waterfall loss recognition. |
| C-3 | H-03 -> H-09 / H-07 | Stale hook authority can be used to rotate a malicious hook that changes ingress/egress policy after central governance handoff. |
| C-4 | H-06 -> operational delay around H-07 | Batch-helper rollback can leave operators on slower/manual settlement paths, increasing the time window in which unsettled exits outrun intended priority. |

## Grouping Notes

- `INV-002`, `INV-004`, `INV-19`, `SGI-1`, `DT-1`, `DEPTH-STATE-1`, and `DEPTH-EDGE-1` reduce to one pricing boundary. H-01 keeps the canonical sweep plus inventory anchors.
- `INV-012`, `INV-013`, `INV-22`, `DT-2`, `DEPTH-STATE-4`, and `EXT-002` reduce to one reserve-deliverability boundary. H-05 keeps the canonical sweep plus inventory anchors.
- `INV-015`, `DT-3`, `DEPTH-STATE-5`, and `DEPTH-EDGE-2` reduce to one cooldown-expiry mismatch. H-08 keeps the canonical sweep plus representative duplicates.
- SAFE and unresolved dependency rows from chain summaries were not promoted into hypotheses because they either confirmed existing coverage or lacked a live local exploit path.

## Chain Hypotheses

| Chain ID | Target Hypothesis (A) | Enabler Hypothesis (B) | Composition Pattern | Match Strength | Chain Severity | Verification Priority |
|---|---|---|---|---|---|---|
| CH-01 | H-01 | H-02 | Shared-state lifecycle | STRONG | High | 1 |
| CH-02 | H-07 | H-05 | Branch precondition + terminal effect | STRONG | High | 2 |

### Chain Notes

- `CH-01`: `registerTrancheAt()` / `setTrancheExcessShareBps()` can rewrite the future settlement map before `settle()` assigns `pendingExcess`, and the stale value then remains outside tranche mint pricing until `report()` calls `realizeExcess()`. This upgrades H-02 from a fairness-only reassignment issue into the concrete stale-NAV capture path already described by H-01.
- `CH-02`: `backingAssets()` and `trancheCoverage()` count reserve value that may not be executable, while `withdrawFromTranche()` only redeems currently deliverable main-vault liquidity before any loss settlement. That turns H-05's optimistic reserve accounting into a direct amplifier for H-07's seniority-bypass exit race.
