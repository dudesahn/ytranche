# Report Coverage Audit

## Raw Candidate Ledger
| Source File | Candidate ID / Label | Severity Signal | Status | Report ID / Refutation / Reason |
|-------------|----------------------|-----------------|--------|---------------------------------|
| `verification_queue.md` | H-1 | High | PROMOTED | H-01. Immutable tranche governance keeps hook authority after Authorizer handoff; source IDs MG-1, CC-09; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-2 | Medium | PROMOTED | M-04. Yearn-local keeper drift can revert batch `settleAndReport()` and roll back settlement; source IDs AC-2, CC-05; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-3 | Medium | PROMOTED | M-05. Factory-local management/keeper/fee-recipient defaults can remain stale after shared-role migration; source IDs MG-2, CC-10; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-4 | Medium | PROMOTED | M-06. Yearn strategy-local management can replace emergency admin and sever shared emergency response; source IDs AC-1, CC-04; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-5 | Medium | PROMOTED | M-01. Pre-settlement Yearn profit is outside tranche NAV, enabling late deposits at stale PPS; source IDs FL-1, CC-06; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-6 | Medium | PROMOTED | M-02. Post-settle `pendingExcess` remains outside NAV and cap metering until tranche `report()`; source IDs AZ-1, AZ-2, EX-2, FL-2, TE-2, TF-1, CC-07; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-7 | Medium | PROMOTED | M-03. Pre-settlement loss path leaves stale face-value withdrawal claims; source IDs TE-1, CC-11; confirmed in `verify_core.md`; mapped depth source notes contested impact details but no judge artifact demotes it. |
| `verification_queue.md` | H-8 | Medium | PROMOTED | M-07. `maxWithdraw()` can report redeem-oriented capacity that standard Yearn `withdraw()` with zero-loss default cannot execute; source IDs EX-1, CC-08; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-9 | Medium | PROMOTED | M-08. Reserve sweep event reports reserve ERC4626 shares in a generic amount field while reserve views use asset units; source IDs RE-1, CC-01; confirmed in `verify_core.md`. |
| `verification_queue.md` | H-10 | Medium | PROMOTED | M-09. Withdraw/redeem burns silently consume cooldown share buckets without a lifecycle event; source IDs RE-2, CC-02; confirmed in `verify_core.md`. |
| `findings_inventory.md` | INV-001 | High | PROMOTED | H-01. Source inventory row for H-1 with root cause and locations preserved. |
| `findings_inventory.md` | INV-002 | Medium | PROMOTED | M-04. Source inventory row for H-2 with automation rollback mechanism preserved. |
| `findings_inventory.md` | INV-003 | Medium | PROMOTED | M-05. Source inventory row for H-3 with factory-local stale-default mechanism preserved. |
| `findings_inventory.md` | INV-004 | Medium | PROMOTED | M-03. Source inventory row for H-7 with stale loss-settlement withdrawal mechanism preserved. |
| `findings_inventory.md` | INV-005 | Medium | PROMOTED | M-09. Source inventory row for H-10 with cooldown-consumption event gap preserved. |
| `findings_inventory.md` | INV-006 | Medium | PROMOTED | M-07. Source inventory row for H-8 with Yearn loss-default mismatch preserved. |
| `findings_inventory.md` | INV-007 | Medium | PROMOTED | M-02. Source inventory row for H-6 with post-settle pending-excess NAV/cap lag preserved. |
| `findings_inventory.md` | INV-008 | Medium | PROMOTED | M-01. Source inventory row for H-5 with pre-settle stale PPS mechanism preserved. |
| `findings_inventory.md` | INV-009 | Medium | PROMOTED | M-08. Source inventory row for H-9 with reserve share/asset event ambiguity preserved. |
| `findings_inventory.md` | INV-010 | Medium | PROMOTED | M-06. Source inventory row for H-4 with emergency-admin severance mechanism preserved. |
| `findings_inventory.md` | INV-011 | Low | PROMOTED | L-02. Source inventory row for H-12 with receiver-controller direct-deposit bypass preserved. |
| `findings_inventory.md` | INV-012 | Low | PROMOTED | L-01. Source inventory row for H-11 with profit-path auto-unfreeze event gap preserved. |
| `finding_mapping.md` | DEPTH-STATE-2 / INV-001 | High | DUPLICATE | H-01. Same immutable-governance hook authority root cause as INV-001; no distinct branch precondition or terminal mechanism dropped. |
| `finding_mapping.md` | DEPTH-EXTERNAL-4 | High/Medium grouping | MERGED | H-01, M-04, M-06. Broad authority-drift summary split into distinct immutable governance, keeper drift, and emergency-admin drift report IDs to preserve different fixes and terminal mechanisms. |
| `finding_mapping.md` | DEPTH-STATE-1 / INV-007 | Medium | DUPLICATE | M-02. Same post-settle pending-excess NAV/cap lag as INV-007. |
| `finding_mapping.md` | DEPTH-EXTERNAL-1 | Medium | DUPLICATE | M-02. Duplicate/refinement of INV-007; no distinct branch precondition or terminal mechanism dropped. |
| `finding_mapping.md` | DEPTH-EXTERNAL-3 | Medium | MERGED | M-03. Same pre-settlement loss/stale-claim path as H-7; contested impact details retained in M-03 verification text. |
| `finding_mapping.md` | DEPTH-EXTERNAL-2 | Medium | DUPLICATE | M-07. Duplicate/refinement of INV-006 Yearn loss-default mismatch. |
| `finding_mapping.md` | DEPTH-STATE-4 / INV-009 | Medium | DUPLICATE | M-08. Same reserve unit ambiguity as INV-009. |
| `finding_mapping.md` | DEPTH-STATE-3 / INV-005 | Medium | DUPLICATE | M-09. Same cooldown-consumption event replay gap as INV-005. |
| `finding_mapping.md` | H-11 / INV-012 | Low | PROMOTED | L-01. Confirmed low event-state divergence not included in verification queue; repaired by assigning report ID. |
| `finding_mapping.md` | H-12 / INV-011 | Low | PROMOTED | L-02. Confirmed low forced-donation/accounting-injection path not included in verification queue; repaired by assigning report ID. |
| `finding_mapping.md` | H-13 / DEPTH-EDGE-1 | Low | PROMOTED | L-03. Confirmed low cooldown truncation edge case not included in verification queue; repaired by assigning report ID. |
| `finding_mapping.md` | Hook bucket direct-call check | N/A | DROP_DESIGN_CONFIRMATION | finding_mapping.md marks direct hook calls as refuted/safe because they consume caller-owned buckets only. |
| `finding_mapping.md` | TF-SAFE-001 | N/A | DROP_DESIGN_CONFIRMATION | finding_mapping.md marks same hook bucket-keying conclusion safe/covered. |
| `finding_mapping.md` | TF-SAFE-002 | N/A | DROP_DESIGN_CONFIRMATION | finding_mapping.md marks reserve draw flag atomic revert behavior safe/covered. |
| `hypotheses.md` | H-14 / CH-1 | High | DEFERRED | APPENDIX_ONLY in report index. Chain candidate linking M-04 and M-02 was not assigned an individual verifier file in light mode; constituent keeper drift and pending-excess mechanisms are promoted separately. |
| `hypotheses.md` | H-15 / CH-2 | High | DEFERRED | APPENDIX_ONLY in report index. Chain candidate linking M-01 and M-02 was not assigned an individual verifier file in light mode; pre-settle and post-settle stale-profit mechanisms remain separate report IDs. |
| `hypotheses.md` | H-16 / CH-3 | Medium | DEFERRED | APPENDIX_ONLY in report index. Donation-funded direct-deposit chain was not assigned an individual verifier file in light mode; source path is promoted as L-02 and stale-profit contexts as M-01/M-02. |
| `dedup_candidate_pairs.md` | INV-004 + INV-007 | Medium | PROMOTED | Separate report IDs M-03 and M-02. Same-file/nearby-line hint rejected because H-7 loss-path stale withdrawal and H-6 profit-path pending-excess lag have different branch preconditions and terminal mechanisms. |
| `dedup_candidate_pairs.md` | INV-006 + INV-011 | Medium/Low | PROMOTED | Separate report IDs M-07 and L-02. Hint rejected because severity tiers and vulnerability classes differ. |
| `depth_edge_case_findings.md` | DEPTH-EDGE-1 | Low | PROMOTED | L-03. Low cooldown `uint128` truncation edge case from finding_mapping/hypotheses; no raw depth reread needed. |
| `depth_external_findings.md` | DEPTH-EXTERNAL-1 | Medium | DUPLICATE | M-02. Duplicate/refinement of post-settle `pendingExcess` lag. |
| `depth_external_findings.md` | DEPTH-EXTERNAL-2 | Medium | DUPLICATE | M-07. Duplicate/refinement of Yearn loss-default `maxWithdraw()` overstatement. |
| `depth_external_findings.md` | DEPTH-EXTERNAL-3 | Medium | MERGED | M-03. Same path as stale pre-settlement loss withdrawal finding; contested impact detail retained. |
| `depth_external_findings.md` | DEPTH-EXTERNAL-4 | High/Medium | MERGED | H-01, M-04, M-06. Authority-drift umbrella split by distinct fixes and terminal mechanisms. |
| `depth_state_trace_findings.md` | DEPTH-STATE-1 / INV-007 | Medium | DUPLICATE | M-02. Same pending-excess NAV/cap lag root cause. |
| `depth_state_trace_findings.md` | DEPTH-STATE-2 / INV-001 | High | DUPLICATE | H-01. Same immutable-governance hook authority root cause. |
| `depth_state_trace_findings.md` | DEPTH-STATE-3 / INV-005 | Medium | DUPLICATE | M-09. Same cooldown consumption event gap. |
| `depth_state_trace_findings.md` | DEPTH-STATE-4 / INV-009 | Medium | DUPLICATE | M-08. Same reserve event unit ambiguity. |
| `depth_token_flow_findings.md` | Token-flow source IDs AZ-1, AZ-2, FL-1, FL-2, TF-1, TF-2 | Medium/Low | PROMOTED | M-01, M-02, L-02. Token-flow sources are retained through finding_mapping and inventory rows without raw reread. |
| `depth_exit.md` | Phase stop/exit artifact | N/A | DROP_NON_SECURITY | Not a candidate finding artifact; no vulnerability label or hypothesis ID to promote. |

## Uncovered Mode-Limited Recommendations
| Source | Recommended Lane | Why Not Run | Risk of Miss |
|--------|------------------|-------------|--------------|
| `template_recommendations.md` | EVENT_COMPLETENESS | Light mode and bounded report-index phase; no separate niche lane artifact present. | Additional event gaps beyond H-9, H-10, and H-11 may remain undiscovered. |
| `template_recommendations.md` | SEMANTIC_CONSISTENCY_AUDIT | Light mode and bounded report-index phase; no separate niche lane artifact present. | Cross-contract semantic mismatches in controller/hook/rate/cap/accounting formulas may remain partially covered only by general breadth/depth. |
| `template_recommendations.md` | SPEC_COMPLIANCE_AUDIT | Light mode and bounded report-index phase; no separate niche lane artifact present. | README/x-ray claim mismatches may remain outside the promoted findings unless caught by existing analysis. |
| `template_recommendations.md` | DIMENSIONAL_ANALYSIS | Light mode and bounded report-index phase; no separate niche lane artifact present. | Additional WAD/BPS/share/assets/time unit mistakes may remain undiscovered. |
| `recon_summary.md` | INTEGRATION_HAZARD_RESEARCH / Yearn local dependency review | External web/MCP unavailable; light mode used local code and dependency semantics only. | Yearn V3 or TokenizedStrategy version-specific behavioral mismatches may remain partially unverified. |

## Promotion Failures Repaired
| Raw Source | Candidate | Action Taken |
|------------|----------|--------------|
| `finding_mapping.md` and `hypotheses.md` | H-11 / INV-012 | Assigned L-01 because it is confirmed Low but absent from `verify_core.md` and `verification_queue.md`. |
| `finding_mapping.md` and `hypotheses.md` | H-12 / INV-011 | Assigned L-02 because it is confirmed Low but absent from `verify_core.md` and `verification_queue.md`. |
| `finding_mapping.md` and `hypotheses.md` | H-13 / DEPTH-EDGE-1 | Assigned L-03 because it is confirmed Low but absent from `verify_core.md` and `verification_queue.md`. |
| `hypotheses.md` | H-14 / CH-1 | Added to Appendix/coverage as DEFERRED mode-limited chain candidate with constituents M-04 and M-02 preserved. |
| `hypotheses.md` | H-15 / CH-2 | Added to Appendix/coverage as DEFERRED mode-limited chain candidate with constituents M-01 and M-02 preserved. |
| `hypotheses.md` | H-16 / CH-3 | Added to Appendix/coverage as DEFERRED mode-limited chain candidate with constituents L-02, M-01, and M-02 preserved. |
