# Spawn Manifest

## Breadth Agents
| Row Type | Template | Required? | Agent ID | Focus Area | Expected Output | Status |
|----------|----------|-----------|----------|------------|-----------------|--------|
| AGENT | SEMI_TRUSTED_ROLES | YES | B1 | access_control | analysis_access_control.md | COMPLETE |
| AGENT | TOKEN_FLOW_TRACING | YES | B2 | token_flow | analysis_token_flow.md | COMPLETE |
| AGENT | MIGRATION_ANALYSIS | YES | B3 | migration | analysis_migration.md | COMPLETE |
| AGENT | STAKING_RECEIPT_TOKENS + EVENT_CORRECTNESS | YES | B4 | receipt_events | analysis_receipt_events.md | COMPLETE |
| AGENT | SHARE_ALLOCATION_FAIRNESS + ZERO_STATE_RETURN | YES | B5 | allocation_zero_state | analysis_allocation_zero_state.md | COMPLETE |
| AGENT | TEMPORAL_PARAMETER_STALENESS + ECONOMIC_DESIGN_AUDIT | YES | B6 | temporal_economic | analysis_temporal_economic.md | COMPLETE |
| AGENT | FLASH_LOAN_INTERACTION | YES | B7 | flash_loan_external | analysis_flash_loan_external.md | COMPLETE |
| AGENT | EXTERNAL_PRECONDITION_AUDIT + INTEGRATION_HAZARD_RESEARCH | YES | B8 | external_dependencies | analysis_external_dependencies.md | COMPLETE |

**Gate Check**: All REQUIRED templates have agents? [YES]

## Required Template Coverage
| Template | Agent ID | Coverage |
|----------|----------|----------|
| SEMI_TRUSTED_ROLES | B1 | Spawned as access-control breadth agent. |
| TOKEN_FLOW_TRACING | B2 | Spawned as token-flow breadth agent. |
| MIGRATION_ANALYSIS | B3 | Spawned as migration breadth agent. |
| STAKING_RECEIPT_TOKENS | B4 | Merged with event correctness; combined EVM skill payload 257 lines. |
| ZERO_STATE_RETURN | B5 | Merged with share allocation fairness; combined EVM skill payload 274 lines. |
| TEMPORAL_PARAMETER_STALENESS | B6 | Merged with economic design audit; combined EVM skill payload 240 lines. |
| EVENT_CORRECTNESS | B4 | Merged with staking receipt tokens; combined EVM skill payload 257 lines. |
| SHARE_ALLOCATION_FAIRNESS | B5 | Merged with zero-state return; combined EVM skill payload 274 lines. |
| FLASH_LOAN_INTERACTION | B7 | Dedicated agent; not merged per phase rule. |
| ECONOMIC_DESIGN_AUDIT | B6 | Merged with temporal parameter staleness; combined EVM skill payload 240 lines. |
| EXTERNAL_PRECONDITION_AUDIT | B8 | Merged with integration hazard research; external-precondition EVM skill payload 48 lines plus integration injectable payload 188 lines. |
| INTEGRATION_HAZARD_RESEARCH | B8 | Required binding manifest row covered through the available injectable skill path; no EVM template file exists at `agents/skills/evm/integration-hazard-research/SKILL.md`. |

## Merge Cap Check
| Agent ID | Skill Files Counted | Combined Lines | Result |
|----------|---------------------|----------------|--------|
| B1 | semi-trusted-roles | 245 | PASS |
| B2 | token-flow-tracing | 251 | PASS |
| B3 | migration-analysis | 277 | PASS |
| B4 | staking-receipt-tokens, event-correctness | 257 | PASS |
| B5 | share-allocation-fairness, zero-state-return | 274 | PASS |
| B6 | temporal-parameter-staleness, economic-design-audit | 240 | PASS |
| B7 | flash-loan-interaction | 215 | PASS |
| B8 | external-precondition-audit, injectable/integration-hazard-research | 236 | PASS |

## Skill Bindings
| Binding Type | Skill | Required? | Bound Agent ID | Delivery | Status |
|--------------|-------|-----------|----------------|----------|--------|
| INJECTABLE | VAULT_ACCOUNTING | YES | B5 | Breadth headers/key questions only; full methodology deferred to relevant depth prompt. | BOUND |
| INJECTABLE | INTEGRATION_HAZARD_RESEARCH | YES | B8 | Breadth headers/key questions only; local dependency analysis only because network/MCP unavailable. | BOUND |

## Spawn Readiness
| Check | Result |
|-------|--------|
| Required standard template rows covered | YES |
| Required injectable skills bound to existing agents | YES |
| Optional `NO` templates omitted from AGENT rows | YES |
| Every AGENT row has unique Agent ID | YES |
| Every expected output matches `analysis_<focus>.md` | YES |
| Number of AGENT rows equals first-pass breadth outputs | YES: 8 |
