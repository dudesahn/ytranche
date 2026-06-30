# Phase 4b Depth Pass - Edge Case

Agent: depth-edge-case
Project: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Mode: core
Network/MCP: unavailable. `[MCP: TIMEOUT]` recorded; no retry attempted. RAG validation was not called because this pass produced no new live finding.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/caller_map.md` is absent; fell back to direct source and `rg` call-site review.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/callee_map.md` is absent; fell back to direct source and interface/callee tracing.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/state_write_map.md` is absent; fell back to `semantic_invariants.md`, `state_variables.md`, and direct storage-write review.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/function_summary.md` is absent; fell back to source-level function summaries from `function_list.md` and direct `nl`/`rg` inspection.

## Executive Result

No new independent live finding was confirmed by this edge-case depth pass. The depth work strengthened existing inventory items around settle/report ordering, tranche withdrawal before settlement, partial excess-share recycling, hook window staleness, cooldown lifecycle staleness, reserve migration dust grief, and reserve/Yearn external preconditions.

Key edge conclusion: the highest-risk edge cases are already represented by inventory findings `INV-001`, `INV-002`, `INV-006`, and `INV-007`. The main additional semantic lead, profit-path auto-unfreeze without an explicit `lastAccrual` write in the branch, is non-reportable because `settle()` calls `_accrue()` for every tranche before clearing `frozen`, and `_accrue()` checkpoints `lastAccrual` even while `_liveAssetsView()` returns the frozen baseline.

## New Findings

No new live `### Finding [...]` blocks.

## Semantic Proof Checks

### Candidate A: frozen tranche auto-unfreeze and `lastAccrual`

Intended invariant: while `tranches[t].frozen == true`, `_liveAssetsView()` must return `baselineAssets` and the first post-unfreeze accrual must not include frozen time. Code evidence: frozen view returns baseline at `src/TrancheController.sol:593-597`; `_accrue()` writes `baselineAssets = _liveAssetsView()` and `lastAccrual = block.timestamp` at `src/TrancheController.sol:600-603`; profit settlement clears `frozen` at `src/TrancheController.sol:505-508`.

Read-site expectation: `liveAssets()`, `totalClaims()`, `trancheCoverage()`, `depositFromTranche()`, `withdrawFromTranche()`, `realizeExcess()`, and later `settle()` all consume `_liveAssetsView()` or `_accrue()` semantics (`src/TrancheController.sol:316-319`, `352-357`, `363-380`, `391-426`, `447-455`, `482-491`).

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `frozen == true` before positive settle | `_accrue()` sets baseline to unchanged baseline and `lastAccrual = now`; profit branch then sets `frozen = false` | loss settle at `T0`, positive settle at `T1`, next accrual at `T2` | accrual after unfreeze uses `T2 - T1`, not `T2 - T0` |
| `frozen == false`, `dt == 0` | `_liveAssetsView()` returns baseline | repeated calls in same block | no extra accrual |
| `frozen == false`, `dt > 0` | baseline plus `baseline * rate * dt / WAD` | baseline `0`, rate `0`, max `uint16` BPS | zero baseline/rate remain zero; high rate grows claim until arithmetic bounds |

Depth tags: `[BOUNDARY:frozen=true at positive settle -> _accrue checkpoints lastAccrual before thaw]`; `[TRACE:loss settle T0 -> frozen -> positive settle T1 -> _accrue writes lastAccrual=T1 -> next accrual only T2-T1]`.

Intent evidence: code comments state frozen pauses target accrual (`src/TrancheController.sol:61-70`) and profit settlement resumes accrual after recovery (`src/TrancheController.sol:469-474`). The call order provides concrete behavior proof. Verdict: non-reportable/refuted.

### Candidate B: pending excess excluded from pricing, caps, and zero-supply first deposit

Intended invariant: `pendingExcess` is a tranche claim after settlement but remains excluded from live strategy NAV until report. Code evidence: comments at `src/TrancheController.sol:30-33`, `447-457`; `liveAssets()` returns `_liveAssetsView()` only (`src/TrancheController.sol:316-319`); `totalClaims()` includes `pendingExcess` (`src/TrancheController.sol:352-357`); `_harvestAndReport()` realizes excess (`src/TrancheStrategy.sol:101-106`).

Read-site expectation: ERC4626/Yearn strategy share pricing reads `TrancheStrategy._strategyTotalAssets()` at `src/TrancheStrategy.sol:97-99`; hook aggregate deposit caps read `IVault(_target).totalAssets()` at `src/Hook.sol:298-302`; settlement reads claim-side `baselineAssets + pendingExcess` at `src/TrancheController.sol:487-495`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `pendingExcess == 0` | live NAV and claim basis align except target accrual | zero pending | no dilution/cap gap from pending |
| `pendingExcess > 0`, supply nonzero | deposit pricing excludes pending; later report spreads pending over enlarged share base | late deposit 1 wei through cap limit | late depositor captures fraction of pre-existing settled profit |
| `pendingExcess > 0`, supply returns to zero | first new deposit mints under zero-supply pricing while pending remains claim-side | supply 0, pending dust or large | next depositor can capture pending at report |
| deposit cap near full | `_depositLimitAvailable(limit, totalAssets())` ignores pending | live 900, pending 80, limit 1000 | deposit up to 100; post-report claim/assets can reach 1080 |

Depth tags: `[BOUNDARY:totalSupply=0,pendingExcess>0 -> next depositor recreates first-depositor pricing against dirty ledger]`; `[TRACE:settle -> pendingExcess += share at L513 -> deposit priced from liveAssets at TrancheStrategy L97-L99 -> report realizes at L105/L454-L455]`; `[VARIATION:depositLimit live=900,pending=0->80,limit=1000 -> headroom remains 100 until report]`.

Intent evidence: comments intentionally exclude pending from live NAV until report, but no intent evidence was found that late entrants should share already settled profit or that risk caps should ignore pending. Existing inventory findings `INV-002` and `INV-007` cover this. Verdict: confirmed existing, no new finding.

### Candidate C: junior withdrawal before settlement and waterfall boundary

Intended invariant: priority loss allocation is junior-first in `settle()`, but withdrawal liveness is first-come and uses main-vault liquidity rather than tranche coverage. Code evidence: loss loop walks reverse priority at `src/TrancheController.sol:531-559`; withdrawal only debits caller baseline and redeems Yearn shares at `src/TrancheController.sol:413-437`; hook withdraw cap is rate/liquidity only at `src/Hook.sol:183-189`.

Read-site expectation: settlement expects remaining `baselineAssets + pendingExcess` to represent claims that can absorb loss. Withdrawal writes baseline before settlement, so a junior tranche can remove claim from the later loss loop.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `vaultAssets >= totalClaims` | no loss branch | break-even, small profit | no waterfall loss |
| `vaultAssets < totalClaims`, no pre-withdrawal | reserve then junior-to-senior loss absorption | junior baseline 100, senior 100, vault 150 | junior absorbs first 50 |
| `vaultAssets < totalClaims`, junior withdraws before settle | junior baseline debited before loss loop | junior withdraws 100, vault from 150 to 50 | later settlement cannot debit withdrawn junior baseline; senior absorbs residual |
| `withdraw _amount > baseline` | `_amount = baselineAssets` | request max uint | no underflow; still permits full baseline exit if liquidity/caps allow |

Depth tags: `[BOUNDARY:_amount=type(uint256).max -> capped to baseline at L421-L426]`; `[TRACE:reflected vault loss -> junior withdrawFromTranche L413-L437 -> settle loss loop L531-L559 sees reduced junior baseline]`.

Intent evidence: design context says reserve is settlement-time only and withdrawals are not reserve-sourced. There is no code-level intent proof that seniority is meant to be absent during reflected-loss withdrawal races. Existing inventory `INV-001` covers this. Verdict: confirmed existing, no new finding.

### Candidate D: partial excess-share recycling

Intended invariant: aggregate `excessShareBps <= 10_000`; comments state unallocated profit remains in the main vault. Code evidence: setter/register guard at `src/TrancheController.sol:192`, `245-252`; profit path allocates `excess * tranche.excessShareBps / MAX_BPS` at `src/TrancheController.sol:510-514`; comment says remainder stays in main vault at `src/TrancheController.sol:517-518`.

Read-site expectation: future `settle()` compares `vaultAssets()` against `totalClaims()`; because unallocated remainder is not recorded as a liability, it is remeasured as new profit.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| aggregate excess share `0` | no pending allocation | profit 100, total bps 0 | full surplus stays untracked in vault and remains profit on every settle, but no recipients receive it |
| aggregate `1..9999` | geometric reallocation | total bps 5000, repeated settle | allocated total approaches full original surplus |
| aggregate `10000` | full allocation | default B/E 4000/6000 | no unallocated remainder |

Depth tags: `[BOUNDARY:excessShareTotal=0 -> no recipient captures remainder but surplus remains untracked]`; `[BOUNDARY:excessShareTotal=5000 -> repeated settlements allocate 50,25,12.5...]`; `[TRACE:settle profit L497-L518 -> future totalClaims includes only allocated pending L352-L357 -> unallocated stays in vaultAssets L329-L330]`.

Intent evidence gap: code comments explicitly allow `sum < MAX_BPS`, but do not prove that asymptotic reallocation of the remainder is intended. Existing inventory `INV-006` covers this. Verdict: confirmed existing, no new finding.

### Candidate E: hook bucket keying and mutable rate-limit window

Intended invariant: rolling buckets are keyed by `msg.sender`; configured target must match actual hook caller. Code evidence: `post_deposit()` and `post_withdraw()` consume `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` at `src/Hook.sol:222-259`; `depositCap()` uses target keys directly at `src/Hook.sol:176-180`; `setRateLimitWindow()` mutates one global duration at `src/Hook.sol:125-129`.

Read-site expectation: `_rateLimitAvailable()` and `_consume()` both interpret stored `windowStart` under the current global `rateLimitWindow` (`src/Hook.sol:267-284`).

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `windowStart == 0`, now >= window | consume resets start to now and used to 0 before adding | first consume | no default-bucket bypass; still requires `rateLimit >= assets` |
| `used >= rateLimit` | available 0; consume reverts unless expired | exact equality | no off-by-one; `next <= rateLimit` permits exact fill |
| shrink window while bucket used | old bucket may expire earlier | 24h to 1h after 2h | early refill |
| lengthen window while bucket used | old bucket lasts longer | 1h to 24h after 30m | prolonged exhaustion |
| direct attacker calls hook | consumes attacker's own bucket | `msg.sender = attacker` | cannot fill tranche or vault bucket |

Depth tags: `[BOUNDARY:used==rateLimit -> available=0 and exact prior fill is allowed]`; `[VARIATION:rateLimitWindow 24h->1h with old windowStart -> active bucket reinterpreted as expired]`; `[TRACE:tranche _postDepositHook -> hook.post_deposit called by tranche -> bucket key=tranche]`.

Intent evidence: design context states buckets are intentionally keyed by contract address and rely on expected caller identity. No intent evidence proves retroactive reinterpretation of active buckets is desired. Existing inventory `INV-008` covers the window staleness; hook caller-keying was not exploitable locally. Verdict: confirmed existing for window staleness, non-reportable for caller-keying.

### Candidate F: reserve ERC4626 rounding, full-drain, and migration dust

Intended invariant: reserve vault is same-asset, synchronous, redeemable, and first-loss only at settlement. Code evidence: `IReserveVault` comment at `src/interfaces/IReserveVault.sol:4-5`; `setReserveVault()` checks `asset()` and old share balance zero at `src/TrancheController.sol:220-227`; `_drawReserveToMain()` uses `min(maxRedeem, previewWithdraw(amount))`, measures actual underlying received, and subtracts only drawn value from loss at `src/TrancheController.sol:523-529`, `574-584`.

Read-site expectation: `reserveAssets()` is used for coverage views and loss draw sizing (`src/TrancheController.sol:338-347`, `523-529`); actual draw result is the authoritative loss reduction.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| no reserve vault | `reserveAssets() == 0` | `address(reserveVault)=0` | settlement skips reserve draw |
| reserve underdelivers without revert | `loss -= min(loss, drawn)` | preview overstates, redeem returns less | residual loss still hits tranches |
| reserve redeem reverts | whole settlement reverts | paused/async reserve | liveness failure, external precondition |
| old reserve share dust > 0 | `setReserveVault()` reverts | 1 wei old reserve share transferred in | migration blocked until swept |

Depth tags: `[BOUNDARY:oldReserve.balanceOf(controller)=1 -> setReserveVault reverts at L224-L225]`; `[TRACE:_drawReserveToMain preview/maxRedeem -> redeem -> balance delta -> only drawn reduces loss]`.

Intent evidence: reserve compatibility is documented in the local interface comment; migration requires exact zero old shares by code. Existing inventory `INV-003` and `INV-015` cover these surfaces. Verdict: confirmed existing for dust grief; external-precondition only for nonstandard ERC4626 behavior.

### Candidate G: locked cooldown share lifecycle

Intended invariant: a user has one cooldown bucket; matured withdrawals are capped by current hook cap and current asset value of the stored cooled shares; active cooled shares cannot be transferred. Code evidence: `startCooldown()` overwrites at `src/LockedTrancheStrategy.sol:156-169`; `availableWithdrawLimit()` checks disabled/shutdown, shares, time bounds, and converts shares at `src/LockedTrancheStrategy.sol:130-145`; `_postWithdrawHook()` deletes/decrements after burn at `src/LockedTrancheStrategy.sol:196-210`; `_preTransferHook()` blocks active cooled-share transfer at `src/LockedTrancheStrategy.sol:213-231`.

Read-site expectation: inherited withdrawals consume `availableWithdrawLimit(owner)`, and the local post-withdraw hook updates the cooldown record after shares burn.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `cooldownDuration == 0` or shutdown | returns base hook withdraw cap | duration 0 | cooldown disabled by policy |
| `cooldown.shares == 0` | available 0 | never-started or truncated-to-zero record | no withdrawal via cooldown |
| `timestamp < cooldownEnd` | available 0 | one second before | no early exit |
| `timestamp == cooldownEnd` | not less; proceeds if not after window | equality boundary | maturity begins exactly at cooldownEnd |
| `timestamp > windowEnd` | available 0 | one second after | stale record cannot withdraw |
| `_shares >= cooldown.shares` after withdraw | delete record | full burn or over-burn | lifecycle clears |
| `_shares < cooldown.shares` | subtract burned shares | partial burn | remaining cooled shares persist |

Additional boundary lead: `startCooldown()` stores `uint128(_shares)` at `src/LockedTrancheStrategy.sol:166-167` after only checking `_shares <= balance`. If a user has more than `type(uint128).max` shares and passes a larger value, the stored amount truncates. This does not let the user withdraw more than intended because withdraw availability uses the stored `cooldown.shares`; it can make the user's own cooldown ineffective or smaller than the emitted value. Impact is self-directed lifecycle/accounting confusion, not a confirmed value extraction.

Depth tags: `[BOUNDARY:timestamp==cooldownEnd -> withdrawal window is open]`; `[BOUNDARY:_shares=2^128 -> stored cooldown.shares=0 by explicit uint128 cast, availableWithdrawLimit returns 0]`; `[TRACE:withdraw burns shares -> base post hook consumes bucket -> locked post hook decrements/deletes cooldown]`.

Intent evidence: comments explicitly document one-bucket overwrite and stale records (`src/LockedTrancheStrategy.sol:17-30`, `65-75`). Existing inventory `INV-009` and `INV-010` cover event/stale-policy risks. Verdict: no new live finding.

## Callback Selective-Revert Analysis

Pattern scan covered `safeMint`, `safeTransfer`, ERC721/ERC1155 receiver hooks, ERC777 hooks, ERC1363, flash callbacks, Uniswap V4 hooks, low-level value calls, `.call`, `.delegatecall`, and protocol `Callback`/`Receiver` names over scoped `src/`.

No local value-bearing outcome is assigned before an external recipient callback that can selectively revert and retry for a better random/allocation outcome. Scoped external executions are ERC20/ERC4626/Yearn calls: `safeTransferFrom`, `safeTransfer`, `VAULT.deposit`, `VAULT.redeem`, `reserveVault.deposit`, and `reserveVault.redeem`. These can revert and roll back the transaction, but there is no randomized or user-selectable value-bearing outcome exposed to the callee before callback completion.

Tags:

- `[TRACE:depositFromTranche -> ASSET.safeTransferFrom/VAULT.deposit -> no recipient outcome selection -> retry=NO]`
- `[TRACE:withdrawFromTranche -> VAULT.redeem/ASSET.safeTransfer to tranche -> withdrawal amount already bounded by baseline and Yearn receipt -> retryable better outcome not locally assigned]`
- `[TRACE:_drawReserveToMain -> reserveVault.redeem/VAULT.deposit -> reserve draw result measured by balance delta -> retry=NO]`

## Combination Chains Found

| Chain | Status | Notes |
|---|---|---|
| `INV-002` pending-excess pricing gap -> `INV-007` cap gap | Existing confirmed combination | The same `pendingExcess` exclusion from `liveAssets()` causes both value dilution and aggregate cap understatement. |
| `INV-001` pre-settlement junior withdrawal -> `INV-010` stale/short cooldown | Existing/partial | A locked junior tranche can only exploit a reflected loss race if its cooldown is already matured or cooldown was disabled/shortened for that record. This changes likelihood, not root cause. |
| `INV-004` unsolicited main-vault donation -> profit branch auto-unfreeze | Existing confirmed token-flow chain | Dust can enter the profit branch and clear frozen flags; semantic proof showed `lastAccrual` is checkpointed during the same settle, so this does not create a separate frozen-duration accrual bug. |
| `INV-003` reserve dust migration grief -> `INV-015` reserve external precondition | Existing/partial | If a reserve needs emergency migration due to incompatibility/illiquidity, old share dust can delay rotation unless governance batches sweep and set. |

## Coverage Gaps Identified

- Graph artifacts were absent, reducing confidence in precomputed caller/callee completeness. Direct source review covered scoped production files.
- `depth_candidates.md` and `spec_expectations.md` were absent. This pass used `findings_inventory.md`, `attack_surface.md`, `semantic_invariants.md`, `design_context.md`, `state_variables.md`, and breadth analyses instead.
- External Yearn V3 and reserve vault production behavior remains unverified due network/MCP unavailability. Local dependency assumptions are documented as residual risk, not refuted.
- The `uint128` cooldown-share storage boundary is not covered as a live finding because no external value extraction was proven; a test would still be useful to document behavior at `type(uint128).max + 1`.

## Non-Reportable / Refuted / Absorbed Candidates

| Candidate | Verdict | Basis |
|---|---|---|
| Profit-path auto-unfreeze accrues frozen duration | REFUTED | `_accrue()` runs before the profit branch and sets `lastAccrual = block.timestamp` even while `frozen` keeps baseline unchanged (`src/TrancheController.sol:488-491`, `600-603`, `505-508`). |
| Hook direct-call bucket grief across other targets | REFUTED | Buckets are consumed by `msg.sender`; untrusted direct callers consume only their own bucket (`src/Hook.sol:222-259`). |
| Reserve underdelivery silently avoids tranche loss | REFUTED for non-reverting underdelivery | `_drawReserveToMain()` measures actual received assets and `settle()` subtracts only `drawn`; residual loss remains in waterfall (`src/TrancheController.sol:523-529`, `574-584`). Reverting/async reserve remains integration risk. |
| Cooldown `uint128` truncation | NON-REPORTABLE | At values above `type(uint128).max`, the user's own stored cooled shares can truncate, but withdrawal availability is also based on the truncated stored amount; no path to withdraw more assets or harm other users was proven. |
| Repeated settle double-counts allocated pending excess before report | REFUTED as double-count, but absorbed into `INV-006` for unallocated remainder | `totalClaims()` includes `pendingExcess`, preventing already allocated pending from being reallocated; only unallocated surplus remains untracked (`src/TrancheController.sol:352-357`, `497-518`). |

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413`, `src/TrancheController.sol:482` | Withdrawals debit caller baseline before the settlement waterfall observes loss | CONFIRMED existing | High | Reflected loss before keeper settlement; withdraw liquidity/caps | Junior claim removed before loss allocation |
| INV-002 | `src/TrancheController.sol:447`, `src/TrancheStrategy.sol:97`, `src/periphery/Keeper.sol:19` | Settled pending excess is claim-side but not share-pricing-side until report | CONFIRMED existing | High | Standalone/delayed settle-report window | Late/first depositor captures pre-existing pending excess |
| INV-003 | `src/TrancheController.sol:220`, `src/TrancheController.sol:284` | Reserve rotation requires exact zero old share balance | PARTIAL existing | Medium | Attacker has transferable old reserve shares and can interleave governance txs | Reserve migration reverts until swept |
| INV-004 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/TrancheController.sol:328` | Controller-receiver main-vault deposits are admitted without sender being controller | CONFIRMED existing | Medium | Third party deposits to main vault with receiver controller | Donation enters settlement as profit and can affect frozen flags/buckets |
| INV-005 | `src/TrancheController.sol:256`, `src/TrancheController.sol:593` | Manual unfreeze lacks coverage/profit recovery guard | CONFIRMED existing | Medium | Management unfreezes loss-hit tranche early | Unfunded target accrual resumes |
| INV-006 | `src/TrancheController.sol:245`, `src/TrancheController.sol:497`, `src/TrancheController.sol:352` | Unallocated positive PnL is not tracked as liability/surplus | CONFIRMED existing | Medium | Aggregate excess shares between 1 and 9999 | Repeated settlements reclassify remainder as fresh PnL |
| INV-007 | `src/Hook.sol:176`, `src/Hook.sol:298`, `src/TrancheController.sol:322` | Deposit cap uses live `totalAssets()` and excludes pending excess | CONFIRMED existing | Medium | Profitable settle before report with cap headroom | Tranche can exceed aggregate cap after report |
| INV-008 | `src/Hook.sol:125`, `src/Hook.sol:267` | Global window update reinterprets active buckets | PARTIAL existing | Low | Management changes window mid-bucket | Early refill or prolonged exhaustion |
| INV-009 | `src/LockedTrancheStrategy.sol:196` | Cooldown post-withdraw mutations are not evented | CONFIRMED existing | Low | Partial/full cooled withdrawal | Off-chain cooldown state stale |
| INV-010 | `src/LockedTrancheStrategy.sol:107`, `src/LockedTrancheStrategy.sol:156` | Cooldown terms are absolute snapshots | PARTIAL existing | Low | Management changes duration/window after user starts cooldown | Existing records keep old terms |
| INV-011 | `src/TrancheFactory.sol:89` | Factory future-deployment config setter emits no event | CONFIRMED existing | Low | Management changes defaults | Off-chain deployment monitors miss changes |
| INV-012 | `src/Hook.sol:222`, `src/Hook.sol:276` | Hook bucket consumption/reset is silent | CONFIRMED existing | Low | Deposits/withdrawals consume buckets | Off-chain limit views stale |
| INV-013 | `src/TrancheController.sol:497` | Profit-path unfreeze writes flag without unfreeze event | CONFIRMED existing | Low | Profit settlement after prior freeze | Off-chain frozen state stale |
| INV-014 | `src/TrancheController.sol:523`, `src/TrancheController.sol:574`, `src/TrancheController.sol:562` | Reserve draw is silent while settlement emits pre-draw PnL | CONFIRMED existing | Low | Loss settlement draws reserve | Off-chain reserve attribution incomplete |
| INV-015 | `src/TrancheController.sol:220`, `src/TrancheController.sol:574`, `src/Hook.sol:183` | Reserve/Yearn semantics are critical external preconditions | INFO existing | Informational | Nonstandard reserve/Yearn behavior | Liveness/compatibility risk, no local exploit proven |

## Coverage

Coverage: 15/15 finding cards.

Addressed inventory IDs: `INV-001`, `INV-002`, `INV-003`, `INV-004`, `INV-005`, `INV-006`, `INV-007`, `INV-008`, `INV-009`, `INV-010`, `INV-011`, `INV-012`, `INV-013`, `INV-014`, `INV-015`.

DONE: 0 new findings, 4 combinations, 4 coverage gaps, 5 REFUTED/non-reportable updates
