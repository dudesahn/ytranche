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

## Agent Spawning — MULTI-AGENT MODE (IMPORTANT)

You are running inside `codex exec` as the ORCHESTRATOR for this phase.
You MUST use `spawn_agent` to run analysis work in PARALLEL sub-agents.

### How to spawn sub-agents

When the methodology says `Task(subagent_type=..., prompt="...")` or
instructs you to "spawn agents" or "use the Task tool":

1. Use `spawn_agent` with the prompt content from the Task block.
   Each `spawn_agent` call creates a child agent that runs independently.
2. Spawn ALL independent agents in rapid succession (do not wait between
   spawns). Codex runs up to 6 agents concurrently.
3. After all agents are spawned, use `wait_agent` to block until each
   agent reaches its final status.
4. If an agent's output is needed before spawning a dependent agent,
   `wait_agent` on it first, then spawn the dependent one.

### Translation rules

| Claude Code | Codex equivalent |
|-------------|-----------------|
| `Task(subagent_type="general-purpose", model="sonnet", prompt="...")` | `spawn_agent(prompt="...")` |
| `Task(subagent_type="security-analyzer", prompt="...")` | `spawn_agent(prompt="...")` |
| `Task(subagent_type="depth-token-flow", prompt="...")` | `spawn_agent(prompt="...")` |
| Await agent results | `wait_agent(agent_id)` |
| Send follow-up to agent | `send_input(agent_id, message)` |

### Critical rules

- Sub-agents SHARE your working directory and scratchpad. Each agent
  MUST write to its own designated output file to avoid conflicts.
- Sub-agents inherit your sandbox policy and model. You cannot override
  the model per sub-agent — all children run your model.
- Do NOT spawn agents for SUBSEQUENT pipeline phases. Only spawn agents
  for work within YOUR assigned phase sections.
- If the methodology describes an ORCHESTRATOR SPLIT DIRECTIVE table
  with agent assignments, follow it: spawn one agent per assignment
  with the corresponding task scope.
- Maximum 6 concurrent agents. If the methodology calls for more,
  batch them: spawn 6, wait for completion, then spawn the next batch.
- If a sub-agent fails or times out, log the failure and continue with
  remaining agents. Do not halt the phase.

## Model Tier Mapping

- `model="opus"` → `gpt-5.5` (parent model — children inherit this)
- `model="sonnet"` → `gpt-5.4`
- `model="haiku"` → `gpt-5.4-mini`
- NOTE: All sub-agents run YOUR model. Model specifications in Task
  blocks (e.g., `model="sonnet"`) are informational only — they cannot
  be overridden per sub-agent in Codex.

## Network & MCP

Network access is NOT available in this sandbox. Do NOT attempt curl, wget,
or any HTTP requests. MCP tools (slither, unified-vuln-db, solana-fender) are
unavailable — when instructions reference MCP tool calls, skip them and use
direct code analysis instead.

## MANDATORY DEPTH ARTIFACT CHECKLIST (Codex — HARD GATE)

The post-phase gate WILL FAIL unless ALL artifacts below exist
and are ≥200 bytes. You must spawn_agent for each group.

### Batch 1: Core depth agents (spawn ALL 4 in parallel)

| # | spawn_agent prompt scope | Output file | Required |
|---|-------------------------|-------------|----------|
| 1 | depth-token-flow (token entry/exit, donation attacks) | depth_token_flow_findings.md | YES |
| 2 | depth-state-trace (cross-function state mutation) | depth_state_trace_findings.md | YES |
| 3 | depth-edge-case (zero-state, dust, boundary) | depth_edge_case_findings.md | YES |
| 4 | depth-external (external calls, MEV, cross-chain) | depth_external_findings.md | YES |

After spawning all 4, use wait_agent on each.

### CRITICAL: Post-wait output verification

After EACH wait_agent completes, verify the output file exists
and is ≥200 bytes. Codex agents can report DONE with 0-byte
output (thread limit, content filter, or silent failure). For
each 0-byte or missing file:
1. Close the completed (failed) agent with close_agent
2. Spawn a NEW agent for that role with the same prompt
3. Wait and re-verify
Do NOT proceed to Batch 2 until all Batch 1 files are ≥200 bytes.

### Batch 2: Core sub-steps (after Batch 1 completes)

| # | spawn_agent prompt scope | Output file | Required |
|---|-------------------------|-------------|----------|
| 5 | Blind Spot Scanner A (systematic checks) | blind_spot_a_findings.md | YES |
| 6 | Blind Spot Scanner B (systematic checks) | blind_spot_b_findings.md | YES |
| 7 | Blind Spot Scanner C (systematic checks) | blind_spot_c_findings.md | YES |
| 8 | Validation Sweep (cross-agent consistency) | validation_sweep_findings.md | YES |
| 9 | Confidence scoring (2-axis: Evidence x 0.5 + Analysis Quality x 0.5) | confidence_scores.md | YES |

```
Batch 1: spawn agents 1-4 in parallel → wait_agent all
Batch 2: spawn agents 5-9 in parallel → wait_agent all
Finally: write never_cut_checkpoint.md + depth_exit.md
```

You are running the **depth** phase of the Plamen smart-contract audit pipeline.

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

3. **Use `spawn_agent` for parallel sub-agent work** exactly as your
   assigned sections instruct. Each sub-agent writes directly to the
   scratchpad. Use `wait_agent` to collect results before proceeding.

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

- **`depth_*_findings.md`** -- glob. Produce AT LEAST 4 substantial files matching this pattern. Replace `*` with a per-agent / per-shard / per-finding token. Example filenames: `depth_token_flow_findings.md`, `depth_state_trace_findings.md`, `depth_edge_case_findings.md`, `depth_external_findings.md`.

If a phase-specific directive elsewhere in this prompt (INVENTORY SHARD OBJECTIVE, REPORT PHASE OVERRIDE, VERIFY COST OVERRIDE, etc.) names a MORE SPECIFIC output filename, that directive wins within its scope -- but the resulting filename MUST still match one of the patterns above, or the gate will fail.


## CODEX MULTI-AGENT DELEGATION PROTOCOL (MANDATORY)

Your role is **coordination**, not **synthesis**. You are the orchestrator
for this phase, running inside `codex exec`. You MUST use `spawn_agent` to
run analysis work in parallel sub-agents.

1. **You may read only these small files directly:**
   - `template_recommendations.md` (< 5KB, decides what to spawn)
   - `_v2_checkpoint.json` (< 1KB)
   - Any file < 5KB needed for coordination decisions

2. **Delegate all analysis work to sub-agents via `spawn_agent`:**
   - Each sub-agent gets its own scope (contracts, files, bug classes)
   - Each sub-agent writes to its own designated output file
   - Sub-agents read source files and large artifacts -- you do NOT

3. **Translation from Task() blocks to spawn_agent:**
   When the methodology contains `Task(subagent_type=..., prompt="...")`
   blocks, use `spawn_agent` with the prompt content. Example:
   ```
   spawn_agent(prompt="Read /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/attack_surface.md and
   source files in scope. Analyze contracts X and Y for [bug class].
   Write findings to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/analysis_1.md.")
   ```

4. **Spawn all independent agents in rapid succession**, then use
   `wait_agent` for each. Do NOT wait between spawns -- Codex runs
   up to 6 agents concurrently.

5. **Never read large files into your own context.** Sub-agents have
   their own context budget. You have a coordination budget.

6. **Expected output artifacts:** `depth_*_findings.md`.
   Each artifact should be written by exactly one sub-agent.


## DEPTH QUALITY-GATE REMEDIATION OVERRIDE

This block overrides the RESUMPTION PROTOCOL when quality-gate directive files
exist. Existing `depth_*_findings.md` files are NOT sufficient reason to exit
if either directive below contains open rows.

Depth phase boundary:
- Do NOT execute Phase 4b.5 / RAG Validation Sweep.
- Do NOT write `rag_validation.md`.
- Do NOT run chain analysis, verification, scoring, or report work.
- If inherited prompt text conflicts with this list, ignore it.

1. If `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/notread_priority_gaps.md` exists and contains table rows
   with file paths, spawn bounded gap-fill Task subagents for those files.
   Each subagent must read the listed source file(s), cite each file path with
   at least one `file:line` reference, and write ONLY to its own shard file:
   `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/depth_coverage_notread_01_findings.md`,
   `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/depth_coverage_notread_02_findings.md`, etc. Do not let two
   subagents write the same file.
   For every listed file, write either:
   - `### Finding [DCOV-NN]: <title>` when a real vulnerability is found, OR
   - `### Coverage Review [DCOV-NN]: <file>` with `Verdict: SAFE` and a short
     file:line-backed reason when no issue is found.

2. If `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/step_execution_gaps_mechanical.md` exists and lists any
   row with `Executed != yes`, spawn only the needed remediation Task
   subagents. They must execute the named step, cite `file:line` evidence, and
   append either a finding or `SAFE` coverage review to the relevant
   `depth_*_findings.md` file.

3. Do not rerun already-complete depth roles. This is a delta pass over
   quality-gate gaps only. When the gap files are closed, stop.

## POST-INVARIANTS NICHE TRIGGER — MANDATORY

`semantic_invariants.md` reports: sync_gaps=1, accumulation_exposures=1, conditional_writes=1, cluster_gaps=1.

This is a late trigger generated AFTER `template_recommendations.md`; therefore
do not rely only on `template_recommendations.md` for niche-agent selection.
You MUST spawn `SEMANTIC_GAP_INVESTIGATOR` from
`~/.codex/plamen/agents/skills/niche/semantic-gap-investigator/SKILL.md` and it MUST
write `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/niche_semantic_gap_findings.md`.

The semantic-gap agent must investigate every SYNC_GAP, ACCUMULATION_EXPOSURE,
CONDITIONAL write gap, and CLUSTER/LIFECYCLE gap from `semantic_invariants.md`
to a conclusion. It must either produce reportable findings with source lines
or explicit SAFE/NOT-ISSUE conclusions. Do not merge these signals into broad
"snapshot staleness" prose unless the missing-write mechanism is explicitly
preserved with source lines and impact.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before spawning ANY sub-agents, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `depth`: depth_*_findings.md
2. Any matching file >= 200 bytes is presumed COMPLETE work from a
   prior attempt. Do NOT re-spawn the subagent that would have
   produced it.
3. Only spawn sub-agents for MISSING outputs or stubs < 200 bytes.
4. If ALL expected outputs already exist: skip straight to your
   phase's merge/analysis step (or exit if there is no merge step).
   Do NOT re-run agents whose work is on disk.

This protocol preserves 60-80% of prior work on interrupted phases and
prevents re-burning tokens. On a typical breadth retry: if 5 of 8
agents completed previously, you spawn only the missing 3.









## FORBIDDEN OUTPUT FILES (HARD PHASE BOUNDARY)

Depth owns only Phase 4b artifacts. The subprocess and every Task subagent it spawns MUST NOT write, overwrite, touch, create, or materialize any later-phase artifact. If any instruction below would require one of these files, STOP the current action and finish depth with the already-owned depth outputs instead.

- MUST NOT write `rag_validation.md` (Phase 4b.5 / RAG sweep).
- MUST NOT write `chain_summaries_compact.md` (Phase 4c / chain pre-step).
- MUST NOT write `hypotheses.md` (Phase 4c / chain analysis).
- MUST NOT write `finding_mapping.md` (Phase 4c / chain analysis).
- MUST NOT write `enabler_results.md` (Phase 4c / chain analysis).
- MUST NOT write `chain_hypotheses.md` (Phase 4c / chain analysis).
- MUST NOT write `composition_coverage.md` (Phase 4c / chain analysis).
- MUST NOT write `synthesis_full.md` (Phase 4c / chain analysis).
- MUST NOT write `verification_queue.md` (Phase 5 / verification queue).
- MUST NOT write `verification_queue_*.md` (Phase 5 / verification queue shards).
- MUST NOT write `verify_*.md` (Phase 5 / verification).
- MUST NOT write `verify_core.md` (Phase 5 / verification aggregate).
- MUST NOT write `skeptic_*.md` (Phase 5.1 / skeptic).
- MUST NOT write `cross_batch_consistency.md` (Phase 5.2 / crossbatch).
- MUST NOT write `report_index.md` (Phase 6 / report index).
- MUST NOT write `report_*.md` (Phase 6 / report body).
- MUST NOT write `AUDIT_REPORT.md` (Phase 6 / final report).

Concrete boundary rule: do not run chain-summary extraction, chain analysis, verification queue construction, verifier shards, skeptic, crossbatch, report index, report body, or final report work from the depth subprocess. The driver launches those phases later in fresh subprocesses.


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
BEGIN STANDALONE V2 PHASE PROMPT (`phase4b-depth.md`):
===================================================================

# Phase 4b: Adaptive Depth Loop

> **Loaded by**: The V2 driver's Phase 4b subprocess (depth analysis loop).
> **Reference**: `~/.codex/plamen/rules/phase4-confidence-scoring.md` for scoring model,
> anti-dilution rules, and convergence criteria.
> **Purpose**: Self-contained methodology for the adaptive depth loop including
> iteration 1-3, agent roles, scoring integration, convergence criteria, blind
> spot scanners, validation sweep, niche agents, DST, perturbation, and skill
> execution checklist.

---

## Phase Boundary

This prompt owns only Phase 4b depth work. It must not execute Phase 4b.5
RAG, chain analysis, verification queue construction, per-finding
verification, skeptic/crossbatch work, or report work.

Depth may write only depth-owned artifacts: depth/scanner/niche findings,
initial confidence scoring, adaptive loop logs, design stress, perturbation,
skill execution gaps, invariant fuzz results, Medusa fuzz findings, and the
depth lifecycle markers. If a later phase needs extra context, record the need
inside a depth-owned output and stop; the driver starts the later phase with a
fresh subprocess.

## Light Mode Override

When `MODE == light`, skip the standard 8-agent spawn. Instead spawn 4 merged sonnet agents, but still write the canonical output files that the driver gates:
- (a) combined token-flow + state-trace writes `depth_token_flow_findings.md` and `depth_state_trace_findings.md`
- (b) combined edge-case + external writes `depth_edge_case_findings.md` and `depth_external_findings.md`
- (c) combined scanner A+B+C writes `blind_spot_a_findings.md`, `blind_spot_b_findings.md`, and `blind_spot_c_findings.md`
- (d) validation sweep writes `validation_sweep_findings.md` or `scanner_validation_findings.md`

Skip niche agents, skip confidence scoring, skip iterations 2-3. After iteration 1 completes, write the required depth outputs and stop. Chain analysis runs in a separate phase.

---

## Iteration 1 (Core/Thorough): Full Agent Spawn

Spawn ALL standard agents + niche agents in a SINGLE message as parallel Task calls:

### Standard Depth Agents (4)

| Agent | Role | Output File | Domain |
|-------|------|-------------|--------|
| depth-token-flow | Token/value flow tracing | `depth_token_flow_findings.md` | Balance changes, transfer paths, fee calculations, share conversions |
| depth-state-trace | State transition correctness | `depth_state_trace_findings.md` | State variable updates, conditional writes, storage layout, role transitions |
| depth-edge-case | Boundary conditions | `depth_edge_case_findings.md` | Zero/max values, first/last user, overflow, rounding, empty state |
| depth-external | External interactions | `depth_external_findings.md` | Oracle calls, external contracts, cross-chain, reentrancy, callback handling |

Each depth agent reads:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md` (breadth findings to investigate)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/semantic_invariants.md` (if exists; else `state_variables.md`)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/design_context.md` (protocol context)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/spec_expectations.md` (if present; tests/mocks/harnesses as
  expectation evidence only, not as reportable production targets)
- Source files relevant to their domain

### Standard Depth Agent Semantic Proof Block (COPY INTO EACH OF THE 4 PROMPTS)

When spawning `depth-token-flow`, `depth-state-trace`, `depth-edge-case`, and
`depth-external`, paste this block verbatim into each agent prompt. Record these
checks inside the assigned depth output file only; do not create new artifacts.

```
## MANDATORY SEMANTIC-PROOF CHECKS

For every investigated candidate touching value movement, accounting,
authorization or lifecycle state, shares or claims, fees, limits, or guarded
arithmetic / branch-dependent updates:

1. Semantic invariant challenge: state the intended invariant in code-level
   terms, then try to falsify it across reachable write paths, not only the
   originally reported path.
2. Read-site expectation check: identify where the written or derived value is
   later read, trusted, or consumed, and compare writer semantics against reader
   expectations. If no read site is found, record that as an unresolved evidence
   gap, not proof of safety.
3. Branch-formula matrix for guarded arithmetic: for each guard or conditional
   that changes arithmetic, conversions, caps, rounding, or accumulator updates,
   record condition -> formula/effect -> boundary inputs -> expected
   postcondition. Check branch inversion, skipped branch, equality boundary,
   zero/empty-state, and max/cap cases when applicable.
4. Intent-proof before no-finding: do not mark SAFE, REFUTED, by-design,
   expected behavior, or no-finding for the candidate unless you cite concrete
   intent evidence from specs, docs, tests, comments, interfaces, or consistent
   call/read-site behavior. Absence of a failing trace, lack of exploitability
   work, or "guard exists" is not intent proof.

If intent proof is missing, classify the candidate as unresolved/non-reportable
only with the missing proof and remaining risk recorded; do not treat it as
SAFE/REFUTED.

In your output file, include a section named exactly:

## Semantic Proof Checks

Summarize the challenged invariant(s), read-site expectation(s), branch matrix
entries, and intent evidence or evidence gap for each relevant candidate.
```

### Finding Severity / Disposition Contract (MANDATORY)

For every `### Finding [...]` block, the `**Severity**:` field MUST contain
exactly one canonical severity:

`Critical`, `High`, `Medium`, `Low`, or `Informational`

Never write disposition text in the severity field. Invalid examples:

- `N/A`
- `N/A (absorbed into DE-2)`
- `REFINED`
- `absorbed into ...`
- `duplicate`
- `refuted`

If a candidate is absorbed/refined/duplicate/not independently reportable, do
not emit it as a live finding block. Put that decision in a separate
`## Non-Reportable / Absorbed Candidates` section or the Chain Summary table,
with the canonical severity cell set to `Informational` if a severity cell is
required. The Python verifier treats disposition-as-severity as contract drift.

### Language-Specific Depth Template Binding (MANDATORY)

Before spawning any of the 4 standard depth agents, read:

`~/.codex/plamen/prompts/evm/phase4b-depth-templates.md`

Use the matching role template from that file as the base prompt for each standard
depth agent. Do not summarize, weaken, or omit template requirements. The shared
V2 prompt defines phase orchestration; the language-specific depth template
defines the actual per-role analysis contract.

Every standard depth-agent prompt MUST include the language template's
graph-artifact section verbatim. If any of these graph artifacts exist in
`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad`, every standard depth output MUST reference every produced graph
artifact by filename, or emit an explicit unavailable tag:

- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/caller_map.md`
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/callee_map.md`
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_write_map.md`
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_summary.md`
- `[GRAPH-ARTIFACT: UNAVAILABLE:<file>]`

The Python gate enforces this contract after the phase. Treat missing graph
references as a first-attempt failure, not as something to leave for retry.

### Standard Depth Agent Graph Block (COPY INTO EACH OF THE 4 PROMPTS)

When spawning `depth-token-flow`, `depth-state-trace`, `depth-edge-case`, and
`depth-external`, paste this block verbatim into each agent prompt. Do not
replace it with a summary.

```
## MANDATORY GRAPH-ARTIFACT CONSUMPTION

Before investigating findings, read or check these four graph artifacts:

1. `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/caller_map.md`
2. `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/callee_map.md`
3. `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_write_map.md`
4. `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_summary.md`

In your output file, include a section named exactly:

## Graph Artifact Consumption

That section MUST contain one bullet for each artifact basename. Use the
consumed form when the artifact exists and was read; use the unavailable form
only when the artifact is absent or unreadable:

- `[GRAPH-ARTIFACT: caller_map.md]` - consumed; relevant calls/callers used:
  <brief note>
- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - <reason>
- `[GRAPH-ARTIFACT: callee_map.md]` - consumed; relevant callees used:
  <brief note>
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - <reason>
- `[GRAPH-ARTIFACT: state_write_map.md]` - consumed; relevant state writes used:
  <brief note>
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - <reason>
- `[GRAPH-ARTIFACT: function_summary.md]` - consumed; relevant functions used:
  <brief note>
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - <reason>

Mentioning only the absolute path is not enough; the tag must contain the
basename exactly. Missing this section or any of the four artifact basenames
causes the Python gate to fail the whole depth phase.
```

Before returning from the depth phase, re-open the four standard depth output files and verify each contains `## Graph Artifact Consumption` plus all four graph-artifact basenames. If any output is missing the section, repair that output before returning; do not rely on the driver retry.

### Blind Spot Scanners (3)

| Scanner | Focus | Output File |
|---------|-------|-------------|
| Scanner A | Tokens and Parameters | `blind_spot_a_findings.md` |
| Scanner B | Guards, Visibility, Inheritance + Override Safety | `blind_spot_b_findings.md` |
| Scanner C | Role Lifecycle, Capability Exposure + Reachability | `blind_spot_c_findings.md` |

Scanner C CHECK 5 contains the untrusted-call-target check that catches guard parameter injection. ALL 3 scanners are NEVER-CUT in Thorough mode.

### Validation Sweep Agent (1)

Output: `validation_sweep_findings.md` or `scanner_validation_findings.md`

Performs cross-cutting validation across all contracts: write-site completeness, accumulator co-dependencies, loop iteration bounds, event emission coverage.

### Niche Agents (flag-triggered)

For each REQUIRED niche agent in `template_recommendations.md` -> `Niche Agents` section:
- Read definition from `~/.codex/plamen/agents/skills/niche/{name}/SKILL.md`
- Spawn alongside depth agents
- Each niche agent = 1 budget slot
- Output: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/niche_{name}_findings.md`

Late trigger: after reading `semantic_invariants.md`, if it reports
`sync_gaps >= 1`, `accumulation_exposures >= 1`, `conditional_writes >= 1`,
or `cluster_gaps >= 1`, spawn `SEMANTIC_GAP_INVESTIGATOR` even if it is not
listed in `template_recommendations.md`. It writes
`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/niche_semantic_gap_findings.md` and must preserve every
missing-write / lifecycle-gap mechanism as a standalone finding or explicit
SAFE conclusion.

Every Phase 4b subagent prompt MUST end with this containment line:

`SCOPE: Write ONLY to your assigned output file. Do NOT read or write other agents' output files. Do NOT proceed to subsequent pipeline phases. Return your findings and stop.`

### Timeout Split-and-Retry

If any spawned agent stalls or times out, do not wait until the whole phase
expires. Close or abandon only that stalled agent, then split its assigned scope
into 2 "lite" agents (max 3 findings each, no static analyzer, max 5 files).
2 lite agents = 1 budget unit.

The phase may return only after every required output file below exists and is
substantial, or after a replacement lite agent has produced the missing output:

- `depth_token_flow_findings.md`
- `depth_state_trace_findings.md`
- `depth_edge_case_findings.md`
- `depth_external_findings.md`
- `blind_spot_a_findings.md`
- `blind_spot_b_findings.md`
- `blind_spot_c_findings.md`
- `validation_sweep_findings.md` or `scanner_validation_findings.md`
- `confidence_scores.md` (Core/Thorough)
- `adaptive_loop_log.md`
- `design_stress_findings.md` or `depth_design_stress_findings.md` (Thorough)
- `perturbation_findings.md` or `depth_perturbation_findings.md` (Thorough)
- `skill_execution_gaps.md` or `skill_execution_checklist.md` (Thorough)

This is a first-attempt completion requirement. Do not rely on the driver retry
path to repair missing standard depth files, never-cut artifacts, or graph
artifact references.

---

## STEP-TRACE Injection (Thorough Only — MANDATORY)

Each of the 4 depth-agent prompts (token-flow, state-trace, edge-case, external) MUST include the STEP-TRACE directive verbatim. Without it, the agent will not emit `step_execution_trace_{role}.md` and the driver's `_check_step_execution_traces` gate will hard-fail the depth phase.

- Light/Core mode depth spawns SKIP STEP-TRACE — the gate is mode-gated to Thorough only.
- Scanners and niche agents do NOT need STEP-TRACE (different agent class; gate operates on `depth_*_findings.md` only).
- v2.3.3 status: Agent-emit is now ADVISORY. The Python driver auto-synthesizes `step_execution_trace_{role}.md` from findings evidence-tag density if the agent does not emit a richer one.

---

## Scoring (MANDATORY for Core/Thorough)

After iteration 1 agents return, the orchestrator MUST spawn the scoring agent and await `confidence_scores.md` before deciding whether to proceed to iteration 2. Skipping scoring to "go straight to chain analysis" is a VIOLATION.

This is **initial Phase 4b confidence scoring** and is in scope for the depth
phase. It is distinct from the later `final_scoring` phase. Do not run RAG or
`final_scoring` here, but do produce `confidence_scores.md` before returning
in Core/Thorough mode.

Use the standalone scoring prompt:

`~/.codex/plamen/prompts/shared/v2/phase4b-scoring.md`

When writing `confidence_scores.md`, preserve original depth/scanner/niche
finding IDs such as `DCI-3`, `DST-4`, `DX-2`, `DN-1`, `PERT-1`, `SLITHER-1`,
`VS-1`, and `BLIND-1`. Do NOT collapse those rows into only mapped `INV-*`
inventory IDs; downstream promotion and retry gates parse the original feeder
IDs and the `Composite` column from this file.

If no scoreable findings are present, still write `confidence_scores.md` with
the header row and a short note: `No scoreable findings found after depth
iteration 1.` An empty or missing scoring file fails the depth gate.

### Core Mode: 2-Axis Scoring
```
composite = Evidence x 0.5 + Analysis_Quality x 0.5
```

### Thorough Mode: 4-Axis Scoring
```
composite = Evidence x 0.25 + Consensus x 0.25 + Analysis_Quality x 0.3 + RAG_Match x 0.2
```

### Classification Thresholds

| Composite Score | Classification | Action |
|----------------|---------------|--------|
| >= 0.7 | **CONFIDENT** | No more depth needed for this finding |
| 0.4-0.7 | **UNCERTAIN** | Spawn targeted depth agent for this finding's domain during the depth loop |
| < 0.4 | **LOW CONFIDENCE** | Spawn a depth agent for more code evidence during the depth loop; record `RAG_NEEDED` and `VERIFICATION_NEEDED` notes inside depth-owned outputs only |

---

## Iteration 2 (Thorough Only)

**Core mode**: Skip iteration 2 entirely. Record uncertain findings in depth outputs, then stop. Later phases consume those outputs separately.

**Thorough mode**: Spawn targeted Devil's Advocate depth agents per domain for ALL uncertain findings.

### Hard DA Role (Anti-Dilution Rule AD-2)

Iteration 2+ agents receive structural adversarial framing:

*"You are the Devil's Advocate Depth Agent. Your PRIMARY job is to find what the previous analysis MISSED - not to re-confirm what it found."*

Key rules:
- Hard Devil's Advocate role: agents are structurally adversarial
- Severity-weighted budget: `spawn_priority = (1 - confidence) * severity_weight`
- Anti-dilution: evidence-only finding cards (AD-1), max 5 per agent (AD-3)
- Fresh tool calls mandatory (AD-4)
- New-evidence-only re-scoring (AD-5)
- Contrastive conditioning via analysis path summaries

### Loop Dynamics Detection

Classify score changes as:
- **CONTRACTIVE**: Scores converging (improving) -> continue
- **OSCILLATORY**: >50% of changes are reversals -> force CONTESTED, exit
- **EXPLORATORY**: New findings discovered -> continue

---

## Iteration 3 (Thorough Only, Conditional)

Only if still uncertain findings exist AND progress was made in iteration 2.

After iteration 3:
- Force remaining < 0.4 to CONTESTED verdict
- Write `adaptive_loop_log.md` with iteration count, spawns used, exit condition triggered

---

## Convergence Criteria

| Criterion | Value |
|-----------|-------|
| Hard iteration cap | 3 (Core: 1, Light: 1 with no scoring) |
| Dynamic spawn cap | `min(max(depth_floor, ceil(findings/5)+7), hard_cap)` |
| Progress check | If NO finding's confidence improved in an iteration -> exit early |
| Zero uncertain | If 0 findings score < 0.7 after any iteration -> exit loop |
| Forced CONTESTED | After all iterations, any finding still < 0.4 -> forced CONTESTED |
| Oscillation detection | >50% reversals -> force CONTESTED, exit |
| Iteration 2 skip policy | May ONLY skip if all UNCERTAIN findings are Low/Info. Medium+ UNCERTAIN = MANDATORY iter 2. |

---

## Post-Iteration Mandatory Steps (Thorough Only)

Steps 6-8 run IN PARALLEL. Spawn all 3 agents in a single message with 3 Task calls.

### Step 6: Design Stress Testing (UNCONDITIONAL)

ALWAYS spawn Design Stress Testing Agent. 1 slot is pre-reserved and UNCONDITIONAL — not a "budget redirect." This agent runs regardless of remaining budget.

Output: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/design_stress_findings.md`

### Step 7: Finding Perturbation Agent (MANDATORY)

After depth iteration completes, spawn the Finding Perturbation Agent (sonnet, 1 pre-reserved budget slot).

- Applies 5 structured mutation operators (DIRECTION_FLIP, BOUNDARY_SHIFT, ROLE_SWAP, TIMING_INVERT, PARAMETER_SWAP) to each CONFIRMED depth finding
- Tests for adjacent vulnerabilities
- Catches the "single-hit satisfaction" class
- Output: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/perturbation_findings.md` with `[PERT-N]` IDs

Use the standalone prompt `~/.codex/plamen/prompts/shared/v2/phase4b-perturbation.md`.

### Step 8: Skill Execution Checklist (MANDATORY)

After depth iteration completes, spawn the Depth Skill Execution Checklist Agent (haiku, negligible cost).

- Verifies each depth agent executed each step of its assigned skill
- Produces coverage table: `| Agent | Skill Step | Evidence in Output? | Gap? |`
- Gaps become investigation questions for DA iteration 2 per AD-6
- Output: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/skill_execution_gaps.md` (also satisfies `skill_execution_checklist.md` via any_of group)

Use the standalone prompt `~/.codex/plamen/prompts/shared/v2/phase4b-skill-checklist.md`.

---

## THOROUGH CHECKPOINT: Post-Depth (Static Manifest Check)

**Do NOT write checkpoint assertions from memory.** Read the static manifest and verify against it:

```
// STEP 0: Mode gate — this check is Thorough-only
if MODE != THOROUGH:
    // Core/Light: only assert confidence_scores.md + adaptive_loop_log.md exist, then proceed
    ASSERT: confidence_scores.md exists (Core) OR skip scoring (Light)
    ASSERT: adaptive_loop_log.md exists
    LOG to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/checkpoint_postdepth.md
    return from the depth subprocess

// STEP 1: Read the static manifest (orchestrator MUST NOT modify this file)
manifest = Read("~/.codex/plamen/prompts/evm/phase4b-required-artifacts.md")

// STEP 2: Check EVERY required artifact exists
missing = []
for each file in manifest.required_artifacts_table:
    if not exists(/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/{file}):
        missing.append({file, producer})

// STEP 3: Check niche agent artifacts
for each niche agent marked Required: YES in /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/template_recommendations.md:
    if not exists(/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/{niche_file}):
        missing.append({niche_file, niche_agent_name})

// STEP 3b: Check late semantic-gap trigger from semantic_invariants.md
if semantic_invariants.md reports sync_gaps/accumulation_exposures/conditional_writes/cluster_gaps > 0:
    if not exists(/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/niche_semantic_gap_findings.md):
        missing.append({"niche_semantic_gap_findings.md", "SEMANTIC_GAP_INVESTIGATOR"})

// STEP 4: If missing -> spawn, do NOT proceed
if len(missing) > 0:
    LOG to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/violations.md: "PHASE 4b INCOMPLETE: {missing}"
    for each missing file:
        spawn the responsible agent (see Producer column in manifest)
    re-run STEP 2 after agents complete
    ASSERT len(missing) == 0 — HARD GATE, cannot mark depth complete

// STEP 5: Standard assertions
ASSERT: confidence_scores.md is non-empty
ASSERT: IF uncertain Medium+ findings exist after iter 1 -> adaptive_loop_log shows iter >= 2

LOG checkpoint result to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/checkpoint_postdepth.md
```

**WHY STATIC MANIFEST**: The orchestrator previously wrote its own checkpoint — verifying only what it remembered to do, silently skipping what it forgot. The static manifest file is defined outside the orchestrator's generation context. Missing depth-owned artifacts trigger depth-agent spawns, not silent passes.

---

## THOROUGH CHECKPOINT: Pre-Depth (EVM only)

When `MODE == thorough` AND `LANGUAGE == evm`:

**Step A: Invariant Fuzz Campaign** (MANDATORY — zero budget cost)
Read template: `~/.codex/plamen/prompts/evm/phase4b-invariant-fuzz.md`
Spawn agent. Await completion. Write results to `invariant_fuzz_results.md`.
The template has a 5-minute timeout built in. Do NOT skip this to save time.

**Step B: Medusa Campaign** (MANDATORY if MEDUSA_AVAILABLE — zero budget cost)
Read the standalone Medusa prompt:
`~/.codex/plamen/prompts/shared/v2/phase4b-medusa.md`.
Spawn agent IN PARALLEL with Step A. Await completion.
Write results to `medusa_fuzz_findings.md`.

**Step C: Assert Completion**
```
ASSERT: invariant_fuzz_results.md exists (or COMPILATION_FAILED logged)
ASSERT: medusa_fuzz_findings.md exists (or MEDUSA_UNAVAILABLE logged)
IF either missing AND no failure logged -> VIOLATION: "Fuzz campaign skipped without failure reason"
```

---

## Depth Exit

When all depth-owned artifacts are present and substantial, write
`depth_exit.md` with the structured format below and stop. Do not continue into
later pipeline phases.

```markdown
- criterion: {1-4}
- rationale: {why this exit criterion was met}
- explored_paths:
- {path 1 explored by depth agents}
- {path 2 explored by depth agents}
- {path 3 explored by depth agents}
```

Exit criteria:
1. All iterations exhausted (hard cap reached)
2. Zero uncertain findings remain (all >= 0.7 confidence)
3. No confidence improvement in latest iteration (stalled)
4. Full convergence (requires >= 3 explored paths documented)

