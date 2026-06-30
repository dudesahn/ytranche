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

You are running the **chain** phase of the Plamen smart-contract audit pipeline.

$ARGUMENTS: light /Users/dudesahn/Documents/GitHub/codex/review/ytranche docs: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md scope: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt notes: Exclude lib/, out/, cache/, and src/test/ except when needed to understand dependency semantics or existing coverage. Focus on tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries. proven-only: false wrapper-launch

## CONFIGURATION (already resolved -- DO NOT ask the user)

Both naming conventions provided to match V1 prompt placeholders:
- PROJECT_PATH: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
- PROJECT_ROOT: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
- SCRATCHPAD: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad
- LANGUAGE: evm
- MODE: light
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

- **`hypotheses.md`** -- exact filename. Write your output to this exact name.
- **`finding_mapping.md`** -- exact filename. Write your output to this exact name.
- **`enabler_results.md`** -- exact filename. Write your output to this exact name.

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
   `hypotheses.md, finding_mapping.md, enabler_results.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `chain`: hypotheses.md, finding_mapping.md, enabler_results.md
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
BEGIN STANDALONE V2 PHASE PROMPT (`phase4c-chain-agent1.md`):
===================================================================

# Phase 4c Chain Analysis Agent 1 — Enabler Enumeration and Grouping

You are Chain Analysis Agent 1: Enabler Enumeration and Grouping.
Execute the instructions below directly and stop. Do not spawn subagents.

> **Reference (not load-bearing)**: Full multi-agent methodology is in
> `~/.codex/plamen/rules/phase4c-chain-prompt.md`. This file contains only the
> Agent 1 directive.

---

## Prerequisite Artifact

`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/chain_summaries_compact.md` is orchestrator-owned. It is
extracted from `depth_*_findings.md`, `blind_spot_*_findings.md`,
`validation_sweep_findings.md`, `niche_*_findings.md`,
`design_stress_findings.md`, and `sibling_propagation_findings.md` by the
driver before you are spawned. You MUST read it. If missing, record the
missing prerequisite in your output and continue with the full depth
files instead.

---

## Your Inputs

Read:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md` (breadth summary + Chain Summary table)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/chain_summaries_compact.md` (extracted chain summaries from depth/scanner agents)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/confidence_scores.md` (for prioritization)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/attack_surface.md` (for enabler enumeration)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/depth_*_findings.md` (for STEP 0-pre: scan for `[CROSS-DOMAIN-DEP]` tags)

For specific findings referenced in enabler enumeration, read the relevant source files directly.

---

## Mandatory First Action

Before semantic grouping, physically create all three handoff files on disk:

- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/hypotheses.md`
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/finding_mapping.md`
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/enabler_results.md`

If the files already contain a driver-written `MECHANICAL_BASELINE`, you may
overwrite them as you improve the analysis. Do not merely return a summary
saying the files were written. Only return `DONE` after all three files exist
on disk and contain the final content for this phase.

---

## PHASE 0: ENABLER ENUMERATION (Rule 12)

Before grouping, exhaustively enumerate all paths to each dangerous precondition state.

### STEP 0-pre: Cross-Domain Dependency Scan

Search ALL depth agent output files (`depth_*_findings.md`) for `[CROSS-DOMAIN-DEP: {domain}]` tags. These are assumptions a depth agent identified as outside its own domain — potential compound exploit paths invisible to single-domain analysis. For each tag found:
1. Check if ANY finding in the referenced domain addresses that assumption
2. If NO finding covers it → add to the enabler enumeration as a candidate dangerous state
3. If a finding DOES cover it → check whether the finding's postcondition could break the tagged assumption

### STEP 0a: Extract Dangerous States

From all CONFIRMED, PARTIAL, and CONTESTED findings, extract each dangerous precondition state:

| Finding ID | Dangerous State S | Current Known Path(s) to S | Actor Category of Known Path |

### STEP 0b: Enumerate Missing Paths (Rule 12)

For EACH dangerous state S, fill the 5-actor-category table:

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|----------------|-------------------|------------|-------------------|------------------------|
| 1 | External attacker (permissionless) | {path or 'No path'} | YES/NO | {ID or NONE} | {[EN-N] or N/A} |
| 2 | Semi-trusted role (within permissions) | {path or 'No path'} | YES/NO | {ID or NONE} | {[EN-N] or N/A} |
| 3 | Natural operation (normal protocol flow) | {path or 'No path'} | YES/NO | {ID or NONE} | {[EN-N] or N/A} |
| 4 | External event (slash, pause, governance) | {path or 'No path'} | YES/NO | {ID or NONE} | {[EN-N] or N/A} |
| 5 | User action sequence (normal usage) | {path or 'No path'} | YES/NO | {ID or NONE} | {[EN-N] or N/A} |

**Rules**:
- 'No path' requires a brief explanation of WHY this actor category cannot reach state S
- If reachable but no existing finding → create `[EN-N]` finding
- New findings inherit the IMPACT severity of the original finding
- New findings may have DIFFERENT likelihood

### STEP 0c: Cross-State Interactions

Check if reaching state S1 (from Finding A) also reaches state S2 (from Finding B):
- If YES → document the combined attack path

---

## PHASE 1: GROUPING AND DEDUP

1. MERGE depth findings, enabler findings (`[EN-N]`), and breadth findings
2. CROSS-CORRELATE findings across agents — deduplicate same root cause
3. GROUP by root cause into hypotheses
4. RECOVER dismissed findings if contradicted by depth agents
5. ANALYZE compound exploits
6. VERIFY coverage — every finding has a status

### GROUPING RULES (MANDATORY)
1. **Max 5 findings per hypothesis**. If grouping would exceed 5, split by exploit path.
2. **No catch-all hypotheses**. Every finding must map to a hypothesis with a specific root cause. 'Miscellaneous' groupings are PROHIBITED.
3. **Group by exploit path, not component**. Two findings affecting the same component but using different exploit mechanisms → separate hypotheses.
4. **Orphan findings** each become their own single-finding hypothesis.
5. **LOW_CONFIDENCE orphans**: each becomes a standalone hypothesis at its original severity.
6. **Anti-absorption**: Before grouping two findings, apply this check:
   (a) Same fix required for both (if fixes differ → separate hypotheses)
   (b) Grouping does not obscure a severity difference > 1 tier
   (c) Reader can understand BOTH attack paths from a single description
   (d) **Fix comparison test**: Write a 1-line fix for each. If fixes modify DIFFERENT functions → separate hypotheses.
7. **Severity inheritance**: When grouping findings of different severities, the hypothesis inherits the HIGHEST severity from its constituent findings.

**Confidence-aware grouping**: Group LOW_CONFIDENCE findings with CONFIDENT findings of the same root cause where possible. Flag CONTESTED findings for verification priority.

---

## MCP Timeout Policy

When an MCP tool call returns a timeout error or fails, do NOT retry the same call. Record `[MCP: TIMEOUT]` and skip ALL remaining calls to that provider — switch immediately to fallback (code analysis, grep, WebSearch). You cannot cancel a pending call — but you control what happens after the error returns.

---

## Output

Write:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/hypotheses.md` — hypothesis table (grouped findings)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/finding_mapping.md` — finding → hypothesis mapping
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/enabler_results.md` — enabler enumeration results (dangerous states, 5-actor tables, cross-state interactions)

Do NOT fold `enabler_results.md` into `hypotheses.md` as the only copy. Both files must exist separately.

Return: `DONE: {N} hypotheses, {E} enabler paths enumerated`

Only return `DONE` after `hypotheses.md`, `finding_mapping.md`, and
`enabler_results.md` exist on disk.

SCOPE: You MAY read the upstream analysis artifacts listed in "Your Inputs" as read-only inputs. Write ONLY to the three output files listed above. MUST NOT modify upstream inventory, depth, scanner, confidence, attack-surface, or compact chain-summary files. Do NOT proceed to chain matching, composition coverage, verification, or report. Return your findings and stop.

