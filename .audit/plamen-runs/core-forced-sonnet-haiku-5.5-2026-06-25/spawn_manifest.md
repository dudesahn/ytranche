# Spawn Manifest

## Breadth Agents

| Row Type | Template | Required? | Agent ID | Focus Area | Expected Output | Status |
|----------|----------|-----------|----------|------------|-----------------|--------|
| AGENT | SEMI_TRUSTED_ROLES | YES | B1 | semi_trusted_roles | analysis_semi_trusted_roles.md | COMPLETE |
| AGENT | TOKEN_FLOW_TRACING | YES | B2 | token_flow_tracing | analysis_token_flow_tracing.md | COMPLETE |
| AGENT | MIGRATION_ANALYSIS | YES | B3 | migration_analysis | analysis_migration_analysis.md | COMPLETE |
| AGENT | ZERO_STATE_RETURN | YES | B4 | zero_state_return | analysis_zero_state_return.md | COMPLETE |
| AGENT | TEMPORAL_PARAMETER_STALENESS | YES | B5 | temporal_parameter_staleness | analysis_temporal_parameter_staleness.md | COMPLETE |
| AGENT | EVENT_CORRECTNESS | YES | B6 | event_correctness | analysis_event_correctness.md | COMPLETE |
| AGENT | SHARE_ALLOCATION_FAIRNESS | YES | B7 | share_allocation_fairness | analysis_share_allocation_fairness.md | COMPLETE |
| AGENT | ECONOMIC_DESIGN_AUDIT | YES | B8 | economic_design_audit | analysis_economic_design_audit.md | COMPLETE |
| AGENT | EXTERNAL_PRECONDITION_AUDIT | YES | B9 | external_precondition_audit | analysis_external_precondition_audit.md | COMPLETE |
| AGENT | INTEGRATION_HAZARD_RESEARCH | YES | B10 | integration_hazard_research | analysis_integration_hazard_research.md | COMPLETE |

**Gate Check**: All REQUIRED templates have agents? YES

## Skill Bindings

| Binding Type | Skill | Bound To | Delivery | Notes |
|--------------|-------|----------|----------|-------|
| TEMPLATE | SEMI_TRUSTED_ROLES | B1 semi_trusted_roles | Full EVM skill | 245 lines; under 300-line breadth cap. |
| TEMPLATE | TOKEN_FLOW_TRACING | B2 token_flow_tracing | Full EVM skill | 251 lines; under 300-line breadth cap. |
| TEMPLATE | MIGRATION_ANALYSIS | B3 migration_analysis | Full EVM skill | 277 lines; under 300-line breadth cap. |
| TEMPLATE | ZERO_STATE_RETURN | B4 zero_state_return | Full EVM skill | 158 lines; under 300-line breadth cap. |
| TEMPLATE | TEMPORAL_PARAMETER_STALENESS | B5 temporal_parameter_staleness | Full EVM skill | 143 lines; under 300-line breadth cap. |
| TEMPLATE | EVENT_CORRECTNESS | B6 event_correctness | Full EVM skill | 37 lines; under 300-line breadth cap. |
| TEMPLATE | SHARE_ALLOCATION_FAIRNESS | B7 share_allocation_fairness | Full EVM skill | 116 lines; under 300-line breadth cap. |
| TEMPLATE | ECONOMIC_DESIGN_AUDIT | B8 economic_design_audit | Full EVM skill | 97 lines; under 300-line breadth cap. |
| TEMPLATE | EXTERNAL_PRECONDITION_AUDIT | B9 external_precondition_audit | Full EVM skill | 48 lines; under 300-line breadth cap. |
| TEMPLATE | INTEGRATION_HAZARD_RESEARCH | B10 integration_hazard_research | Injectable skill source | EVM template file not present; injectable source is 188 lines and is under 300-line breadth cap. |
| INJECTABLE | VAULT_ACCOUNTING | B8 economic_design_audit | Breadth summary only | Append section headers and key questions only, per append-only injectable delivery. |
| INJECTABLE | INTEGRATION_HAZARD_RESEARCH | B10 integration_hazard_research | Breadth summary only | Also independently required as a breadth row because the binding manifest marks the template required. |

## Deferred Non-Breadth Bindings

| Binding Type | Name | Required? | Phase | Notes |
|--------------|------|-----------|-------|-------|
| NICHE | EVENT_COMPLETENESS | YES | Phase 4b | Not a first-pass breadth AGENT row; driver should instantiate later. |
| NICHE | SEMANTIC_CONSISTENCY_AUDIT | YES | Phase 4b | Not a first-pass breadth AGENT row; driver should instantiate later. |
| NICHE | CALLBACK_RECEIVER_SAFETY | YES | Phase 4b | Not a first-pass breadth AGENT row; driver should instantiate later. |
| NICHE | SPEC_COMPLIANCE_AUDIT | YES | Phase 4b | Not a first-pass breadth AGENT row; driver should instantiate later. |

## Spawn Verification

- Required first-pass breadth templates in binding manifest: 10
- Spawned AGENT rows in breadth table: 10
- Unique first-pass breadth outputs: 10
- Output filename contract: every AGENT row uses `analysis_<focus>.md`
- Excluded from AGENT table: verifier, rescan, per-contract, merged, inventory, depth, chain, verification, and report artifacts
