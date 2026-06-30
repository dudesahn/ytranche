# Report Coverage Audit

## Raw Candidate Ledger
| Source File | Candidate ID / Label | Severity Signal | Status | Report ID / Refutation / Reason |
|-------------|----------------------|-----------------|--------|---------------------------------|
| verification_queue.md | H-01 | High | PROMOTED | H-01; verified confirmed code trace for junior/equity withdrawal before waterfall settlement externalizing unsettled losses. |
| verification_queue.md | H-02 | High | PROMOTED | H-02; verified confirmed code trace for pendingExcess omitted from share pricing between settle and report, including late/first depositor variants. |
| verification_queue.md | H-03 | Medium | PROMOTED | M-01; contested but retained in body because the zero-old-reserve-share precondition can be re-griefed when governance execution is non-atomic and attacker has old shares. |
| verification_queue.md | H-04 | Medium | PROMOTED | M-02; verified confirmed controller-receiver main-vault deposit path where Yearn shares become settlement backing/profit. |
| verification_queue.md | H-05 | Medium | PROMOTED | M-03; verified confirmed manual unfreeze lacks the recovery/profit condition used by automatic unfreeze. |
| verification_queue.md | H-06 | Medium | PROMOTED | M-04; verified confirmed unallocated positive PnL remains untracked and can be reclassified over repeated settlements. |
| verification_queue.md | H-07 | Medium | PROMOTED | M-05; verified confirmed aggregate cap headroom excludes pendingExcess until report. |
| hypotheses.md | H-08 | Medium | PROMOTED | M-06; medium live authority-lifecycle issue from hypotheses.md with no verifier shard, retained because Medium+ candidates default reportable when not refuted. |
| hypotheses.md | H-09 | Low | APPENDIX_ONLY | Appendix H-09; partial active-bucket reinterpretation preserves branch precondition and operational terminal impact without body promotion. |
| hypotheses.md | H-10 | Low | APPENDIX_ONLY | Appendix H-10; cooldown lifecycle event gap retained; on-chain enforcement intact. |
| hypotheses.md | H-11 | Low | APPENDIX_ONLY | Appendix H-11; cooldown policy staleness retained with management/cancel/restart bounds. |
| hypotheses.md | H-12 | Low | APPENDIX_ONLY | Appendix H-12; factory future-deployment event gap retained as transparency issue. |
| hypotheses.md | H-13 | Low | APPENDIX_ONLY | Appendix H-13; hook bucket event gap retained separately from cooldown events. |
| hypotheses.md | H-14 | Low | APPENDIX_ONLY | Appendix H-14; auto-unfreeze/pending-allocation event gap retained and cross-referenced from CH-3. |
| hypotheses.md | H-15 | Low | APPENDIX_ONLY | Appendix H-15; reserve draw attribution gap retained as accounting observability issue. |
| hypotheses.md | H-16 | Low | APPENDIX_ONLY | Appendix H-16; Yearn withdraw-limit mirror semantic consistency risk retained as dependency-sensitive. |
| hypotheses.md | H-17 | Low | APPENDIX_ONLY | Appendix H-17; EmergencyAdmin local action event gap retained as incident-response observability issue. |
| hypotheses.md | H-18 | Informational | APPENDIX_ONLY | Appendix H-18; external reserve/Yearn assumptions retained without confirmed local exploit. |
| hypotheses.md | CH-1 | High | MERGED | H-02 with cross-reference to M-02; chain source does not add a distinct terminal mechanism beyond direct-deposit-created PnL feeding the H-02 settle/report pricing gap. |
| hypotheses.md | CH-2 | Medium | MERGED | M-05 with cross-reference to M-02; chain source preserves direct-deposit precondition and cap-overrun terminal mechanism. |
| hypotheses.md | CH-3 | Medium | MERGED | Appendix H-14 with cross-reference to M-02; chain source preserves donation-created profit precondition and auto-unfreeze event/lifecycle terminal mechanism. |
| finding_mapping.md | INV-001 | High | PROMOTED | H-01; primary inventory row for withdraw-before-settle waterfall bypass. |
| finding_mapping.md | EDA-1 | High | MERGED | H-01; duplicate source with same debit-before-settle root cause and loss-externalization mechanism. |
| finding_mapping.md | CC-09 | High | MERGED | H-01; duplicate chain condition for same waterfall bypass. |
| finding_mapping.md | A-02 | High | MERGED | H-01; same debit-before-settle path, no distinct terminal mechanism dropped. |
| finding_mapping.md | VS-001 | High | MERGED | H-01; validation sweep issue for same withdraw-before-settle path. |
| finding_mapping.md | INV-002 | High | PROMOTED | H-02; primary inventory row for pendingExcess pricing omission until report. |
| finding_mapping.md | STR-1 | High | MERGED | H-02; same settle/report pricing window. |
| finding_mapping.md | SAF-1 | High | MERGED | H-02; same share-allocation flaw. |
| finding_mapping.md | ZS-1 | High | MERGED | H-02; zero-supply stale pendingExcess capture variant retained in H-02. |
| finding_mapping.md | CC-06 | High | MERGED | H-02; same chain condition. |
| finding_mapping.md | VS-002 | High | MERGED | H-02; validation sweep issue for same path. |
| finding_mapping.md | BSC-002 | High | MERGED | H-02; keeper boundary creates same settlement/report gap. |
| finding_mapping.md | INV-003 | Medium | PROMOTED | M-01; primary reserve-migration dust grief candidate, contested/preconditioned but retained. |
| finding_mapping.md | MIG-1 | Medium | MERGED | M-01; same migration dust grief. |
| finding_mapping.md | STR-3 | Medium | MERGED | M-01; same governance interleaving risk. |
| finding_mapping.md | CC-08 | Medium | MERGED | M-01; same reserve rotation precondition. |
| finding_mapping.md | A-04 | Medium | MERGED | M-01; same reserve-share transfer precondition; draw accounting safe locally. |
| finding_mapping.md | INV-004 | Medium | PROMOTED | M-02; primary controller-receiver main-vault deposit candidate. |
| finding_mapping.md | TF-1 | Medium | MERGED | M-02; same token-flow path. |
| finding_mapping.md | CC-15 | Medium | MERGED | M-02; same chain condition. |
| finding_mapping.md | DEPTH-EXTERNAL-1 | Medium | MERGED | M-02; same external direct-deposit gate issue. |
| finding_mapping.md | BSB-001 | Medium | MERGED | M-02; same guard bypass. |
| finding_mapping.md | BSC-003 | Medium | MERGED | M-02; same authority/reachability path. |
| finding_mapping.md | A-03 | Medium | MERGED | M-02; same Yearn share donation path. |
| finding_mapping.md | INV-005 | Medium | PROMOTED | M-03; primary manual-unfreeze recovery-check candidate. |
| finding_mapping.md | STR-2 | Medium | MERGED | M-03; same role-controlled unfreeze path. |
| finding_mapping.md | CC-07 | Medium | MERGED | M-03; same chain condition. |
| finding_mapping.md | INV-006 | Medium | PROMOTED | M-04; primary unallocated positive PnL recycling candidate. |
| finding_mapping.md | EDA-2 | Medium | MERGED | M-04; same economic-design root. |
| finding_mapping.md | CC-10 | Medium | MERGED | M-04; same chain condition. |
| finding_mapping.md | VS-003 | Medium | MERGED | M-04; validation sweep issue for same path. |
| finding_mapping.md | INV-007 | Medium | PROMOTED | M-05; primary pendingExcess cap-understatement candidate. |
| finding_mapping.md | IHR-1 | Medium | MERGED | M-05; same integration hazard. |
| finding_mapping.md | CC-14 | Medium | MERGED | M-05; same chain condition. |
| finding_mapping.md | SPEC-1 | Medium | MERGED | M-05 and H-02; spec-compliance source appears in both pricing and cap-accounting variants, retained in each relevant root cause. |
| finding_mapping.md | A-08 | Medium | MERGED | M-05; deposit cap/rate-limit safe split includes same cap gap. |
| finding_mapping.md | BSC-001 | Medium | PROMOTED | M-06; immutable hook authority survives Authorizer governance handoff. |
| finding_mapping.md | BSB-002 | Medium | MERGED | M-06; same hook authority drift. |
| finding_mapping.md | INV-008 | Low | APPENDIX_ONLY | Appendix H-09; mutable global rate-limit window reinterprets active buckets. |
| finding_mapping.md | TPS-2 | Low | MERGED | Appendix H-09; same temporal staleness. |
| finding_mapping.md | CC-13 | Low | MERGED | Appendix H-09; same chain condition. |
| finding_mapping.md | INV-009 | Low | APPENDIX_ONLY | Appendix H-10; cooldown consumption silently mutates record. |
| finding_mapping.md | EV-3 | Low | MERGED | Appendix H-10; same cooldown lifecycle event gap. |
| finding_mapping.md | CC-03 | Low | MERGED | Appendix H-10; same chain condition. |
| finding_mapping.md | INV-010 | Low | APPENDIX_ONLY | Appendix H-11; existing cooldowns keep absolute old policy endpoints. |
| finding_mapping.md | TPS-1 | Low | MERGED | Appendix H-11; same temporal staleness. |
| finding_mapping.md | CC-12 | Low | MERGED | Appendix H-11; same chain condition. |
| finding_mapping.md | INV-011 | Low | APPENDIX_ONLY | Appendix H-12; factory future deployment config changes are silent. |
| finding_mapping.md | EV-5 | Low | MERGED | Appendix H-12; same event gap. |
| finding_mapping.md | EVT-1 | Low | MERGED | Appendix H-12 and Appendix H-17; source also appears in EmergencyAdmin aggregate but no distinct branch is dropped. |
| finding_mapping.md | CC-05 | Low | MERGED | Appendix H-12; same chain condition. |
| finding_mapping.md | INV-012 | Low | APPENDIX_ONLY | Appendix H-13; hook bucket consumption/reset lacks events. |
| finding_mapping.md | EV-4 | Low | MERGED | Appendix H-13; same hook event gap. |
| finding_mapping.md | CC-04 | Low | MERGED | Appendix H-13; same chain condition. |
| finding_mapping.md | INV-013 | Low | APPENDIX_ONLY | Appendix H-14; profit settlement silently clears frozen/allocation detail. |
| finding_mapping.md | EV-1 | Low | MERGED | Appendix H-14; same event gap. |
| finding_mapping.md | EVT-2 | Low | MERGED | Appendix H-14 and Appendix H-17; source also appears in EmergencyAdmin aggregate but auto-unfreeze semantics remain under H-14. |
| finding_mapping.md | CC-01 | Low | MERGED | Appendix H-14; same chain condition. |
| finding_mapping.md | INV-014 | Low | APPENDIX_ONLY | Appendix H-15; reserve draw has no event and Settled emits pre-draw PnL. |
| finding_mapping.md | EV-2 | Low | MERGED | Appendix H-15; same reserve event gap. |
| finding_mapping.md | CC-02 | Low | MERGED | Appendix H-15; same chain condition. |
| finding_mapping.md | SC-1 | Low | APPENDIX_ONLY | Appendix H-16; Yearn withdraw-limit mirror can overstate zero-loss withdraw path. |
| finding_mapping.md | INV-18 | Low | APPENDIX_ONLY | Appendix H-17; EmergencyAdmin forwards have no local action event. |
| finding_mapping.md | EVT-3 | Low | MERGED | Appendix H-17; same emergency event gap. |
| finding_mapping.md | INV-021 / VS-005 | Low | APPENDIX_ONLY | Appendix H-10 and Appendix H-13; split finding covers both cooldown and hook bucket event completeness, with both terminal mechanisms preserved. |
| finding_mapping.md | INV-015 | Informational | APPENDIX_ONLY | Appendix H-18; reserve and Yearn behavior remain external deployment assumptions. |
| finding_mapping.md | EPA-1 | Informational | MERGED | Appendix H-18; same reserve external-precondition class. |
| finding_mapping.md | EPA-2 | Informational | MERGED | Appendix H-18; same Yearn external-precondition class. |
| finding_mapping.md | CC-11 | Informational | MERGED | Appendix H-18; same compatibility/dependency class. |
| finding_mapping.md | A-01 | Informational | MERGED | Appendix H-18; asset exact-credit path safe locally, residual token compatibility assumption retained. |
| finding_mapping.md | A-09 | Informational | MERGED | Appendix H-18; withdraw-limit mirror dependency assumption retained. |
| findings_inventory.md | INV-18 | Low | APPENDIX_ONLY | Appendix H-17; depth promotion supplement preserved EmergencyAdmin local-event gap. |
| findings_inventory.md | INV-21 | Low | APPENDIX_ONLY | Appendix H-10 and Appendix H-13; validation sweep promoted catch-all split into concrete event root causes. |
| rag_validation.md | INV-001 through INV-015 | Mixed | DEFERRED | RAG tools unavailable: [RAG: ALL_TOOLS_FAILED] [RAG: TOOL_ERROR]; no external support/contradiction used for promotion decisions. |

## Uncovered Mode-Limited Recommendations
| Source | Recommended Lane | Why Not Run | Risk of Miss |
|--------|------------------|-------------|--------------|
| template_recommendations.md | CALLBACK_RECEIVER_SAFETY | Required niche lane was recommended; no standalone finding artifact for this lane was in bounded report-index inputs. | Potential callback or hook receiver edge cases may be under-covered beyond issues already mapped to H-04, H-13, and H-18. |
| template_recommendations.md | EVENT_COMPLETENESS | Lane appears to have run through niche_event_findings.md and validation_sweep_findings.md promotions; no uncovered mode-limited gap for mapped outputs. | Low residual risk: event candidates are represented by H-10, H-12, H-13, H-14, H-15, H-17, and INV-021. |
| template_recommendations.md | SEMANTIC_CONSISTENCY_AUDIT | Semantic consistency outputs appear through SC-1 and SPEC-1 mappings, but no full raw lane was read in this phase by cost discipline. | Residual Yearn mirror and spec-compliance nuances are represented by H-16 and H-07/H-02. |
| template_recommendations.md | SPEC_COMPLIANCE_AUDIT | Spec-compliance output appears through SPEC-1 mapping, but no raw lane was read in this phase by cost discipline. | Residual doc-claim misses are possible where not promoted into verification_queue/finding_mapping. |

## Promotion Failures Repaired
| Raw Source | Candidate | Action Taken |
|------------|----------|--------------|
| hypotheses.md | H-08 | Added M-06 despite absence from verify_core.md because it is a Medium LIVE hypothesis and was not refuted. |
| hypotheses.md | H-09 through H-18 | Added Appendix A accounting rows so low/info hypotheses are not silently dropped from report traceability. |
| hypotheses.md | CH-1, CH-2, CH-3 | Added cross-reference/coverage ledger rows tying chain candidates to H-02/M-02, M-05/M-02, and Appendix H-14/M-02 without assigning duplicate body IDs. |
| finding_mapping.md | INV-021 / VS-005 | Preserved split mapping into Appendix H-10 and Appendix H-13 so cooldown and hook bucket terminal mechanisms are not collapsed into an ambiguous catch-all. |
