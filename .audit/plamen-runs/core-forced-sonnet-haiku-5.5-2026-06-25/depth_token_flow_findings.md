# Phase 4b Depth - Token Flow

Agent: depth-token-flow
Mode: core
Scope: token/value flow tracing, settlement/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries.

[MCP: TIMEOUT] MCP/RAG tools were unavailable by instruction. No retries attempted; analysis used local scratchpad artifacts, docs, tests, and direct source review.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - `.scratchpad/caller_map.md` was absent; fallback used direct source grep and function tracing.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - `.scratchpad/callee_map.md` was absent; fallback used direct source grep and call-chain tracing.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - `.scratchpad/state_write_map.md` was absent; fallback used `semantic_invariants.md` write-site table plus direct source review.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - `.scratchpad/function_summary.md` was absent; fallback used direct per-function source review.

## Investigation List

Addressed inventory cards: INV-001 through INV-015.

Token-flow/cards analyzed in depth: INV-001, INV-002, INV-003, INV-004, INV-006, INV-007, INV-008, INV-009, INV-010, INV-014, INV-015.

Non-domain cards reviewed for interaction only: INV-005, INV-011, INV-012, INV-013.

Coverage: 15/15 finding cards.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413`, `src/TrancheController.sol:482` | Withdrawals debit tranche baseline before keeper settlement applies junior-first loss waterfall. | CONFIRMED existing | High | Keeper timing, unsettled loss, vault liquidity/caps | Junior exits reduce later loss-absorbing claim base |
| INV-002 | `src/TrancheController.sol:447`, `src/TrancheStrategy.sol:101`, `src/periphery/Keeper.sol:19` | `pendingExcess` is a settlement claim but not strategy NAV until report. | CONFIRMED existing | High | Standalone `settle()` before reports and deposit capacity | Settled profit redistributed to post-settle share minters |
| INV-003 | `src/TrancheController.sol:220`, `src/TrancheController.sol:284` | Old reserve-vault share balance must be zero but shares are transferable to controller. | PARTIAL existing | Medium | Attacker has old reserve shares and can interleave governance txs | Reserve rotation repeatedly fails |
| INV-004 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/TrancheController.sol:328` | Receiver-based controller bypass lets third-party main-vault shares enter controller accounting. | CONFIRMED existing | Medium | Main vault deposit with receiver = controller | Untracked donation becomes main-vault PnL / capacity consumption |
| INV-006 | `src/TrancheController.sol:501`, `src/TrancheController.sol:517` | Unallocated profit remainder stays in main vault and is remeasured as future PnL. | CONFIRMED existing | Medium | Sum excess share BPS below 10000 | Repeated settlement drifts unallocated surplus into recipients |
| INV-007 | `src/Hook.sol:298`, `src/TrancheController.sol:324`, `src/TrancheStrategy.sol:97` | Deposit cap reads strategy `totalAssets()`/live NAV excluding pending excess. | CONFIRMED existing | Medium | Profit settled but not reported | Aggregate cap headroom is overstated until report |
| INV-008 | `src/Hook.sol:125`, `src/Hook.sol:267` | Mutable global rate-limit window reinterprets existing bucket state. | PARTIAL existing | Low | Management changes window while buckets active | Capacity opens early or remains constrained longer |
| INV-009 | `src/LockedTrancheStrategy.sol:196` | Cooldown bucket is decremented/deleted after burn without lifecycle event. | CONFIRMED existing | Low | Cooled withdrawal executed | Event-only trackers become stale; on-chain accounting remains correct |
| INV-010 | `src/LockedTrancheStrategy.sol:107`, `src/LockedTrancheStrategy.sol:156` | Existing cooldown records store absolute timestamps and are not migrated on policy changes. | PARTIAL existing | Low | Management changes duration/window with active cooldowns | Active exits keep old timing policy |
| INV-014 | `src/TrancheController.sol:523`, `src/TrancheController.sol:574`, `src/TrancheController.sol:562` | Reserve draw has no event while `Settled(pnl)` emits pre-draw PnL. | CONFIRMED existing | Low | Loss settlement uses reserve | Off-chain accounting cannot attribute reserve support from protocol events |
| INV-015 | `src/TrancheController.sol:574`, `src/Hook.sol:211`, `src/libraries/VaultV3WithdrawLimit.sol:17` | Local code depends on external reserve and Yearn V3 semantics. | INFO existing | Informational | External vault/reserve semantic drift | Compatibility/liveness risk, no local theft trace confirmed |
| INV-005 | `src/TrancheController.sol:256` | Management unfreeze lacks recovery check. | Non-domain interaction only | Medium | Trusted management action | No new token-flow chain beyond existing role risk |
| INV-011 | `src/TrancheFactory.sol:89` | Factory config changes are silent. | Non-domain interaction only | Low | Management update | Monitoring only |
| INV-012 | `src/Hook.sol:222`, `src/Hook.sol:276` | Bucket consumption is not evented. | Non-domain interaction only | Low | Any rate-limited flow | Monitoring only |
| INV-013 | `src/TrancheController.sol:497` | Auto-unfreeze is not evented. | Non-domain interaction only | Low | Profitable settlement after freeze | Monitoring only |

## New Findings Discovered

No new independent token-flow findings were discovered in this depth pass.

No live `### Finding [...]` blocks are emitted here because the actionable issues found were already represented in the Phase 4 inventory. Duplicate/refuted/absorbed candidates are listed under Non-Reportable.

## Semantic Proof Checks

### INV-001 - Unsettled loss can be escaped by junior withdrawal

Intended invariant challenged: loss should be borne junior-to-senior according to `tranchesByPriority`, with settlement loss absorption in `settle()` debiting pending excess then baseline in reverse priority at `src/TrancheController.sol:534-558`.

Writer semantics: `withdrawFromTranche()` accrues and then debits the caller tranche baseline immediately at `src/TrancheController.sol:418-426`, redeems Yearn shares at `src/TrancheController.sol:430-433`, and transfers only received assets to the tranche at `src/TrancheController.sol:432-436`. It does not check `trancheCoverage()` or pending unsettled loss. `settle()` later computes PnL from current `vaultAssets()` minus current `baselineAssets + pendingExcess` at `src/TrancheController.sol:487-495`.

Read-site expectation check: later readers trust the reduced `baselineAssets`: `totalClaims()` at `src/TrancheController.sol:352-357`, loss settlement at `src/TrancheController.sol:491` and `src/TrancheController.sol:546-549`, and user-facing `liveAssets()` through `src/TrancheStrategy.sol:97-106`. Those readers expect already-debited claims to be gone, so an exiting junior tranche no longer absorbs later settled loss.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_amount == 0` | return at `src/TrancheController.sol:414` | 0 | no debit, no transfer |
| `_amount > baselineAssets` | `_amount = baselineAssets` at `src/TrancheController.sol:421-423` | `baseline=0`, `amount=baseline+1` | debit capped to local baseline only |
| `_amount <= baselineAssets` | `baselineAssets -= _amount` at `src/TrancheController.sol:426` | 1, exact baseline | claim removed before future settlement |
| `pnl < 0` after withdrawal | reverse loss loop starts from remaining claims at `src/TrancheController.sol:519-558` | junior partially/fully exited | exited junior claim cannot absorb residual loss |

Depth tags: `[BOUNDARY:_amount=baselineAssets -> junior baseline becomes 0 before settle]`; `[TRACE:withdrawFromTranche -> baseline debit -> VAULT.redeem -> settle reads reduced totalClaim at L491]`.

Intent evidence: README states `settle()` is the only place the waterfall moves and withdrawals are not blocked solely by undercoverage (`README.md:72-85`, `README.md:102-104`). This is intent for liveness, not safety proof against unsettled losses; confirmed existing High.

### INV-002 / INV-007 - Pending excess split between claims and live NAV

Intended invariant challenged: settled profit in `pendingExcess` should be claim-accounted once and then realized into strategy NAV during report without letting late depositors capture prior-holder profit or exceed configured caps.

Writer semantics: profit settlement writes `pendingExcess += excess * excessShareBps / 10000` at `src/TrancheController.sol:497-514`; `realizeExcess()` zeroes pending and adds it to baseline at `src/TrancheController.sol:447-457`; `_harvestAndReport()` calls `realizeExcess()` before returning strategy total assets at `src/TrancheStrategy.sol:101-106`.

Read-site expectation check: `totalClaims()` and `trancheCoverage()` include pending excess at `src/TrancheController.sol:352-357` and `src/TrancheController.sol:360-380`, but `liveAssets()` excludes it until report via `src/TrancheController.sol:316-320` and `src/TrancheStrategy.sol:97-106`. Hook aggregate deposit caps call `IVault(_target).totalAssets()` at `src/Hook.sol:298-302`, so tranche caps inherit the live-NAV exclusion until report. `Keeper.settleAndReport()` closes the gap by calling settle then every tranche report at `src/periphery/Keeper.sol:19-26`, but direct `settle()` remains available to keeper-role holders at `src/TrancheController.sol:482`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `pnl > 0` | `pendingExcess += share` | `share=0`, `share>0`, sum BPS below/equal 10000 | pending claim increases, live NAV unchanged |
| repeated `settle()` before report | PnL recomputed against `baseline + pending` | no vault change | no double allocation; covered by `src/test/Invariants.t.sol:184-197` |
| report after pending | `pendingExcess=0`, `baselineAssets += realized` | pending 0, pending > 0 | pending becomes live strategy NAV |
| deposit before report | ERC4626 share mint prices against live total assets excluding pending | first depositor, nonzero supply, zero supply | depositor can share in old pending when report runs |
| deposit cap before report | headroom = limit - `totalAssets()` | limit near live NAV, pending large | headroom overstated by pending until report |

Depth tags: `[BOUNDARY:pendingExcess=0 -> report no-op; pendingExcess>0 -> baseline increases at L455]`; `[TRACE:settle -> deposit/mint priced by liveAssets -> report realizes old pending into shared NAV]`; `[VARIATION:keeper uses settleAndReport vs standalone settle -> gap absent vs present]`.

Intent evidence and gap: comments and README explicitly say pending excess is excluded from live NAV until report (`src/TrancheController.sol:30-33`, `README.md:66-68`). Tests prove no double-settle redistribution (`src/test/Invariants.t.sol:184-197`) and prove the cap headroom changes after report (`src/test/Hook.t.sol:82-102`). They do not prove late deposits should receive settled profit; confirmed existing High/Medium.

### INV-003 / INV-014 / INV-015 - Reserve ERC4626 behavior and migration

Intended invariant challenged: reserve assets are a same-asset, synchronous, settlement-time first-loss buffer; reserve shares should not strand migration or distort main-vault accounting.

Writer semantics: `setReserveVault()` requires same asset and old reserve share balance zero at `src/TrancheController.sol:220-227`; `withdrawReserve()` transfers shares out at `src/TrancheController.sol:284-288`; `_drawReserveToMain()` computes shares as `min(maxRedeem, previewWithdraw(amount))`, measures actual asset delta, and deposits received assets into the main vault at `src/TrancheController.sol:574-585`.

Read-site expectation check: `reserveAssets()` trusts `convertToAssets(balanceOf(controller))` at `src/TrancheController.sol:338-342`; settlement uses it to size `fromReserve` at `src/TrancheController.sol:523-528`; `backingAssets()` includes reserve for coverage at `src/TrancheController.sol:344-346`. The interface states async/delayed reserve redemption is not allowed at `src/interfaces/IReserveVault.sol:4-10`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| old reserve balance > 0 | `setReserveVault` reverts | dust share, full reserve | migration blocked |
| `fromReserve=0` | no draw | no reserve, loss 0 | loss goes directly to tranches if any |
| `fromReserve>0`, redeem delivers less | `loss -= min(loss, drawn)` | rounding/down, maxRedeem capped | residual loss still hits waterfall |
| `received>0` | set bypass flag, deposit to main, clear flag | deposit caps 0, normal caps | reserve support bypasses main-vault ingress caps |
| `VAULT.deposit` reverts | whole tx reverts, flag rollback | paused/gated vault | no persistent `reserveDepositInProgress` |

Depth tags: `[BOUNDARY:oldReserveShares=1 -> setReserveVault reverts at L225]`; `[TRACE:settle loss -> _drawReserveToMain -> balance delta -> loss residual -> reverse waterfall]`; `[VARIATION:reserve redeem exact/partial/zero -> support full/partial/none]`.

Intent evidence: README says reserve is settlement backstop, not redemption source (`README.md:84-85`), and tests verify reserve settlement bypasses main-vault deposit caps and clears the transient flag (`src/test/Hook.t.sol:118-142`, `src/test/Hook.t.sol:178-203`). External reserve semantics remain unverified locally; no new local theft trace beyond existing migration grief and informational integration risk.

### INV-004 - Direct main-vault deposits to controller

Intended invariant challenged: controller main-vault shares should arise from tranche deposits or reserve draws, not arbitrary users depositing with controller as receiver.

Writer semantics: `Hook.available_deposit_limit()` allows `_receiver == controller` without requiring the sender to be the controller unless the reserve bypass branch is active at `src/Hook.sol:196-208`; `post_deposit()` consumes `depositRateLimit[msg.sender]`, so for Yearn main vault deposits the bucket is the vault key at `src/Hook.sol:227-244`. Controller `vaultAssets()` is purely balance-based at `src/TrancheController.sol:328-330`.

Read-site expectation check: `settle()` treats increased `vaultAssets()` as PnL at `src/TrancheController.sol:494-515`; `backingAssets()` and `trancheCoverage()` also trust the balance at `src/TrancheController.sol:344-380`. There is no provenance field for controller-owned Yearn shares.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| receiver != controller and gated | return 0 unless open/allowed | open false, allowed false | direct deposit blocked |
| receiver == controller and not reserve flag | bypass receiver gate, return vault deposit limit | open false, allowed false | third-party deposit to controller admitted if vault cap remains |
| post-deposit caller is vault | consumes main-vault bucket | amount 1, amount at rate cap | donation can fill direct deposit bucket |
| next positive settle | `pnl = vaultAssets - totalClaim` | donation less/equal/greater claim gap | donation becomes profit or reduces loss |

Depth tags: `[BOUNDARY:receiver=controller, open=false, allowed=false -> available_deposit_limit returns _vaultDepositLimit]`; `[TRACE:user deposits main vault shares to controller -> vaultAssets increases -> settle records pendingExcess]`.

Intent evidence gap: comments justify controller bypass for tranche-routed deposits at `src/Hook.sol:202-204`, but the code only checks receiver, not sender. Existing Medium stands.

### INV-006 - Partial excess-share recycling

Intended invariant challenged: if aggregate `excessShareBps < 10000`, unallocated profit should remain unassigned rather than being repeatedly reclassified.

Writer semantics: profit branch allocates each tranche share at `src/TrancheController.sol:501-514`; comment states the remainder stays in main vault and surfaces again on next settlement at `src/TrancheController.sol:517-518`.

Read-site expectation check: future `settle()` reads `vaultAssets()` including the remainder, while `totalClaims()` excludes any unallocated surplus because it sums only live claim plus pending excess at `src/TrancheController.sol:352-357`. Thus writer semantics intentionally leave remainder outside claims, but reader semantics classify it as future PnL.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| sum excess BPS = 10000 | all positive PnL allocated | exact 10000 | no remainder recycles |
| sum excess BPS = 0 | no pending added | zero BPS | all profit remains and can reappear |
| 0 < sum BPS < 10000 | partial allocation | 1 BPS, 9999 BPS | unallocated remainder shrinks geometrically over repeated settles |

Depth tags: `[BOUNDARY:sumExcessBps=0 -> all excess remains outside claims]`; `[TRACE:settle N leaves remainder -> next settle sees same remainder as pnl -> allocates again]`.

Intent evidence: source comment explicitly says remainder surfaces again on next settlement (`src/TrancheController.sol:517-518`), but no spec evidence proves that economic behavior is desired. Existing Medium remains.

### INV-008 / INV-012 - Hook bucket keying and window lifecycle

Intended invariant challenged: rate-limit buckets should represent current-window consumption for the configured target.

Writer semantics: management sets `depositRateLimit[_target].rateLimit` and `withdrawRateLimit[_target].rateLimit` at `src/Hook.sol:132-147`; `_consume()` updates `windowStart` and `used` for `msg.sender` at `src/Hook.sol:276-285`; the global `rateLimitWindow` is changed without migrating active buckets at `src/Hook.sol:125-129`.

Read-site expectation check: `depositCap()` and `withdrawCap()` read bucket availability for tranche target keys at `src/Hook.sol:176-189`; Yearn main-vault hooks consume the vault key when `msg.sender == address(VAULT)`; tranche strategy hooks consume the tranche key because `hook.post_*` is called from the tranche at `src/TrancheStrategy.sol:111-123`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| expired window | view treats used as 0; consume resets storage | `timestamp == start+window`, `+1` | headroom restored |
| active window | `next = used + assets`, require <= rateLimit | `next=rateLimit`, `next=rateLimit+1` | exact cap succeeds, over cap reverts |
| window shortened | old bucket may be expired sooner | old elapsed just below old window | capacity opens earlier |
| window lengthened | old bucket remains active longer | old elapsed above old, below new | capacity constrained longer |

Depth tags: `[BOUNDARY:next=rateLimit -> pass; next=rateLimit+1 -> revert]`; `[VARIATION:rateLimitWindow 1h -> 1m or 1d reinterprets same used/windowStart]`.

Intent evidence: hook comments state buckets are keyed by caller (`src/Hook.sol:222-226`), and tests cover rollover and reserve bypass (`src/test/Hook.t.sol:46-66`, `src/test/Hook.t.sol:118-203`). Window reinterpretation remains an existing Low/Partial policy-risk, not a direct token extraction path.

### INV-009 / INV-010 - Locked cooldown share lifecycle

Intended invariant challenged: cooled shares should remain a subset of the owner's balance, be redeemable only in the maturity window, and be consumed when burned.

Writer semantics: `startCooldown()` overwrites a single user bucket after checking `_shares <= balanceOf(msg.sender)` at `src/LockedTrancheStrategy.sol:156-169`; `availableWithdrawLimit()` enforces cooldown maturity/window and converts cooled shares to assets at `src/LockedTrancheStrategy.sol:130-145`; `_postWithdrawHook()` deletes or decrements cooled shares after burn at `src/LockedTrancheStrategy.sol:196-210`; `_preTransferHook()` blocks transfer of active cooled shares at `src/LockedTrancheStrategy.sol:214-232`.

Read-site expectation check: strategy withdraw/redeem consults `availableWithdrawLimit()` through inherited TokenizedStrategy; `getCooldownStatus()` exposes raw stale records at `src/LockedTrancheStrategy.sol:180-187`; transfer lock expects cooled shares still belong to owner at `src/LockedTrancheStrategy.sol:228-231`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_shares=0` | revert | 0 | no empty cooldown |
| `_shares=balance` | record full balance | exact balance | all shares locked from transfer |
| block before cooldownEnd | withdraw limit 0 | `end-1` | no redeem |
| block at cooldownEnd | window valid | `end` | cooled assets available |
| block after windowEnd | withdraw limit 0 | `windowEnd+1` | stale record cannot redeem |
| burn shares >= cooled | delete record | exact cooled, greater via asset/share rounding | no stale capacity |
| burn shares < cooled | decrement | 1, cooled-1 | remaining cooled shares stay locked |
| cooldownDuration=0 or shutdown | return base limit; transfer lock bypasses | disabled/shutdown | cooldown gate intentionally disabled |

Depth tags: `[BOUNDARY:block.timestamp=end-1/end/windowEnd+1 -> 0/available/0]`; `[TRACE:startCooldown -> transfer hook blocks cooled shares -> redeem burns shares -> _postWithdrawHook decrements/deletes]`.

Intent evidence: README states one bucket per user, cancellable/overwritable, economically active while waiting (`README.md:61-64`); tests cover transfer lock, overwrite, stale window, and economic activity (`src/test/Cooldown.t.sol:18-93`). Existing Low findings are event/policy-staleness only.

### INV-015 - Yearn V3 withdraw-limit mirroring

Intended invariant challenged: hook-reported withdrawal capacity should match what Yearn V3 can actually deliver under `_owner`, `_maxLoss`, and selected strategy queue.

Writer/read semantics: `Hook.available_withdraw_limit()` returns the min of main-vault rate headroom and `VaultV3WithdrawLimit.maxWithdraw()` at `src/Hook.sol:211-219`. The library returns 0 if paused, starts from `totalIdle()`, walks `_strategies`, accounts for current debt, strategy `maxRedeem`, unrealized loss, and max-loss break conditions at `src/libraries/VaultV3WithdrawLimit.sol:17-70`.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| vault paused | return 0 | paused true | no withdrawal capacity |
| `maxAssets <= totalIdle` | return maxAssets | exact equality | no queue needed |
| strategy inactive | revert | activation 0 | hook mirrors invalid queue failure |
| strategy limit < realizable | scale loss and cap withdrawal | strategyLimit 0, exact realizable | deliverable bounded by strategy limit |
| maxLoss exceeded | break | maxLoss 0, 10000 | capacity can stop before full owner balance |

Depth tags: `[BOUNDARY:maxAssets=totalIdle -> return maxAssets]`; `[TRACE:available_withdraw_limit -> rateLimit min -> Yearn queue mirror -> maxLoss break/return have]`.

Intent evidence gap: x-ray explicitly flags this as an external exact-version dependency (`x-ray/invariants.md:317-327`). No local proof can confirm parity with deployed Yearn V3 without the external source. Existing Informational remains.

## Callback Selective Revert Analysis

Patterns checked: `_safeMint`, `safeTransfer`, ERC1155 receiver hooks, ERC777 hooks, ERC1363 hooks, flash callbacks, Uniswap V4 hooks, `.call{value`, low-level `.call`, protocol callbacks/receivers/hooks.

Findings:

- No ERC721/ERC1155 mint or safe-transfer callbacks were found in scoped production source.
- No ERC777/ERC1363/flash-loan/Uniswap V4 callback surfaces were found in scoped production source.
- No low-level ETH/value `.call{value}` or arbitrary `.call` token-flow sink was found in scoped production source.
- Protocol hook surface exists through Yearn/BaseHooks: `TrancheStrategy._postDepositHook()` and `_postWithdrawHook()` call the configured hook at `src/TrancheStrategy.sol:111-123`; Yearn main-vault also calls `Hook.available_*`/`post_*`. These hooks meter after value outcomes but revert atomically if limits fail, rolling back the entire deposit/withdraw.

Selective revert trace:

- `[TRACE:TrancheStrategy deposit -> shares minted by inherited strategy -> _postDepositHook calls hook.post_deposit -> Hook._consume may revert -> revert resets minted shares and controller deposit because all calls are in one transaction -> retry=YES but outcome is deterministic for amount/window]`
- `[TRACE:TrancheStrategy withdraw -> inherited burn/free funds -> _postWithdrawHook calls hook.post_withdraw -> Hook._consume may revert -> revert resets burn/controller withdrawal -> retry=YES but outcome is deterministic for amount/window]`
- `[TRACE:_drawReserveToMain -> reserveVault.redeem -> VAULT.deposit while reserveDepositInProgress=true -> if external deposit reverts, transaction rollback clears flag -> retry=YES by keeper only, no value-bearing randomized outcome]`

No callback-selective-revert finding was confirmed.

## Combination Chains

1. INV-002 plus INV-007: standalone `settle()` creates pending excess excluded from both share pricing and aggregate cap accounting. A late depositor can both mint cheaply and fit through apparent cap headroom before `report()`, then share in realized pending after report. This is not a new finding; it strengthens the existing settled-profit/order issue.

2. INV-004 plus INV-006: a third party can donate Yearn shares to the controller, and if aggregate excess-share BPS is below 10000, repeated settlements can recycle the donated remainder into configured recipients over time. This remains a donation/accounting disturbance rather than attacker profit unless paired with a separate share-position advantage already covered by INV-002.

3. INV-001 plus INV-015: if Yearn withdraw-limit mirror overstates liquidity, a tranche withdrawal attempt may pass hook preview but Yearn redemption behavior still bounds actual delivered assets or reverts atomically. No additional loss-waterfall bypass beyond INV-001 was proven locally.

New combinations: 0 independent.

## Coverage Gaps Identified

- Exact Yearn V3 withdraw-limit parity remains unresolved without comparing the pinned dependency implementation to `VaultV3WithdrawLimit.sol`.
- External reserve ERC4626 variants with async, fee-bearing, lossy, or paused behavior are outside local proof. The local interface disallows async/delayed reserve redemption, but deployment compatibility remains a constraint.
- Main-vault direct deposit hook argument semantics are inferred from local tests and comments; exact deployed Yearn hook caller/receiver behavior should be confirmed against the pinned Yearn version.

Coverage gaps: 3.

## Non-Reportable

- Auto-unfreeze missing `lastAccrual` checkpoint from `semantic_invariants.md`: REFUTED. During profitable `settle()`, the loop calls `_accrue()` before branch logic at `src/TrancheController.sol:488-491`. If the tranche is frozen, `_liveAssetsView()` returns baseline and `_accrue()` sets `lastAccrual = block.timestamp` at `src/TrancheController.sol:593-603`; only then does the profit branch clear `frozen` at `src/TrancheController.sol:505-508`. Frozen time is not retroactively accrued. Test coverage at `src/test/Invariants.t.sol:271-292` confirms break-even keeps freeze and profitable settle resumes future accrual.
- `reserveDepositInProgress` persistent-true concern: REFUTED. The flag is set and cleared around `VAULT.deposit` at `src/TrancheController.sol:581-584`; any external revert rolls back both writes atomically. Tests assert the flag is false after successful reserve settlements at `src/test/Hook.t.sol:139` and `src/test/Hook.t.sol:200`.
- `pendingExcess` double-settle duplication: REFUTED. `totalClaims()` includes pending at `src/TrancheController.sol:352-357`, so the second settle remeasures against the already-assigned claim. `src/test/Invariants.t.sol:184-197` explicitly proves no repeated distribution without report.
- Cooldown stale record as value claim: REFUTED as theft. After window expiry, `availableWithdrawLimit()` returns 0 at `src/LockedTrancheStrategy.sol:140-142`; users can overwrite with `startCooldown()` at `src/LockedTrancheStrategy.sol:156-169`. Existing concern remains only Low policy/event lifecycle.

## REFUTED Status Updates

REFUTED updates: 4, all non-reportable as listed above.

## Return

DONE: 0 new findings, 0 independent combinations, 3 coverage gaps, 4 REFUTED updates
