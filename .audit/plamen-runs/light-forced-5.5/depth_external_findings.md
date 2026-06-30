# Phase 4b Depth - External Interactions

Role: External Interactions Depth Agent
Project root: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Mode: light
Network/MCP: unavailable. `[MCP: TIMEOUT]` recorded for required RAG validation; direct local code analysis only.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - file absent from `.scratchpad`; fell back to direct source reads and `rg` call-site searches.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - file absent from `.scratchpad`; fell back to direct source reads and external-call greps.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - file absent from `.scratchpad`; fell back to direct source reads of controller, hook, strategy, factory, and periphery state writes.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - file absent from `.scratchpad`; fell back to `function_list.md`-equivalent direct file/line inspection.

## Investigation Summary

External surfaces reviewed:
- Yearn main-vault calls in `TrancheController.depositFromTranche`, `withdrawFromTranche`, `_drawReserveToMain`, `vaultAssets`, `vaultMaxWithdraw`, and `Hook.available_*` (`src/TrancheController.sol:329-336`, `391-437`, `574-585`; `src/Hook.sol:196-219`).
- Reserve ERC4626 calls and share/asset conversion assumptions (`src/TrancheController.sol:220-227`, `270-288`, `338-346`, `574-585`).
- TokenizedStrategy hook/delegatecall ordering and max-loss behavior (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19-97`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-672`, `1098-1121`, `1133-1190`).
- Yearn V3 hook semantics and withdraw-limit mirror (`lib/yearn-vaults-v3/contracts/VaultV3.vy:523-533`, `560-596`, `670-689`, `772-929`, `2087-2124`; `src/libraries/VaultV3WithdrawLimit.sol:17-70`).
- Shared role boundary versus Yearn strategy-local management (`src/periphery/Authorizer.sol:75-78`, `93-127`; `src/TrancheFactory.sol:97-101`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1826-1869`).

No new standalone external-interaction vulnerability was found beyond inventory items. I confirmed the profit timing/cap issues and Yearn integration issue, refined the pre-settlement loss-exit card to contested/partial under direct Yearn loss semantics, and recorded safe coverage for callbacks, public hook pollution, reserve flag cleanup, and reserve ERC4626 rounding.

## Depth-Confirmed / Refined Findings

### [DEPTH-EXTERNAL-1] Pending excess remains externally capturable through tranche deposits before report

**Severity**: Medium
**Maps to**: INV-007, INV-008, AZ-1, AZ-2, FL-1, FL-2, EX-2, TE-2
**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106`, `src/Hook.sol:176-180`, `src/Hook.sol:298-302`, `src/periphery/Keeper.sol:19-28`
**Verdict**: CONFIRMED, duplicate/refinement of inventory, not a new standalone ID.

Profitable `settle()` stores tranche profit in `pendingExcess` but does not include it in `liveAssets()` until the tranche later calls `report()` and `realizeExcess()` (`TrancheController.sol:497-518`, `447-457`; `TrancheStrategy.sol:101-106`). The inherited strategy `deposit()` prices shares from current `totalAssets()` before minting (`TokenizedStrategy.sol:518-542`), and `TrancheStrategy._strategyTotalAssets()` returns `CONTROLLER.liveAssets(address(this))`, which excludes `pendingExcess` (`TrancheStrategy.sol:97-106`; `TrancheController.sol:314-325`).

That creates two related external-interaction effects:
- A depositor can enter after Yearn profit exists but before controller settlement, or after settlement but before report, and mint against stale tranche NAV.
- Hook deposit ceilings also use `IVault(_target).totalAssets()` for tranche targets (`Hook.sol:298-302`), so `pendingExcess` does not consume aggregate cap headroom until report.

Depth tags:
- `[TRACE:Yearn profit -> controller.settle at TrancheController.sol:497-518 -> pendingExcess written -> TrancheStrategy.totalAssets at TrancheStrategy.sol:97-106 still reads liveAssets only -> deposit mints before report -> realizeExcess at TrancheController.sol:447-457 later lifts PPS]`
- `[BOUNDARY:pendingExcess=0 -> no stale-profit capture; pendingExcess>0 -> new shares mint against lower denominator; pendingExcess near depositLimit-liveAssets -> cap headroom overstated by almost the pending amount]`
- `[VARIATION:operator uses Keeper.settleAndReport at Keeper.sol:19-28 -> window minimized atomically unless report reverts; operator calls controller.settle directly -> user-facing deposit window remains open]`

Concrete local evidence: `src/test/Hook.t.sol:82-101` demonstrates B with live assets near `20.85e18`, pending excess near `0.63e18`, and `maxDeposit()` falling only after `_reportTranches()`. `src/test/Invariants.t.sol:166-181` documents the intended pending-until-report state transition, which proves the code path is reachable rather than hypothetical.

Impact: incumbent holders can be diluted out of settled or already-earned Yearn profit; risk controls based on tranche aggregate exposure can admit extra deposits up to the unreported pending excess. This does not require a callback or reentrancy path. It requires observable keeper/report sequencing or delayed/failed report.

### [DEPTH-EXTERNAL-2] Tranche `maxWithdraw()` can overstate standard withdraw success under Yearn max-loss semantics

**Severity**: Medium
**Maps to**: INV-006, EX-1
**Location**: `src/Hook.sol:183-190`, `src/TrancheController.sol:333-336`, `src/TrancheController.sol:428-436`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:2087-2124`
**Verdict**: CONFIRMED, duplicate/refinement of inventory, not a new standalone ID.

`TrancheStrategy.availableWithdrawLimit()` delegates to `hook.withdrawCap(address(this))` (`TrancheStrategy.sol:148-158`), and the hook caps by `CONTROLLER.vaultMaxWithdraw()` (`Hook.sol:183-190`). The controller computes that from `VAULT.maxRedeem(address(this))` converted to assets (`TrancheController.sol:333-336`). Local Yearn V3 semantics show `maxRedeem` defaults `max_loss` to `MAX_BPS`, while `maxWithdraw` defaults `max_loss` to `0` (`VaultV3.vy:2087-2124`). The inherited tranche `withdraw(assets, receiver, owner)` also defaults to `maxLoss = 0` (`TokenizedStrategy.sol:580-620`).

Depth tags:
- `[TRACE:maxWithdraw(owner) -> Hook.withdrawCap -> controller.vaultMaxWithdraw -> Yearn maxRedeem(default MAX_BPS) -> positive cap; withdraw(assets,receiver,owner) -> TokenizedStrategy.withdraw maxLoss=0 -> _withdraw loss check at TokenizedStrategy.sol:1164-1175 can revert]`
- `[BOUNDARY:maxLoss=0 -> any under-delivery reverts; maxLoss=MAX_BPS -> redeem-style lossy exit succeeds with fewer assets; vault loss=0 -> both paths align]`
- `[VARIATION:main vault fully idle -> no mismatch; strategy queue has unrealized loss -> maxRedeem-oriented capacity can remain positive while standard withdraw is stricter]`

Impact: ERC4626 routers/frontends/keepers can use `maxWithdraw()` as an upper bound and still hit a revert on the standard `withdraw` overload during Yearn loss conditions. This is integration/availability impact, not theft.

### [DEPTH-EXTERNAL-3] Pre-settlement junior-loss exit claim is partial/contested under local Yearn loss handling

**Severity**: Informational
**Maps to**: INV-004, TE-1
**Location**: `src/TrancheController.sol:413-437`, `src/Hook.sol:183-190`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1133-1190`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:772-929`
**Verdict**: PARTIAL / CONTESTED; not reportable as stated without a concrete loss-avoidance trace.

Inventory says junior holders can exit stale face-value claims before loss settlement and push loss to slower holders. Direct local semantics show an important constraint: `withdrawFromTranche()` debits the requested baseline amount but transfers only what the main vault actually delivered (`TrancheController.sol:421-436`). The inherited TokenizedStrategy withdrawal path then treats under-delivery as user loss and reverts if `maxLoss < MAX_BPS` and the loss exceeds tolerance (`TokenizedStrategy.sol:1164-1178`). The default tranche `redeem()` path permits loss (`BaseHooks.sol:58-76`; `TokenizedStrategy.sol:631-672`), while the default tranche `withdraw()` path reverts on any loss (`BaseHooks.sol:37-55`; `TokenizedStrategy.sol:580-620`).

Depth tags:
- `[TRACE:junior redeem before settle -> controller baseline -= requested amount at TrancheController.sol:426 -> Yearn redeem may deliver less -> strategy receives less -> TokenizedStrategy._withdraw either passes loss to redeemer or reverts based on maxLoss]`
- `[BOUNDARY:vault loss=0 -> redeemer exits at face; vault loss>0 with redeem/default MAX_BPS -> redeemer receives less, not loss-free; vault loss>0 with withdraw/default 0 -> revert]`
- `[VARIATION:idle liquidity covers request -> no Yearn loss realized and stale waterfall timing may matter; lossy strategy queue needed -> redeemer absorbs under-delivery before settlement]`

Evidence gap: I did not find a local trace proving a junior redeemer receives full face value while leaving the loss for others once the Yearn vault has actually recognized under-delivery. The existing test `src/test/Hook.t.sol:10-34` proves exits remain allowed while under-covered and reserve is not tapped, but it does not prove the redeemer avoids loss in a lossy Yearn queue. Treat this as a timing/run-risk observation unless verification can produce a concrete full-face extraction.

### [DEPTH-EXTERNAL-4] Governance/management split authority over external hooks and emergency paths remains confirmed

**Severity**: Medium
**Maps to**: INV-001, INV-002, INV-003, INV-010
**Location**: `src/TrancheStrategy.sol:46-82`, `src/TrancheFactory.sol:23-28`, `src/TrancheFactory.sol:89-101`, `src/periphery/Keeper.sol:19-28`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1826-1869`
**Verdict**: CONFIRMED, inventory grouping.

The shared `Authorizer` makes governance a runtime superuser for `isAuthorized` checks (`Authorizer.sol:75-78`; `Authorized.sol:27-31`), but tranche hook rotation is controlled by an immutable `GOVERNANCE` stored in each strategy (`TrancheStrategy.sol:46-82`). The factory also stores independent deployment defaults and configures strategy-local keeper/emergency/pending-management fields once at deployment (`TrancheFactory.sol:23-28`, `89-101`). Yearn strategy-local management can later rotate keeper or emergency admin (`TokenizedStrategy.sol:1826-1869`), which can break `Keeper.settleAndReport()` because report requires strategy-local keeper/management (`Keeper.sol:19-28`; `TokenizedStrategy.sol:1402-1406`).

Depth tags:
- `[TRACE:Authorizer governance handoff -> controller/hook gates follow new role -> existing TrancheStrategy.setHook still requires immutable old GOVERNANCE -> retired key can alter hook]`
- `[BOUNDARY:strategy keeper == batch Keeper -> settleAndReport completes; any one strategy keeper != batch Keeper and batch Keeper not management -> ITrancheStrategy.report reverts and whole helper transaction rolls back]`
- `[VARIATION:factory defaults updated in shared Authorizer only -> future factory deployments still use factory-local management/keeper until factory-local setAddresses is called]`

Impact remains operational/security-boundary drift: hook policy, emergency response, keeper automation, and deployment defaults can split across authority systems.

## Callback and Selective Revert Analysis

Search coverage included `_safeMint`, `safeTransfer`, ERC1155/777/1363 callbacks, flash-loan callbacks, Uniswap hooks, `.call{value}`, low-level `.call`/`.delegatecall`, `Callback`, `Receiver`, and protocol hook interfaces.

Findings:
- No ERC721/ERC1155/ERC777/ERC1363/flash-loan callback receiver path exists in scoped production `src/`.
- BaseHooks uses delegatecall into the local TokenizedStrategy implementation (`BaseHooks.sol:24-33`, `46-76`, `93-97`). This is not a user-supplied target; TokenizedStrategy write paths are `nonReentrant` (`TokenizedStrategy.sol:518-655`, `1402-1406`).
- External value-bearing calls are to configured Yearn vault, reserve ERC4626 vault, ERC20 asset, hook, and Yearn strategy-local admin targets (`TrancheController.sol:270-286`, `391-436`, `574-585`; `TrancheStrategy.sol:89-123`; `EmergencyAdmin.sol:34-58`).
- `[TRACE:TokenizedStrategy.deposit -> safeTransferFrom before deployFunds at TokenizedStrategy.sol:1107-1113 -> controller.depositFromTranche -> VAULT.deposit -> post_deposit after mint in BaseHooks.sol:24-27; revert in hook reverts entire outer transaction, so no selective keep/reject of already-minted shares]`
- `[TRACE:TokenizedStrategy._withdraw -> freeFunds -> loss check -> burn -> asset.safeTransfer at TokenizedStrategy.sol:1155-1188 -> BaseHooks post_withdraw at BaseHooks.sol:54/76; receiver ERC20 transfer has no standard callback for normal ERC20, and post hook revert reverts burn/transfer atomically]`
- `[TRACE:Yearn VaultV3 deposit -> issues shares at VaultV3.vy:674-680 -> calls Hook.post_deposit at VaultV3.vy:687-689; malicious direct caller cannot consume the vault or tranche bucket because Hook keys by msg.sender at Hook.sol:222-244]`

No selective-revert lottery or retryable value-assignment path was found from scoped local code. The meaningful sequencing hazards are MEV/keeper-timing around settlement/reporting, not callback outcome selection.

## Semantic Proof Checks

### Candidate: pending-excess stale deposits and cap lag (DEPTH-EXTERNAL-1)

Intended invariant: once profit is assigned by `settle()`, a tranche's economic claim is `liveAssets + pendingExcess` (`TrancheController.sol:349-357`), while user-facing share pricing and cap metering should not let new entrants capture value assigned to pre-existing holders.

Write paths challenged:
- `settle()` writes `pendingExcess += share` on profit (`TrancheController.sol:497-514`).
- `realizeExcess()` clears `pendingExcess` and adds it to `baselineAssets` during report (`TrancheController.sol:447-457`; `TrancheStrategy.sol:101-106`).
- Deposits write tranche baseline through `depositFromTranche()` and mint strategy shares through inherited TokenizedStrategy deposit (`TrancheController.sol:391-402`; `TokenizedStrategy.sol:518-542`, `1098-1121`).

Read-site expectations:
- `totalClaims()` and `trancheCoverage()` read `liveAssets + pendingExcess` as full claim (`TrancheController.sol:349-357`, `360-380`).
- `TrancheStrategy._strategyTotalAssets()` reads only `liveAssets` for strategy share pricing (`TrancheStrategy.sol:97-106`).
- `Hook._vaultDepositLimit()` reads `IVault(_target).totalAssets()` for caps; for tranche targets this resolves to the stale strategy total (`Hook.sol:298-302`).

Branch-formula matrix:
| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `pnl > 0` in `settle()` | `share = excess * excessShareBps / 10000`; `pendingExcess += share`; frozen cleared | `excess=1`, `bps=0`, `bps=10000`, rounding dust | Profit assigned but excluded from live NAV until report; dust/remainder remains in main vault |
| `realized == 0` in `realizeExcess()` | return 0 | no pending | No NAV jump; no deposit pricing gap |
| `realized > 0` | `pendingExcess=0`; `baselineAssets += realized` | pending exactly 1 wei, pending near cap gap | Share pricing and cap readings catch up only after report |
| `_currentAssets >= _limit` in `_depositLimitAvailable()` | return 0 | `liveAssets == limit`, `liveAssets + pendingExcess > limit` | Current code uses live only, so cap can stay open when full economic claim exceeds limit |

Intent evidence:
- Comments explicitly state pending excess is excluded from live NAV until report (`TrancheController.sol:30-33`, `67-70`, `469-474`), and tests prove the state transition (`src/test/Invariants.t.sol:164-181`).
- No intent evidence found that new deposits in the gap are meant to share already-assigned pending excess or that deposit caps intentionally ignore full economic claim. Remaining risk is report-order MEV/dilution.

### Candidate: Yearn maxWithdraw/maxRedeem mismatch (DEPTH-EXTERNAL-2)

Intended invariant: ERC4626 `maxWithdraw(owner)` should be a truthful upper bound for the standard `withdraw(assets, receiver, owner)` path.

Write/read paths challenged:
- `Hook.withdrawCap()` reads controller `vaultMaxWithdraw()` (`Hook.sol:183-190`).
- `vaultMaxWithdraw()` reads `VAULT.maxRedeem(address(this))` and converts shares to assets (`TrancheController.sol:333-336`).
- Standard tranche `withdraw()` calls TokenizedStrategy with `maxLoss=0` (`BaseHooks.sol:37-55`; `TokenizedStrategy.sol:580-620`).

Branch-formula matrix:
| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| Yearn `maxRedeem` default | `max_loss = MAX_BPS` (`VaultV3.vy:2106-2124`) | loss=0, loss=1 wei, loss=100% | Redeem-oriented cap can remain positive through losses |
| TokenizedStrategy standard `withdraw` | `maxLoss = 0` (`TokenizedStrategy.sol:580-620`) | loss=0 succeeds; loss>0 reverts at `too much loss` | `assets <= maxWithdraw` does not guarantee standard withdraw success |
| User chooses `redeem` or withdraw with custom `maxLoss` | permits losses up to maxLoss | `maxLoss=MAX_BPS` | Lossy exit succeeds with less received, not full face value |

Intent evidence:
- Yearn V3 local comments specify maxWithdraw simulates loss tolerance and maxRedeem has custom params/defaults (`VaultV3.vy:560-579`, `2087-2124`).
- No code-level intent evidence that ytranche's cap deliberately uses the more lenient redeem-oriented default for a standard-withdraw upper bound. Confirmed integration hazard.

### Candidate: pre-settlement junior loss exit (DEPTH-EXTERNAL-3)

Intended invariant: redemption before settlement should not let a junior holder avoid an already-recognized Yearn loss while leaving that loss for remaining holders.

Write/read paths challenged:
- `withdrawFromTranche()` accrues, caps `_amount` to baseline, debits baseline, redeems from Yearn, and transfers only received assets (`TrancheController.sol:413-437`).
- TokenizedStrategy `_withdraw()` checks actual idle after `freeFunds`, computes loss, and either reverts or lowers assets (`TokenizedStrategy.sol:1152-1178`).
- Later `settle()` computes remaining PnL from `vaultAssets()` versus remaining claims (`TrancheController.sol:482-563`).

Branch-formula matrix:
| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_amount > baselineAssets` | cap to baseline (`TrancheController.sol:421-423`) | amount=baseline, amount=baseline+1 | Cannot debit more than tranche baseline |
| `VAULT.redeem` receives full amount | `received == _amount` | fully idle/no loss | Redeemer exits at face; no loss to allocate for that slice |
| `received < _amount`, maxLoss=0 | TokenizedStrategy reverts (`TokenizedStrategy.sol:1164-1175`) | 1 wei loss | No exit |
| `received < _amount`, maxLoss=MAX_BPS | assets lowered to received (`TokenizedStrategy.sol:1177-1178`) | partial/total loss | Redeemer bears under-delivery; not proven to offload loss |

Intent evidence/gap:
- Design context says reserve is not a redemption source and any Yearn redemption shortfall is borne by the withdrawing path. This matches code (`design_context.md` invariant 6; `TrancheController.sol:404-411`).
- Evidence gap remains for the stronger inventory claim that junior redeemers avoid loss. Local code supports "exits remain possible during under-coverage" but not "loss-free exit after recognized Yearn loss."

### Candidate: hook bucket keying and public post hooks

Intended invariant: public `post_deposit`/`post_withdraw` cannot let an untrusted caller consume another tranche or main-vault bucket.

Read/write sites:
- Buckets are indexed by `msg.sender` in `Hook.post_deposit` and `post_withdraw` (`Hook.sol:222-259`).
- Strategy post hooks call with `msg.sender` equal to the tranche address (`TrancheStrategy.sol:111-123`).
- Yearn main vault calls post hooks after vault deposit/withdraw with `msg.sender` equal to vault address (`VaultV3.vy:687-689`, `928-929`).

Branch matrix:
| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| Reserve tuple and flag true | return without consuming (`Hook.sol:235-240`) | receiver=controller, sender=controller, msg.sender=vault | Internal reserve support bypasses rate bucket |
| Any non-reserve caller | `_consume(bucket[msg.sender], assets)` | assets=0, assets=limit, assets=limit+1 | Caller can only fill its own bucket |

Intent evidence:
- Hook comments explicitly state bucket keying by `msg.sender` is the isolation model (`Hook.sol:222-226`, `246-248`). Direct-call bucket pollution is safe locally.

## Safe / Non-Reportable Coverage

- Reserve flag cleanup: `_drawReserveToMain()` sets `reserveDepositInProgress = true` only immediately before `VAULT.deposit(received, address(this))` and resets it after (`TrancheController.sol:581-584`). If the external deposit reverts, the entire transaction reverts and the flag write is rolled back. No persistent bypass found.
- Reserve ERC4626 rounding: loss support uses `min(maxRedeem, previewWithdraw(amount))` then share-exact `redeem` and measures actual received assets (`TrancheController.sol:574-585`). Under-delivery reduces the loss by only `min(loss, drawn)` (`TrancheController.sol:525-529`). A malicious/illiquid reserve can fail to support settlement, but that is captured as an external trust assumption rather than a local arithmetic bug.
- Public hook pollution: direct calls to `Hook.post_deposit`/`post_withdraw` consume only `depositRateLimit[msg.sender]` or `withdrawRateLimit[msg.sender]`, not the vault or tranche bucket (`Hook.sol:227-259`).
- Callback selective revert: no standard token/NFT/flash callback path found in scoped production code. ERC20 transfers and configured Yearn/ERC4626 calls can revert, but no path assigns a random or variable user outcome before an attacker-controlled callback that can be retried for a better outcome.
- Double settlement: local test `src/test/Invariants.t.sol:184-196` confirms repeated `settle()` without report does not double-add the same pending excess. The issue is deposit/report interleaving, not repeated settlement.

## Combination Chains

| Chain ID | Components | Result | Severity |
|---|---|---|---|
| CH-EXT-1 | INV-002 keeper/report DoS + DEPTH-EXTERNAL-1 pending-excess deposit gap | If a tranche-local keeper rotation makes `Keeper.settleAndReport()` revert, operators may call `settle()` alone or reports may be delayed, extending the stale pending-excess deposit/cap window. | Medium |
| CH-EXT-2 | INV-011 direct main-vault receiver=controller deposits + DEPTH-EXTERNAL-1 settlement timing | Forced donations to controller-owned main-vault shares can alter `vaultAssets()` and settlement PnL timing; the donor pays real assets, but can perturb when profit becomes pending and when caps/NAV lag. | Low |
| CH-EXT-3 | INV-001 stale hook authority + hook bucket/cap policy | A retired immutable tranche governance key can rotate a tranche to a different hook, bypassing the intended shared policy path for that tranche. This is authority drift, not a new external-call exploit. | Medium |

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------:|---------|----------|-------------------|-------------------|
| DEPTH-EXTERNAL-1 | `TrancheController.sol:447-518`; `TrancheStrategy.sol:97-106`; `Hook.sol:176-302` | Settled or accrued Yearn profit is excluded from tranche pricing/caps until report | CONFIRMED duplicate/refinement | Medium | Keeper/report sequencing gap | Profit dilution and cap over-admission |
| DEPTH-EXTERNAL-2 | `Hook.sol:183-190`; `TrancheController.sol:333-336`; `TokenizedStrategy.sol:580-620`; `VaultV3.vy:2087-2124` | Withdraw cap uses lenient redeem-oriented Yearn capacity while standard withdraw defaults to zero loss | CONFIRMED duplicate/refinement | Medium | Main vault lossy withdrawal path | ERC4626 maxWithdraw overstatement/revert |
| DEPTH-EXTERNAL-3 | `TrancheController.sol:413-437`; `TokenizedStrategy.sol:1133-1190`; `VaultV3.vy:772-929` | Inventory loss-exit claim omitted redeemer loss/revert semantics | PARTIAL / CONTESTED | Informational | Pre-settlement recognized Yearn loss | Evidence gap for loss-free junior exit |
| DEPTH-EXTERNAL-4 | `TrancheStrategy.sol:46-82`; `TrancheFactory.sol:89-101`; `TokenizedStrategy.sol:1826-1869`; `Keeper.sol:19-28` | Shared Authorizer and Yearn strategy-local authorities can diverge | CONFIRMED grouping | Medium | Governance/management handoff or local rotation | Hook/emergency/keeper authority drift |

## Refuted / Status Updates

- INV-004: PARTIAL/CONTESTED as written. Exits before settlement are reachable, but local Yearn/TokenizedStrategy semantics make the redeemer absorb under-delivery or revert when max loss is zero. Needs a concrete trace showing full-face extraction after a recognized Yearn loss before carrying Medium economic-loss severity.
- Hook direct-call bucket DoS: REFUTED for other buckets. Public calls can only consume caller-owned bucket state.
- Reserve bypass persistence: REFUTED. Reverts roll back `reserveDepositInProgress`; successful bypass is limited to the exact controller reserve deposit tuple.
- Callback selective revert: REFUTED for scoped production paths. No attacker-controlled callback after value-bearing random/variable assignment was found.

## Coverage

Coverage: 12/12 inventory finding cards addressed at least at status level, with external-interaction depth applied to INV-001, INV-002, INV-003, INV-004, INV-006, INV-007, INV-008, INV-009, INV-010, INV-011, and INV-012. INV-005 was covered only for the external hook/callback aspect; its main event-lifecycle substance belongs to receipt/state trace.

Coverage gaps:
- No graph artifacts were available, so caller/callee/state-write coverage used direct grep/source inspection.
- `depth_candidates.md`, `semantic_invariants.md`, and `spec_expectations.md` were absent; `state_variables.md`, `design_context.md`, `attack_surface.md`, and `findings_inventory.md` were used.
- No MCP/RAG validation was possible: `[MCP: TIMEOUT]`.

DONE: 0 new findings, 3 combinations, 3 coverage gaps, 4 REFUTED/status updates
