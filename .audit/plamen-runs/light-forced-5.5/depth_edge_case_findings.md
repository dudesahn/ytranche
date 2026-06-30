# Phase 4b Edge Case Depth Findings

Agent: Edge Case Depth Agent
Scope: boundary/zero/dust/limit behavior in EVM source, excluding `lib/`, `out/`, `cache/`, and `src/test/` except for dependency semantics and intent evidence.
Network/MCP: unavailable. `[MCP: TIMEOUT]` RAG validation and MCP/RAG methodology steps could not be executed; direct code analysis used instead.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - file absent from `.scratchpad`; used direct source reads and `rg` call-site tracing instead.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - file absent from `.scratchpad`; used direct source reads and `rg` callee tracing instead.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - file absent from `.scratchpad`; used direct writes in `TrancheController`, `Hook`, and `LockedTrancheStrategy` instead.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - file absent from `.scratchpad`; used line-numbered source and `function_list.md`/source-derived summaries instead.

## New Findings

### [DEPTH-EDGE-1] Locked cooldown shares silently truncate above `uint128`

**Severity**: Low
**Location**: `src/LockedTrancheStrategy.sol:156-169`, `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:196-210`, `src/LockedTrancheStrategy.sol:214-232`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2163-2174`
**Verdict**: CONFIRMED edge-case bug with extreme-value precondition

`startCooldown(uint256 _shares)` accepts any `uint256` value up to the caller's tokenized-strategy balance, but the cooldown record stores `shares` as `uint128` with a direct cast. The inherited strategy share supply and balances are `uint256` and mint without a `uint128` cap, so the local balance check does not prove the value fits the cooldown storage type.

Code-level trace:
- `startCooldown` requires `_shares > 0`, `cooldownDuration > 0`, and `_shares <= TokenizedStrategy.balanceOf(msg.sender)`, then writes `shares: uint128(_shares)` and emits `CooldownStarted(..., _shares, ...)`.
- `availableWithdrawLimit` later trusts `cooldowns[_owner].shares`; if the truncated value is zero it returns zero, and otherwise it converts only the low 128 bits into assets.
- `_preTransferHook` protects only `cooldown.shares` by computing `nonCooldownShares = userBalance - cooldown.shares`, so any high bits lost at write time are transferable even though the user requested those shares be cooled.
- `_postWithdrawHook` deletes or decrements only the truncated bucket.

Depth evidence:
- `[BOUNDARY:_shares=type(uint128).max -> stored shares=type(uint128).max; transfer lock covers the full requested amount]`
- `[BOUNDARY:_shares=type(uint128).max+1 -> stored shares=0; availableWithdrawLimit returns 0 at line 138 and _preTransferHook returns early at lines 223-225]`
- `[BOUNDARY:_shares=type(uint128).max+k -> stored shares=k; only k shares are locked/withdrawable through the cooldown bucket]`
- `[TRACE:startCooldown -> uint128 cast at lines 166-167 -> availableWithdrawLimit reads truncated shares at lines 137-145 -> transfer hook locks only truncated shares at lines 223-231]`
- `[VARIATION:user balance <= type(uint128).max -> lifecycle matches intent; user balance > type(uint128).max -> event/requested cooldown and enforced cooldown diverge]`

Impact is limited because the attacker must hold more than `2^128 - 1` tranche shares, which is economically unrealistic for normal 18-decimal assets and current deployments. Still, the invariant is not enforced in code. In a nonstandard high-supply or low-decimal deployment, a large holder can make the cooldown event and requested amount claim a full lock while enforcement locks only the low 128 bits. This weakens the locked-share lifecycle and can mislead off-chain systems or counterparties that rely on cooldown events/status semantics.

Recommended fix: reject `_shares > type(uint128).max` before storing, or widen `UserCooldown.shares` to `uint256`. If preserving storage packing is required, add `require(_shares <= type(uint128).max, "shares too large")`.

## Combination Chains

| Chain | Result |
|---|---|
| `INV-007` settle/report gap + hook deposit cap boundary | Existing Medium remains valid: pending excess is intentionally excluded from live NAV and deposit caps until report. Edge analysis found no separate zero/dust bug beyond the already-inventoried cap headroom issue. |
| `INV-004` stale loss exits + reserve-not-redemption-source | Existing Medium remains valid and matches README/design intent that reserve is settlement-only. Edge analysis found no additional reserve draw bypass during user redemptions. |
| `DEPTH-EDGE-1` cooldown truncation + cooldown event reconstruction (`INV-005`) | Related but distinct: INV-005 is missing consumption events during normal burns; DEPTH-EDGE-1 is a high-bit truncation at cooldown creation. Combined impact is observability/lifecycle integrity, not direct asset theft. |

## Coverage Gaps Identified

- No `semantic_invariants.md` was present; fallback `state_variables.md` was consumed. This prevented direct use of precomputed POTENTIAL GAP labels.
- The four graph artifacts were unavailable, so all caller/callee/state-write checks used direct source tracing.
- `[MCP: TIMEOUT]` RAG validation could not be performed for the new cooldown truncation finding due to the no-network/MCP constraint.
- Tests cover normal cooldown overwrite, stale window, transfer lock, and consumption behavior, but not `startCooldown` values at `type(uint128).max`, `type(uint128).max + 1`, or larger.

## Semantic Proof Checks

### Candidate: cooldown share lifecycle truncation (`DEPTH-EDGE-1`)

Intended invariant:
`cooldowns[user].shares` should equal the amount of strategy shares the user elected to place into cooldown, and all read sites should enforce withdrawal and transfer rules against that same amount until cancellation or burn consumption.

Write paths challenged:
- `startCooldown` writes `cooldowns[msg.sender] = UserCooldown(..., shares: uint128(_shares))` after checking `_shares <= balanceOf(msg.sender)`, but it does not check `_shares <= type(uint128).max`.
- `cancelCooldown` deletes the bucket.
- `_postWithdrawHook` decrements/deletes the bucket using burned `_shares`, but only after reading the already-truncated stored value.

Read-site expectation check:
- `availableWithdrawLimit` expects `cooldown.shares` to be the user's cooled capacity and converts it to assets.
- `_preTransferHook` expects `cooldown.shares` to represent the non-transferable reserved shares.
- `_postWithdrawHook` expects `cooldown.shares` to represent the remaining bucket to consume after burns.
- Event consumers expect `CooldownStarted(user, _shares, ...)` to agree with stored/enforced cooldown shares; this diverges for `_shares > type(uint128).max`.

Branch-formula matrix:

| Condition | Formula / effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_shares == 0` | revert `"Invalid shares"` | `0` | no cooldown record |
| `cooldownDuration == 0` | revert `"no cooldown"` | duration `0` | no record while cooldown disabled |
| `_shares > balanceOf(msg.sender)` | revert `"Insufficient balance for cooldown"` | balance `B`, shares `B+1` | no over-balance record |
| `_shares <= balance` and `_shares <= type(uint128).max` | store exact `uint128(_shares)` | `1`, `type(uint128).max` | stored shares equals requested shares |
| `_shares == type(uint128).max + 1` | store `0` by truncation | `2^128` | requested cooldown disappears; read sites see no active cooled shares |
| `_shares == type(uint128).max + k` | store `k - 1` modulo `2^128` | `2^128 + 1`, `2^128 + N` | only low bits are enforced |
| `block.timestamp < cooldownEnd` | `availableWithdrawLimit` returns `0` | `cooldownEnd - 1` | not withdrawable before maturity |
| `block.timestamp == cooldownEnd` | proceeds to window check and conversion | equality boundary | withdrawable if within window |
| `block.timestamp > windowEnd` | returns `0` | `windowEnd + 1` | stale after window |
| `_amount <= nonCooldownShares` | transfer allowed | stored shares exact vs truncated | truncation increases transferable amount |

Intent evidence or gap:
README and inline comments state users must call `startCooldown(shares)` before redeeming and that the cooldown record is one bucket per user. Tests assert transfer locking and partial cooldown behavior for normal share values. No spec, comment, or test indicates high-bit truncation is intentional. This is a confirmed code-level mismatch, but severity remains Low due to the extreme supply precondition.

### Candidate: settle/report pending excess gap (`INV-007`, edge recheck)

Intended invariant:
`settle()` records profitable excess into `pendingExcess`, and `report()`/`realizeExcess()` later moves it into `baselineAssets`. Until report, `TrancheStrategy.totalAssets()` reads `CONTROLLER.liveAssets(address(this))`, which excludes pending excess.

Read-site expectation check:
- `TrancheStrategy._strategyTotalAssets()` reads `liveAssets`, excluding `pendingExcess`.
- `Hook.depositCap()` calls `_vaultDepositLimit(_tranche)`, which uses `IVault(_target).totalAssets()` and therefore the tranche strategy's pending-excess-excluding NAV.
- `totalClaims()` includes `pendingExcess`, so settlement itself does not double-count repeated profitable settle calls.

Branch-formula matrix:

| Condition | Formula / effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `pnl > 0` | `share = excess * excessShareBps / 10000`; add to `pendingExcess` | `excess=1`, `bps=0/1/10000` | floor dust may remain in main vault; no overflow under realistic supply |
| `share == 0` | no pending update | tiny `excess`, low bps | dust remains in main vault and resurfaces as profit |
| `pnl == 0` | neither profit nor loss branch | exact equality | no unfreeze, no allocation |
| `report()` after settle | `pendingExcess=0; baselineAssets += realized` | `realized=0`, positive realized | one-time realization |

Intent evidence:
Controller comments at `TrancheController.sol:30-33` and `TrancheController.sol:469-474`, README lines 66-68, and tests in `src/test/Invariants.t.sol:164-197` explicitly document and test pending excess staying out of live NAV until report and no double distribution on repeated settle. The already-inventoried Medium issue remains an interleaving/cap consequence, not a separate edge bug.

### Candidate: pre-settlement stale loss and reserve redemption boundary (`INV-004`, edge recheck)

Intended invariant:
User redemptions are bounded by main-vault deliverability and the redeemer's accepted loss path; reserve is settlement-only and is not used for redemptions.

Read-site expectation check:
- `Hook.withdrawCap()` reads `CONTROLLER.vaultMaxWithdraw()` and tranche withdraw bucket.
- `TrancheController.withdrawFromTranche()` caps requested amount to `baselineAssets`, redeems from the main vault, measures received assets, and transfers exactly received assets to the tranche.
- Reserve read sites are `reserveAssets()`, settlement `_drawReserveToMain`, and governance share sweep; user redemptions do not consume reserve.

Branch-formula matrix:

| Condition | Formula / effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_amount == 0` | return | `0` | no state mutation |
| `_amount > baselineAssets` | cap to `baselineAssets` | `baseline+1` | cannot debit more than tranche baseline |
| `VAULT.maxRedeem < previewWithdraw(_amount)` | redeem max shares | illiquid/loss state | receiver gets measured `received`, possible loss |
| `received < _amount` | transfer only `received` | Yearn loss | loss borne by redeemer path, reserve unchanged |

Intent evidence:
Controller comments at `TrancheController.sol:404-411`, README lines 84-85 and 102-104, and tests `src/test/Tranche.t.sol:24-48`, `src/test/Hook.t.sol:27-34`, and `src/test/Tranche.t.sol:96-109` explicitly state and verify that reserve is not a redemption source. The existing Medium timing issue remains valid because settlement is the only loss waterfall transition.

### Candidate: hook rate bucket and window boundaries

Intended invariant:
Each bucket should admit at most `rateLimit` assets per rolling window, reset when `block.timestamp >= windowStart + rateLimitWindow`, and fail closed when limit is zero.

Read-site expectation check:
- Strategy deposits/withdrawals call `hook.post_deposit`/`post_withdraw` after inherited share mint/burn through BaseHooks; a hook revert reverts the whole outer operation.
- Hook views use `_rateLimitAvailable` to expose remaining cap for max deposit/withdraw flows.

Branch-formula matrix:

| Condition | Formula / effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `rateLimit == 0` | `used >= rateLimit`, available `0`; `_consume` requires `next <= 0` | default state | fail closed |
| `block.timestamp < windowStart + rateLimitWindow` | preserve used | `windowEnd - 1` | no reset |
| `block.timestamp == windowStart + rateLimitWindow` | reset used to zero | equality boundary | new window opens |
| `used + assets == rateLimit` | consume succeeds | exact cap | bucket full |
| `used + assets > rateLimit` | revert `"rate limit"` | cap+1 | entire outer deposit/withdraw reverts |

Intent evidence:
Hook comments at `Hook.sol:47-52`, `Hook.sol:265-284`, README lines 96-100, and tests `src/test/Hook.t.sol:46-66`, `src/test/Hook.t.sol:162-203` show fail-closed defaults, rollover, and reserve-deposit bypass are intended. No new rate-window bug found.

### Candidate: initialization/default empty states

Intended invariant:
Zero/empty tranches and optional reserve should not break core flows, but operational caps default closed until configured.

Read-site expectation check:
- `setReserveVault(address(0))` makes `reserveAssets()` return zero.
- `fundReserve()` assumes a configured reserve vault; with reserve unset, the later external call reverts atomically after asset transfer attempt, so no funds are retained.
- Empty tranche claims are zero because baseline and pending start at zero.

Branch-formula matrix:

| Condition | Formula / effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| no reserve vault | `reserveAssets() == 0` | `address(0)` | settlement skips reserve draw |
| zero tranche supply | `liveAssets == 0` | no deposits | settle works |
| deposit/rate limits default zero | max deposit/withdraw cap zero | freshly deployed hook before setup | fail closed |
| register at `_index == length` | append | equality boundary | valid append |
| register at `_index > length` | revert `"bad index"` | length+1 | no bad insertion |

Intent evidence:
Controller comments and tests `src/test/Tranche.t.sol:162-174`, `src/test/Invariants.t.sol:130-147`, and README lines 48-50 provide intent for no-removal/zero-supply operation and optional reserve semantics. No new initialization-ordering exploit found.

## Callback Selective Revert Analysis

Search patterns for `_safeMint`, `safeTransfer`, ERC777/ERC1363 callbacks, flash loan callbacks, Uniswap V4 hooks, low-level calls, and custom callback interfaces found no protocol-specific callback where a value-bearing outcome is written before an external callback to an attacker-controlled receiver. External token/vault calls are ERC20/ERC4626/Yearn interactions and are already treated as dependency surfaces. No selective-revert finding produced.

## Inventory Coverage

Coverage: 12/12 finding cards.

| Inventory ID | Edge-case disposition |
|---|---|
| INV-001 | Addressed for boundary relevance only; authority migration issue, no additional zero/dust edge path found. |
| INV-002 | Addressed for ordering; batch `settleAndReport()` revert behavior remains existing operational DoS, no new edge variant. |
| INV-003 | Addressed for initialization/migration defaults; existing migration finding unchanged. |
| INV-004 | Addressed with reserve/redemption branch matrix; existing Medium remains valid. |
| INV-005 | Addressed with cooldown lifecycle trace; new related Low finding DEPTH-EDGE-1 added. |
| INV-006 | Addressed with Yearn withdraw-limit boundary; existing integration issue unchanged. |
| INV-007 | Addressed with settle/report branch matrix; existing Medium remains valid. |
| INV-008 | Addressed with pre-settlement stale PPS context; existing Medium remains valid. |
| INV-009 | Addressed for reserve ERC4626 share/asset unit boundary; existing event-unit issue unchanged. |
| INV-010 | Addressed for authority boundary only; no edge-case expansion. |
| INV-011 | Addressed for hook receiver equality boundary; existing Low remains valid. |
| INV-012 | Addressed for profit-path unfreeze branch; existing event omission unchanged. |

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| DEPTH-EDGE-1 | `src/LockedTrancheStrategy.sol:156-169` | `uint256` cooldown input is stored as `uint128` without a range check | CONFIRMED | Low | User holds more than `type(uint128).max` locked-tranche shares | Cooldown storage/enforcement covers only truncated low bits |
| INV-007 edge recheck | `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106`, `src/Hook.sol:176-180` | Pending excess intentionally excluded from live NAV until report | Existing finding unchanged | Medium | `settle()` profit occurs before tranche `report()` | Deposit cap/share pricing lag persists |
| INV-004 edge recheck | `src/TrancheController.sol:413-437`, `src/Hook.sol:183-190` | User exits use main-vault deliverability, not settlement reserve | Existing finding unchanged | Medium | Observable Yearn loss before `settle()` | Fast redeemers can bear/pass timing-dependent loss allocation |

DONE: 1 new findings, 3 combinations, 4 coverage gaps, 0 REFUTED updates
