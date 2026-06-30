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

You are running the **rag_sweep** phase of the Plamen smart-contract audit pipeline.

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

- **`rag_validation.md`** -- exact filename. Write your output to this exact name.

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
   `rag_validation.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `rag_sweep`: rag_validation.md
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
BEGIN STANDALONE V2 PHASE PROMPT (`phase4b5-rag-sweep.md`):
===================================================================

# Phase 4b.5 RAG Validation Sweep Agent

You are the RAG Validation Sweep Agent.
Execute the instructions below directly and stop. Do not spawn subagents.

> **Trigger**: Always, after depth loop exits (Phase 4b DONE) and before
> final confidence scoring.
> **Purpose**: Ensure every finding gets RAG validation as a PIPELINE
> STAGE, not an optional agent tool call.
> **Budget**: 1 agent (not counted against depth budget).
> **Reference (not load-bearing)**: Full scoring context is in
> `~/.codex/plamen/rules/phase4-confidence-scoring.md`. Scoring formulas and
> axis weightings are applied in a separate phase (`final_scoring`) —
> your job is only to produce per-finding RAG scores.

---

## Pre-check: RAG_TOOLS_AVAILABLE flag

Before making any MCP calls, read `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/build_status.md` for `RAG_TOOLS_AVAILABLE`. This flag is set by the recon agent's unified-vuln-db probe (Phase 1).

- If `RAG_TOOLS_AVAILABLE = true` → attempt MCP calls first, fall back to WebSearch on error
- If `RAG_TOOLS_AVAILABLE = false` → skip MCP calls entirely, use WebSearch fallback for every finding
- If the flag is missing (recon probe was skipped) → assume `true` and let the fallback chain handle failures

---

## Your Task

First, create `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/rag_validation.md` with one row for EVERY finding in
`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md`, using `Final RAG Score = 0.3` and
`[RAG: PENDING]` notes. Then enrich that complete floor table as tool/search
results arrive. Never leave the file missing because a tool call is slow.

For EVERY finding in `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md`:
1. Call `validate_hypothesis(hypothesis='{finding title}: {1-line root cause}')`
2. Call `search_solodit_live(keywords='{vulnerability class}', max_results=10)`
3. Record the result

If the inventory has more than 40 findings, prioritize Critical/High/Medium
findings and repeated vulnerability classes first. Findings you cannot enrich
within the phase budget keep the prewritten `0.3` floor row with
`[RAG: NOT_ENRICHED_BUDGET]`. Do not time out trying to enrich every low-priority
row before writing the artifact.

If a tool call fails, record `[RAG: TOOL_ERROR]` for that finding — do NOT silently skip.

---

## Fallback Chain (if MCP tools fail)

If `validate_hypothesis` or `search_solodit_live` fails (API error, schema error, timeout):
1. Try `get_similar_findings(pattern='{finding description}')`
2. If that also fails: try `get_common_vulnerabilities(category='{vulnerability class}')`
3. If ALL MCP tools fail: use WebSearch fallback — search `site:solodit.xyz {vulnerability class} {key term}` for each finding and extract match count + relevance
4. If WebSearch also fails: record `[RAG: ALL_TOOLS_FAILED]` and score = 0.3

**IMPORTANT**: If the FIRST MCP call fails with a schema/API error, assume ALL MCP calls will fail. Switch immediately to WebSearch fallback for remaining findings instead of retrying each one. This prevents N × timeout delays.

**IMPORTANT**: If MCP tools SUCCEED but return 0 supporting examples AND 0 solodit matches for the first 3 findings, treat this as 'empty database' and run WebSearch as a COMPLEMENT for all remaining findings (search `{vulnerability class} {protocol type} audit` and `site:solodit.xyz {key term}`). MCP success with empty results is functionally equivalent to MCP failure for novel protocols.

---

## MCP Timeout Policy

When an MCP tool call returns a timeout error or fails, do NOT retry the same call. Record `[MCP: TIMEOUT]` and skip ALL remaining calls to that provider — switch immediately to fallback. Claude Code's tool timeout is set to 300s (5 min) via `MCP_TOOL_TIMEOUT` in `settings.json` to accommodate ChromaDB cold start. You cannot cancel a pending call — but you control what happens after the error returns.

---

## Output

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/rag_validation.md`:

| Finding ID | validate_hypothesis Score | solodit_live Matches | Final RAG Score | Notes |

Per-finding scoring rules:
- If `validate_hypothesis` returned a numeric score: `Final RAG Score = score / 10`
- If RAG tool failed and WebSearch produced >= 3 relevant matches: `Final RAG Score = 0.6`
- If RAG tool failed and WebSearch produced 1–2 relevant matches: `Final RAG Score = 0.4`
- If all tools failed or returned nothing: `Final RAG Score = 0.3` (floor)

Return: `DONE: {N} findings validated, {E} tool errors, fallback={MCP|WEB|NONE}`

SCOPE: You MAY read `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/build_status.md` and `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md` as read-only inputs. Write ONLY to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/rag_validation.md`. MUST NOT modify inventory, confidence scores, depth outputs, verification artifacts, or report artifacts. Do NOT proceed to final scoring, chain analysis, verification, or report. Return your findings and stop.

