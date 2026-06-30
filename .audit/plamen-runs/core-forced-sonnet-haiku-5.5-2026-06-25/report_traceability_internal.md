# Internal Report Traceability

| Report ID | Internal Hypothesis | Chain | Verification | Agent Sources |
|-----------|---------------------|-------|--------------|---------------|
| H-01 | H-01 | n/a | verify_H-01.md | H-01 |
| H-02 | H-02 | n/a | verify_H-02.md | H-02 |
| M-01 | H-03 | n/a | verify_H-03.md | H-03 |
| M-02 | H-04 | n/a | verify_H-04.md | H-04 |
| M-03 | H-05 | n/a | verify_H-05.md | H-05 |
| M-04 | H-06 | n/a | verify_H-06.md | H-06 |
| M-05 | H-07 | n/a | verify_H-07.md | H-07 |
| M-06 | H-08 | n/a | verify_H-08.md | H-08 |

### Excluded Findings

| Internal ID | Severity | Title | Exclusion Reason |
|-------------|----------|-------|------------------|
| H-09 | Low | Changing the global rate-limit window reinterprets active hook buckets | APPENDIX_ONLY: partial operational capacity/policy-staleness issue; no direct bypass of current on-chain bucket enforcement. |
| H-10 | Low | Cooldown withdrawals mutate cooldown records without update or cancel events | APPENDIX_ONLY: confirmed event-derived UX/monitoring stale-state issue; on-chain cooldown enforcement remains intact. |
| H-11 | Low | Existing cooldowns keep stale duration and window policy after management changes | APPENDIX_ONLY: partial policy-staleness issue bounded by trusted management, max cooldown, and cancel/restart ability. |
| H-12 | Low | Factory future-deployment authority and config changes are silent | APPENDIX_ONLY: privileged future-deployment observability issue; no direct user fund-loss or privilege-escalation path. |
| H-13 | Low | Hook rolling bucket consumption is not emitted | APPENDIX_ONLY: confirmed rate-limit monitoring/UX stale-state issue; on-chain bucket enforcement remains intact. |
| H-14 | Low | Profitable settlement clears frozen flags without an unfreeze event | APPENDIX_ONLY: operational observability gap for auto-unfreeze and pending-excess allocation; no direct exploit path independent of settlement accounting findings. |
| H-15 | Low | Reserve draw during loss settlement is silent while Settled(pnl) reports pre-draw PnL | APPENDIX_ONLY: accounting/monitoring attribution issue; settlement loss handling remains locally enforced. |
| H-16 | Low | Yearn withdraw-limit mirror can overstate zero-loss withdraw path | APPENDIX_ONLY: dependency-version-sensitive semantic consistency risk; no confirmed local exploit path in verifier aggregate. |
| H-17 | Low | EmergencyAdmin privileged forwards have no local action events | APPENDIX_ONLY: incident-response observability issue requiring target-log monitoring; emergency calls are privileged. |
| H-18 | Informational | Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit | APPENDIX_ONLY: integration-assumption note; local code review did not confirm silent theft or accounting bypass by itself. |
| INV-021 | Low | Cooldown and hook bucket state mutations are not event-complete | APPENDIX_ONLY: split across H-10 and H-13 so both cooldown lifecycle and hook bucket terminal mechanisms are retained. |
