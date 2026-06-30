# Normal Core vs Forced Sonnet/Haiku 5.5

Date: 2026-06-25

## Compared Runs

| Run | Archive | Model routing | Status |
|---|---|---|---|
| Normal Core | `.audit/plamen-runs/core-2026-06-25/` | Core default mixed routing: opus -> gpt-5.5, sonnet -> gpt-5.4, haiku -> gpt-5.4-mini | Complete |
| Forced Core | `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/` | Launched with `PLAMEN_CODEX_SONNET_MODEL=gpt-5.5` and `PLAMEN_CODEX_HAIKU_MODEL=gpt-5.5` | Complete |
| Light Reference | `.audit/plamen-runs/light-forced-5.5/` | Light run with parent sonnet tier forced to gpt-5.5 | Complete |

The forced Core run completed all 42 phases and was archived separately. The normal Core archive remains intact.
The forced assembled report is also preserved at `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/AUDIT_REPORT.md`; the driver also left the timestamped top-level copy `AUDIT_REPORT-20260625-1014.md` and updated root `AUDIT_REPORT.md`.

## Headline Metrics

| Run | Critical | High | Medium | Low | Info | Verified files | Verify aggregate | Phase seconds | Cost |
|---|---:|---:|---:|---:|---:|---:|---|---:|---:|
| Light forced 5.5 | 0 | 1 | 9 | 3 | 0 | 10 | mostly CONFIRMED [CODE-TRACE] wording in report index | 2823 | `$35.8090` |
| Normal Core | 0 | 5 | 7 | 2 | 0 | 12 | all High/Medium rows CONTESTED [CODE-TRACE] | 4501 | `$29.8154` |
| Forced Core | 0 | 2 | 6 | 0 | 0 | 7 | 6 CONFIRMED [CODE-TRACE], 1 CONTESTED [CODE-TRACE] | 4537 | `$47.1825` |

Forced Core cost `$17.3671` more than normal Core while taking about the same phase-duration time. The cost increase is consistent with replacing normal Core's cheaper sonnet/haiku-tier phases with `gpt-5.5` and getting no cache reuse in the ledger.

## Model Routing Evidence

- `_v2_cost_ledger.md` in the forced archive lists every billed phase as `gpt-5.5`.
- `_plamen.log` lists every spawned phase as `model=gpt-5.5`.
- `_stdio_*.log` child-agent warning lines repeatedly show `model=gpt-5.5 personality=pragmatic`.
- A targeted search of `_plamen.log` and `_stdio_*.log` found no actual runtime `model=gpt-5.3` or `model=gpt-5.4` lines.
- Some `_prompt_*.attempt*.md` files still contain boilerplate saying `model="sonnet" -> gpt-5.4` and `model="haiku" -> gpt-5.4-mini`. Treat those prompt lines as stale adapter text for this run, not execution evidence.

## Finding Shape Changes

Forced Core converged on a smaller, more accounting-centered body:

- H-01: junior tranches can withdraw before settlement and bypass the loss waterfall.
- H-02: pending excess excluded from share pricing lets late or first deposits capture settled profit.
- M-01: dust reserve-share transfers can repeatedly block reserve-vault migration.
- M-02: main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit.
- M-03: management can manually unfreeze loss-hit tranches without recovery checks.
- M-04: partial excess-share configurations recycle unallocated profit into recipients.
- M-05: pending excess is excluded from tranche aggregate deposit caps until report.
- M-06: immutable tranche hook authority survives Authorizer governance handoff.

Normal Core kept a broader body, with more authority, reserve, event, keeper, and cooldown issues in the main report. Forced Core moved many of those themes into Appendix A or merged them into fewer body findings.

## Verification Caveats

- Forced Core still did not produce executable PoCs. Every `verify_H-*.md` file says:
  - `PoC Required: NO`
  - `PoC Class: structural`
  - `Attempted: NO`
  - `PoC Not Attempted Because: STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION`
- Forced Core's aggregate was less harsh than normal Core:
  - H-01, H-02, H-04, H-05, H-06, H-07: `CONFIRMED [CODE-TRACE]`
  - H-03: `CONTESTED [CODE-TRACE]`
- One forced Core report finding needs special human review:
  - M-06 / H-08 appears in `report_index.md` as `UNVERIFIED: LIVE in hypotheses.md; no verifier shard present`.
  - `report_coverage.md` says it was promoted because Medium+ live hypotheses default reportable when not refuted.
  - This is useful signal, but it is not apples-to-apples with verifier-backed findings.

## Operational Lessons

- Archive before rerunning. This comparison is clean because normal Core stayed at `.audit/plamen-runs/core-2026-06-25/` and forced Core was moved to `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/`.
- Forced Core still hit the child-model-resolution hiccup once during recon:
  - `spawn_agent could not resolve the child model for service tier validation`
  - A retry succeeded, and child runtime logs then showed `gpt-5.5`.
- Recon took 16:31 because it detected and replaced pre-pass placeholder artifacts before passing the handoff gate.
- Instantiate attempt 1 failed its gate because 17 spawned-agent rows mapped to only 7 unique output files. Attempt 2 fixed the manifest and breadth proceeded with 10 unique `analysis_*.md` files.
- Depth was the dominant runtime and cost center:
  - 1095 seconds
  - `$14.3660`
  - multiple primary, blind-spot, validation, niche, and confidence-scoring agents
- For future model-sensitivity runs, keep the prompt boilerplate caveat in mind: execution logs and cost ledger are better evidence of actual model routing than the embedded role-map prose in `_prompt_*.md`.

## Interpretation

Forced Core is useful as a model-sensitivity run, not as a replacement for normal Core. It found fewer main-body issues, made different severity/consolidation choices, and cost substantially more while taking roughly the same time. The most actionable overlap across runs remains the settlement/waterfall/pending-excess accounting cluster; authority and observability findings are more sensitive to routing and report-stage consolidation.
