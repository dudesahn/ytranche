# Phase 4b Depth - Token Flow

Agent: depth-token-flow
Mode: light
Scope: tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries.
Network/MCP: [MCP: TIMEOUT] Network and MCP unavailable by configuration; used direct code analysis only.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - file absent in `.scratchpad`; direct `rg` and source reads used for caller lookup.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - file absent in `.scratchpad`; direct `rg` and source reads used for callee lookup.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - file absent in `.scratchpad`; direct source reads used for state-write tracing.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - file absent in `.scratchpad`; direct line-numbered source reads used for function context.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------:|---------|----------|-------------------|-------------------|
| INV-004 | `src/TrancheController.sol:413`, `src/Hook.sol:183`, `src/TrancheStrategy.sol:148` | Withdraw caps trust stale tranche claims before loss waterfall settlement | CONFIRMED | Medium | Keeper settlement gap after observable vault loss | Junior exits debit stale baseline and leave loss to slower capital |
| INV-005 | `src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:206` | Burned cooled shares are consumed silently after withdraw | CONFIRMED | Medium | Locked tranche withdrawal/redeem burns shares from an active cooldown bucket | Event-only replay cannot reconstruct cooldown consumption |
| INV-006 | `src/Hook.sol:183`, `src/TrancheController.sol:333`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:580` | Tranche cap uses redeem-oriented vault capacity while standard withdraw uses stricter loss defaults | CONFIRMED | Medium | Yearn path can deliver only with tolerated loss | `maxWithdraw()` can advertise an amount that `withdraw()` reverts |
| INV-007 | `src/TrancheController.sol:447`, `src/TrancheController.sol:497`, `src/TrancheStrategy.sol:97`, `src/Hook.sol:176` | `pendingExcess` is assigned economic profit but excluded from live share pricing and cap metering until report | CONFIRMED | Medium | Profitable `settle()` occurs without same-tx tranche `report()` | Deposits in the gap mint at stale PPS and caps admit extra capital |
| INV-008 | `src/TrancheStrategy.sol:97`, `src/TrancheController.sol:329`, `src/TrancheController.sol:482` | External Yearn profit is not in tranche NAV until keeper settlement | CONFIRMED | Medium | Main vault shares appreciate before `settle()` | Late deposits buy stale tranche PPS and capture accrued profit |
| INV-009 | `src/TrancheController.sol:280`, `src/TrancheController.sol:338` | Reserve sweep event amount is reserve-vault shares while nearby reserve views are asset-denominated | CONFIRMED | Medium | Reserve ERC4626 share price differs from 1:1 | Off-chain reserve accounting can misclassify swept value |
| INV-011 | `src/Hook.sol:196`, `src/Hook.sol:227` | Main-vault direct deposit gate exempts receiver `controller` outside reserve top-up | CONFIRMED | Low | Main vault is gated but attacker deposits with receiver = controller | Forced donation mints vault shares to controller and perturbs settlement/caps |
| TF-SAFE-001 | `src/Hook.sol:222`, `src/Hook.sol:249`, `src/Hook.sol:277` | Permissionless hook calls consume only the caller's own bucket | SAFE / COVERED | Informational | Attacker directly calls `post_deposit` or `post_withdraw` | No victim bucket mutation because bucket key is `msg.sender` |
| TF-SAFE-002 | `src/TrancheController.sol:574`, `src/TrancheController.sol:581` | Reserve draw flag is set only around main-vault deposit and reverts atomically on failure | SAFE / COVERED | Informational | Reserve redeem succeeds but main-vault deposit reverts | No persistent `reserveDepositInProgress` state after transaction revert |

## New Findings Discovered

No new independently reportable token-flow vulnerability was discovered beyond the inventory findings. The depth pass strengthened the evidence for INV-004, INV-007, INV-008, INV-009, and INV-011 and recorded two safe/coverage conclusions with explicit intent evidence.

## Token-Flow Finding Analysis

### INV-007 - Pending excess is excluded from tranche NAV and caps between settle() and report()

**Severity**: Medium
**Verdict**: CONFIRMED

`settle()` calculates `pnl = vaultAssets() - totalClaim` and records positive surplus into `tranche.pendingExcess` at `src/TrancheController.sol:497-514`. `TrancheStrategy.totalAssets()` still reads `CONTROLLER.liveAssets(address(this))` through `_strategyTotalAssets()` at `src/TrancheStrategy.sol:97-99`, while `realizeExcess()` moves pending into `baselineAssets` only when the tranche later reports at `src/TrancheStrategy.sol:101-106` and `src/TrancheController.sol:447-457`.

Read-site expectation: ERC4626 deposit/mint share pricing consumes `totalAssets()` from the strategy, so deposits between `settle()` and `report()` price against live baseline without the assigned `pendingExcess`. Deposit caps also derive from `Hook.depositCap()` -> `_vaultDepositLimit(_tranche)` -> `IVault(_target).totalAssets()` at `src/Hook.sol:176-180` and `src/Hook.sol:298-302`, so they meter against the same stale live assets. README intent proves pending excess is intentionally delayed until report (`README.md:66-68`, `README.md:78-79`), but it does not state that third-party deposits in the gap should share already assigned profit.

[BOUNDARY:pnl=0 -> no pendingExcess written; no dilution window from this path]
[BOUNDARY:pnl=1 wei and excessShareBps>0 -> integer-rounded `share` may be 0, leaving no assigned value to dilute]
[BOUNDARY:excessShareBps=10_000 -> all excess goes pending and all assigned profit is excluded from live NAV until report]
[TRACE:settle profit -> pendingExcess += share at L511-L514 -> totalAssets still liveAssets at TrancheStrategy L97-L99 -> deposit mints before report -> report realizes excess at Controller L451-L455]

Concrete value trace: With B live assets of 20.85e18 and B pending excess of 0.63e18 as tested at `src/test/Invariants.t.sol:171-181`, a depositor entering before report mints against about 20.85e18 instead of 21.48e18. When `report()` realizes pending, the new shares participate pro rata in the 0.63e18 profit that was already assigned by the prior settlement. This is direct value reallocation from incumbent B holders to late entrants. The same lag is visible in `src/test/Hook.t.sol:82-101`, where B `maxDeposit` falls from about 0.65e18 to about 0.02e18 after report.

### INV-008 - Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS

**Severity**: Medium
**Verdict**: CONFIRMED

The controller values its main-vault position through `VAULT.convertToAssets(VAULT.balanceOf(address(this)))` at `src/TrancheController.sol:329-330`, but tranche share pricing uses `liveAssets()` from baseline and target accrual at `src/TrancheController.sol:592-598` until keeper `settle()` assigns PnL. Thus external Yearn profit can exist in `vaultAssets()` while not yet reflected in any tranche's ERC4626 `totalAssets()`.

Read-site expectation: `depositFromTranche()` accrues the depositing tranche and adds only the new amount to `baselineAssets` before routing assets into the main vault at `src/TrancheController.sol:391-401`; it does not first settle global Yearn PnL. README states `settle()` is the only place the waterfall moves (`README.md:70-79`) and operational context explicitly notes settlement/reporting gaps. That intent supports the mechanism, but not the economic side effect of new deposits capturing already-earned vault appreciation.

[BOUNDARY:vaultAssets == totalClaims -> `pnl = 0`, no stale-profit capture]
[BOUNDARY:vaultAssets > totalClaims by X -> depositor before settle pays PPS excluding X and later shares waterfall allocation]
[VARIATION:keeper cadence immediate -> capture window near zero; keeper cadence delayed -> capture window increases with observable vault profit]
[TRACE:Yearn profit increases convertToAssets at Controller L329-L330 -> strategy totalAssets remains liveAssets at TrancheStrategy L97-L99 -> user deposits through Controller L391-L401 -> later settle allocates profit at L497-L514]

Impact trace: Attacker observes main vault profit before keeper settlement, deposits into a tranche with available cap, then waits for `settle()` and report. Their shares receive part of profit that economically accrued before entry. Loss amount is not fixed in dollars without position size, but it is bounded by the stale unallocated Yearn profit and the attacker's share of post-entry supply.

### INV-004 - Junior holders can exit against stale face-value claims before a loss is settled

**Severity**: Medium
**Verdict**: CONFIRMED

Withdrawals are intentionally allowed during undercoverage: README says deposits/withdrawals are not blocked merely because `trancheCoverage()` reports `covered < claim` (`README.md:102-104`), and `src/test/Hook.t.sol:10-35` exercises undercovered deposits and exits with reserve untouched. The token-flow issue is narrower: before keeper settlement applies a known loss, a junior tranche's live assets can still show face-value baseline/target, and `withdrawFromTranche()` debits that stale baseline then redeems whatever Yearn can deliver at `src/TrancheController.sol:413-436`.

Read-site expectation: `Hook.withdrawCap()` uses `CONTROLLER.vaultMaxWithdraw()` at `src/Hook.sol:183-190`, which is global main-vault deliverability, not tranche waterfall coverage. `withdrawFromTranche()` caps only to the calling tranche's `baselineAssets` at `src/TrancheController.sol:421-426`; it does not call `trancheCoverage()` or force settlement first.

[BOUNDARY:loss=0 -> withdrawal is ordinary principal/target exit]
[BOUNDARY:loss <= reserve and settled first -> reserve absorbs before tranche claims at L523-L529, so junior exit is not avoiding allocated tranche loss]
[BOUNDARY:loss > reserve and not settled -> junior liveAssets remains stale until L482 settlement, enabling exit before reverse-priority loss at L531-L558]
[TRACE:Yearn loss visible -> no controller settle -> Hook cap sees vaultMaxWithdraw L189 -> junior redeem burns shares and calls withdrawFromTranche L413-L436 -> later settle allocates remaining loss junior-to-senior L531-L558]

Impact trace: A junior holder exits during a delayed settlement window. The exiting path receives the redeemable main-vault assets and reduces its own baseline before the loss waterfall can consume junior pending/baseline. Later `settle()` applies the remaining loss to slower junior holders, senior tranches, or reserve depending on magnitude. This matches the design implication that reserve is not a redemption source, but the stale waterfall timing creates a run incentive.

### INV-006 - maxWithdraw can overstate standard-withdraw success under Yearn loss semantics

**Severity**: Medium
**Verdict**: CONFIRMED

The tranche's `availableWithdrawLimit()` returns `hook.withdrawCap(address(this))` at `src/TrancheStrategy.sol:148-158`. The hook caps by `CONTROLLER.vaultMaxWithdraw()` at `src/Hook.sol:183-190`, and the controller computes that as `VAULT.convertToAssets(VAULT.maxRedeem(address(this)))` at `src/TrancheController.sol:333-336`. This is not the same as proving that the inherited Yearn `withdraw(assets, receiver, owner)` path with default loss tolerance can service that exact asset amount.

Read-site expectation: Tests verify the hook mirror equals Yearn limits under explicit `_maxLoss` variants (`src/test/Hook.t.sol:316-341`) and that tranche redemptions are capped by vault liquidity (`src/test/Hook.t.sol:344-370`). They do not prove standard `withdraw(assets)` cannot revert when redeem-oriented deliverability requires loss. Because ERC4626 integrators read `maxWithdraw()` as a non-reverting upper bound for `withdraw()`, this remains an integration hazard.

[BOUNDARY:maxLoss=10_000 -> lenient loss path can report deliverability]
[BOUNDARY:maxLoss=0 -> loss-tolerant redemption capacity may exceed strict withdraw success]
[TRACE:strategy maxWithdraw -> availableWithdrawLimit L148-L158 -> hook.withdrawCap L183-L190 -> controller.vaultMaxWithdraw L333-L336 -> inherited withdraw executes Yearn loss checks outside local code]

### INV-009 - ReserveSwept emits reserve-vault shares as ambiguous amount

**Severity**: Medium
**Verdict**: CONFIRMED

`withdrawReserve(uint256 _shares, address _receiver)` transfers `IERC20(address(reserveVault))` shares and emits `ReserveSwept(_receiver, _shares)` at `src/TrancheController.sol:280-288`. In contrast, `reserveAssets()` converts controller reserve shares to underlying assets at `src/TrancheController.sol:338-341`, and tests assert reserve accounting in asset terms (`src/test/Tranche.t.sol:126-132`, `src/test/Invariants.t.sol:21-25`).

Read-site expectation: The code comment explicitly says shares are swept, not underlying (`src/TrancheController.sol:280-283`), and `src/test/Tranche.t.sol:135-153` proves migration expects shares to land at the receiver. That is intent proof for on-chain behavior. The issue is off-chain semantic ambiguity because the event field is named generically `amount` and adjacent reserve surfaces are asset-denominated.

[BOUNDARY:sharePrice=1 -> emitted `_shares` equals assets, ambiguity harmless]
[BOUNDARY:sharePrice>1 or <1 -> emitted `_shares` diverges from asset value]
[TRACE:withdrawReserve transfers reserve share token at L286 -> event emits same numeric shares at L288 -> reserveAssets elsewhere reports converted assets at L339-L341]

### INV-011 - Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller

**Severity**: Low
**Verdict**: CONFIRMED

`Hook.available_deposit_limit(address _receiver)` bypasses the open/allowed branch whenever `_receiver == address(CONTROLLER)` at `src/Hook.sol:196-208`. The reserve-specific unlimited branch checks `reserveDepositInProgress`, but the general controller receiver exemption at lines 202-205 applies even when reserve top-up is not active. `post_deposit()` only skips bucket consumption for the reserve deposit case at `src/Hook.sol:235-241`; a direct controller-receiver deposit still consumes the main-vault deposit bucket at `src/Hook.sol:243`.

Read-site expectation: `README.md:99` documents main-vault direct-deposit gating through `open` and `allowed`, and `src/test/Hook.t.sol:220-244` tests that a non-allowed receiver cannot deposit directly when the receiver is themselves. There is no test covering `receiver = controller` outside reserve support. The design context says controller-routed tranche deposits are always admitted at the main-vault hook level; it does not clearly authorize arbitrary third-party direct deposits to receiver `controller`.

[BOUNDARY:receiver != controller, open=false, allowed=false -> available limit 0 at L204-L205]
[BOUNDARY:receiver == controller, reserveDepositInProgress=false -> gate skipped and `_vaultDepositLimit(address(VAULT))` returned at L208]
[TRACE:attacker mainVault.deposit(assets, controller) -> hook sees receiver controller and open/allowed not checked -> vault shares minted to controller -> controller.vaultAssets increases -> next settle treats as profit/donation]

Terminal value movement: The attacker supplies real underlying and receives no controller claim. The main harm is forced donation/accounting injection, not theft. It can alter settlement PnL, cap usage, and timing; severity stays Low.

### INV-005 - Locked cooldown shares are consumed without replayable lifecycle events

**Severity**: Medium
**Verdict**: CONFIRMED

`startCooldown()` emits `CooldownStarted` and stores one bucket at `src/LockedTrancheStrategy.sol:156-170`; `cancelCooldown()` deletes and emits `CooldownCancelled` at `src/LockedTrancheStrategy.sol:172-176`. However, normal withdraw/redeem burns shares through inherited Yearn flow, then `_postWithdrawHook()` decrements or deletes `cooldowns[_owner].shares` without a cooldown-specific event at `src/LockedTrancheStrategy.sol:196-210`.

Read-site expectation: `availableWithdrawLimit()` later trusts `cooldowns[_owner].shares`, `cooldownEnd`, and `windowEnd` at `src/LockedTrancheStrategy.sol:130-145`; `_preTransferHook()` trusts the same shares to block transfer of active cooled shares at `src/LockedTrancheStrategy.sol:213-231`. Tests prove partial cooldown redemption leaves only cooled shares redeemable (`src/test/Cooldown.t.sol:29-42`) and cancellation emits an explicit lifecycle event, but no event marks consumption by burn.

[BOUNDARY:_shares == cooldown.shares -> bucket deleted at L206-L207]
[BOUNDARY:_shares < cooldown.shares -> bucket decremented at L208-L210]
[TRACE:redeem burns shares -> base hook meters withdrawal L200 -> cooldown bucket consumed L202-L210 -> later reads in availableWithdrawLimit L137-L145 and preTransferHook L223-L231]

This is not direct asset theft. It is a replay/indexing correctness issue for user-facing cooldown readiness and historical analysis.

## SAFE / Coverage Analysis

### TF-SAFE-001 - Direct hook calls cannot consume another tranche or vault bucket

**Severity**: Informational
**Verdict**: SAFE / COVERED

The hook's public `post_deposit` and `post_withdraw` functions are permissionless, but both mutate `depositRateLimit[msg.sender]` or `withdrawRateLimit[msg.sender]` only (`src/Hook.sol:222-244`, `src/Hook.sol:249-259`). A direct attacker call uses the attacker's EOA/contract as `msg.sender`, not `address(VAULT)` or a registered tranche. Intent evidence is in the hook comments at `src/Hook.sol:222-226` and `src/Hook.sol:246-248`, which explicitly state caller-keyed buckets mean a caller can fill only its own bucket.

[BOUNDARY:attacker has no configured bucket -> `_consume` sees rateLimit 0 and reverts unless `_assets=0` at L282-L284]
[BOUNDARY:_assets=0 -> direct call can set attacker's own `windowStart` but does not affect vault/tranche buckets]
[TRACE:attacker.post_deposit -> msg.sender attacker -> depositRateLimit[attacker] -> no victim state write]

### TF-SAFE-002 - Reserve draw flag is not persistently stuck on main-vault deposit failure

**Severity**: Informational
**Verdict**: SAFE / COVERED

`_drawReserveToMain()` sets `reserveDepositInProgress = true`, calls `VAULT.deposit(received, address(this))`, then sets the flag false at `src/TrancheController.sol:581-584`. If the external deposit reverts, the whole transaction reverts, including the prior storage write, so no persistent flag remains. If the deposit succeeds, the false write executes.

[BOUNDARY:received=0 -> flag is never set]
[BOUNDARY:received>0 and VAULT.deposit succeeds -> flag true only during call, then false]
[BOUNDARY:received>0 and VAULT.deposit reverts -> transaction reverts, flag write rolled back]
[TRACE:set reserveDepositInProgress true L582 -> external deposit L583 -> set false L584; EVM atomicity prevents stuck true on revert]

Intent evidence: `src/test/Hook.t.sol:118-141` and `src/test/Hook.t.sol:178-202` assert reserve settlement bypasses limits and that `reserveDepositInProgress()` is false after settlement.

## Semantic Proof Checks

### INV-007

- Intended invariant: `pendingExcess` is assigned profit but excluded from live NAV until tranche `report()`: documented in `src/TrancheController.sol:30-33`, `src/TrancheController.sol:67-70`, and `README.md:66-68`.
- Falsification attempt across write paths: `settle()` writes `pendingExcess` without changing `baselineAssets` (`src/TrancheController.sol:497-514`); `realizeExcess()` clears pending and increments baseline (`src/TrancheController.sol:447-457`); loss settlement can decrement pending before baseline (`src/TrancheController.sol:540-548`). Deposits in the gap do not read or include pending before minting.
- Read-site expectation: `TrancheStrategy._strategyTotalAssets()` reads only `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-99`), while `Hook.depositCap()` uses strategy `totalAssets()` through `_vaultDepositLimit(_tranche)` (`src/Hook.sol:176-180`, `src/Hook.sol:298-302`). Readers expect economically current NAV/caps, but writer semantics intentionally delay pending.
- Branch matrix: `pnl > 0` -> add pending by `excessShareBps`; `pnl == 0` -> no state change; `pnl < 0` -> draw reserve then consume pending/baseline. Boundary cases checked: zero PnL, 1 wei profit with rounding to zero, 10_000 bps full assignment, sum excess below 10_000 leaving remainder in vault.
- Intent evidence/gap: Intent exists for delayed realization, but no evidence that depositors entering in the gap should share assigned pending profit. Confirmed economic gap.

### INV-008

- Intended invariant: `settle()` is the only waterfall movement and compares main-vault NAV against tranche claims (`README.md:70-79`, `src/TrancheController.sol:464-480`).
- Falsification attempt across write paths: Yearn share appreciation changes `vaultAssets()` without touching tranche `baselineAssets`; `depositFromTranche()` adds new principal to one tranche baseline without settling global PnL (`src/TrancheController.sol:391-401`); later `settle()` allocates the already accrued external profit.
- Read-site expectation: strategy deposits price against `liveAssets()`, not `vaultAssets()`. `settle()` later trusts `vaultAssets()` to assign PnL.
- Branch matrix: `vaultAssets <= totalClaims` -> no profit capture; `vaultAssets > totalClaims` -> profit exists outside tranche PPS; deposit amount 0 returns early; positive deposit increases baseline and shares before profit assignment.
- Intent evidence/gap: Docs support delayed keeper settlement, but no intent proof supports late entrants capturing pre-entry Yearn profit. Confirmed temporal accounting gap.

### INV-004

- Intended invariant: withdrawals are bounded by hook rate limits and main-vault deliverability, not by current tranche coverage; reserve is settlement-only (`README.md:84-85`, `README.md:102-104`).
- Falsification attempt across write paths: loss exists in Yearn before `settle()`; `withdrawFromTranche()` accrues and debits stale baseline; later `settle()` applies remaining loss junior-first. No write path forces settlement before withdrawal.
- Read-site expectation: `withdrawCap()` expects `vaultMaxWithdraw()` to represent deliverable liquidity; it does not expect it to encode tranche-specific waterfall coverage. `withdrawFromTranche()` expects `_amount` to be a claim debit, not a fresh coverage computation.
- Branch matrix: `_amount == 0` -> return; `_amount > baseline` -> cap to baseline; `sharesToRedeem=min(maxRedeem, previewWithdraw)` -> redeem deliverable shares; `pnl < 0` during later settle -> reserve then junior-first loss. Boundary cases checked: zero loss, loss covered by reserve, loss exceeding reserve, vault maxRedeem partial.
- Intent evidence/gap: Intent proves exits are allowed under undercoverage and reserve is not redemption liquidity. The unresolved design gap is whether stale pre-settlement junior exits should be able to avoid losses that the next settle assigns to their class. Confirmed as run-incentive Medium.

### INV-006

- Intended invariant: `maxWithdraw()` should advertise an amount that can be withdrawn under ERC4626 expectations, while hook caps are based on vault deliverability (`README.md:99-104`).
- Falsification attempt across write paths: hook/controller cap path uses Yearn `maxRedeem` converted to assets; inherited `withdraw(assets)` path can enforce stricter loss tolerance than redeem-style deliverability.
- Read-site expectation: routers/frontends consume `maxWithdraw()` as an upper bound for `withdraw()`. The local writer does not pass through `_maxLoss` for the standard strategy path.
- Branch matrix: vault paused -> hook mirror returns 0; no loss -> mirror and withdrawal align; unrealized loss with high maxLoss -> capacity positive; unrealized loss with zero maxLoss -> standard withdraw can revert. Boundary cases checked through code and tests in `src/test/Hook.t.sol:277-341`.
- Intent evidence/gap: Tests prove mirror parity with Yearn under explicit maxLoss values, but not ERC4626 standard-withdraw truthfulness under default loss semantics. Confirmed integration hazard.

### INV-009

- Intended invariant: reserve sweep transfers reserve ERC4626 shares to a receiver for migration, not underlying assets (`src/TrancheController.sol:280-283`; `src/test/Tranche.t.sol:135-153`).
- Falsification attempt across write paths: `fundReserve()` deposits underlying and controller holds reserve shares; `withdrawReserve()` transfers shares; `reserveAssets()` reports converted assets. No on-chain accounting loss found.
- Read-site expectation: event consumers may compare `ReserveSwept.amount` to `reserveAssets()` outputs, which are asset units.
- Branch matrix: `_shares == 0` or receiver zero -> revert; share price 1 -> no unit mismatch; share price not 1 -> amount is shares, not assets.
- Intent evidence/gap: Strong intent proof for share sweep. Evidence gap is event naming/schema ambiguity for off-chain consumers. Confirmed observational issue.

### INV-011

- Intended invariant: direct main-vault deposits are gated by `open` or `allowed`; controller-routed tranche and reserve support deposits are admitted (`README.md:99`, `src/Hook.sol:196-208`).
- Falsification attempt across write paths: direct main-vault deposit with receiver `controller` skips the open/allowed check even when `reserveDepositInProgress` is false. `post_deposit()` consumes the vault bucket unless the reserve tuple is present, so this is not fully invisible.
- Read-site expectation: `vaultAssets()` later reads controller main-vault shares and settlement treats them as PnL (`src/TrancheController.sol:329-330`, `src/TrancheController.sol:494-514`).
- Branch matrix: receiver is not controller and not allowed -> limit 0; receiver is controller and reserve flag true -> unlimited; receiver is controller and reserve flag false -> vault deposit limit returned; vault bucket exhausted -> deposit reverts in post hook.
- Intent evidence/gap: Intent proof exists for controller-routed tranche deposits, but missing for arbitrary direct deposits naming controller. Confirmed forced-donation/accounting-injection Low.

### TF-SAFE-001

- Intended invariant: public hook calls are safe because bucket state is keyed by `msg.sender`.
- Falsification attempt: Direct attacker calls cannot set `msg.sender` to vault or tranche. No delegated caller path was found in scoped source.
- Read-site expectation: bucket reads in `_rateLimitAvailable()` consume the same mapping key that legitimate callers mutate.
- Branch matrix: new attacker bucket with zero rate -> positive amount reverts; zero amount can write only attacker bucket; legitimate vault/tranche call mutates its own configured bucket.
- Intent evidence: Hook comments at `src/Hook.sol:222-226` and `src/Hook.sol:246-248`. Safe.

### TF-SAFE-002

- Intended invariant: reserve support bypass flag is temporary and scoped to a reserve-to-main deposit.
- Falsification attempt: Checked received zero, successful deposit, and reverting deposit branches. EVM rollback prevents persistent true on revert.
- Read-site expectation: `Hook.available_deposit_limit()` and `post_deposit()` trust `reserveDepositInProgress()` only during the reserve deposit tuple.
- Branch matrix: `received == 0` -> no flag; `received > 0` and deposit success -> true then false; `received > 0` and deposit revert -> transaction rollback.
- Intent evidence: reserve bypass tests assert flag clears after settle (`src/test/Hook.t.sol:139`, `src/test/Hook.t.sol:200`). Safe.

## Callback Selective Revert Analysis

Pattern search found no ERC721/ERC1155/ERC777/ERC1363/flash-loan/Uniswap hook callback paths in scoped production source. External value-bearing calls are ERC20/ERC4626/Yearn calls:

- `ASSET.safeTransferFrom` in `fundReserve()` and `depositFromTranche()`.
- `reserveVault.deposit/redeem` in reserve funding/draw.
- `VAULT.deposit/redeem` in tranche deposit/withdraw and reserve draw.
- `ASSET.safeTransfer` in `withdrawFromTranche()` and reserve share transfer in `withdrawReserve()`.

No local value-bearing random/type assignment is written before a callback receiver hook. Selective revert risk is therefore limited to external ERC4626/Yearn calls reverting the whole transaction; no retryable favorable-outcome callback path was found.

## Coverage Gaps Identified

- Graph artifacts were unavailable, reducing confidence in mechanically complete caller/callee coverage. Direct `rg` covered scoped production files for token transfers, vault deposits/redeems, hook calls, callback patterns, settlement, reserve, and report realization.
- `depth_candidates.md` and `spec_expectations.md` were absent. Candidate set came from `findings_inventory.md`, `attack_surface.md`, `design_context.md`, `state_variables.md`, README, tests, and source.
- External Yearn and reserve ERC4626 behavior was inferred from local interfaces, comments, and tests only. Network/MCP/RAG validation was unavailable: [MCP: TIMEOUT].

## Coverage Status

Coverage: 12/12 finding cards addressed.

- Token-flow cards deeply addressed: INV-004, INV-005, INV-006, INV-007, INV-008, INV-009, INV-011.
- Non-token authority/operations cards briefly screened for token-flow relevance: INV-001, INV-002, INV-003, INV-010, INV-012. They remain inventory findings but are outside this worker's primary value-flow scope except where they affect hook/report sequencing.
- New findings: 0
- Combinations: 2 confirmed existing temporal combinations: pre-settlement profit capture (INV-008) and settle-before-report pending-excess dilution (INV-007).
- Coverage gaps: 3
- REFUTED updates: 0

DONE: 0 new findings, 2 combinations, 3 coverage gaps, 0 REFUTED updates
