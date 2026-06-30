# Spawn Manifest

## Breadth Agents
| Row Type | Template | Required? | Agent ID | Focus Area | Expected Output | Status |
|----------|----------|-----------|----------|------------|-----------------|--------|
| AGENT | `SEMI_TRUSTED_ROLES` | YES | B1 | access_control_roles | analysis_access_control_roles.md | COMPLETE |
| AGENT | `TOKEN_FLOW_TRACING` | YES | B2 | token_flow_accounting | analysis_token_flow_accounting.md | COMPLETE |
| AGENT | `STAKING_RECEIPT_TOKENS` | YES | B3 | receipt_token_surfaces | analysis_receipt_token_surfaces.md | COMPLETE |
| AGENT | `ZERO_STATE_RETURN` | YES | B4 | zero_state_transitions | analysis_zero_state_transitions.md | COMPLETE |
| AGENT | `TEMPORAL_PARAMETER_STALENESS + SHARE_ALLOCATION_FAIRNESS` | YES | B5 | temporal_allocation_state | analysis_temporal_allocation_state.md | COMPLETE |
| AGENT | `EVENT_CORRECTNESS` | YES | B6 | event_observability | analysis_event_observability.md | COMPLETE |
| AGENT | `ECONOMIC_DESIGN_AUDIT` | YES | B7 | economic_vault_accounting | analysis_economic_vault_accounting.md | COMPLETE |
| AGENT | `EXTERNAL_PRECONDITION_AUDIT + INTEGRATION_HAZARD_RESEARCH` | YES | B8 | external_yearn_preconditions | analysis_external_yearn_preconditions.md | COMPLETE |

**Gate Check**: All REQUIRED templates have agents? YES

## Skill Bindings
| Agent ID | Binding Type | Skill / Template | Delivery | Mechanical Size Check | Notes |
|----------|--------------|------------------|----------|------------------------|-------|
| B5 | Merge | `TEMPORAL_PARAMETER_STALENESS` + `SHARE_ALLOCATION_FAIRNESS` | Full breadth skill load | `143 + 116 = 259` lines | Applied M1/M3-compatible core-state merge to stay within the complex-tier target count. |
| B7 | Injectable | `VAULT_ACCOUNTING` | Breadth summary only; full methodology deferred to depth state-trace | `97 + 120 = 217` lines | Bound to the economic-design lane because the protocol is a vault-of-vaults with delayed profit realization. |
| B8 | Merge | `EXTERNAL_PRECONDITION_AUDIT` + `INTEGRATION_HAZARD_RESEARCH` | Full breadth external skill + injectable breadth summary | `48 + 188 = 236` lines | Required integration analysis is satisfied through the dedicated Yearn-focused external lane. |

## Required Niche Agents
| Niche Agent | Required? | Expected Output | Status | Reason |
|-------------|-----------|-----------------|--------|--------|
| `EVENT_COMPLETENESS` | YES | analysis_event_completeness.md | QUEUED | Silent local setters and externally impactful emergency dispatchers need a dedicated completeness pass. |
| `SEMANTIC_CONSISTENCY_AUDIT` | YES | analysis_semantic_consistency.md | QUEUED | Multi-contract settle/report/cooldown semantics span controller, hook, tranche, and keeper code paths. |
| `SPEC_COMPLIANCE_AUDIT` | YES | analysis_spec_compliance.md | QUEUED | README and audit docs make concrete operational claims about reserve usage, hook gating, and settlement ordering. |

## Instantiation Notes
- Complexity tier selected: `Complex`, using `8` breadth lanes. Although local source is `1,959` in-scope lines, the audit surface spans Yearn V3 vault semantics, reserve ERC4626 behavior, hook metering, and multiple privileged control planes; `8` lanes keeps required coverage without forcing >300-line skill payloads.
- Required breadth coverage count from `template_recommendations.md`: `10`. Delivered as `8` first-pass breadth outputs by merging two compatible pairs under the documented hierarchy and cap rules.
- Mechanical merge-cap verification:
  - B1: `SEMI_TRUSTED_ROLES` = `245` lines
  - B2: `TOKEN_FLOW_TRACING` = `251` lines
  - B3: `STAKING_RECEIPT_TOKENS` = `220` lines
  - B4: `ZERO_STATE_RETURN` = `158` lines
  - B5: `TEMPORAL_PARAMETER_STALENESS + SHARE_ALLOCATION_FAIRNESS` = `259` lines
  - B6: `EVENT_CORRECTNESS` = `37` lines
  - B7: `ECONOMIC_DESIGN_AUDIT + VAULT_ACCOUNTING` = `217` lines
  - B8: `EXTERNAL_PRECONDITION_AUDIT + INTEGRATION_HAZARD_RESEARCH` = `236` lines
- Missing template-file resolution: `INTEGRATION_HAZARD_RESEARCH` is present as an injectable skill under `~/.codex/plamen/agents/skills/injectable/` and absent from the EVM breadth-template directory. This manifest binds it to B8 instead of inventing a nonexistent standalone breadth template file.
- First-pass breadth output count check: `8` AGENT rows in the machine-read table and `8` expected `analysis_<focus>.md` outputs.
