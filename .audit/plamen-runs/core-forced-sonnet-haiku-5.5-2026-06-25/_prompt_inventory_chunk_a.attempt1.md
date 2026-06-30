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

You are running the **inventory_chunk_a** phase of the Plamen smart-contract audit pipeline.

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

- **`findings_inventory_chunk_a.md`** -- exact filename. Write your output to this exact name.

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
   `findings_inventory_chunk_a.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `inventory_chunk_a`: findings_inventory_chunk_a.md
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





## INVENTORY SHARD COST OVERRIDE

This shard exists to avoid inventory truncation on large breadth outputs.

Mandatory rules:
1. Read only the analysis files assigned in your shard manifest.
2. Write every shard finding as `### Finding [<SHARD-ID>]: <title>`.
3. Preserve explicit `**Source IDs**:` in every merged row so the final
   inventory merge and parity gate can trace coverage.
4. Do not deduplicate against files outside your shard.
5. Write only your shard output and stop.




## INVENTORY SHARD OBJECTIVE

This is an inventory shard phase. Read ONLY these analysis artifacts:
- analysis_event_correctness.md
- analysis_semi_trusted_roles.md
- analysis_economic_design_audit.md
- analysis_external_precondition_audit.md
- analysis_temporal_parameter_staleness.md
- analysis_integration_hazard_research.md
- analysis_migration_analysis.md
- analysis_share_allocation_fairness.md
- analysis_token_flow_tracing.md
- analysis_zero_state_return.md


Write ONLY `findings_inventory_chunk_a.md`.

Output format requirements for EVERY shard finding:
- heading style: `### Finding [CC-N]: <title>` (CC-N = Consolidated Chunk ID,
  numbered sequentially from CC-01 within THIS shard; driver downstream
  parses CC-\d+ as a valid internal ID)
- include explicit `**Source IDs**:` containing the original upstream IDs
- include `**Severity**:`, `**Location**:`, and `**Preferred Tag**:`
- preserve the original source IDs even if you rename the local shard ID

ID PRESERVATION RULE: The global "no internal IDs in the client-facing
report body" rule in rules/report-template.md does NOT apply to this
intermediate artifact. CC-N and upstream source IDs MUST appear here --
they are the contract the downstream inventory-merge and report-index
phases rely on to map shard output back to report IDs. ID stripping
happens ONLY in the tier-writer phases (report_critical_high, report_medium_*,
report_low_info), not here and not in any `*_assignments.md`
manifest.

Execution model:
- Do this work directly in this subprocess. Do NOT spawn Task subagents.
- Read the assigned files one at a time. They are the only large inputs you
  need, and they are already shard-bounded by the driver.
- Do NOT create shell/Python helper scripts or temporary `/tmp` files to
  assemble the final artifact. Write the final markdown artifact directly.
- Do NOT run tests, invoke external tools, or inspect source files. This phase
  consolidates already-written analysis artifacts only.

Required file structure:
1. `## Source Summary` with one row for every assigned input file and a final
   total row.
2. `## Master Table` with one row for every local CC finding.
3. `## Per-Finding Detail` with one `### Finding [CC-NN]: <title>` block for
   every row in the master table.

Every detail block must include:
- `**Source IDs**:`
- `**Severity**:`
- `**Location**:`
- `**Preferred Tag**:`
- `**Verdict**:`
- `**Root Cause**:`
- `**Description**:`
- `**Impact**:`

Use this exact detail-block skeleton for every finding; do not omit any field
and do not substitute another section for it:

```markdown
### Finding [CC-NN]: <title>

**Source IDs**: <source IDs>
**Severity**: <Critical|High|Medium|Low|Informational>
**Location**: <file:line or N/A>
**Preferred Tag**: <tag>
**Verdict**: <CONFIRMED|PARTIAL|REFUTED|INFO>
**Root Cause**: <why the issue exists, or why it is blocked>
**Description**: <what happens and the relevant evidence>
**Impact**: <security/economic/operational effect; for PARTIAL, REFUTED,
or Informational findings, explicitly state the blocked or residual impact>
```

`**Impact**:` is mandatory even when the verdict is PARTIAL, REFUTED, or
Informational. Precondition analysis may appear only after the mandatory
fields; it does not replace `**Impact**:`. Never end a finding block after
`Precondition Analysis` without a separate `**Impact**:` line in that same
block.

Completion checklist before returning:
- Count master-table rows and detail headings. They must be equal.
- For every `### Finding [CC-NN]` block, verify the block contains a literal
  `**Impact**:` line. If any block lacks it, fix the block before returning.
- Every source ID that appears in a source finding is either listed in exactly
  one detail block or explicitly listed in the Source Summary as deduplicated
  into another CC finding.
- The only file you wrote is `findings_inventory_chunk_a.md`.

Do local dedup only within this shard. Do not read unrelated `analysis_*.md`
files. **FORBIDDEN FILE**: Do NOT write `findings_inventory.md` — that file is
owned by the later inventory-merge phase. Writing it will trigger a phase
containment violation and force a retry. After the checklist passes, return one
line and stop.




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
BEGIN STANDALONE V2 PHASE PROMPT (`inventory_chunk_a`):
===================================================================

# V1 prompt section not applicable to this phase.
# Follow the OVERRIDE directive above -- it contains your full instructions.

