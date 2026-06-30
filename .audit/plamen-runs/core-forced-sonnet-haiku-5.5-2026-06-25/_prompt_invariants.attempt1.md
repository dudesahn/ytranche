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

You are running the **invariants** phase of the Plamen smart-contract audit pipeline.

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

- **`semantic_invariants.md`** -- exact filename. Write your output to this exact name.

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
   `semantic_invariants.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `invariants`: semantic_invariants.md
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
BEGIN STANDALONE V2 PHASE PROMPT (`phase4a5-invariants.md`):
===================================================================

# Phase 4a.5 Pass 1 — Semantic Invariant Pre-Computation

You are the Semantic Invariant Agent, Pass 1. You enumerate write sites, define semantic invariants, and group variables into semantic clusters.
Execute the instructions below directly and stop. Do not spawn subagents.

> **Mode gate**: Skip entirely in Light mode. Depth agents read
> `state_variables.md` directly.
> **Timeout fallback**: If this agent times out, the driver proceeds to
> Phase 4b without `semantic_invariants.md`. Depth agents fall back to
> `state_variables.md` directly.
> **Pass 2 scheduling**: Pass 2 (recursive gap trace) runs only in
> Thorough mode as a separate phase (`invariants_p2`). Do NOT execute
> Pass 2 work here.

---

## Your Inputs
Read:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_variables.md` (all state variables from recon)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_list.md` (all functions)
- Source files referenced in `state_variables.md`

## Your Task

Before deeper analysis, write the output scaffold to
`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/semantic_invariants.md` with all required section headings. This
phase must leave a readable transition artifact even if the later source-grep
work is incomplete.

For EACH accumulator, snapshot, or total-tracking variable in `state_variables.md`:

If `state_variables.md` contains more than 80 variables, bound the live pass:
process all accumulator/snapshot/total-tracking variables first, then process
the highest-connectivity remaining variables until the output is complete enough
to guide depth. Record unprocessed variables in the relevant table as
`NOT_PRECOMPUTED_DEPTH_MUST_INSPECT`; do not exceed this phase by trying to
solve every low-signal variable in one subprocess.

1. **Enumerate write sites**: Use grep to find ALL locations that write to this variable.
2. **State the semantic invariant**: In ONE sentence, what SHOULD this variable represent?
3. **Enumerate value-changing functions**: Find ALL functions that change the UNDERLYING VALUE the variable tracks — whether or not they update the variable.
4. **Annotate conditional writes**: For each write site, check if the write is inside a conditional block. If YES, annotate as `CONDITIONAL(condition_expression)`.
4a. **Detect asymmetric branches**: For each CONDITIONAL write, check if the SAME function also writes UNCONDITIONALLY to a different tracking variable. If YES, flag as `ASYMMETRIC_BRANCH`.
5. **Detect mirror variables**: Identify variable PAIRS tracking the same concept in different storage. For each pair, list ALL functions that write to EITHER. If any function writes to one but not the other → flag as `SYNC_GAP`.
6. **Flag time-weighted accumulation inputs**: For `(value × time_delta)` calculations, note controllable inputs and whether `time_delta` can grow unboundedly. Flag as `ACCUMULATION_EXPOSURE` if both true.

Additional semantic precomputation, bounded to the variables processed above:

7. **Separate write-site completeness from semantic correctness**: For every processed variable, explicitly distinguish whether write-site enumeration appears complete from whether the writes preserve the intended meaning. Do not mark a variable semantically sound solely because every syntactic write site was found. Use `WRITE_SITES_COMPLETE`, `WRITE_SITES_INCOMPLETE`, or `WRITE_SITES_BOUNDED` for enumeration status, and separately use `SEMANTICS_OK`, `SEMANTICS_SUSPECT`, `SEMANTICS_UNKNOWN`, or `SEMANTICS_NOT_PRECOMPUTED_DEPTH_MUST_INSPECT` for meaning status.
8. **Capture read-site expectations**: Inspect bounded, high-signal read sites for each processed variable: requires/checks, formula inputs, externally returned values, emitted values, settlement/claim paths, and branch guards. Record what each read appears to expect the variable to mean. Prefer representative semantic reads over exhaustive low-signal getter/listing reads.
9. **Detect write/read meaning drift**: Compare the semantic meaning implied by writes against the semantic expectation implied by reads. Flag `MEANING_DRIFT` when a variable is written under one basis, lifecycle phase, unit, domain, or aggregation scope but later read as another. Flag `READ_EXPECTATION_UNCLEAR` when the read expectation cannot be inferred from bounded inspection.
10. **Record branch-conditioned formula inputs**: When a write or read formula depends on a branch, record which formula inputs, omitted terms, caps/floors, or reset behavior are branch-conditioned. Flag `BRANCH_INPUT_DRIFT` when two branches update or consume the same semantic quantity using materially different inputs.
11. **Track lifecycle semantics**: Classify processed variables by lifecycle role: initialized, accumulated, checkpointed, settled, reset, invalidated, migrated, or configuration-derived. Record functions that move the variable between lifecycle states, and flag `LIFECYCLE_GAP` where a lifecycle transition updates the underlying value but not the tracking variable.
12. **List refutation hazards for downstream depth**: For each suspected gap, record the strongest bounded reason it might be a false positive, such as an inherited write, hook-mediated update, cached external accounting, mutually exclusive lifecycle path, dead branch, caller-enforced precondition, or intentionally stale snapshot. This is not a proof obligation; it is guidance for depth agents to falsify or confirm quickly.

Do not broaden this phase into a full-project proof. Keep the additional semantic sections bounded by the same live-pass limit. For variables skipped due to the >80 variable bound, record `NOT_PRECOMPUTED_DEPTH_MUST_INSPECT` rather than chasing read sites or lifecycle traces.

## Semantic Clustering

Group ALL enumerated variables into semantic clusters — groups of variables collectively representing a single domain or lifecycle. For each cluster, identify which functions write ALL members (full-write) vs only SOME members (partial-write).

## Output

Write to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/semantic_invariants.md`:

### Main Table
| Variable | Contract/Module | Semantic Invariant | Write Sites (with CONDITIONAL annotations) | Value-Changing Functions | Potential Gaps |

### Mirror Variable Pairs
| Variable A | Variable B | Same Concept | Functions Writing A Only | Functions Writing B Only | Sync Gaps |

### Time-Weighted Accumulators
| Accumulator | Formula Pattern | Controllable Input | Time Source | Unbounded Delta? | Exposure |

### Semantic Clusters
| Cluster Name | Variables | Lifecycle Functions | Full-Write Functions | Partial-Write Functions |

### Write Completeness vs Semantic Correctness
| Variable | Write-Site Status | Semantic Status | Basis for Status | Depth Agent Follow-Up |

### Read-Site Expectations
| Variable | Read Site | Read Context | Expected Meaning | Evidence | Expectation Status |

### Write/Read Meaning Drift
| Variable | Write-Side Meaning | Read-Side Expectation | Drift Type | Affected Functions | Suspected Impact |

### Branch-Conditioned Formula Inputs
| Variable/Formula | Function | Branch Condition | Inputs Used | Inputs Omitted or Changed | Drift/Exposure Flag |

### Lifecycle Semantics
| Variable | Lifecycle Role | Transition Functions | Expected State Transitions | Missing or Asymmetric Updates | Lifecycle Flag |

### Refutation Hazards
| Gap or Variable | Why It May Be False Positive | Evidence Needed to Refute | Suggested Depth Check |

Write your output directly to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/semantic_invariants.md` using the Write tool.
Return ONLY a one-line summary: `DONE: {N} variables, {M} gaps, {C} conditional, {S} sync_gaps, {A} accumulation, {K} clusters written to semantic_invariants.md`
Do NOT return your full output as text.

SCOPE: You MAY read `state_variables.md`, `function_list.md`, and referenced source files as read-only inputs. Write ONLY to `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/semantic_invariants.md`. MUST NOT modify recon artifacts or source files. Do NOT run Pass 2 or any downstream phase. Return and stop.

