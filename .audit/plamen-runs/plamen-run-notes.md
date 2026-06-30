# Plamen Run Notes

Repo-local notes for running Plamen from Codex on `ytranche`. Keep this file
outside `.scratchpad/` so each active Plamen run can be archived or replaced
without losing the operational lessons from earlier runs.

## Shared Setup

- Use the repo-local Python 3.12 venv:
  - `.audit/plamen-py312-venv/`
- Keep `vyper==0.3.10` on PATH for Yearn V3 FFI/Foundry compatibility.
- Launch with the known-good PATH including:
  - venv bin
  - bundled Node
  - existing `npx`
  - Codex app resources
  - Foundry
- Request sandbox escalation up front because Plamen/Codex needs network, auth, and cache access outside the workspace sandbox.
- Do not kill quiet phases too early. Plamen phases can be quiet while Codex subagents are still running.
- Watch both terminal output and:
  - `.scratchpad/_plamen.log`
  - `.scratchpad/_v2_checkpoint.json`
  - phase stdio logs such as `.scratchpad/_stdio_breadth.attempt1.log`
- `opengrep` is still missing. The run can complete without it, but the prepass logs `SKIPPED:opengrep not found`.
- Foundry can crash inside the macOS sandbox on `system_configuration::dynamic_store`; rerun Foundry outside the sandbox when that happens.

## Scratchpad Layout

- Plamen writes active run artifacts to `.scratchpad/`.
- Archive `.scratchpad/` before starting another run.
- Current archived Light run:
  - `.audit/plamen-runs/light-forced-5.5/`
- Current active Core run:
  - none
- Current archived Core run:
  - `.audit/plamen-runs/core-2026-06-25/`
- Current archived Core forced sonnet/haiku 5.5 run:
  - `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/`
- Before starting any future Plamen run, confirm `.scratchpad/` is absent or intentionally fresh.

## Light Run Notes

- The completed Light run was launched with `PLAMEN_CODEX_SONNET_MODEL=gpt-5.5`.
- That forced the Plamen driver parent phases to resolve Light's sonnet-tier phases to `gpt-5.5`.
- It did not prove that every child/subagent model call used `gpt-5.5`; some child logs still showed `model=gpt-5.4 personality=pragmatic`.
- Do not describe the Light run as "all 5.5". More accurate label:
  - `light-forced-5.5-parent-phases`
- Light skipped Core-only methodology such as semantic invariants, RAG sweep, crossbatch, and Core depth extras.
- Light verified Critical/High/Medium findings, but Low findings should be treated as code-trace candidates unless separately verified.
- If `.scratchpad/config.json` goes missing after an interrupted run, it can be reconstructed from `.scratchpad/_v2_checkpoint.json`.
- The first Light run taught that quiet Codex phases can still be working; avoid early termination unless logs/checkpoints stop moving for a long time.
- Light is useful as a cheap first comparison pass, but do not use it as a substitute for Core when the question is audit-shaped coverage.
- When archiving a Light run that used a model override, include the override in the archive label or notes so later comparisons do not accidentally treat it as default Light behavior.

## Core Run Notes

- Do not force `PLAMEN_CODEX_SONNET_MODEL=gpt-5.5` for Core if the goal is to test normal Core behavior.
- Core intentionally uses mixed model tiers:
  - `sonnet` -> `gpt-5.4`
  - `haiku` -> `gpt-5.4-mini`
  - `opus` -> `gpt-5.5`
- The important Core improvement is not "all 5.5"; it is the added methodology and the opus-tier adaptive depth phase.
- Core recon took about 11 minutes and spawned four recon workers.
- Core instantiate produced an 8-lane breadth manifest for this repo.
- Breadth initially hit repeated child-agent spawn errors:
  - `spawn_agent could not resolve the child model for service tier validation`
- A trivial test child agent succeeded, and later real breadth artifacts started landing, so this appears to be a Plamen/Codex adapter/model-metadata issue rather than a repo issue.
- Next Core run should watch breadth closely for this exact error and confirm whether all expected `analysis_*.md` files land before assuming failure.
- In this run, breadth recovered and passed after producing all 8 expected analysis files.
- Some breadth files briefly appeared as tiny header-only placeholders before the child agents completed. Do not judge the phase by early file existence alone; check final file sizes and wait for the driver gate.
- Core depth started on `gpt-5.5` as expected.
- A depth subprocess attempted GNU `find -printf`, which macOS does not support. It appeared non-fatal at observation time, but future Core/Thorough runs should watch for this portability issue.
- Core depth first spawned the four expected primary lanes:
  - token flow
  - state trace
  - edge case
  - external
- In this run all four first-batch depth output files eventually landed; `depth_external_findings.md` lagged the others but was not stuck.
- After the first four lanes, Core spawned a second depth batch including scanners, validation sweep, confidence scoring, and a semantic-gap investigator. This is part of why Core takes much longer than Light.
- Later Core phases used `gpt-5.4` for `chain`, `chain_agent2`, verification shards, crossbatch, and report writing; this is expected under normal Core sonnet-tier routing.
- Core verification queue filenames can still be `verify_H-*.md` even for findings that report as Medium. Do not glob only for `verify_M-*` when checking Medium verification output.
- Core skipped Low verification in normal Core mode. Low report entries should be treated as unverified/hypothesis-only unless a later Thorough run or manual verification covers them.
- The mechanical `verify_core.md` aggregate marked every verified High/Medium row as `CONTESTED [CODE-TRACE]` because no executable PoCs were run. This is stricter than the Light report index wording, which used `CONFIRMED [CODE-TRACE]`.
- `report_index` initially created empty `report_index.md` / `report_coverage.md` stubs, then rebuilt them. Wait for nonzero file sizes and the driver gate before judging report failure.
- One report-index subprocess command had a bad macOS `sed` substitution, then recovered with simpler commands. Treat it as a harmless portability hiccup unless it repeats and blocks the phase.
- `report_body_writer_medium` deleted its empty stub before rewriting the final report. If observed mid-phase, do not recreate that file manually; wait for the body writer and driver gate.
- The completed Core run archived cleanly at `.audit/plamen-runs/core-2026-06-25/`.
- Core final counts: 0 Critical, 5 High, 7 Medium, 2 Low, 0 Informational.
- Core cost ledger sum: `$29.8154` across 4501 phase-duration seconds. The prior Light forced-5.5 parent-phase run cost `$35.8090` across 2823 phase-duration seconds.
- Core was slower but cheaper in this run because it preserved mixed model routing instead of forcing every parent phase to `gpt-5.5`.
- The comparison artifact is `.audit/plamen-runs/light-vs-core-comparison-2026-06-25.md`.

## Core Forced Sonnet/Haiku 5.5 Run Notes

- The completed forced Core run is archived at `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/`.
- Its assembled report is preserved at `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/AUDIT_REPORT.md`.
- The driver also wrote top-level `AUDIT_REPORT-20260625-1014.md` and updated root `AUDIT_REPORT.md`; prefer the archived copy when comparing historical runs.
- It was launched with both:
  - `PLAMEN_CODEX_SONNET_MODEL=gpt-5.5`
  - `PLAMEN_CODEX_HAIKU_MODEL=gpt-5.5`
- The normal Core archive remained separate at `.audit/plamen-runs/core-2026-06-25/`.
- The forced run completed all 42 phases.
- `_v2_cost_ledger.md` and `_plamen.log` show every billed/spawned phase using `gpt-5.5`.
- A targeted search of runtime logs found no actual `model=gpt-5.3` or `model=gpt-5.4` lines.
- Some `_prompt_*.attempt*.md` files still contain stale role-map prose saying sonnet maps to `gpt-5.4` and haiku maps to `gpt-5.4-mini`. For forced runs, use `_plamen.log`, `_v2_cost_ledger.md`, and `_stdio_*.log` runtime lines as the routing evidence, not that prompt boilerplate.
- Recon still hit the child-model-resolution hiccup once:
  - `spawn_agent could not resolve the child model for service tier validation`
- The recon retry path succeeded and child runtime warnings then showed `model=gpt-5.5 personality=pragmatic`.
- Recon took 16:31 because it replaced pre-pass placeholder artifacts before passing the handoff gate.
- Instantiate attempt 1 failed its gate because 17 spawned-agent rows mapped to only 7 unique output files. Attempt 2 repaired the manifest and breadth completed with 10 unique `analysis_*.md` files.
- Forced Core final counts: 0 Critical, 2 High, 6 Medium, 0 Low, 0 Informational.
- Forced Core cost ledger sum: `$47.1825` across 4537 phase-duration seconds.
- Forced Core was much more expensive than normal Core (`$29.8154`) while taking about the same phase-duration time, because normal Core preserved mixed model routing.
- Forced Core verification produced 7 `verify_H-*.md` files. Every verifier file still classified the PoC class as `structural` and did not attempt executable PoCs.
- Forced Core aggregate result:
  - H-01, H-02, H-04, H-05, H-06, H-07: `CONFIRMED [CODE-TRACE]`
  - H-03: `CONTESTED [CODE-TRACE]`
- Forced Core report caveat: M-06 / H-08 was promoted as a Medium live hypothesis without a verifier shard. `report_coverage.md` explains it was retained because Medium+ live hypotheses default reportable when not refuted. Treat this as useful signal, not verifier-backed proof.
- The normal-vs-forced comparison artifact is `.audit/plamen-runs/core-normal-vs-core-forced-sonnet-haiku-5.5-2026-06-25.md`.
- The three-run efficiency and stage-timing artifact is `.audit/plamen-runs/plamen-efficiency-and-stage-timings-2026-06-25.md`.
- The qualitative forced-vs-normal report-quality artifact is `.audit/plamen-runs/plamen-report-quality-forced-vs-normal-core-2026-06-25.md`.

## Thorough Run Notes

- No Thorough run has been completed on this checkout yet.
- Do not assume Thorough means "all gpt-5.5"; based on Plamen mode semantics, the difference is broader methodology and additional verification/rescan behavior, not simply model selection.
- Expect longer runtime than Core because Thorough adds more re-scan, per-contract, depth-loop, and lower-severity verification work.
- If/when a Thorough run is attempted, archive the active Core run first and record the exact driver banner, phase count, model mapping, and any adapter/model-resolution errors here.
