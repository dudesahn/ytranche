# Internal Report Traceability

| Report ID | Internal Hypothesis | Chain | Verification | Agent Sources |
|-----------|---------------------|-------|--------------|---------------|
| H-01 | H-01 | n/a | verify_H-01.md | H-01 |
| H-02 | H-07 | n/a | verify_H-07.md | H-07 |
| H-03 | H-03 | n/a | verify_H-03.md | H-03 |
| H-04 | H-04 | n/a | verify_H-04.md | H-04 |
| H-05 | H-12 | n/a | verify_H-12.md | H-12 |
| M-01 | H-02 | n/a | verify_H-02.md | H-02 |
| M-02 | H-05 | n/a | verify_H-05.md | H-05 |
| M-03 | H-06 | n/a | verify_H-06.md | H-06 |
| M-04 | H-15 | n/a | verify_H-15.md | H-15 |
| M-05 | H-11 | n/a | verify_H-11.md | H-11 |
| M-06 | H-13 | n/a | verify_H-13.md | H-13 |
| M-07 | H-14 | n/a | verify_H-14.md | H-14 |
| L-01 | H-08 | n/a | verify_H-08.md | H-08 |
| L-02 | H-09 | n/a | verify_H-09.md | H-09 |

### Excluded Findings

| Internal ID | Severity | Title | Exclusion Reason |
|-------------|----------|-------|------------------|
| H-10 | Low | Cooldown records store share and time fields through narrowing casts without upper-bound enforcement | APPENDIX_ONLY: low-severity bounds-enforcement hardening item from the blind-spot lane; bounded inputs do not show a separate verifier-backed loss path beyond defensive parameter validation. |
| H-16 | Low | Factory changes to future deployment defaults are silent in logs | APPENDIX_ONLY: true observability issue for future deployments, but it is traceability-only and lower priority than the client-body findings already covering live accounting, authority, and reserve semantics. |
| H-17 | Low | Cooldown readiness surfaces nominal asset value that still depends on hook and Yearn deliverability | APPENDIX_ONLY: true UX/integration warning, but it is weaker client-body material than H-15 and H-08 and does not add a distinct live exploit mechanism. |
