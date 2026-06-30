| Feeder ID | Source File | Severity | Evidence | Analysis_Quality | Composite | Classification | Notes |
|---|---|---:|---:|---:|---:|---|---|
| DT-1 | depth_token_flow_findings.md | High | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct code trace across settle, liveAssets pricing, deposit, and report; 4 depth evidence tags. |
| DT-2 | depth_token_flow_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct code trace of reserve setter, reserveAssets view, settle loss sizing, and draw path; external behavior remains production-unverified. |
| DT-3 | depth_token_flow_findings.md | Low | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct timestamp boundary and transfer-hook trace with code references. |
| DT-4 | depth_token_flow_findings.md | Low | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct hook cap trace and boundary variation for direct main-vault deposit headroom. |
| DEPTH-STATE-1 | depth_state_trace_findings.md | High | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct state trace with multiple boundaries and profit-dilution calculation. |
| DEPTH-STATE-2 | depth_state_trace_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct trace of delayed settlement plus current excess-share/order map; governance precondition remains explicit. |
| DEPTH-STATE-3 | depth_state_trace_findings.md | High | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct authority-boundary trace from Authorizer handoff to immutable tranche GOVERNANCE hook rotation. |
| DEPTH-STATE-4 | depth_state_trace_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct reserve accounting and settlement draw trace with multiple external-liveness boundaries. |
| DEPTH-STATE-5 | depth_state_trace_findings.md | Low | 0.80 | 1.00 | 0.90 | CONFIDENT | Direct cooldown expiry mismatch trace and branch matrix. |
| INV-005 | depth_state_trace_findings.md | High | 0.80 | 0.40 | 0.60 | UNCERTAIN | Confirmed/covered in chain summary but not developed as a standalone depth finding in this feeder; VERIFICATION_NEEDED. |
| INV-006 | depth_state_trace_findings.md | High | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed/covered and supported by DEPTH-STATE-3 authority-plane analysis. |
| INV-010 | depth_state_trace_findings.md | Medium | 0.80 | 0.40 | 0.60 | UNCERTAIN | Confirmed/covered in chain summary with limited depth execution in this feeder; VERIFICATION_NEEDED. |
| INV-018 | depth_state_trace_findings.md | Low | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed/covered and supported by direct cap/headroom analysis. |
| INV-002 | depth_state_trace_findings.md | High | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed/covered and supported by pending-excess/zero-supply state analysis. |
| INV-012/013 | depth_state_trace_findings.md | Medium | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed in DEPTH-STATE-4; combined inventory row preserves original feeder ID. |
| DEPTH-EDGE-1 | depth_edge_case_findings.md | High | 0.80 | 1.00 | 0.90 | CONFIDENT | Concrete zero-supply calculation, boundary testing, trace, and regression reasoning. |
| DEPTH-EDGE-2 | depth_edge_case_findings.md | Low | 0.80 | 1.00 | 0.90 | CONFIDENT | Concrete timestamp boundary calculations and transfer-lock trace. |
| INV-012/013 reserve edge update | depth_edge_case_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Confirmed-inventory reserve edge update includes boundary, variation, trace, and branch matrix. |
| EXT-001 | depth_external_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Live external-interaction finding with trace, boundary, regression evidence, and semantic proof checks. |
| EXT-002 | depth_external_findings.md | Medium | 0.80 | 1.00 | 0.90 | CONFIDENT | Live external-interaction finding with trace, variation, branch matrix, and direct code references. |
| INV-018 | depth_external_findings.md | Low | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed existing in external feeder and supported by direct main-vault cap analysis. |
| INV-015 | depth_external_findings.md | Low | 0.80 | 0.70 | 0.75 | CONFIDENT | Confirmed existing in external feeder and supported by cooldown lifecycle proof checks. |

## Iteration Decision

Core mode uses this scoring artifact only. Do not execute iteration 2 from this process.

Most depth-feeder findings are CONFIDENT based on direct code evidence plus complete boundary/trace analysis. `INV-005` and `INV-010` remain `VERIFICATION_NEEDED` because they were marked confirmed/covered in a feeder output but were not independently expanded with full depth evidence in that same feeder.
