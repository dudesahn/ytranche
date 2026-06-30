# Depth State Trace Findings

Depth agent: `depth-state-trace`
Project: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Mode/language: core / evm

No new independently reportable state-trace finding was confirmed in this pass. The state-trace review deepened the existing inventory around waterfall settlement, settle/report ordering, reserve draws, hook bucket keying, cooldown lifecycle, and authority boundaries. Several candidates remain confirmed as already-inventory findings; one semantic-invariant gap around profit-path auto-unfreeze was refuted by direct trace and test intent.

[MCP: TIMEOUT] MCP/RAG validation tools were unavailable by task instruction. No retry was attempted; analysis used direct code, scratchpad artifacts, documentation, and local tests.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - file absent from `.scratchpad`; fallback used direct `rg`, source reads, `function_list.md`-class scratchpad summaries, and call-chain comments.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - file absent from `.scratchpad`; fallback used direct source tracing through controller, hook, strategy, keeper, and cooldown functions.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - file absent from `.scratchpad`; fallback used `.scratchpad/semantic_invariants.md` plus direct line-numbered source reads for all relevant write sites.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - file absent from `.scratchpad`; fallback used source-level function summaries from comments, interfaces, and direct reads.

## New Findings

None.

## Combination Chains

| Chain | Assessment | Evidence |
|---|---|---|
| INV-001 + INV-005 | Management/manual unfreeze can worsen the already-confirmed pre-settlement withdrawal/loss-timing issue if used after a loss without recovery checks, but it does not create a distinct untrusted path. | Withdraws debit only caller tranche baseline before keeper settlement at `src/TrancheController.sol:413-437`; `unfreeze()` unconditionally clears frozen and resets accrual timing at `src/TrancheController.sol:256-263`. Management is trusted in `.scratchpad/design_context.md`. |
| INV-002 + INV-007 | Same root ordering gap: pending excess is claim-side until report, so deposits before report can both mint against understated live NAV and bypass aggregate cap headroom. This is a shared state split, not a new separate finding. | `pendingExcess` is excluded from `liveAssets()` but included in `totalClaims()` at `src/TrancheController.sol:316-325,352-357`; `Hook._vaultDepositLimit()` reads `IVault(_target).totalAssets()` at `src/Hook.sol:298-302`. |
| INV-003 + reserve ERC4626 transferability | Reserve migration grief remains preconditioned on attacker obtaining old reserve shares and interleaving with non-atomic governance. Direct state trace found no additional controller write path that clears or ignores the old reserve share balance. | `setReserveVault()` requires `reserveVault.balanceOf(controller) == 0` before pointer update at `src/TrancheController.sol:220-227`; `withdrawReserve()` transfers shares out but does not lock rotation atomically at `src/TrancheController.sol:280-288`. |
| Hook direct-deposit bypass + unallocated profit recycling | Direct main-vault donations can alter PnL timing and profit branch behavior, but this remains donation/operational manipulation rather than attacker extraction by itself. | Controller-bypass receiver rule in `Hook.available_deposit_limit()` at `src/Hook.sol:196-208`; settlement positive branch allocates configured BPS and leaves remainder to resurface later at `src/TrancheController.sol:497-518`. |

## Semantic Proof Checks

### Candidate A: Frozen tranche auto-unfreeze may accrue frozen duration

Intended invariant: while `tranches[t].frozen == true`, `_liveAssetsView()` must return exactly `baselineAssets`; when a profitable `settle()` unfreezes a tranche, `lastAccrual` must be checkpointed so later target accrual excludes the frozen interval.

Read-site expectation: `_liveAssetsView()` reads `frozen`, `baselineAssets`, and `lastAccrual` at `src/TrancheController.sol:592-603`; `liveAssets()`, `totalClaims()`, `settle()`, `realizeExcess()`, deposits, withdrawals, and target setter all consume the resulting baseline/NAV.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| `frozen == true` | live = `baselineAssets`; `_accrue()` writes same baseline and `lastAccrual = block.timestamp` | `dt = 0`, `dt > 0`, `targetRate > 0` | No target accrual while frozen; checkpoint advances | Holds at `src/TrancheController.sol:594,601-603`. |
| `pnl == 0` | no profit branch, no unfreeze | exact equality boundary after loss freeze | Frozen remains frozen | Covered by test intent in `src/test/Invariants.t.sol:271-288`. |
| `pnl > 0 && frozen` | settlement first calls `_accrue()` for every tranche, then clears `frozen` | minimal positive PnL `1`, long frozen interval | Unfrozen tranche starts future accrual from profitable-settle timestamp | Holds because `_accrue()` runs at `src/TrancheController.sol:488-491` before `frozen=false` at `src/TrancheController.sol:505-508`. |
| manual `unfreeze()` | clears frozen and sets `lastAccrual = now` | any frozen duration | Future accrual starts at manual unfreeze timestamp | Holds at `src/TrancheController.sol:256-263`. |

Intent proof: README states a strictly profitable settle unfreezes frozen tranches; x-ray invariant I-4 states frozen tranches do not accrue until unfreeze or profitable settle; tests assert break-even settle does not unfreeze and positive settle does at `src/test/Invariants.t.sol:271-288`. Verdict: non-reportable/refuted; the suspected missing checkpoint is already performed by the initial settlement accrual loop. Tags: `[TRACE:loss settle -> frozen -> time passes -> positive settle _accrue while frozen -> lastAccrual=now -> frozen=false]`, `[BOUNDARY:pnl=0 -> no unfreeze]`.

### Candidate B: Pending excess excluded from live NAV across settle/report

Intended invariant: pending excess is a claim component for settlement and coverage, but is not user-facing live NAV until the tranche strategy reports and calls `realizeExcess()`.

Read-site expectation: `pendingExcess()` exposes the value at `src/TrancheController.sol:322-325`; `totalClaims()` and `trancheCoverage()` include it at `src/TrancheController.sol:352-357,369-373`; `_harvestAndReport()` realizes it through `CONTROLLER.realizeExcess()` at `src/TrancheStrategy.sol:101-106`; `liveAssets()` excludes it through `_liveAssetsView()` at `src/TrancheController.sol:316-319,592-597`.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| `pnl > 0`, `share > 0` | `pendingExcess += pnl * excessShareBps / 10000` | `excessShareBps = 0`, `1`, `10000`; dust profit | Allocated profit is pending, not live | Holds at `src/TrancheController.sol:497-515`. |
| second `settle()` before report | PnL computes against `baseline + pendingExcess` | exact prior pending, no new vault gain | No duplicate allocation from same profit | Intent covered by `src/test/Invariants.t.sol:191-196`; however live NAV remains understated until report, matching INV-002/INV-007. |
| `report()` after settle | `pendingExcess = 0; baseline += realized` | zero pending, nonzero pending | No double realization; later live NAV includes realized value | Holds at `src/TrancheController.sol:447-457`. |

Intent proof: inline controller comments at `src/TrancheController.sol:30-33,439-445,467-474`, README lines on settlement/report behavior, and `Keeper.settleAndReport()` immediate report loop at `src/periphery/Keeper.sol:19-29`. Verdict: the accounting split is intentional, but the delayed-report user-facing consequences are already live as INV-002 and INV-007, not new state-trace findings. Tags: `[TRACE:settle -> pendingExcess -> report -> baselineAssets]`, `[BOUNDARY:share=0 -> no pending write]`.

### Candidate C: Loss settlement ordering and reserve draw completeness

Intended invariant: main-vault PnL is measured against tranche claims; if negative, same-asset reserve is drawn first into the main vault, then residual loss debits junior-to-senior, pending before baseline, freezing every tranche that absorbs loss.

Read-site expectation: `backingAssets()` and `trancheCoverage()` read reserve and vault assets for solvency views at `src/TrancheController.sol:344-380`; withdrawals do not read reserve and are explicitly main-vault sourced at `src/TrancheController.sol:413-437`.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| `fromReserve = 0` | skip draw; full loss reaches tranches | no reserve / zero reserve assets | Junior-first tranche loss | Holds at `src/TrancheController.sol:523-529,531-559`. |
| `0 < fromReserve < loss` | redeem reserve shares, deposit received into main vault, reduce loss by actual `drawn` | partial reserve, rounding underdelivery | Only actual received assets reduce loss | Holds at `src/TrancheController.sol:525-529,574-585`. |
| `fromReserve >= loss` | draw enough reserve; no tranche loss if `drawn >= loss` | exact equality, over-reserve | No tranche freeze/loss | Covered by tests at `src/test/Invariants.t.sol:199-219`. |
| residual loss after reserve | debit `pendingExcess` before `baselineAssets` in reverse priority | pending zero/nonzero; baseline zero/nonzero | Junior pending wiped before baseline; freeze on any absorbed loss | Holds at `src/TrancheController.sol:534-558`; covered at `src/test/Invariants.t.sol:226-253`. |

Intent proof: README settlement section, design context key invariants, controller comments at `src/TrancheController.sol:464-480`, and tests. Verdict: no new ordering defect beyond existing INV-001 pre-settlement withdrawal timing and INV-014 event/reporting limitations. Tags: `[TRACE:pnl<0 -> reserve draw -> residual loss -> reverse priority debit]`, `[BOUNDARY:drawn=loss -> no tranche loss]`.

### Candidate D: Hook bucket keying and mutable window

Intended invariant: deposit/withdraw buckets are keyed by the contract calling the hook; tranche strategy flows consume the tranche bucket, direct Yearn vault flows consume the main-vault bucket, and changing `rateLimitWindow` reinterprets active buckets but does not bypass `_consume()`.

Read-site expectation: `depositCap()` and `withdrawCap()` read target buckets for tranche flows at `src/Hook.sol:176-189`; Yearn hook functions consume `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` at `src/Hook.sol:222-259`; `_rateLimitAvailable()` and `_consume()` interpret `used/windowStart/rateLimit` at `src/Hook.sol:267-285`.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| first consume when `windowStart == 0` | expired branch sets `windowStart = now`, `used = 0`, then adds assets | deployment plus any `rateLimitWindow > 0` | First consume is bounded by rateLimit | Holds at `src/Hook.sol:276-285`. |
| active window, `next == rateLimit` | consume succeeds, `used = rateLimit` | equality boundary | No overrun; next positive consume reverts | Holds at `src/Hook.sol:282-284`. |
| active window, `next > rateLimit` | revert | one wei above cap | No bucket overrun | Holds at `src/Hook.sol:282-284`. |
| window expired | view availability treats used as 0; consume resets storage | exact `block.timestamp == windowStart + rateLimitWindow` | Full headroom restored | Holds at `src/Hook.sol:267-284`; tested by `test_rateLimit_rollsOverAfterWindow`. |
| window changed mid-bucket | old `windowStart/used` interpreted under new global duration | shorten/lengthen window | Policy drift, not enforcement bypass | Already INV-008. |

Intent proof: Hook comments state bucket keying by `msg.sender` at `src/Hook.sol:222-226,246-248`; design context records the same; `src/test/Hook.t.sol` includes `test_gate_isPerVault`, `test_rateLimit_rollsOverAfterWindow`, and main-vault/tranche cap tests. Verdict: no new state-trace finding; mutable-window drift remains INV-008. Tags: `[TRACE:TrancheStrategy._postDepositHook -> Hook.post_deposit msg.sender=tranche -> tranche bucket]`, `[BOUNDARY:next=rateLimit -> success; next=rateLimit+1 -> revert]`.

### Candidate E: Locked cooldown share lifecycle

Intended invariant: a user has one cooldown record; matured shares cap withdrawals during the window; burned shares reduce/delete the record; transfers cannot move active cooled shares unless cooldown is disabled or the strategy is shutdown.

Read-site expectation: `availableWithdrawLimit()` consumes the record for withdraw cap at `src/LockedTrancheStrategy.sol:130-145`; `_preTransferHook()` consumes it for transfer lock at `src/LockedTrancheStrategy.sol:213-232`; `getCooldownStatus()` exposes raw state at `src/LockedTrancheStrategy.sol:179-187`; `_postWithdrawHook()` mutates the record at `src/LockedTrancheStrategy.sol:196-210`.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| `_shares == 0` in `startCooldown` | revert | zero | No empty record | Holds at `src/LockedTrancheStrategy.sol:156-158`. |
| `_shares == balance` | record all shares; nonCooldownShares = 0 | full balance | Transfers blocked until consumed/cancelled/window policy permits | Holds at `src/LockedTrancheStrategy.sol:160-167,228-231`. |
| before cooldown end | withdraw limit 0 | `timestamp = cooldownEnd - 1` | No early withdraw | Holds at `src/LockedTrancheStrategy.sol:140`. |
| exactly at cooldown end | matured | `timestamp = cooldownEnd` | Window opens | Holds because check is `< cooldownEnd`. |
| after window end | withdraw limit 0 | `timestamp = windowEnd + 1` | Stale record cannot withdraw | Holds at `src/LockedTrancheStrategy.sol:142`; stale storage remains visible by design. |
| partial burn | `cooldown.shares -= burned` | burned `1`, burned `shares - 1` | Remaining cooled shares stay locked | Holds at `src/LockedTrancheStrategy.sol:206-210`. |
| full/excess burn | delete record | burned `shares`, burned `> shares` | No stale cooldown after full consumption | Holds at `src/LockedTrancheStrategy.sol:206-207`. |

Intent proof: contract comments at `src/LockedTrancheStrategy.sol:17-30,152-155`, README cooldown description, and tests in `src/test/Cooldown.t.sol`. Verdict: no new accounting/lifecycle finding; missing update/cancel events remain INV-009, and config staleness remains INV-010. Tags: `[TRACE:startCooldown -> availableWithdrawLimit -> redeem -> _postWithdrawHook decrement/delete]`, `[BOUNDARY:timestamp=cooldownEnd -> available]`.

### Candidate F: Authority boundary consistency

Intended invariant: shared Authorizer protects controller/hook/keeper/emergency operations, while factory defaults and tranche hook rotation use their own explicit authority roots.

Read-site expectation: `Authorized.isAuthorized` gates controller and hook operations through Authorizer superuser semantics; `TrancheStrategy.setHook()` reads immutable `GOVERNANCE` directly at `src/TrancheStrategy.sol:76-83`; factory `setAddresses()` reads mutable `management` directly at `src/TrancheFactory.sol:89-95`.

Branch matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition | Result |
|---|---|---|---|---|
| caller has specific role | authorized | management/keeper/governance | Operation allowed | Holds via `Authorizer.isAuthorized()` at `src/periphery/Authorizer.sol:75-78`. |
| caller has governance only | authorized for any `isAuthorized` role | governance without keeper | Controller/hook keeper/management gates pass | Intended superuser semantics at `src/periphery/Authorizer.sol:16-18,75-78`. |
| current Authorizer governance changes | tranche `GOVERNANCE` immutable unchanged | governance handoff | `setHook()` remains with constructor governance address | Confirmed behavior, tested in `src/test/TrancheFactory.t.sol:19-39`; already represented in authority-boundary notes, not untrusted exploit. |
| factory management set to new nonzero | future deployments use new defaults | zero/nonzero management | Existing strategies unchanged; future config changes | Holds at `src/TrancheFactory.sol:89-101`; event gap already INV-011. |

Intent proof: Authorizer comments define governance as runtime superuser; TrancheStrategy comments define governance-only hook rotation; factory comments/events show future deployment default role. Verdict: no new authority-bypass finding; monitoring/event gap remains INV-011. Tags: `[TRACE:Authorizer.governance handoff -> TrancheStrategy.GOVERNANCE unchanged -> setHook old authority]`, `[BOUNDARY:keeper=0 in factory defaults -> future strategy setKeeper(0), operational not local bypass]`.

## Callback Selective Revert Analysis

Pattern search over `src/` found no ERC721/1155/777/1363, flash-loan, low-level call, delegatecall, ETH transfer, or Uniswap V4 hook callback surfaces. The only hook-like interfaces are Yearn/BaseHooks integration and this protocol's `IHook`. Protocol value-bearing state is generally updated before external token/vault calls in controller asset routing, but selective revert does not expose retryable randomized or choice-based outcomes:

| Path | External execution | Outcome before call | Revert/retry assessment |
|---|---|---|---|
| `depositFromTranche()` | `ASSET.safeTransferFrom`, `VAULT.deposit` | `baselineAssets += amount` before calls | Revert rolls back baseline. No variable outcome to selectively reject. `[TRACE:depositFromTranche -> token/vault call -> revert resets=YES -> retry=NO]` |
| `withdrawFromTranche()` | `VAULT.redeem`, `ASSET.safeTransfer` | `baselineAssets -= amount` before redeem | Revert rolls back debit. Delivered amount depends on vault state/maxLoss path, not attacker-controlled callback outcome here. `[TRACE:withdrawFromTranche -> vault/token call -> revert resets=YES -> retry=NO]` |
| `_drawReserveToMain()` | `reserveVault.redeem`, `VAULT.deposit` | No loss debits before redeem; `reserveDepositInProgress` set only around deposit | Revert rolls back settlement. No selective favorable outcome beyond liveness/grief by external dependency. `[TRACE:_drawReserveToMain -> reserve/main vault calls -> revert resets=YES -> retry=NO]` |
| `withdrawReserve()` | reserve share `safeTransfer` | No controller reserve balance write besides external transfer | Governance-only; transfer revert aborts. `[TRACE:withdrawReserve -> ERC20 transfer -> revert resets=YES -> retry=NO]` |

## Coverage Gaps

- Graph artifacts were unavailable, so source-level fallback replaced caller/callee/state-write maps. This lowers confidence around exhaustive call graph enumeration, but scoped source is small and direct reads covered every high-signal state surface.
- External Yearn V3 and reserve ERC4626 production semantics remain unverified by network/MCP. Local tests cover the mirrored Yearn cases in mocks and Vyper dependency, but deployed-version drift remains external-precondition risk (INV-015).
- Existing findings INV-001, INV-002, INV-004, INV-005, INV-006, and INV-007 are not refuted by this pass; state tracing supports their existing root causes.
- Event-only findings INV-009, INV-011, INV-012, INV-013, and INV-014 were not escalated to value-loss issues; on-chain state transitions remain enforceable.

Coverage: 15/15 finding cards.

## Non-Reportable / Refuted / Absorbed Candidates

| Candidate | Disposition | Reason |
|---|---|---|
| Frozen-duration accrual after profitable auto-unfreeze | REFUTED | `_accrue()` is called for every tranche before PnL branch logic. While frozen, it writes `lastAccrual = block.timestamp` without increasing baseline, then profit clears `frozen`. |
| Repeated settle before report double-counts same pending excess | REFUTED for double-count; absorbed by INV-002/INV-007 for ordering risk | `totalClaims()` includes pending excess, preventing repeated allocation of unchanged profit; delayed report remains confirmed as value/cap timing issue. |
| Reserve draw underdelivery silently erases loss | REFUTED as local accounting issue; external dependency remains | `_drawReserveToMain()` returns actual `received`, and settlement subtracts only `min(loss, drawn)`; shortfall continues to tranche waterfall. |
| Cooldown partial withdraw leaves transferable locked shares | REFUTED | `_postWithdrawHook()` decrements cooled shares by burned shares; `_preTransferHook()` computes transferable amount as balance minus remaining cooled shares. |
| Hook bucket caller identity mismatch in local strategy flows | REFUTED for local tranche/main-vault paths; configuration drift remains | Tranche strategy calls external hook itself, so `msg.sender` is the tranche; Yearn main vault hook caller is the vault in local tests (`test_gate_isPerVault`). |

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413-437,482-562` | Withdrawals debit baseline before unsettled waterfall losses are applied. | CONFIRMED existing | High | Keeper settlement delay; withdrawable junior baseline; vault liquidity | Junior exits face value; residual loss redistributed in later settlement |
| INV-002 | `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`, `src/periphery/Keeper.sol:19-29` | Pending excess is excluded from live share pricing until report. | CONFIRMED existing | High | Standalone settle/report gap; deposit before report | Late depositor shares in pre-existing settled profit |
| INV-003 | `src/TrancheController.sol:220-227,280-288` | Reserve rotation requires old reserve share balance zero across separate sweep/update steps. | PARTIAL existing | Medium | Attacker has old reserve shares; non-atomic governance rotation | Migration transaction can be repeatedly blocked |
| INV-004 | `src/Hook.sol:196-208,227-244`, `src/TrancheController.sol:328-346` | Controller receiver bypass permits direct main-vault deposit accounting as vault profit. | CONFIRMED existing | Medium | Direct vault deposits possible with receiver controller | Donation changes PnL/buckets/auto-unfreeze behavior |
| INV-005 | `src/TrancheController.sol:256-263` | Manual unfreeze lacks recovery/solvency condition. | CONFIRMED existing | Medium | Trusted management clears freeze after loss | Target accrual can resume before economic recovery |
| INV-006 | `src/TrancheController.sol:245-252,497-518,352-357` | Unallocated profit remainder is not tracked as liability/surplus. | CONFIRMED existing | Medium | Excess-share sum below 100%; repeated settlements | Remainder can be reclassified and allocated over time |
| INV-007 | `src/Hook.sol:176-180,298-302`, `src/TrancheController.sol:322-357` | Deposit caps read live totalAssets excluding pending excess. | CONFIRMED existing | Medium | Profitable settle before report | Aggregate cap can be exceeded after report realizes pending |
| INV-008 | `src/Hook.sol:125-129,267-285` | Global rateLimitWindow reinterprets existing bucket timestamps. | PARTIAL existing | Low | Management changes window during active bucket | Capacity opens early or remains constrained longer |
| INV-009 | `src/LockedTrancheStrategy.sol:196-210` | Cooldown consumption mutates records without lifecycle event. | CONFIRMED existing | Low | User withdraws cooled shares | Event-derived cooldown state becomes stale |
| INV-010 | `src/LockedTrancheStrategy.sol:107-118,156-169` | Existing cooldown records keep absolute old endpoints. | PARTIAL existing | Low | Management changes cooldown/window | Pending exits retain old policy |
| INV-011 | `src/TrancheFactory.sol:89-95` | Future deployment config changes emit no event. | CONFIRMED existing | Low | Factory management updates defaults | Monitors miss changed future deployment authorities |
| INV-012 | `src/Hook.sol:222-259,276-285` | Bucket consumption and reset are silent. | CONFIRMED existing | Low | Deposits/withdrawals consume rate limit | Event-derived headroom stale |
| INV-013 | `src/TrancheController.sol:497-515` | Profit-path auto-unfreeze clears flag without event. | CONFIRMED existing | Low | Frozen tranche plus profitable settle | Off-chain freeze status stale |
| INV-014 | `src/TrancheController.sol:523-529,574-585,562` | Reserve draw has no event while Settled emits pre-draw PnL. | CONFIRMED existing | Low | Loss settlement uses reserve | Off-chain accounting cannot attribute reserve support |
| INV-015 | `src/TrancheController.sol:220-227,574-585`, `src/Hook.sol:183-219` | Reserve/Yearn behavior is an external semantic precondition. | INFO existing | Informational | Nonstandard reserve or Yearn semantic drift | Integration/liveness risk, no local exploit confirmed |

## Verification

- Ran `forge test --match-path 'src/test/{Invariants,Cooldown,Hook,Keeper,TrancheFactory}.t.sol'`.
- Result: 52 passed, 0 failed, 0 skipped.
- Warnings observed: dependency NatSpec warning in tokenized-strategy and Vyper Python deprecation warnings; no test failures.

DONE: 0 new findings, 4 combinations, 4 coverage gaps, 5 REFUTED updates
