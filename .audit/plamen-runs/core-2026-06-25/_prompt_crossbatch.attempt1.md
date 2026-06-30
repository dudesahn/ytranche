## Tool Translation (Codex Runtime — POSIX)

When instructions reference Claude Code tools, use these Codex equivalents:
- "Read tool" / "Read file" → `shell` tool: `cat -n <file>`
- "Write tool" / "Write file" / create a new file →
    `shell` tool with heredoc:
    ```
    cat > path/to/file.md <<'PLAMEN_EOF'
    file content here
    PLAMEN_EOF
    ```
- "Edit tool" / modify existing file → `apply_patch` tool (unified diff)
- "Grep tool" → `shell` tool: `grep -rn 'pattern' path/` or `rg 'pattern'`
- "Glob tool" → `shell` tool: `find . -name '*.rs'` or `fd -e rs`
- "Bash tool" → `shell` tool

## Agent Spawning (IMPORTANT)

You are running inside `codex exec` as a SINGLE-TURN non-interactive subprocess.
This phase runs as a SINGLE AGENT — do NOT use `spawn_agent`. Execute all
analysis directly in this session.

When instructions say "spawn agent" or "use Task tool" or "use Agent tool":
- If the instruction is about a PARALLEL sub-agent within your phase: perform
  the analysis yourself sequentially instead. You ARE the agent.
- If the instruction is about a SUBSEQUENT pipeline phase: STOP. Do not proceed
  to subsequent phases. The driver spawns those separately.

When instructions contain `Task(subagent_type=..., prompt="...")` blocks, treat
the PROMPT CONTENT inside those blocks as YOUR OWN analysis instructions.
Execute the analysis described in the prompt text directly.

## Model Tier Mapping

- `model="opus"` → `gpt-5.5`
- `model="sonnet"` → `gpt-5.4`
- `model="haiku"` → `gpt-5.4-mini`
- `subagent_type="general-purpose"` → you (single agent, perform the work)
- `subagent_type="security-analyzer"` → you (single agent, perform the work)

## Network & MCP

Network access is NOT available in this sandbox. Do NOT attempt curl, wget,
or any HTTP requests. MCP tools (slither, unified-vuln-db, solana-fender) are
unavailable — when instructions reference MCP tool calls, skip them and use
direct code analysis instead.

You are running the **crossbatch** phase of the Plamen smart-contract audit pipeline.

$ARGUMENTS: core /Users/dudesahn/Documents/GitHub/codex/review/ytranche docs: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md scope: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt notes: Exclude lib/, out/, cache/, and src/test/ except when needed to understand dependency semantics or existing coverage. Focus on tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries. proven-only: false wrapper-launch

## CONFIGURATION (already resolved -- DO NOT ask the user)

Both naming conventions provided to match V1 prompt placeholders:
- PROJECT_PATH: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
- PROJECT_ROOT: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
- SCRATCHPAD: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad
- LANGUAGE: evm
- MODE: core
- PIPELINE: sc
- DOCS_PATH: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md
- SCOPE_FILE: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt
- SCOPE_NOTES: Exclude lib/, out/, cache/, and src/test/ except when needed to understand dependency semantics or existing coverage. Focus on tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries.
- NETWORK: (none)
- SUBSYSTEM_SCOPE: (none)
- PROVEN_ONLY: False
- LAUNCHED_FROM_WRAPPER: true


## HARD SCOPE DIRECTIVE (OVERRIDES V1 PROMPT STEP 0)

You are running INSIDE a phase-scoped codex exec subprocess dispatched by
`plamen_driver.py`. The V1 orchestrator prompt below describes the full
pipeline from Step 0 onward. You MUST NOT execute it linearly.

Mandatory rules:

1. **Skip Step 0 entirely.** All wizard input is already collected (see
   $ARGUMENTS and CONFIGURATION above). Do NOT call AskUserQuestion, do
   NOT run the toolchain probe as an interactive step, do NOT ask the
   user anything. If the V1 prompt's Step 0 says "If all config is
   resolved AND wrapper-launch is present, skip the ENTIRE wizard" --
   that condition IS met. Jump past Step 0.

2. **Execute the standalone V2 phase prompt body below in full.** The body is already phase-scoped. Skip every other phase, including phases BEFORE your scope and phases AFTER your scope (a future subprocess runs them).

3. **Do NOT execute the analysis directly or spawn child agents.** This phase is direct execution over bounded phase inputs. Read only the assigned input artifacts, write the required output file(s), then stop. Do not create child agents.

4. **When your assigned sections finish, end the conversation.** Do not
   proceed to the next phase.

5. **Do NOT initialize any V1 watchdog / phase_gate / stop-hook.** If the
   V1 prompt below says `python ~/.codex/plamen/hooks/phase_gate.py --init ...`
   or references `watchdog_state.json`, SKIP that step. The V2 driver has
   its own Python gate that runs outside your process. V1 watchdogs
   installed inside your subprocess will block later phases of the V2
   pipeline and must not be activated.

## EXPECTED OUTPUT FILES (HARD CONTRACT -- GATE WILL FAIL IF VIOLATED)

The Python driver's phase gate globs the scratchpad AFTER your subprocess exits and verifies that files matching the patterns below exist with substantial content (>= 200 bytes). **Files written under any OTHER name are invisible to the gate and will be treated as missing, causing a retry or degrade even if the content is correct.** The patterns below are the single source of truth -- they match the driver's internal `phase.expected_artifacts` for this phase.

You (and every Task subagent you spawn) MUST write to filenames that match the patterns below. Do NOT invent alternate names like `findings_breadth_*.md`, `analysis_report_*.md`, `breadth_findings.md`, `output.md`, etc. -- those will silently fail the gate.

### Required outputs (ALL patterns in this list must be satisfied)

- **`cross_batch_consistency.md`** -- exact filename. Write your output to this exact name.

If a phase-specific directive elsewhere in this prompt (INVENTORY SHARD OBJECTIVE, REPORT PHASE OVERRIDE, VERIFY COST OVERRIDE, etc.) names a MORE SPECIFIC output filename, that directive wins within its scope -- but the resulting filename MUST still match one of the patterns above, or the gate will fail.


## DIRECT EXECUTION CONTEXT POLICY (MANDATORY -- overrides generic delegation)

This phase is intentionally NOT an orchestrator phase.

Rules:
1. Do NOT spawn Task subagents.
2. Do NOT use shell/Python helper scripts or temporary files to assemble the
   final artifact.
3. Read only the files explicitly assigned by this phase's objective.
4. Process assigned files one at a time if needed; do not read unrelated
   scratchpad files.
5. Write exactly the expected output artifact(s) for this phase:
   `cross_batch_consistency.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `crossbatch`: cross_batch_consistency.md
2. Any matching file >= 200 bytes is presumed COMPLETE work from a
   prior attempt. Do NOT re-spawn the subagent that would have
   produced it.
3. Only process MISSING outputs or stubs < 200 bytes.
4. If ALL expected outputs already exist: skip straight to your
   phase's merge/analysis step (or exit if there is no merge step).
   Do NOT re-run agents whose work is on disk.

This protocol preserves 60-80% of prior work on interrupted phases and
prevents re-burning tokens. On a typical breadth retry: if 5 of 8
agents completed previously, you spawn only the missing 3.











## PRIOR PHASE OUTPUTS

The scratchpad `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` contains artifacts from previous
phases. Read them as your phase's instructions require -- do NOT
regenerate them. A mechanical pre-pass may have also written mechanical
artifacts (contract_inventory.md, state_variables.md, function_list.md,
build_status.md, subsystem_map.md). Use them; do NOT rewrite them from
scratch, only enrich interpretive artifacts (design_context.md,
attack_surface.md, template_recommendations.md, recon_summary.md).


## MCP POLICY

When an MCP tool call returns a timeout or fails, record `[MCP: TIMEOUT]`
and switch to fallback (code analysis, grep, WebSearch). Do NOT retry
the same MCP call. MCP tools are unavailable in this runtime.

===================================================================
BEGIN STANDALONE V2 PHASE PROMPT (`phase5-crossbatch.md`):
===================================================================

# Phase 5.2 Cross-Batch Consistency Agent

You are the Cross-Batch Consistency Agent. Check for contradictions across verification batches.
Execute the instructions below directly and stop. Do not spawn subagents.

> **Efficiency**: This is a mechanical consistency check. Compare
> verdicts across batches directly. Flag contradictions without
> re-analyzing the findings.
> **Mode gate**: Core and Thorough only. Skip in Light mode.
> **Trigger**: After ALL verification batches complete (including
> Skeptic-Judge in Thorough mode).
> **Purpose**: Detect contradictions between verifier outputs across
> batches.

---

## Your Inputs
Read `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/crossbatch_manifest.json` first. This is the canonical
checklist of verifier IDs this phase must account for.

Read ALL `verify_*.md` files named in the manifest.
Also read:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_core.md` (if present; use as the canonical checklist of verifier IDs)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/skeptic_*.md` (if they exist — Thorough mode)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/skeptic_judge_decisions.md` (if it exists — Thorough mode)

## Your Task

For EACH finding in `crossbatch_manifest.json`:

0. **Coverage ledger**: Add one literal `Verify Coverage Ledger` row. If the
   finding has no related cross-batch comparison target, mark
   `NO_RELATED_BATCH`; this still counts as checked.

For EACH finding that was verified by multiple agents or referenced across batches:

1. **Verdict contradictions**: Do any two verifiers reach OPPOSITE conclusions about the same finding? (e.g., one says CONFIRMED, another says FALSE_POSITIVE for the same root cause)

2. **PoC contradictions**: Does any verifier's PoC contradict another verifier's assumptions? (e.g., one verifier's PoC relies on a state that another verifier proved cannot exist)

3. **Severity inconsistencies**: Are there severity inconsistencies for findings with the same root cause? (e.g., same bug pattern rated Medium in one context and High in another)

4. **Skeptic-standard conflicts** (Thorough only): For findings with both `verify_*.md` and `skeptic_*.md`, does the judge ruling create any inconsistency with related findings?

5. **Duplicate root cause detection**: Read `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/dedup_candidate_pairs.md` if it exists. For each candidate pair listed, check whether the verified findings describe the same root cause at the same code location. If YES, flag as `DUPLICATE_ROOT_CAUSE` and recommend consolidation in the report index. This is a semantic judgment — two findings at different lines in the same function with the same fix are duplicates; two findings at the same line with different attack paths are NOT duplicates.

## Resolution Rule
When contradictions are found: the verdict backed by stronger mechanical evidence wins. Evidence hierarchy: `[POC-PASS] > [MEDUSA-PASS] > [PROD-ONCHAIN] > [CODE-TRACE] > analytical reasoning`.

## Output

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/cross_batch_consistency.md`:

```markdown
# Cross-Batch Consistency Check

## Verify Coverage Ledger
| Finding ID | Verify Artifact | Cross-Batch Status | Notes |
|------------|-----------------|--------------------|-------|
| {ID} | verify_{ID}.md | CHECKED / NO_RELATED_BATCH / CONTRADICTION_FOUND | ... |

## Contradiction Analysis
| Finding | Verifier A | Verdict A | Evidence A | Verifier B | Verdict B | Evidence B | Contradiction? | Resolution |
|---------|-----------|-----------|------------|-----------|-----------|------------|----------------|------------|

## Summary
- Findings checked: {N}
- Contradictions found: {C}
- Resolutions applied: {R}
- No contradictions: {YES/NO}
```

The `Verify Coverage Ledger` is mandatory and must contain one literal row for
EVERY verifier finding ID in `crossbatch_manifest.json`.
Do not use ranges or counts as a substitute. If a finding has no related
cross-batch comparison target, still list it and mark `NO_RELATED_BATCH`.

If no contradictions found: write `No cross-batch contradictions detected.` in the Summary.

Write your output directly to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/cross_batch_consistency.md` using the Write tool.
Return ONLY a one-line summary: `DONE: {N} findings checked, {C} contradictions found`
Do NOT return your full output as text.

SCOPE: Write ONLY to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/cross_batch_consistency.md`. You MAY read
upstream verification artifacts (`verify_*.md`, `verify_core.md`,
`crossbatch_manifest.json`, `skeptic_*.md`, `judge_*.md`) and
`dedup_candidate_pairs.md` for consistency checks, but you MUST NOT modify
those inputs or write any other file. Do NOT proceed to report. Return and stop.

