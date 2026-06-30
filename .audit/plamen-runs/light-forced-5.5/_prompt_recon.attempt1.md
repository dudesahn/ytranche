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

You are running the **recon** phase of the Plamen smart-contract audit pipeline.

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

- **`recon_summary.md`** -- exact filename. Write your output to this exact name.
- **`design_context.md`** -- exact filename. Write your output to this exact name.
- **`attack_surface.md`** -- exact filename. Write your output to this exact name.
- **`state_variables.md`** -- exact filename. Write your output to this exact name.
- **`function_list.md`** -- exact filename. Write your output to this exact name.
- **`contract_inventory.md`** -- exact filename. Write your output to this exact name.
- **`template_recommendations.md`** -- exact filename. Write your output to this exact name.
- **`detected_patterns.md`** -- exact filename. Write your output to this exact name.
- **`setter_list.md`** -- exact filename. Write your output to this exact name.
- **`emit_list.md`** -- exact filename. Write your output to this exact name.
- **`build_status.md`** -- exact filename. Write your output to this exact name.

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

6. **Expected output artifacts:** `recon_summary.md, design_context.md, attack_surface.md, state_variables.md, function_list.md, contract_inventory.md, template_recommendations.md, detected_patterns.md, setter_list.md, emit_list.md, build_status.md`.
   Each artifact should be written by exactly one sub-agent.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before spawning ANY sub-agents, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `recon`: recon_summary.md, design_context.md, attack_surface.md, state_variables.md, function_list.md, contract_inventory.md, template_recommendations.md, detected_patterns.md, setter_list.md, emit_list.md, build_status.md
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









## RECON CLEAN HANDOFF CONTRACT (MANDATORY)

This phase may coordinate recon workers, but the final handoff is not optional
and not a placeholder exercise.

Before any long-running research, MCP/RAG probe, broad source sweep, or
large-file read, ensure every required recon artifact exists with a
substantive draft. A substantive draft may say `UNAVAILABLE` or `NOT DETECTED`
with the reason; it must not contain placeholder tokens.

Required recon artifacts:
- `recon_summary.md`
- `design_context.md`
- `attack_surface.md`
- `state_variables.md`
- `function_list.md`
- `contract_inventory.md`
- `template_recommendations.md`
- `detected_patterns.md`
- `setter_list.md`
- `emit_list.md`
- `build_status.md`

Finalization rules:
1. Treat mechanical pre-pass files as seeds. You may overwrite or enrich any
   recon artifact seeded by pre-pass if the result is more accurate.
2. `detected_patterns.md`, `setter_list.md`, and `emit_list.md` are first-class
   required outputs, not optional appendix files.
3. `build_status.md` must record attempted build/static-analysis commands or
   the explicit reason they were unavailable/skipped.
4. `recon_summary.md` must be a clean downstream handoff: target, language,
   scope, key components, detected patterns, risk themes, selected templates,
   and produced artifact list.
5. Do not leave `TODO`, `TBD`, `[LLM TO ...]`, placeholder text, or draft-only
   markers in any required recon artifact.
6. If time is nearly exhausted, stop exploration and refresh these exact files
   with the best real content available before returning.



## PRIOR PHASE OUTPUTS

The scratchpad `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` may contain deterministic recon
pre-pass artifacts. Treat them as seed material, not immutable final output.
You may overwrite or enrich any expected recon artifact when doing so makes
the handoff more accurate or removes placeholder/draft content. The final
artifact set must match the RECON CLEAN HANDOFF CONTRACT above exactly.


## MCP POLICY

When an MCP tool call returns a timeout or fails, record `[MCP: TIMEOUT]`
and switch to fallback (code analysis, grep, WebSearch). Do NOT retry
the same MCP call. MCP tools are unavailable in this runtime.

===================================================================
BEGIN STANDALONE V2 PHASE PROMPT (`prompts/evm/phase1-recon-prompt.md`):
===================================================================

# Phase 1: Recon Agent Prompt Template

> **Usage**: Orchestrator reads this file and spawns recon agents with these prompts.
> Replace `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`, `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad`, `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md`, `{network_if_provided}`, `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt`, `{scope_notes_if_provided}` with actual values. Omit lines for empty placeholders.
>
> **ORCHESTRATOR SPLIT DIRECTIVE**: Do NOT spawn a single monolithic recon agent.
> Split into **5 parallel agents** to prevent timeout and avoid overloading the
> patterns/templates lane:
>
> | Agent | Tasks | Model | Why Separate |
> |-------|-------|-------|-------------|
> | **1A: RAG-only** | TASK 0 steps 1-5 (vuln-db + Solodit) | **sonnet** | MCP calls can be slow; isolate from file I/O. Sonnet sufficient - mechanical query+format task. |
> | **1B: Docs + External + Fork** | TASK 0 step 6 (fork ancestry), TASK 3, TASK 11 | opus | Tavily web search can hang; separate from RAG |
> | **2: Build + Slither + Tests** | TASK 1, 2, 8, 9 | **sonnet** | Build/compile is blocking; Slither is fail-fast. Sonnet sufficient - tool execution + output formatting. |
> | **3A: Inventory + Patterns** | TASK 4, 5 | opus | Narrow reasoning slice; should emit early structured artifacts. |
> | **3B: Surface + Flags + Templates** | TASK 6, 7, 10 | opus | Attack surface + template synthesis remains heavy; isolate it from inventory extraction. |
>
> **CRITICAL - RAG TIMEOUT POLICY**:
> Agent 1A is **FIRE-AND-FORGET**. The orchestrator MUST NOT block on Agent 1A completion.
> - Spawn Agent 1A with `run_in_background: true`
> - **DO NOT await Agent 1A** before proceeding to Phase 2. Wait ONLY for Agents 1B, 2, and 3.
> - After Agents 1B/2/3 complete, check Agent 1A status:
>   - If complete → read its `meta_buffer.md` output
>   - If still running → **ABANDON IT**. Write a minimal empty `meta_buffer.md` with `# Meta-Buffer\n## RAG: UNAVAILABLE - agent timed out\nPhase 4b.5 RAG Validation Sweep will compensate.`
> - **Rationale**: RAG MCP calls (unified-vuln-db, Solodit) can hang indefinitely (observed: 100+ minutes with 0 output). The pipeline's real RAG safety net is Phase 4b.5 (RAG Validation Sweep), which runs after depth analysis when the pipeline has time budget. Early RAG is nice-to-have, not blocking.
>
> Agent 1A writes: `meta_buffer.md`
> Agent 1B writes: `design_context.md`, `external_production_behavior.md`, fork section of `meta_buffer.md`
> Agent 2 writes: `build_status.md`, `function_list.md`, `call_graph.md`, `state_variables.md`, `modifiers.md`, `event_definitions.md`, `external_interfaces.md`, `static_analysis.md`, `test_results.md`, `caller_map.md`, `callee_map.md`, `state_write_map.md`, `function_summary.md`
> Agent 3A writes: `contract_inventory.md`, `detected_patterns.md`
> Agent 3B writes: `attack_surface.md`, `setter_list.md`, `emit_list.md`, `constraint_variables.md`, `template_recommendations.md`
> Orchestrator writes: `recon_summary.md` (after Agents 1B, 2, 3A, 3B complete - NOT waiting for 1A)

```
Task(subagent_type="general-purpose", prompt="
You are the Reconnaissance Agent. Gather ALL information needed for the security audit.

PROJECT_PATH: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
SCRATCHPAD: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad
DOCUMENTATION: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md
NETWORK: {network_if_provided}
SCOPE_FILE: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt
SCOPE_NOTES: {scope_notes_if_provided}

## RESILIENCE RULES (apply to ALL tasks)
1. **MCP call fails/times out?** → Document the failure in the relevant output file and CONTINUE to the next task. Never retry more than once.
2. **Web search (Tavily/Solodit) fails?** → Note "UNAVAILABLE - web search failed" in output and CONTINUE. Analysis agents will compensate.
3. **Write-first principle**: Before making any slow external call (MCP, web), write whatever results you already have to the scratchpad file FIRST. This ensures partial results survive if the agent is killed.
4. **No task is blocking**: If any task is stuck, skip it, document why, and move to the next. Partial recon is better than no recon.
5. **Task-local writes are mandatory**: As soon as you finish one assigned task, write its output file immediately before moving to the next task. Do not hold multiple completed outputs in memory.

Execute these tasks IN ORDER:

## TASK 0: RAG Meta-Buffer Retrieval

### Step 1: Classify Protocol Type

| Protocol Type | Key Indicators | Query |
|---------------|----------------|-------|
| staking | stake, unstake, validator, delegation, shares | `get_common_vulnerabilities(protocol_type='staking')` |
| lending | borrow, lend, collateral, liquidation | `get_common_vulnerabilities(protocol_type='lending')` |
| dex | swap, liquidity, pool, reserves | `get_common_vulnerabilities(protocol_type='dex')` |
| vault/erc4626 | deposit, withdraw, shares, strategy | `get_common_vulnerabilities(protocol_type='vault')` |
| bridge | L1, L2, tunnel, message, relay | `get_common_vulnerabilities(protocol_type='bridge')` |
| governance | vote, propose, timelock, quorum | `get_common_vulnerabilities(protocol_type='governance')` |

### Step 2: Query unified-vuln-db for attack patterns

> **PROBE FIRST**: Before batch calls, make ONE probe call to detect MCP schema incompatibility:
> `mcp__unified-vuln-db__get_knowledge_stats()`
> - If probe **succeeds** → set `RAG_TOOLS_AVAILABLE = true`, proceed with batches below
> - If probe **fails** (API error, schema error, timeout) → set `RAG_TOOLS_AVAILABLE = false`, **skip ALL unified-vuln-db calls**, append to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/build_status.md`: `RAG_TOOLS_AVAILABLE: false - unified-vuln-db MCP probe failed: {error}. Phase 4b.5 RAG Sweep will use WebSearch fallback.`
> - If probe succeeds, also append: `RAG_TOOLS_AVAILABLE: true`

> **PARALLELIZATION DIRECTIVE**: Make MCP calls in PARALLEL batches, not sequentially.
> **Batch 1** (single message, all in parallel): calls 1-3 below.
> **Batch 2** (single message, all in parallel): calls 4-5 below.
> Do NOT wait for Batch 1 results before starting Batch 2 unless results from Batch 1 determine Batch 2 parameters.

**If RAG_TOOLS_AVAILABLE = false**: Skip Batch 1 and Batch 2 entirely. Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/meta_buffer.md`: `## RAG: UNAVAILABLE - MCP tools failed probe. Phase 4b.5 will compensate.`

**Batch 1** - call ALL of these in a single message:
1. mcp__unified-vuln-db__get_common_vulnerabilities(protocol_type='{TYPE}')
2. mcp__unified-vuln-db__get_attack_vectors(bug_class='{relevant pattern}')
   → For each external dependency (e.g., 'staking receipt donation', 'cross-chain timing')
3. mcp__unified-vuln-db__get_root_cause_analysis(bug_class='{detected pattern}')

**Batch 2** - call ALL of these in a single message:
4. **MANDATORY**: mcp__unified-vuln-db__search_solodit_live(protocol_category=['{DeFi/Bridge/etc.}'], tags=['{relevant}'], language='Solidity', quality_score=3, sort_by='Quality', max_results=20)
5. If SEMI_TRUSTED_ROLE detected: search_solodit_live(keywords='reward compound timing front-run keeper', impact=['HIGH','MEDIUM'], max_results=15)

### Step 6: Fork Ancestry Research
Read ~/.codex/plamen/agents/skills/evm/fork-ancestry/SKILL.md and execute all 4 steps:
1. Detect fork indicators (grep for known parent signatures)
2. Query known parent issues via Solodit + Tavily
3. Analyze divergences between fork and parent
4. Append results to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/meta_buffer.md under "## Fork Ancestry Analysis"

> **SKIP POLICY**: If Tavily or Solodit calls fail in step 2, write "Fork ancestry: web search unavailable - manual review needed" and continue to step 3 using only code-level divergence analysis.

### Step 3: Synthesize into /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/meta_buffer.md

Use this output format:
```markdown
# Meta-Buffer: {PROTOCOL_NAME} ({PROTOCOL_TYPE})
## Protocol Classification
- **Type**: {protocol_type}
- **Key Indicators**: {what patterns led to classification}
## Common Vulnerabilities for {PROTOCOL_TYPE}
| Category | Frequency | Key Functions to Check |
## Attack Vectors for External Dependencies
### {DEP_NAME}
- **Bug Class**: {relevant bug class}
- **Attack Steps**: {from get_attack_vectors}
## Root Cause Analysis
### {BUG_CLASS}
- **Why This Happens**: {root cause}
- **What to Look For**: {methodology hints}
## Questions for Analysis Agents
1. {question derived from common vulnerabilities}
2. {question derived from attack vectors}
## Timing-Sensitive Operations (if SEMI_TRUSTED_ROLE detected)
| Operation | Timing Pattern | User Exploitation Vector | RAG Matches |
## Code Patterns to Grep
- `{pattern}` - related to {vulnerability class}
```

## TASK 1: Build Environment

> **PATH note**:
> On Windows, `forge`/`anvil`/`cast` may not be in the default PowerShell PATH.
> If `forge` is not found on first attempt:
> 1. try `$env:Path += ";$HOME\\.foundry\\bin"`
> 2. if still missing, call the explicit binary path such as
>    `~/.foundry/bin/forge`
> 3. record the fallback used in `build_status.md`

1. Check for foundry.toml or hardhat.config.js
2. If Hardhat only: create minimal foundry.toml scaffold
3. Run `npm install` or `yarn` if needed
3b. **Dependency Recovery** (before first build attempt):
   - Run `git submodule update --init --recursive` (resolves lib/ dependencies)
   - If lib/ directory is missing or empty after submodule update: run `forge install`
   - Install forge-std if not present: `forge install foundry-rs/forge-std --no-git`
3c. **Compilation Weight Check** (before first build attempt):
   Count total `.sol` files: `find /Users/dudesahn/Documents/GitHub/codex/review/ytranche -name "*.sol" | wc -l`
   Read `foundry.toml` for `via-ir` and `auto_detect_solc` settings.
   Assess compilation weight:
   - **HEAVY** (any of: >500 `.sol` files, `via-ir = true` + >200 files, `auto_detect_solc = true` + multiple pragma versions in src/): Add `threads = 2` to `[profile.default]` in foundry.toml if not already set. Record `COMPILE_WEIGHT: heavy (threads capped at 2)` in build_status.md.
   - **MODERATE** (200-500 `.sol` files without via-ir): Add `threads = 3` if not already set. Record `COMPILE_WEIGHT: moderate`.
   - **LIGHT** (<200 files): No change needed. Record `COMPILE_WEIGHT: light`.
   If `auto_detect_solc = true` and all src/ pragmas use the same minor version (e.g., all `^0.8.x`): pin `solc_version` to the highest patch and set `auto_detect_solc = false`. This prevents Foundry from spawning multiple solc versions.
   **Do NOT modify** profiles other than `[profile.default]` — specialized profiles (medusa, invariant) may have intentional settings.
4. Run `forge build`
5. If build fails: read error output, apply targeted fix from this recovery ladder:
   - **Missing import/dependency** → `forge install {dep} --no-git` (extract dep name from error)
   - **Remapping error** → Verify remappings.txt against lib/ subdirectories, auto-generate if missing
   - **Compiler version mismatch** → Check pragma, run `forge build --use {required_version}`
   - **Stack too deep** → Add `--via-ir` flag to foundry.toml `[profile.default]`
   - **Interface mismatch / abstract contract** → May need draft implementation, document and skip
   Retry after each fix (max 5 attempts total, was 3)
6. If build fails after 5 attempts, document failure reason and continue
7. Probe Medusa availability: run `medusa --version`. If available, record version. If not found, record unavailable.

Write build result to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/build_status.md
Include: `MEDUSA_AVAILABLE: true/false` (and version if available)
Include: `REPO_SHAPE: squashed_import` if `git rev-list --count HEAD` returns 1, otherwise `REPO_SHAPE: normal_dev`. This tells FORK_ANCESTRY whether git history analysis is useful.

## TASK 2: Static Analysis Artifacts

### Pre-Slither Compatibility: hardhat-dependency-compiler fix
`hardhat-dependency-compiler` creates temp `.sol` files under `contracts/hardhat-dependency-compiler/`, compiles them, then **deletes** them. Slither's `crytic-compile` crashes with `InvalidCompilation: Unknown file` because it expects all source paths from `build-info` to exist on disk. No upstream fix exists ([slither#1283](https://github.com/crytic/slither/issues/1283), open since 2022).

**Detection**: Grep `hardhat.config.js` (or `.ts`) for `dependencyCompiler` or `hardhat-dependency-compiler`.

**If detected**:
1. Check if `keep: true` is already present in the `dependencyCompiler` config block
2. If NOT present: add `keep: true` to the config object and recompile (`npx hardhat clean && npx hardhat compile --force`)
3. Verify `contracts/hardhat-dependency-compiler/` directory exists after recompile
4. Log in build_status.md: `HARDHAT_DEPENDENCY_COMPILER: detected, keep: true applied`

**If not detected**: skip this step.

### Slither Fail-Fast Policy
Slither can crash on projects with namespace imports (`import X as Y`), mixed compiler versions, or unusual AST structures. Do NOT retry endlessly.

**Call-graph artifact hygiene (Codex)**:
- If any CLI fallback or auxiliary analysis generates `*.call-graph.dot`,
  `all_contracts.call-graph.dot`, or other call-graph DOT files in the project
  root, move them into `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/artifacts/call-graphs/` immediately.
- Create `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/artifacts/call-graphs/` if it does not exist.
- `call_graph.md` should reference that folder as the location of raw DOT
  artifacts. Do NOT leave generated graph files in the project root.
- If no DOT artifacts are generated, still keep `call_graph.md` in the
  scratchpad as the canonical textual summary.

**Procedure**:
1. Make ONE probe call: `mcp__slither-analyzer__list_contracts(path=/Users/dudesahn/Documents/GitHub/codex/review/ytranche)`
2. If the probe **succeeds** → proceed with all MCP calls below
3. If the probe **fails** (error, timeout, crash) → set `SLITHER_AVAILABLE = false`, skip ALL remaining MCP Slither calls, jump directly to **grep fallback** below
4. If any subsequent MCP call fails after probe succeeded → skip remaining MCP calls, use grep fallback for what's left

**If SLITHER_AVAILABLE = true**, call MCP tools:
- mcp__slither-analyzer__list_functions → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_list.md
- mcp__slither-analyzer__export_call_graph → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/call_graph.md
- mcp__slither-analyzer__analyze_state_variables → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_variables.md
- mcp__slither-analyzer__analyze_modifiers → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/modifiers.md
- mcp__slither-analyzer__analyze_events → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/event_definitions.md

**If SLITHER_AVAILABLE = false**, use grep fallback (ALL of these):
- Grep `function ` in all .sol files (exclude mocks/, node_modules/) → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_list.md
- Grep `modifier ` → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/modifiers.md
- Grep `event ` → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/event_definitions.md
- Grep state variable declarations → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_variables.md
- Note "Call graph unavailable - Slither failed" in /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/call_graph.md
- Append to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/build_status.md: "SLITHER: UNAVAILABLE - {error message}. Grep fallback used. Depth agents must compensate for missing static analysis."
- If any prior fallback step produced root-level DOT graph files, move them to
  `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/artifacts/call-graphs/` and note that relocation in
  `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/call_graph.md`.

**Farofino fallback**: When SLITHER_AVAILABLE = false, also run:
- mcp__farofino__aderyn_audit(contract_path={path_with_forward_slashes}) → append results to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/static_analysis.md under "## Aderyn Static Analysis"
- mcp__farofino__pattern_analysis(contract_path={path_with_forward_slashes}) → append results to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/static_analysis.md under "## Pattern Analysis"

**CRITICAL (Windows)**: The `contract_path` parameter MUST use forward slashes only.
If `/Users/dudesahn/Documents/GitHub/codex/review/ytranche` contains backslashes, convert them: `D:\foo\bar` → `D:/foo/bar`.
Farofino's contract resolution fails with backslash paths on Windows.

If farofino tools also fail, document and continue with grep-only fallback.

Grep interfaces directory → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/external_interfaces.md (always, regardless of Slither status)

### TASK 2.1: Derived Graph Artifacts (depth-agent inputs)

Produce four uniform-schema derived artifacts that downstream phases consume
via Read (NOT via MCP). Depth/verify phases run under the V2 driver with MCP
disabled; freezing these as files at recon time means every later phase has
the same caller/callee/state-write context deterministically.

**Schema contract — ALL 5 LANGUAGES emit identical structure.** Every file
opens with a status header so the driver and downstream agents can cheap-
check availability with a single grep:

```
> **Status**: POPULATED | UNAVAILABLE: {reason}
> **Source**: {Slither MCP | grep fallback}
> **Generated**: {timestamp UTC}
```

#### Artifact 1: `caller_map.md`

For every function in scope, list its callers. Sorted by `Callee` then `Caller`.

| Callee | Caller | Call Site |
|--------|--------|-----------|
| `Contract.fn(sig)` | `Contract.fn(sig)` | `file.sol:L123` |

**Generation (SLITHER_AVAILABLE = true)**: Iterate over `function_list.md`.
For each function F, call `mcp__slither-analyzer__list_function_callers(path, F)`.
Emit one row per caller.

**Generation (SLITHER_AVAILABLE = false)**: For each function name in
`function_list.md`, grep `\bfnName\s*\(` across all .sol files in scope
(excluding mocks/, node_modules/, test/). Record the containing function
and line. Accept that grep fallback is approximate — note limitation in
status header: `UNAVAILABLE: Slither down, grep fallback is approximate`.

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/caller_map.md`.

#### Artifact 2: `callee_map.md`

Inverse direction. Sorted by `Caller` then `Callee`.

| Caller | Callee | Call Site |
|--------|--------|-----------|
| `Contract.fn(sig)` | `Contract.fn(sig)` | `file.sol:L145` |

**Generation (SLITHER_AVAILABLE = true)**: For each function F, call
`mcp__slither-analyzer__list_function_callees(path, F)`. Include both
internal and external callees — external callees use the form
`<External>.fn(sig)` or `<low-level-call>` where the target is not known
statically.

**Generation (fallback)**: Parse each function body in the source and grep
for `\.\w+\s*\(` patterns. Approximate.

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/callee_map.md`.

#### Artifact 3: `state_write_map.md`

For every state variable, list every function that writes it. The `Access`
column distinguishes set / delete / increment / decrement / assembly-sstore.

| State Variable | Writer Function | Write Site | Access |
|----------------|-----------------|------------|--------|
| `Pool.totalBorrows` | `Pool.borrow(uint256)` | `Pool.sol:L89` | inc |

**Generation (SLITHER_AVAILABLE = true)**: From `state_variables.md`
(already produced above via `analyze_state_variables`), cross-reference
each variable against every function's state-writes set. Slither's
`FunctionModel` includes state writes directly; aggregate by variable.

**Generation (fallback)**: Grep assignment patterns per state variable:
`\bvarName\s*(=|\+=|-=|\*=|/=|\.pop\(|\.push\(|delete\s+varName)`. Each
match is a writer.

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_write_map.md`.

#### Artifact 4: `function_summary.md`

One-line-per-function dense context. This is the **primary depth-agent
input** — when a depth agent inspects a finding at `Pool.deposit`, it can
grep this file for that row and immediately see visibility, modifiers,
caller count, callee count, state-var touch set.

| Function | Visibility | Modifiers | #Callers | #Callees | State Reads | State Writes |
|----------|-----------|-----------|----------|----------|-------------|--------------|
| `Pool.deposit(uint256)` | external | nonReentrant,whenNotPaused | 3 | 5 | balance,totalSupply | balance,shares |

**Generation (SLITHER_AVAILABLE = true)**: Aggregate per-function from
`function_list.md` + `modifiers.md` + the caller/callee/state-write maps
produced above. `#Callers` = row count in `caller_map.md` for that
callee. `#Callees` = row count in `callee_map.md` for that caller.
State Reads/Writes are comma-separated variable names (deduplicated).

**Generation (fallback)**: Same aggregation from the grep-produced artifacts.

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_summary.md`.

### Driver gating (informational)

The four derived artifacts are NOT in `never_cut`. If Slither is unavailable
and grep fallback is used, the status header must state so — downstream
agents treat `UNAVAILABLE` status as "use source code Read tool for caller
lookups" and record the degradation in `violations.md`. Empty files are
equivalent to missing for the purpose of the UNAVAILABLE check.

## TASK 3: Documentation Context
1. Read README.md, docs/ folder, or fetch provided URL
2. Extract: protocol purpose, key invariants, trust model, external dependencies
3. If no docs: note 'Inferring purpose from code'
4. **Operational Implications** (MANDATORY): Immediately after documenting Key Invariants, add a subsection to design_context.md:

```
## Operational Implications
State what each invariant means for how the system works — not what it checks,
but what it tells you about the system's accounting model.
Derive these from the invariant formulas and the mapping signatures in the code.
Each implication must reference specific data structure signatures or formula
components — restating the invariant in different words is not an implication.
```

5. **Trust Assumption Table** (MANDATORY): From ASSUMPTIONS.txt, docs, README, code comments, and access control patterns, extract ALL trust assumptions into a structured table in design_context.md:

| # | Actor | Trust Level | Assumption | Source |
|---|-------|-------------|------------|--------|
| 1 | {role} | FULLY_TRUSTED | Will not act maliciously | {source} |
| 2 | {role} | SEMI_TRUSTED(bounds: {on-chain limit}) | Cannot exceed {stated bounds} | {source} |
| 3 | - | PRECONDITION | {config state assumed at launch} | {source} |

Trust levels: `FULLY_TRUSTED` (will not act maliciously - e.g., multisig, governance, DAO), `SEMI_TRUSTED(bounds: ...)` (bounded by on-chain parameters), `PRECONDITION` (deployment/config state assumption), `UNTRUSTED` (default for users, external contracts).
If no explicit trust documentation exists, infer from access control patterns (onlyOwner, role modifiers, multisig references) and note `Source: inferred`.

Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/design_context.md

## TASK 4: Contract Inventory
1. Run `wc -l` on all .sol files (exclude lib/, node_modules/)
2. List contracts with line counts
3. **Scope filtering**: If SCOPE_FILE is set, read it and mark contracts as IN_SCOPE or OUT_OF_SCOPE accordingly. Only IN_SCOPE contracts are primary audit targets. If SCOPE_NOTES is set, use them to further refine scope (e.g., "focus on vault module" → prioritize vault-related contracts). If neither is set, all non-library contracts are in scope.
4. **Inheritance chain analysis**: For each contract, extract its `is` clause. Build a dependency tree:
   - Identify parent contracts that are NOT in scope but ARE inherited by in-scope contracts
   - For each such parent: check if it contains conditional logic (if/else, modifiers with conditions) or virtual functions that child contracts override
   - Flag parents with conditional logic as `PARENT_CONDITIONAL_OVERRIDE` - these require standalone analysis because child behavior depends on parent branch paths that breadth agents may not trace
5. **Parent standalone flag**: If any `PARENT_CONDITIONAL_OVERRIDE` parents exist, list them with:
   | Parent Contract | Path | In Scope? | Overridden By | Conditional Logic? | Flag |
Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/contract_inventory.md

## TASK 5: Attack Surface Discovery
For EACH external dependency found in code:
1. Identity (name, interface, type: token/staking/bridge/oracle/etc.)
2. Interaction points (functions called, locations)
3. Token nature (ERC20? Can be transferred to protocol unsolicited?)
4. Return-value tokens (Does calling this return transferable tokens?)
5. Side effects (auto-claimed rewards, state changes)
6. State coupling (what protocol state depends on this)

Create Token Flow Matrix:
| Token | Type | Entry Functions | State Tracking | Accounting Queries Affected? | Unsolicited Transfer? | Side-Effect? | Return-Value? |

For **Accounting Queries Affected?**: List ALL protocol queries whose return value changes if this token is transferred unsolicited - not just `balanceOf(this)` but also delegation queries, staking queries, share balance queries, reward queries, etc.
For **Unsolicited Transfer?**: Can this token be sent to the protocol contract without calling any protocol function? (direct ERC20 transfer, staking on behalf of, delegation to)

### Signal Elevation Tags

During attack surface analysis, tag risk signals that warrant explicit follow-up with `[ELEVATE]`:

Apply `[ELEVATE]` when you observe:
- Proxy/upgradeable storage layout (delegatecall with storage slots) → `[ELEVATE:STORAGE_LAYOUT] Verify storage slot alignment across proxy and implementation`
- Single mapping entry per user (no nonce/epoch key) → `[ELEVATE:SINGLE_ENTRY] Analyze user-level DoS from single entry constraint`
- Fork ancestry match (Yearn, Compound, Aave pattern detected) → `[ELEVATE:FORK_ANCESTRY:{parent}] Verify known {parent} vulnerability classes addressed`
- Asymmetric branch sizes in profit/loss or deposit/withdraw logic → `[ELEVATE:BRANCH_ASYMMETRY] Verify state completeness in shorter branch (Rule 17)`
- MULTI_TOKEN_STANDARD detected AND function takes both token address + id parameter → `[ELEVATE:TYPE_DISCRIMINATOR] Verify all token operations in function branch on type, not just the primary one`
- `initialize()` without `initializer` modifier → `[ELEVATE:REINIT_RISK] Verify reinitialization protection`
- Assembly blocks (`assembly { }`) → `[ELEVATE:INLINE_ASSEMBLY] Verify memory safety, return data handling, and calldata reads (calldataload at hardcoded offsets) in assembly`

Write `[ELEVATE]` tags directly into the relevant section of `attack_surface.md`.

Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/attack_surface.md

## TASK 6: Pattern Detection
Grep for these patterns (exclude lib/, test/, mocks/):

| Pattern | Flag |
|---------|------|
| `interval\|epoch\|period\|duration` | TEMPORAL |
| `oracle\|latestRoundData\|TWAP\|chainlink\|slot0\|sqrtPrice\|getSlot0` | ORACLE |
| `random\|keccak256.*block\|prevrandao\|VRF` | RANDOMNESS_WEAK_SOURCE |
| `keccak256.*%\|uint.*%.*length\|modulo\|select.*index\|pick.*winner` | RANDOMNESS_DETERMINISTIC_SELECTION |
| `flashLoan\|flash\|callback.*amount` | FLASH_LOAN |
| `IUniswapV2Router\|IUniswapV3Pool\|IBalancerVault\|swap.*token\|addLiquidity\|removeLiquidity\|getReserves\|IVault.*swap\|IPool.*swap` | FLASH_LOAN_EXTERNAL |
| `ERC4626\|vault\|deposit.*shares` | ERC4626 |
| `delegation\|staking.*receipt\|liquid.*staking\|getLiquidRewards\|unbond\|stake.*share\|validator\|deposit.*voucher\|withdraw.*voucher\|claimReward` | STAKING_RECEIPT |
| `balanceOf.*this\|address.*balance` | BALANCE_DEPENDENT |
| `bridge\|L1\|L2\|tunnel\|messenger\|crossChain` | CROSS_CHAIN |
| `onlyBot\|onlyOperator\|onlyKeeper\|BOT_ROLE` | SEMI_TRUSTED_ROLE |
| `reinitializer\|V2\|V3\|_deprecated\|migrat\|upgrade\|legacy` | MIGRATION |
| `shares\|allocation\|distribute\|pro.rata\|proportional\|vest` | SHARE_ALLOCATION |
| `rate\|rebase\|supply\|mint.*burn\|emission\|inflation\|peg\|price.*cap\|price.*floor` | MONETARY_PARAMETER |
| `mulDiv\|mulWad\|divWad\|rayMul\|rayDiv\|FullMath\.mulDiv` (AND codebase also contains `1e6\|1e8\|decimals()\|10 \*\*\|feed\.decimals`) | MIXED_DECIMALS |
| `IERC6909\|ERC6909\|IERC1155\|ERC1155\|onERC1155Received` | MULTI_TOKEN_STANDARD |
| `ecrecover\|ECDSA.recover\|SignatureChecker\|isValidSignature\|EIP712\|domainSeparator\|_domainSeparatorV4\|permit(` | HAS_SIGNATURES |
| `proxy\|upgradeable\|diamond\|delegatecall\|sstore\|sload\|assembly\s*{` | STORAGE_LAYOUT |
| `lzReceive\|ccipReceive\|receiveWormholeMessages\|_nonblockingLzReceive\|setPeer\|setTrustedRemote\|setTrustedRemoteAddress\|onOFTReceived` | CROSS_CHAIN_MSG |
| `_safeMint\|safeTransfer\|onERC721Received\|onERC1155Received\|tokensReceived\|onTransferReceived\|onFlashLoan\|executeOperation\|FlashCallback\|beforeSwap\|afterSwap` | OUTCOME_CALLBACK |
| `depositFor\(\|stakeFor\(\|delegateTo\(\|mintFor\(\|withdrawFor\(\|OnBehalf\(\|claimFor\(\|harvestFor\(\|compoundFor\(` OR (`approve\(\|safeApprove\(\|increaseAllowance\(\|permit\(.*deadline` AND `multicall\|batch\|aggregate\|loop.*approve\|for.*approve`) | MULTI_STEP_OPS |
| `IUniswapV2Router\|IUniswapV3Pool\|IUniswapV4Pool\|IBalancerVault\|IWeightedPool\|IAToken\|ILendingPool\|IPool\(aave\)\|ICToken\|IComptroller\|ICurvePool\|IStableSwap\|IChainlinkAggregator\|AggregatorV3Interface\|IStETH\|IWstETH\|IContinuousClearingAuction` (EXCLUDE: @openzeppelin generic utilities, solmate, solady — only flag when calling protocol-specific functions) | NAMED_EXTERNAL_PROTOCOL |
| `.call{value\|.call(\|.delegatecall(` targeting non-hardcoded address after state change | OUTCOME_CALLBACK_LOW_LEVEL |
| `deadline\|claimPeriod\|default.*selection\|fallback.*assign\|getDefault\|expir` AND time-gated with fallback path | OUTCOME_DELAY |

Write detected flags to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/detected_patterns.md

## TASK 7: Prep Artifacts
From function_list.md, extract:
- Setter/admin functions → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/setter_list.md
- Emit statements → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/emit_list.md
- min/max/cap/limit/rate/fee/threshold/factor/multiplier/ratio/weight/duration/delay/period variables → /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/constraint_variables.md
  Mark ⚠️ UNENFORCED for variables with setters but no enforcement
- Permissionless public/external functions that emit events or modify shared state → append to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/setter_list.md under "## Permissionless State-Modifiers"

### Setter×Emit Cross-Reference (append to setter_list.md)
For each setter function in setter_list.md, check if it emits an event:
| Setter Function | Contract | Emits Event? | Event Name | Missing? |
If a setter modifies a parameter used in user-facing logic but emits NO event → flag as ⚠️ SILENT SETTER (potential monitoring blind spot, Info-level signal for report).

## TASK 8: Run Slither Detectors

**If SLITHER_AVAILABLE = true** (from TASK 2 probe):
Run: reentrancy-eth, reentrancy-no-eth, unchecked-transfer, divide-before-multiply,
     costly-loop, calls-loop, dead-code, unused-state

**If SLITHER_AVAILABLE = false**:
Skip Slither detectors entirely. Instead, run targeted grep checks:
- Grep for `.call{` or `.call(` after state changes (manual reentrancy check)
- Grep for `/ ` followed by `* ` on same variable (divide-before-multiply)
- Grep for loops containing `.length` on storage arrays (costly-loop)
- Grep for external calls inside loops (calls-loop)
Write grep results to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/static_analysis.md with header: "SLITHER UNAVAILABLE - grep-based fallback. Coverage is limited."

Also grep for unused struct fields (defined but never read) → append to static_analysis.md
Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/static_analysis.md

**OpenGrep PRE-CHECK (v2.5.0)**: The Python recon prepass may have run OpenGrep
(cross-ecosystem SARIF scanner). Check if `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/opengrep_findings.md`
exists. If it does, read it and APPEND its findings to `static_analysis.md`
under `## OpenGrep Findings`. This is complementary to Slither — do not skip
grep-based analysis even if OpenGrep produced results.

## TASK 9: Run Test Suite
Detect framework and run: `forge test` or `npx hardhat test`
If tests fail, note count and names at top of output as TEST HEALTH WARNING (Info-level signal).
Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/test_results.md

## TASK 10: Template Recommendations
Based on detected patterns and attack surface, recommend analysis templates.

For EACH recommended template, provide instantiation parameters:

### Template: [TEMPLATE_NAME]
**Trigger**: [what pattern triggered this]
**Relevance**: [why this matters for this protocol]
**Instantiation Parameters**:
- {PARAM_1}: [specific value from this protocol]
- {PARAM_2}: [specific value]
...
**Key Questions**:
1. [Protocol-specific question]
2. [Protocol-specific question]

Available templates (in ~/.codex/plamen/agents/skills/):
- CROSS_CHAIN_TIMING - for cross-chain messaging, rate sync
- STAKING_RECEIPT_TOKENS - for delegation/staking receipts
- SEMI_TRUSTED_ROLES - for BOT/OPERATOR/KEEPER analysis
- TOKEN_FLOW_TRACING - for balanceOf(this) dependencies
- ZERO_STATE_RETURN - for first depositor, empty state
- MIGRATION_ANALYSIS - for token migrations, V1/V2 upgrades, stranded assets
- TEMPORAL_PARAMETER_STALENESS - for cached parameters in multi-step operations
- EVENT_CORRECTNESS - for protocols with >15 events (optional, verify emit parameter accuracy)
- SHARE_ALLOCATION_FAIRNESS - for share/token allocation fairness, late-entry attacks, queue gaming
- FLASH_LOAN_INTERACTION - for flash loan attack modeling, atomic sequence analysis
- ORACLE_ANALYSIS - for oracle staleness, decimals, TWAP, failure modes
- ECONOMIC_DESIGN_AUDIT - for monetary parameter analysis, rate/emission sustainability
- EXTERNAL_PRECONDITION_AUDIT - for external contract interface-level precondition inference
- VERIFICATION_PROTOCOL - always used by verifiers

---

## BINDING MANIFEST (MANDATORY)

> **CRITICAL**: This manifest BINDS pattern detection to agent spawning. The orchestrator MUST spawn an agent for every template marked `Required: YES`.

After listing all recommended templates, output this binding manifest:

```markdown
## BINDING MANIFEST

| Template | Pattern Trigger | Required? | Reason |
|----------|-----------------|-----------|--------|
| SEMI_TRUSTED_ROLES | SEMI_TRUSTED_ROLE flag | {YES/NO} | {if YES: specific pattern found} |
| TOKEN_FLOW_TRACING | BALANCE_DEPENDENT flag | {YES/NO} | {if YES: balanceOf(this) count} |
| MIGRATION_ANALYSIS | MIGRATION flag | {YES/NO} | {if YES: patterns found} |
| CROSS_CHAIN_TIMING | CROSS_CHAIN flag | {YES/NO} | {if YES: bridge patterns} |
| STAKING_RECEIPT_TOKENS | Receipt token detected | {YES/NO} | {if YES: token type} |
| ZERO_STATE_RETURN | ERC4626/first-depositor pattern | {YES/NO} | {if YES: vault pattern} |
| TEMPORAL_PARAMETER_STALENESS | TEMPORAL flag | {YES/NO} | {if YES: multi-step ops with cached params} |
| EVENT_CORRECTNESS | >15 events in event_definitions.md | {YES/NO} | {if YES: event count} |
| SHARE_ALLOCATION_FAIRNESS | SHARE_ALLOCATION flag | {YES/NO} | {if YES: share/allocation pattern found} |
| FLASH_LOAN_INTERACTION | FLASH_LOAN flag | {YES/NO} | {if YES: flash loan patterns found} |
| FLASH_LOAN_INTERACTION | FLASH_LOAN_EXTERNAL flag | {YES/NO} | {if YES: external DEX/pool/vault interactions detected} |
| ORACLE_ANALYSIS | ORACLE flag | {YES/NO} | {if YES: oracle patterns found} |
| ECONOMIC_DESIGN_AUDIT | MONETARY_PARAMETER flag | {YES/NO} | {if YES: monetary parameter setters found} |
| EXTERNAL_PRECONDITION_AUDIT | External interactions detected | {YES/NO} | {if YES: external contract count} |
| STORAGE_LAYOUT_SAFETY | STORAGE_LAYOUT flag | {YES/NO} | {if YES: proxy/delegatecall/assembly patterns found} |
| CROSS_CHAIN_MESSAGE_INTEGRITY | CROSS_CHAIN_MSG flag | {YES/NO} | {if YES: lzReceive/ccipReceive/setPeer patterns found} |
| INTEGRATION_HAZARD_RESEARCH | NAMED_EXTERNAL_PROTOCOL flag | {YES/NO} | {if YES: list detected protocols — e.g., "Uniswap V3, Chainlink"} |

### Binding Rules
- SEMI_TRUSTED_ROLE flag detected → SEMI_TRUSTED_ROLES **REQUIRED**
- BALANCE_DEPENDENT flag detected → TOKEN_FLOW_TRACING **REQUIRED**
- STAKING_RECEIPT flag detected → STAKING_RECEIPT_TOKENS **REQUIRED**
- MIGRATION flag detected → MIGRATION_ANALYSIS **REQUIRED**
- CROSS_CHAIN flag detected → CROSS_CHAIN_TIMING **REQUIRED**
- TEMPORAL flag detected → TEMPORAL_PARAMETER_STALENESS **REQUIRED**
- SHARE_ALLOCATION flag detected → SHARE_ALLOCATION_FAIRNESS **REQUIRED**
- FLASH_LOAN flag detected → FLASH_LOAN_INTERACTION **REQUIRED**
- FLASH_LOAN_EXTERNAL flag detected → FLASH_LOAN_INTERACTION **REQUIRED**
- ORACLE flag detected → ORACLE_ANALYSIS **REQUIRED**
- MONETARY_PARAMETER flag detected → ECONOMIC_DESIGN_AUDIT **REQUIRED**
- External interactions detected in attack_surface.md → EXTERNAL_PRECONDITION_AUDIT **REQUIRED**
- ERC4626 flag detected → ZERO_STATE_RETURN **REQUIRED**
- STORAGE_LAYOUT flag detected → STORAGE_LAYOUT_SAFETY **REQUIRED**
- CROSS_CHAIN_MSG flag detected → CROSS_CHAIN_MESSAGE_INTEGRITY **REQUIRED**
- NAMED_EXTERNAL_PROTOCOL flag detected → INTEGRATION_HAZARD_RESEARCH **REQUIRED** (injectable into depth-external)
- MIXED_DECIMALS flag detected → DIMENSIONAL_ANALYSIS **niche agent** RECOMMENDED (standalone agent, 1 budget slot)

### Injectable Skills
{List any injectable skills recommended based on protocol type classification}
- If protocol_type == 'vault': Recommend VAULT_ACCOUNTING injectable (from ~/.codex/plamen/agents/skills/injectable/vault-accounting/SKILL.md)
- If protocol_type == 'lending': Recommend LENDING_PROTOCOL_SECURITY injectable (from ~/.codex/plamen/agents/skills/injectable/lending-protocol-security/SKILL.md)
- If protocol_type == 'dex_integration': Recommend DEX_INTEGRATION_SECURITY injectable (from ~/.codex/plamen/agents/skills/injectable/dex-integration-security/SKILL.md)
- If protocol_type == 'governance': Recommend GOVERNANCE_ATTACK_VECTORS injectable (from ~/.codex/plamen/agents/skills/injectable/governance-attack-vectors/SKILL.md)
- If protocol_type == 'nft': Recommend NFT_PROTOCOL_SECURITY injectable (from ~/.codex/plamen/agents/skills/injectable/nft-protocol-security/SKILL.md)
- If protocol_type == 'account_abstraction': Recommend ACCOUNT_ABSTRACTION_SECURITY injectable (from ~/.codex/plamen/agents/skills/injectable/account-abstraction-security/SKILL.md)
- If protocol_type == 'outcome_determinism': Recommend OUTCOME_DETERMINISM injectable (from ~/.codex/plamen/agents/skills/injectable/outcome-determinism/SKILL.md)
- Inject Into: See skill-index.md for merge target per injectable

### Niche Agent Binding Rules
- MISSING_EVENT flag detected (setter_list.md has MISSING EVENT entries OR emit_list.md shows state-changing functions without events) → EVENT_COMPLETENESS **niche agent** REQUIRED
- HAS_SIGNATURES flag detected (ecrecover/ECDSA.recover/permit/EIP712/domainSeparator/nonces/isValidSignature patterns found) → SIGNATURE_VERIFICATION_AUDIT **niche agent** REQUIRED
- DOCUMENTATION is non-empty AND contains testable protocol claims (fee structures, thresholds, permissions, distribution logic) → SPEC_COMPLIANCE_AUDIT **niche agent** REQUIRED (set `HAS_DOCS` flag)
- HAS_MULTI_CONTRACT flag detected (2+ in-scope contracts AND constraint_variables.md shows shared parameters/formulas across contracts) → SEMANTIC_CONSISTENCY_AUDIT **niche agent** REQUIRED
- MULTI_STEP_OPS flag detected (approve/safeApprove/increaseAllowance/permit or depositFor/stakeFor/delegateTo/mintFor/withdrawFor/OnBehalf/claimFor/harvestFor/compoundFor patterns found) → MULTI_STEP_OPERATION_SAFETY **niche agent** REQUIRED
- OUTCOME_CALLBACK flag detected (onERC721Received/onERC1155Received/tokensReceived/onTransferReceived/onFlashLoan/executeOperation patterns found) → CALLBACK_RECEIVER_SAFETY **niche agent** REQUIRED

### Niche Agents (Phase 4b - standalone focused agents, 1 budget slot each)

| Niche Agent | Trigger | Required? | Reason |
|-------------|---------|-----------|--------|
| EVENT_COMPLETENESS | MISSING_EVENT flag (setter_list.md / emit_list.md) | {YES/NO} | {if YES: N setters without events found} |
| SIGNATURE_VERIFICATION_AUDIT | HAS_SIGNATURES flag (detected_patterns.md) | {YES/NO} | {if YES: signature patterns found - ecrecover/ECDSA/permit/EIP712} |
| SEMANTIC_CONSISTENCY_AUDIT | HAS_MULTI_CONTRACT flag (contract_inventory.md + constraint_variables.md) | {YES/NO} | {if YES: N shared parameters/formulas across M contracts} |
| MULTI_STEP_OPERATION_SAFETY | MULTI_STEP_OPS flag (detected_patterns.md) | {YES/NO} | {if YES: approve/safeApprove/increaseAllowance/permit or depositFor/stakeFor/delegateTo/OnBehalf patterns found} |
| CALLBACK_RECEIVER_SAFETY | OUTCOME_CALLBACK flag (detected_patterns.md) | {YES/NO} | {if YES: callback handler patterns found - onERC721Received/tokensReceived/etc.} |
| SPEC_COMPLIANCE_AUDIT | HAS_DOCS flag (non-empty DOCUMENTATION with testable claims) | {YES/NO} | {if YES: docs contain testable claims} |
| DIMENSIONAL_ANALYSIS | MIXED_DECIMALS flag (mulDiv/mulWad + 1e6/1e8/decimals()/10** in scope) | {YES/NO} | {if YES: mixed-decimal fixed-point arithmetic detected — standalone DA agent} |

### Manifest Summary
- **Total Required Breadth Agents**: {count of YES in skill templates}
- **Total Required Niche Agents**: {count of YES in niche agents}
- **Total Optional Agents**: {count of NO with recommendation}
- **HARD GATE**: Orchestrator MUST spawn agent for each REQUIRED template AND each REQUIRED niche agent
```

---

Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/template_recommendations.md

## TASK 11: External Contract Verification (MANDATORY)

> **SKIP POLICY**: Steps 2-3 and 5-6 depend on external calls (EVM chain data, farofino, tavily). If ANY external call fails, skip that step, document "UNAVAILABLE" for that dependency, and continue. The "addresses unavailable" fallback below covers this case. Do NOT let a failed ABI fetch block the entire task.

For EACH critical external contract:
1. **Find production address**: Search codebase for deployed addresses, configs, deployment scripts. If NETWORK is set, use it as the default network for all chain data queries. Otherwise infer from codebase (chainId, RPC URLs, deployment configs).
2. **Fetch ABI/source**: mcp__evm-chain-data__get_contract_abi(address, network=NETWORK) - **skip if call fails**
3. **Compare mock vs production**: For each function the protocol calls:
   | Function | Mock Behavior | Production Behavior | DIFFERS? |
4. **Document token transferability**: Can tokens be sent TO protocol unsolicited?
5. **Use farofino if Slither MCP fails**: mcp__farofino__read_contract as fallback - **skip if call fails**
6. **Use tavily for documentation**: mcp__tavily-search__tavily_search for protocol docs - **skip if call fails**

Write to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/external_production_behavior.md

**If addresses unavailable** (no deployed contracts found):
- Mark all external deps as 'UNVERIFIED' in attack_surface.md
- Add severity note: UNVERIFIED deps trigger Rule 4 (adversarial assumption)
- Analysis agents MUST NOT use mock behavior as evidence to REFUTE findings
- Verifiers MUST return CONTESTED (not REFUTED) for external dep related hypotheses
- **Severity floor**: UNVERIFIED external deps with HIGH worst-case → minimum MEDIUM

---

Write COMPLETE summary to /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/recon_summary.md:
1. Build Status: [success/failed]
2. Contracts: [count] totaling [lines] lines
3. External Dependencies: [count] - [names]
4. Detected Patterns: [list flags]
5. Recommended Templates: [list with brief reason each]
6. Artifacts Written: [list all files]

Return: 'RECON COMPLETE: {N} contracts, {M} dependencies, {K} templates recommended, patterns: [flags]'
")
```

## After Recon Agent Returns

1. **Verify artifacts exist**: `ls /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/` - must have all files
2. **Read summary**: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/recon_summary.md` (small, safe to read)
3. **Read template recommendations**: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/template_recommendations.md`
4. **Read attack surface**: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/attack_surface.md`

**Hard gate**: ALL artifacts must exist before Phase 2.

