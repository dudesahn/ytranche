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

You are running the **sc_verify_medium_a** phase of the Plamen smart-contract audit pipeline.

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
   `(dynamic -- determined at runtime; check the relevant manifest and any prior-attempt artifacts in the scratchpad)`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL

Check whether your assigned output already exists and is complete. If complete, stop. Otherwise execute the selected verification contract directly.


## VERIFY COST OVERRIDE (SC SHARD)

This is a bounded SC verifier shard. Keep the phase narrow.

Mandatory rules:

### Assigned verifier output checklist

- H-02 -> verify_H-02.md | Medium | Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit
- H-05 -> verify_H-05.md | Medium | Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce
- H-06 -> verify_H-06.md | Medium | Keeper settleAndReport can roll back settlement on one tranche report failure
- H-11 -> verify_H-11.md | Medium | Factory performance fee recipient configuration is dead and new tranches default fees to the factory
- H-13 -> verify_H-13.md | Medium | Emergency wrapper executes critical actions without canonical protocol logs
- H-14 -> verify_H-14.md | Medium | Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority
- H-15 -> verify_H-15.md | Medium | Controller solvency views expose main-vault NAV as if it were current executable liquidity
- INV-24 -> verify_INV-24.md | Medium | Excess-share changes and tranche insertion can retroactively redirect unsettled profit

1. Do NOT spawn subagents. Process the assigned rows directly and write one
   `verify_<ID>.md` file per row.
2. Treat EACH row in `verification_queue_medium_a.md` as the canonical finding card.
3. Process rows sequentially in manifest order. Write the verifier file before
   moving to the next row.
   If the manifest has an `Expected Output File` column, write exactly that
   filename. Otherwise derive it as `verify_<Finding ID>.md`.
   On resume/retry, first check whether that exact verifier file already
   exists and contains `Severity:`, `Evidence Tag:`, and `Verdict:`. If it is
   complete, count it as done and skip to the next row. Do not rewrite
   completed verifier files just because an earlier run was interrupted.
4. For each row, read ONLY:
   - its own row in `verification_queue_medium_a.md`
   - the exact source file(s) at the cited `Location`
   - the one `Primary Artifact` named in the queue row
5. Verifiers MUST NOT bulk-read unrelated `verify_*.md`, unrelated depth
   artifacts, or the entire scratchpad.
6. Model policy: use the phase model (Sonnet). Do not request or spawn Opus,
   and do not spawn nested Sonnet subagents.
7. Every `verify_<ID>.md` MUST include these exact fields:
   - `Severity:`
   - `Evidence Tag:` (one of [POC-PASS], [POC-FAIL], [CODE-TRACE], [MEDUSA-PASS])
   - `Verdict:`
   Missing any of these fields is a hard gate failure.
8. Verify ONLY the finding IDs present in `verification_queue_medium_a.md`. Do not create
   verifier files for findings outside your assigned shard.
9. Before returning, run a final manifest checklist: every row in `verification_queue_medium_a.md`
   must have its expected verifier file present and non-empty. If any file is
   missing, write it before returning. Never return partial completion such as
   1/2, 7/12, or 9/12 verifier files.
10. Follow the PoC Execution Protocol and Assertion Retry Protocol from
   `~/.codex/plamen/rules/phase5-poc-execution.md`.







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
BEGIN STANDALONE V2 PHASE PROMPT (`phase5-verification-sc.md`):
===================================================================

## SC Verify Shard Contract

Verify only the rows assigned to this shard by the driver's
`VERIFY COST OVERRIDE (SC SHARD)` block.

### Mandatory Reads

For each assigned row, read only:

- the row in this shard's manifest
- `~/.codex/plamen/rules/phase5-poc-execution.md`
- the exact source file(s) at the row's `Location`
- the one `Primary Artifact` named in the queue row

Do NOT open legacy language-specific Phase 5 prompt files from inside a shard.
Those legacy files contain skeptic, cross-batch, aggregate, and report
instructions. This standalone shard contract plus `phase5-poc-execution.md` is
the complete verifier methodology for V2.

### Method

1. Do not spawn subagents. The current verifier shard processes assigned rows
   directly.
2. Verify only finding IDs present in the shard manifest named by the Python
   override.
3. Process rows sequentially. Write each row's verifier file before moving to
   the next row.
   On resume/retry, if the row's exact `verify_<ID>.md` file already exists
   and contains `Severity:`, `Evidence Tag:`, and `Verdict:`, count that row as
   complete and skip to the next row. Do not rewrite completed verifier files
   just because the previous shard run was interrupted.
4. Prove or refute the claimed harm using the language-specific methodology
   and PoC execution protocol.
5. Do not bulk-read unrelated `verify_*.md`, unrelated depth artifacts, or the
   whole scratchpad.

### PoC Testability Triage (Mandatory)

Before accepting `[CODE-TRACE]`, classify the row from the shard manifest:

- `PoC Class = unit` or `property`: attempt an executable PoC/test first.
  In a Foundry/Hardhat/cargo/Move/Soroban project, "no test written" is not a
  valid result for a testable row. Write the smallest harm-assertion test that
  targets the queued Location and run it.
- `PoC Class = structural` or `integration`: executable proof is still
  preferred, but `[CODE-TRACE]` is acceptable only when you document why no
  meaningful local harness exists.
- Critical/High rows with `unit` or `property` class MUST NOT be marked
  `CONFIRMED` on `[CODE-TRACE]` alone. If execution cannot be completed, mark
  `CONTESTED` and document the blocker.

Every verifier file MUST include this ledger:

```markdown
### PoC Attempt
- PoC Required: YES/NO
- PoC Class: <unit|property|integration|structural>
- Attempted: YES/NO
- PoC Not Attempted Because: <NO_BUILD_ENVIRONMENT|EXTERNAL_DEPENDENCY_NO_FORK_OR_ADDRESS|DEPLOYMENT_ONLY_REQUIRES_LIVE_EXTERNAL|PURE_SPEC_OR_DOCS_ONLY|STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION|N/A>
- Test File: <path or N/A>
- Command: <command or N/A>

### Execution Result
- Compiled: YES/NO (attempts: N)
- Result: PASS / FAIL / REVERT / NOT_EXECUTED
- Output: <relevant output or compiler/runtime blocker>
```

For `unit` and `property` rows, `Compiled: N/A`, `Result: N/A`, and "no test
written" are invalid unless `PoC Not Attempted Because` names a real
environmental blocker. Do not use `STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION`
for a `unit` or `property` queue row; that means the queue classification must
be challenged, not silently bypassed.

### Output

For each assigned row, write ONLY that row's verifier artifact:
`/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_<ID>.md`.

Every verifier file MUST include:

- `Severity:`
- `Evidence Tag:` with one of `[POC-PASS]`, `[POC-FAIL]`, `[CODE-TRACE]`,
  `[MEDUSA-PASS]`
- `Verdict:`

Return one compact line per row:

`<ID>: <VERDICT> | <EVIDENCE_TAG> | <1-sentence justification>`

SCOPE: Write ONLY the `verify_<ID>.md` files for IDs assigned in this shard's
manifest. Do NOT read or write other verifier shards' files. Do NOT write
skeptic, cross-batch, aggregate, report, or later-phase artifacts. Return your
findings and stop.

---

