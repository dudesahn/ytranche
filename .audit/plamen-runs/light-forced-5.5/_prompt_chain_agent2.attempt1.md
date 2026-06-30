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

You are running the **chain_agent2** phase of the Plamen smart-contract audit pipeline.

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

- **`chain_hypotheses.md`** -- exact filename. Write your output to this exact name.
- **`composition_coverage.md`** -- exact filename. Write your output to this exact name.
- **`synthesis_full.md`** -- exact filename. Write your output to this exact name.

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
   `chain_hypotheses.md, composition_coverage.md, synthesis_full.md`.
6. When the output file is complete and the phase checklist passes, return
   one line and stop.



## RESUMPTION PROTOCOL (MANDATORY SECOND ACTION -- after reading config)

Before checking or writing, check the scratchpad for prior-attempt
work. A previous subprocess may have been interrupted and left partial
output -- do not repeat it.

1. List your expected outputs (the V1 prompt section for your assigned
   phase specifies them; check against `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad` glob):
   Expected artifacts for phase `chain_agent2`: chain_hypotheses.md, composition_coverage.md, synthesis_full.md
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
BEGIN STANDALONE V2 PHASE PROMPT (`phase4c-chain-agent2.md`):
===================================================================

# Phase 4c Chain Analysis Agent 2 — Chain Matching and Composition Coverage

You are Chain Analysis Agent 2: Chain Matching and Composition Coverage.
Execute the instructions below directly and stop. Do not spawn subagents.

> **Prerequisite**: Chain Agent 1 has already run and produced
> `hypotheses.md`, `finding_mapping.md`, and `enabler_results.md`. You
> read those outputs; do NOT redo the grouping or enabler enumeration.
> **Reference (not load-bearing)**: Full multi-agent methodology is in
> `~/.codex/plamen/rules/phase4c-chain-prompt.md`. This file contains only the
> Agent 2 directive.

---

## Your Inputs

Read:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/hypotheses.md` (grouped hypotheses from Agent 1)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/finding_mapping.md` (finding → hypothesis mapping from Agent 1)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/enabler_results.md` (enabler enumeration + cross-state interactions from Agent 1)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/variable_finding_map.md` (variable→finding cross-reference for variable-level matching — if missing, fall back to grep-based variable name matching in `findings_inventory.md`)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/chain_candidate_pairs.md` (pre-filtered pairs with shared state/type — if present, evaluate ONLY these pairs)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/findings_inventory.md` (for full finding details when needed)

For specific chain candidates, read the relevant source files directly.

---

## PHASE 2: CHAIN ANALYSIS — Match Postconditions to Preconditions

### Step 2.0: Load Pre-Filtered Pairs (if available)

Read `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/chain_candidate_pairs.md`. If present:
- Evaluate ONLY the pairs listed in the STATE Pairs and TYPE Pairs tables
- For each pair: read both findings' full details, verify the mechanical match is semantically valid, and apply the semantic composition checks in Step 2.0a within this same allowed pair set
- Create CHAIN HYPOTHESIS for valid matches
- Mark each evaluated pair in `composition_coverage.md` as EXPLORED, COMPOSED, REJECTED, or DEFERRED with the reason
- All pairs NOT in `chain_candidate_pairs.md` are EXCLUDED (no shared state or type) — mark them as a single summary row `EXCLUDED: {N} pairs with no shared state/type` in `composition_coverage.md`. Do NOT spend time evaluating them.

If `chain_candidate_pairs.md` is MISSING, fall back to the original algorithm below.

### Step 2.0a: Semantic Composition Within Candidate Pairs

Do not stop at exact postcondition-to-precondition matching. For each allowed pair, check whether the two findings compose through shared semantic meaning even when their descriptions use different vulnerability classes.

Create a chain hypothesis when the pair has a plausible ordered attack sequence and at least one of these generic composition patterns is supported by the finding details or source:

1. **Branch precondition + arithmetic/rounding/terminal-effect**: one finding can make a branch condition, threshold, guard, or mode reachable; the other finding turns that reachable branch into arithmetic loss, rounding bias, accounting skew, liquidation/settlement behavior, stuck value, denial of service, or another terminal effect.
2. **Shared-state lifecycle pair**: one finding writes, initializes, skips, delays, resets, or finalizes state that the other finding later assumes has a different lifecycle phase, freshness, monotonicity, or authorization history.
3. **Write/read meaning drift**: one finding writes a value with one unit, scale, sign, epoch, owner, status, or accounting meaning; the other reads or compares that value under a different meaning, causing a harmful decision or calculation.

Use bounded prioritization:
- With `chain_candidate_pairs.md`: evaluate semantic composition only for the listed pairs; do not add out-of-file pairs.
- Without `chain_candidate_pairs.md`: prioritize pairs sharing an explicit variable, function, branch condition, modifier/guard, arithmetic mechanism, token/accounting effect, or lifecycle state. Evaluate exact shared-state/function pairs first, then branch+effect pairs, then meaning-drift pairs.
- Cap fallback exploration at the highest-signal set needed to avoid runtime blowups: at most 5 candidate enablers per blocked/partial finding and at most 50 evaluated pairs total unless the file already lists fewer. Mark additional plausible but unevaluated pairs as DEFERRED in `composition_coverage.md` with the prioritization reason.

Rejection must be explicit. Reject a semantic pair when ordering is impossible, the shared term is only nominal, required attacker control is missing, source behavior contradicts the composition, or the combined impact does not exceed either standalone finding.

### Step 2.1: Original Algorithm (fallback if no pre-filter)

For each PARTIAL or REFUTED finding:
1. Extract its missing precondition and type (STATE/ACCESS/TIMING/EXTERNAL/BALANCE)
2. **For STATE-type preconditions**: extract the specific state variable name(s). Use `variable_finding_map.md` to find ALL findings that write to the SAME variable — match on variable names, not just descriptions.
3. Search CONFIRMED/PARTIAL findings for matching postconditions and the semantic composition patterns above — across ALL severity tiers and vulnerability classes, using the bounded prioritization limits from Step 2.0a
4. If found: Create CHAIN HYPOTHESIS with combined attack sequence

### Chain Hypothesis Format

```
## Chain Hypothesis CH-{N}
### Blocked Finding (A)
- ID: [XX-N], Title: [Attack that was blocked]
- Original Verdict: REFUTED/PARTIAL, Missing Precondition: [What was missing], Type: [TYPE]
### Enabler Finding (B)
- ID: [YY-M], Title: [Finding that creates the precondition]
- Original Verdict: CONFIRMED/PARTIAL, Postcondition Created: [What it creates], Type: [TYPE]
### Chain Match
- Match Strength: STRONG / MODERATE / WEAK
- Match Reasoning: B creates the exact precondition A needs
### Combined Attack Sequence
1. [Step from B]: Execute enabler action
2. [Step from A]: Execute previously-blocked attack
3. [Impact]: Combined effect
### Severity Reassessment
```

Chain Severity Matrix:

| Original A | Original B | Chain Severity |
|------------|------------|----------------|
| REFUTED | Any | Re-evaluate A with B's postcondition |
| LOW | LOW | MEDIUM |
| LOW | MEDIUM+ | HIGH |
| MEDIUM | MEDIUM | HIGH |
| MEDIUM | HIGH | HIGH |
| HIGH | Any | HIGH or CRITICAL |
| CRITICAL | Any | CRITICAL |

Chain severity is NEVER lower than the higher of Finding A or Finding B.
- Upgrade if: combined impact > $100k AND profitability > 2x → CRITICAL
- Upgrade if: combined impact > $10k AND profitability > 2x → minimum HIGH

### Composition Coverage Map

After chain matching, write a coverage map of finding pairs you considered:

| Finding A | Finding B | Explored? | Result | Notes |
|-----------|-----------|-----------|--------|-------|

Rules: List pairs where at least one has a postcondition or missing precondition. Cross-class pairs (state + token, access + external) are HIGH PRIORITY.

Each row must record one of:
- `EXPLORED`: evaluated but no chain created yet because more evidence is needed
- `COMPOSED`: semantic or mechanical composition produced a chain hypothesis; include the CH id
- `REJECTED`: evaluated and rejected; include the concrete reason
- `DEFERRED`: plausible but not evaluated because of bounded prioritization; include what shared variable/function/branch/arithmetic mechanism caused it to be noticed

Coverage must explicitly state whether branch+effect, shared-state lifecycle, and write/read meaning-drift pairs were explored, composed, rejected, or deferred. Do not silently drop these semantic pairs just because they are not exact postcondition/precondition matches.

---

## PHASE 3: RAG VALIDATION FOR CHAINS

For each chain hypothesis:
1. `assess_hypothesis_strength(hypothesis='Chain: {B title} enables {A title}')`
2. `get_similar_findings(pattern='{combined attack description}')`
3. If local results < 5: `search_solodit_live(keywords='{chain pattern}', impact=['HIGH','MEDIUM'], quality_score=3, max_results=20)`
4. If historical precedent found → upgrade chain severity

**RAG fallback**: If unified-vuln-db tools fail or return errors (missing deps, timeout, empty DB), skip RAG validation for chains. Use WebSearch as fallback: search `site:solodit.xyz {chain pattern}` for each chain hypothesis. If WebSearch also fails, proceed without historical validation — chain severity is determined by the postcondition-precondition match logic above, not by RAG. Do NOT retry failed MCP calls.

**MCP Timeout Policy**: When an MCP tool call returns a timeout error or fails, do NOT retry the same call. Record `[MCP: TIMEOUT]` and skip ALL remaining calls to that provider — switch immediately to fallback. You cannot cancel a pending call — but you control what happens after the error returns.

---

## Output

Update `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/hypotheses.md` — add chain hypotheses to the hypothesis table.

Write:
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/synthesis_full.md` — full analysis (enabler + grouping + chain results)
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/chain_hypotheses.md` — chain summary with:
  1. Chain summary table: `Chain ID | Finding A | Missing Precondition | Finding B | Postcondition Match | Chain Severity`
  2. Detailed chain hypotheses
  3. Findings status update (which findings upgraded)
  4. Verification priority order
- `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/composition_coverage.md` — composition coverage map

Do NOT rely on `chain_hypotheses.md` to implicitly serve as composition coverage. `composition_coverage.md` must be written as its own file.

Return: `DONE: {M} chains identified, {K} severity upgrades, {U} unexplored pairs remaining, verification priority: [list]`

SCOPE: You MAY read Chain Agent 1 outputs and the other upstream inputs listed in "Your Inputs" as read-only inputs. Write ONLY to the output files listed above (including the append/update to `hypotheses.md`). MUST NOT modify `finding_mapping.md`, `enabler_results.md`, `variable_finding_map.md`, `chain_candidate_pairs.md`, `findings_inventory.md`, or any verification/report artifact. Do NOT proceed to iteration 2 chain composition, verification, or report. Return your findings and stop.

