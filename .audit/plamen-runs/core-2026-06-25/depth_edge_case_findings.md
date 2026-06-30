# DEPTH ANALYSIS: Edge Cases

Network/MCP: unavailable. `[MCP: TIMEOUT]` recorded for RAG / vulnerability database validation requests; analysis used direct source and scratchpad artifacts only.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: caller_map.md]` - consumed; relevant calls/callers used: `settle -> _drawReserveToMain`, `depositFromTranche -> VAULT.deposit`, `withdrawFromTranche -> VAULT.redeem`, `Keeper.settleAndReport -> settle/report`, `LockedTrancheStrategy -> hook/cooldown reads`. Artifact status noted grep/parser fallback rather than Slither graph.
- `[GRAPH-ARTIFACT: callee_map.md]` - consumed; relevant callees used: controller ERC20/ERC4626 calls, Hook rate-limit helpers, `realizeExcess`, Yearn withdraw-limit mirror calls. Artifact status noted grep/parser fallback rather than Slither graph.
- `[GRAPH-ARTIFACT: state_write_map.md]` - consumed; relevant state writes used: `baselineAssets`, `pendingExcess`, `frozen`, `reserveDepositInProgress`, `cooldowns`, `rateLimitWindow`, rate-limit buckets. Artifact status noted grep/parser fallback rather than Slither graph.
- `[GRAPH-ARTIFACT: function_summary.md]` - consumed; relevant functions used: `registerTrancheAt`, `settle`, `realizeExcess`, `_liveAssetsView`, `availableWithdrawLimit`, `_preTransferHook`, Hook caps and post hooks. Artifact status noted grep/parser fallback rather than Slither graph.

## Part 1: Gap-Targeted Deep Analysis

### Target 1: Empty tranche realized profit / first depositor capture

**Source Finding(s)**: INV-002 / ZS-1 / CC-17  
**Breadth Claim**: A registered zero-supply tranche can receive and realize profit, then the first depositor mints 1:1 and captures the pre-existing baseline.

#### Real Constants

| Constant | Value | Source Line |
|---|---:|---|
| `MAX_BPS` | `10_000` | `src/TrancheController.sol:96` |
| `SECONDS_PER_YEAR` | `31_556_952` | `src/TrancheController.sol:97` |
| Default E `excessShareBps` | `6_000` / 60% | `README.md:150-151` |
| Zero-supply Yearn PPS | `shares = assets` | `FlatTokenizedStrategy.sol:2175-2178` |

#### Concrete Calculations

- Initial zero state: `baselineAssets = 0`, `pendingExcess = 0`, `lastAccrual = block.timestamp`, `totalSupply = 0` after registration at `src/TrancheController.sol:195-203`.
- Profit boundary with E at 60%: `share = floor(excess * 6000 / 10000)`. `excess = 1` gives `0`; `excess = 2` gives `1`; `excess = 100e18` gives `60e18`.
- Return-to-zero / dirty-zero state: after `settle()` and `report()`, an empty E tranche can hold `baselineAssets = 60e18`, `pendingExcess = 0`, `totalSupply = 0`.
- First deposit: attacker deposits `1e18`, Yearn zero-supply conversion mints `1e18` shares. Post-deposit total assets are approximately `61e18` and attacker owns 100% of shares. Redeeming can extract the attacker deposit plus the pre-existing `60e18` baseline, subject to Yearn liquidity/max loss.

Depth tags:

- `[BOUNDARY:totalSupply=0,totalAssets=60e18,deposit=1e18 -> _convertToShares returns 1e18 shares rather than pricing against 61e18 assets]`
- `[BOUNDARY:excess=1 wei at 6000 bps -> pending share 0; excess=2 wei -> pending share 1 wei; equality threshold is not rejected]`
- `[VARIATION:excessShareBps 0 -> no capture, 6000 -> captures 60%, 10000 -> captures all settlement excess; only sum cap enforced]`
- `[TRACE:registerTrancheAt -> settle(pnl>0) pendingExcess += share -> report/realizeExcess baseline += realized -> first deposit mints at zero-supply PPS -> attacker owns prior baseline]`
- `[REGRESS:profit capture varies with tranche supply because allocation is controller-side by excessShareBps while share pricing is strategy-side and special-cases totalSupply==0]`

#### Semantic invariant challenge

Intended invariant: `pendingExcess` is deferred profit owned by the tranche cohort and moves into `baselineAssets` only during `report()`. Falsification: when `TokenizedStrategy.totalSupply() == 0`, there is no cohort, but `settle()` still writes `pendingExcess` and `realizeExcess()` still writes `baselineAssets`. The later read site `_strategyTotalAssets()` trusts `CONTROLLER.liveAssets(address(this))` as assets backing shares, while Yearn `_convertToShares()` separately trusts zero supply as 1:1 PPS. Writer semantics and reader expectations diverge at `totalSupply == 0`.

#### Callback selective revert analysis

The value-bearing outcome is the share count chosen by the inherited deposit path before local `_postDepositHook()` calls `hook.post_deposit()` at `src/TrancheStrategy.sol:111-112`. A malicious hook set by governance could revert after observing `_assets/_shares`, but retry does not improve a deterministic zero-supply PPS unless the caller can also change settlement/report timing. ERC721/1155/777/1363, flash-loan callback, ETH `.call{value`, and low-level arbitrary-call patterns were not found in local source.

#### Verdict

CONFIRMED as a High edge-case finding. Operational Implications say pending excess is intentionally excluded from live NAV until report, but they do not state that zero-supply tranches may own realized assets. The code-level trace shows measurable user loss: incumbents or intended tranche beneficiaries lose `share` assets to the first depositor once the empty tranche realizes profit.

**ID**: DEPTH-EDGE-1  
**Severity**: High  
**Location**: `src/TrancheController.sol:188-203`, `src/TrancheController.sol:497-514`, `src/TrancheController.sol:447-455`, `FlatTokenizedStrategy.sol:2175-2183`  
**Title**: Zero-supply tranches can realize profit that the first depositor receives for free  
**Source**: INV-002  
**Impact Trace**: attacker waits for a registered empty 60% excess tranche to realize `60e18` from `100e18` excess, deposits `1e18`, receives all initial shares, then withdraws against `61e18` total tranche NAV. Loss to intended recipients is up to the realized empty-tranche baseline.

### Target 2: Expired cooldown record remains a transfer lock

**Source Finding(s)**: INV-015 / ZS-2 / CC-18  
**Breadth Claim**: A cooldown that is expired for withdrawal remains active for transfer blocking because `_preTransferHook()` ignores `windowEnd`.

#### Real Constants

| Constant | Value | Source Line |
|---|---:|---|
| `MAX_COOLDOWN_DURATION` | `30 days` | `src/LockedTrancheStrategy.sol:47` |
| `MIN_WITHDRAWAL_WINDOW` | `1 days` | `src/LockedTrancheStrategy.sol:50` |
| Transfer bypass threshold | `cooldownDuration == 0` or `TokenizedStrategy.isShutdown()` | `src/LockedTrancheStrategy.sol:219-220` |
| Expiry comparison | expired only when `block.timestamp > windowEnd` for withdrawal | `src/LockedTrancheStrategy.sol:142` |

#### Concrete Calculations

- With `cooldownDuration = 7 days`, `withdrawalWindow = 1 days`, and start at `T`, `cooldownEnd = T + 7d`, `windowEnd = T + 8d`.
- At `T + 7d - 1`: `availableWithdrawLimit = 0`; transfer lock active.
- At `T + 7d`: withdrawal can use cooled shares; transfer lock active.
- At `T + 8d`: still withdrawable because the code checks `>` not `>=`; transfer lock active.
- At `T + 8d + 1`: `availableWithdrawLimit = 0`, but `_preTransferHook()` still computes `nonCooldownShares = balance - cooldown.shares` and blocks transfers above that amount.

Depth tags:

- `[BOUNDARY:timestamp=windowEnd -> withdraw allowed; timestamp=windowEnd+1 -> withdraw disallowed but transfer still blocked]`
- `[BOUNDARY:cooldownDuration=0 -> transfer bypass; cooldownDuration=1 -> stale records enforced after expiry]`
- `[VARIATION:withdrawalWindow MIN=1 days vs larger windows changes expiry time but not stale-lock behavior after expiry]`
- `[TRACE:startCooldown(shares) -> window expires -> availableWithdrawLimit returns 0 -> _preTransferHook still requires amount <= nonCooldownShares]`
- `[REGRESS:withdraw and transfer paths read the same cooldown record with different lifecycle predicates; expiry is checked only by withdraw availability]`

#### Semantic invariant challenge

Intended invariant: `cooldowns[user].shares` represents shares reserved for a currently usable cooldown bucket. Falsification: after `block.timestamp > windowEnd`, the read site `availableWithdrawLimit()` treats the bucket as stale and unusable, while `_preTransferHook()` still treats it as active. The README states the record is stale after the window and the user must restart, which is intent evidence for withdrawal staleness but not for transfer freezing after expiry.

#### Callback selective revert analysis

No external execution transfer is involved in `_preTransferHook()`; it is a view pre-transfer guard. Withdrawal later calls hook and Yearn paths after burn/debit through inherited code, but this candidate terminates before external value movement.

#### Verdict

CONFIRMED as Low. It is not direct token theft because the user can clear the record with `cancelCooldown()` or overwrite via `startCooldown()`, and `cooldownDuration == 0` / shutdown bypasses enforcement. It is still a persistent stale-state denial of transferability after the cooldown no longer grants redemption rights.

**ID**: DEPTH-EDGE-2  
**Severity**: Low  
**Location**: `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-176`, `src/LockedTrancheStrategy.sol:213-231`  
**Title**: Expired cooldown buckets stop withdrawals but continue blocking transfers  
**Source**: INV-015  
**Impact Trace**: user cools 100 shares, misses the window by 1 second, cannot withdraw via the cooldown and cannot transfer those 100 shares until sending an additional state-clearing transaction.

### Target 3: Reserve ERC4626 draw and Yearn redeposit edge boundaries

**Source Finding(s)**: INV-012, INV-013 / EX-1 / EX-2 / RT-1 / TF-2 / CC-11 / CC-12  
**Breadth Claim**: Reserve accounting assumes same-asset ERC4626 shares are synchronously redeemable and that the main vault accepts redeposit during settlement.

Depth tags:

- `[BOUNDARY:reserveVault=address(0) -> reserveAssets=0 and no draw; reserveAssets=1 -> _drawReserveToMain attempts previewWithdraw/redeem/deposit]`
- `[BOUNDARY:received=0 after reserve redeem -> sentinel never set and loss remains; received=1 -> reserveDepositInProgress true only around VAULT.deposit]`
- `[VARIATION:main vault deposits open -> reserve supports loss; main vault paused/shutdown -> VAULT.deposit reverts and entire settle reverts]`
- `[TRACE:settle loss -> fromReserve=min(loss,reserveAssets) -> redeem shares -> set reserveDepositInProgress -> VAULT.deposit(received) -> clear flag or full revert]`

Branch-formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| `address(reserveVault) == 0` | `reserveAssets() = 0` | no reserve | loss proceeds to tranches |
| `fromReserve > 0` | `drawn = _drawReserveToMain(fromReserve); loss -= min(loss, drawn)` | `drawn=0`, `drawn<loss`, `drawn=loss` | partial draw still leaves loss; zero draw leaves all loss |
| `received > 0` | temporarily sets `reserveDepositInProgress` then deposits into main vault | `received=1`, paused vault | success bypasses Hook caps; paused deposit reverts settlement |

Verdict update: CONFIRMED from inventory but no new edge-case finding beyond INV-012/INV-013. Operational Implications explicitly say reserve is a settlement backstop and same-asset redeemability is assumed; the code enforces only asset identity at `setReserveVault()` and old share balance zero on rotation, not liveness, fee-free redemption, or main-vault deposit availability.

### Target 4: Admin-settable parameter and intermediate-threshold review

| Parameter / State Machine | Threshold | Below / Equal / Above Behavior | Enforcement |
|---|---|---|---|
| `excessShareBps` | sum `<= 10_000` | below leaves unallocated profit in main vault; equal allocates all; above reverts | enforced in registration and setter |
| `targetBps` | uint16 max `65_535` | no explicit business cap; per-second rate is floor-divided by `10_000 * 31_556_952` | type bound only; old rate accrued before setter |
| `rateLimitWindow` | `> 0` | `0` reverts; changing from long to short can make existing `used` virtually reset sooner; changing to long can extend existing usage | setter enforces nonzero, does not reset buckets |
| `deposit/withdraw rateLimit` | `0` | `0` means no capacity; `1` means single wei per window; max uint128 capacity | setter type-bound only |
| `depositLimits[target]` | current `totalAssets >= limit` | at/equal/above returns 0 capacity; below returns `limit-currentAssets` | no target interface validation beyond nonzero |
| `cooldownDuration` | `0`, `30 days` | `0` disables cooldown and transfer lock; `1..30d` enforces; `>30d` reverts | enforced |
| `withdrawalWindow` | `1 days` | `<1d` reverts; exactly 1d valid; larger valid | enforced |
| `cooldowns[user]` lifecycle | `cooldownEnd`, `windowEnd` | before end no withdrawal; at end through window withdrawable; after window no withdrawal but transfer lock persists | partially enforced; expiry not mirrored in transfer hook |

No additional live finding was produced for rate-limit window reinterpretation because design_context and comments consistently describe lazy rolling buckets, and no direct token-loss trace was found without privileged management intentionally changing limits. Remaining risk: integrators may interpret a setter as a reset; this is non-reportable here.

## Part 2: Combination Discovery

### Combination C-EDGE-1: Stale pending-excess window amplifies empty-tranche capture

Chain: INV-004 / INV-009 create or extend the state in which profit is assigned before the intended cohort is fixed; INV-002 then monetizes that state if the receiving tranche has zero supply when `report()` realizes it.

- A governance or keeper timing change can leave `pendingExcess` assigned but unrealized.
- A new or empty tranche with nonzero `excessShareBps` can receive a slice at the next settlement.
- Once `report()` realizes that empty tranche's `pendingExcess`, the next depositor captures the whole realized baseline via the zero-supply PPS.

Depth tags:

- `[TRACE:setTrancheExcessShareBps/registerTrancheAt before delayed settle -> pendingExcess assigned -> report realizes into zero-supply baseline -> first deposit captures]`
- `[VARIATION:report before first deposit -> capture; no report before first deposit -> stale NAV dilution path from INV-004 instead]`

Verdict: absorbed into DEPTH-EDGE-1 for reporting; it is a severity amplifier and exploit-timing chain, not a separate root cause.

## Part 3: Second Opinion On Refuted Findings

No edge-case-domain finding cards in `findings_inventory.md` were marked REFUTED. `depth_candidates.md` and `spec_expectations.md` were absent, so there were no additional refuted candidate cards to re-open. Evidence gaps from missing specs are recorded in Semantic Proof Checks rather than treated as proof of safety.

## Semantic Proof Checks

| Candidate | Intended Invariant | Read-Site Expectation Check | Branch / Formula Matrix | Intent Evidence or Gap |
|---|---|---|---|---|
| DEPTH-EDGE-1 zero-supply profit capture | Controller-assigned profit should belong to the tranche cohort that earned it. | `settle()` writes `pendingExcess`; `realizeExcess()` writes `baselineAssets`; `TrancheStrategy._strategyTotalAssets()` reads live assets; Yearn `_convertToShares()` assumes 1:1 when `totalSupply == 0`. Writer allows assets with no cohort; reader mints first shares as if no prior assets exist. | `pnl>0 -> share=floor(excess*bps/10000)`; `share>0 -> pending += share`; `realized>0 -> baseline += realized`; `totalSupply==0 -> shares=assets`. Boundaries: `excess=1/2 wei`, `bps=0/6000/10000`, `supply=0/1`. | Code comments prove pending excess exclusion from live NAV is intentional, but no spec/test/comment proves empty zero-supply tranches should receive realized profit. |
| DEPTH-EDGE-2 expired cooldown transfer lock | Cooled shares should be locked while the cooldown bucket is active and usable. | `availableWithdrawLimit()` treats `block.timestamp > windowEnd` as no withdraw capacity; `_preTransferHook()` later reads only `cooldown.shares` and ignores expiry. | `cooldownDuration==0 || shutdown -> bypass`; `shares==0 -> no lock`; `timestamp < cooldownEnd -> no withdraw`; `timestamp > windowEnd -> no withdraw`; transfer branch lacks timestamp predicate. Boundaries: `cooldownEnd-1`, `cooldownEnd`, `windowEnd`, `windowEnd+1`. | README and comments say after `windowEnd` the record is stale and user must restart. No intent evidence says stale records should keep blocking transfers. |
| Reserve ERC4626 draw / redeposit | Reserve same-asset shares are first-loss backing usable during settlement. | `reserveAssets()` values shares with `convertToAssets`; `settle()` reads that value; `_drawReserveToMain()` consumes only `maxRedeem/previewWithdraw` and must redeposit into `VAULT`. Coverage views expect backing; settlement expects executable redeem + deposit. | `reserveVault==0 -> 0`; `fromReserve=min(loss,reserveAssets)`; `sharesToRedeem=min(maxRedeem,previewWithdraw(amount))`; `received>0 -> VAULT.deposit`. Boundaries: no reserve, positive reserve with `maxRedeem=0`, paused main vault, fee/loss reserve. | design_context explicitly records this as a semi-trusted assumption, not a local guarantee. Therefore confirmed inventory findings remain valid; no refutation. |
| Hook bucket keying / rate windows | Buckets should meter the intended caller path. | `depositCap(tranche)` reads tranche and main-vault buckets; `post_deposit()` consumes `depositRateLimit[msg.sender]`; reserve bypass requires `msg.sender==VAULT`, sender/receiver controller, and flag true. | `windowStart + rateLimitWindow <= now -> used virtually resets`; `used>=rateLimit -> 0`; `next<=rateLimit` required. Boundaries: `rateLimit=0/1/max`, `window=1`, equality at rollover. | Comments and design_context explicitly state bucket keying by `msg.sender`; no standalone finding without call-path drift evidence. |

## Callback Selective Revert Analysis

| External Transfer Path | Value Outcome Determined Before External Execution? | Selective Revert Result |
|---|---|---|
| `depositFromTranche`: baseline credited before `ASSET.safeTransferFrom` and `VAULT.deposit` | yes, but revert rolls back controller write | retry does not vary outcome unless external vault state changes; no local randomness/outcome lottery |
| `withdrawFromTranche`: baseline debited before `VAULT.redeem` and `ASSET.safeTransfer` | yes, but revert rolls back debit | receiver can reject ERC20 only for nonstandard token behavior outside local proof; no ERC777/1363 callback found |
| `_drawReserveToMain`: reserve redeem amount chosen before reserve `redeem` and main `deposit` | yes | main-vault pause/shutdown can revert and block settlement; outcome is liveness failure, not selective retry for profit |
| `TrancheStrategy._postDepositHook/_postWithdrawHook` | inherited share mint/burn has occurred before hook call | malicious rotated hook can revert to reject a deposit/withdraw, but deterministic pricing makes retry non-profitable absent timing/state changes; authority-boundary issue covered by inventory |

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DEPTH-EDGE-1 | `TrancheController.sol:497-514`, `FlatTokenizedStrategy.sol:2175-2183` | Controller can realize profit into a zero-supply tranche while Yearn first deposit mints 1:1 | CONFIRMED | High | Empty registered tranche with positive excess share and realized profit | First depositor owns prior baseline and can redeem it |
| DEPTH-EDGE-2 | `LockedTrancheStrategy.sol:130-145`, `LockedTrancheStrategy.sol:213-231` | Withdrawal expiry predicate is not mirrored in transfer-lock predicate | CONFIRMED | Low | User misses cooldown withdrawal window with nonzero cooled shares | Transfers remain blocked until explicit cleanup |
| C-EDGE-1 | settlement/report ordering | Stale pending-excess and tranche insertion/retune can feed the zero-supply capture state | ABSORBED | High | Delayed settle/report plus empty tranche profit allocation | Amplifies DEPTH-EDGE-1 capture amount/timing |
| INV-012/013 reserve edge update | `TrancheController.sol:523-585` | Reserve value is a semi-trusted ERC4626 view but settlement needs live redeem plus main-vault deposit | CONFIRMED-INVENTORY | Medium | Positive reserve with limited redeemability or paused main vault | Settlement stalls or reserve coverage is overstated |

## Finding Index

| ID | Severity | Location | Title | Source |
|---|---|---|---|---|
| DEPTH-EDGE-1 | High | `TrancheController.sol`, `FlatTokenizedStrategy.sol` | Zero-supply tranches can realize profit that the first depositor receives for free | INV-002 |
| DEPTH-EDGE-2 | Low | `LockedTrancheStrategy.sol` | Expired cooldown buckets stop withdrawals but continue blocking transfers | INV-015 |

Coverage: 8/8 finding cards.

DONE: 2 depth findings for edge cases (2 confirmed, 0 refined, 0 refuted, 0 contested)
