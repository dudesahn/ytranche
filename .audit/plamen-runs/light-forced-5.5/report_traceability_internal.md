# Internal Report Traceability

| Report ID | Internal Hypothesis | Chain | Verification | Agent Sources |
|-----------|---------------------|-------|--------------|---------------|
| H-01 | H-1 | n/a | verify_H-1.md | H-1 |
| M-01 | H-5 | n/a | verify_H-5.md | H-5 |
| M-02 | H-6 | n/a | verify_H-6.md | H-6 |
| M-03 | H-7 | n/a | verify_H-7.md | H-7 |
| M-04 | H-2 | n/a | verify_H-2.md | H-2 |
| M-05 | H-3 | n/a | verify_H-3.md | H-3 |
| M-06 | H-4 | n/a | verify_H-4.md | H-4 |
| M-07 | H-8 | n/a | verify_H-8.md | H-8 |
| M-08 | H-9 | n/a | verify_H-9.md | H-9 |
| M-09 | H-10 | n/a | verify_H-10.md | H-10 |
| L-01 | H-11 | n/a | verify_H-11.md | H-11 |
| L-02 | H-12 | n/a | verify_H-12.md | H-12 |
| L-03 | H-13 | n/a | verify_H-13.md | H-13 |

### Excluded Findings

| Internal ID | Severity | Title | Exclusion Reason |
|-------------|----------|-------|------------------|
| H-14 | High | Keeper/report authority drift can prolong the post-settle pendingExcess stale-NAV/cap window | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-04 and M-02, and the unverified combined chain is deferred for human review. |
| H-15 | High | Pre-settlement vault profit outside tranche NAV becomes post-settlement pendingExcess across adjacent stale windows | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-01 and M-02 without semantic loss. |
| H-16 | Medium | Receiver-controller direct deposits can feed stale pre-settlement profit and post-settle pending-excess states | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; donation-funded source path is retained in L-02 and related stale-profit contexts are retained in M-01 and M-02. |
| Hook bucket direct-call check | Informational | Direct hook calls consume caller-owned buckets only | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as refuted/safe, confirming expected bucket-keying behavior rather than a vulnerability. |
| TF-SAFE-001 | Informational | Hook bucket keying is safe for direct calls | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |
| TF-SAFE-002 | Informational | Reserve draw flag resets atomically on revert | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |
