# DEPTH ANALYSIS: Token Flow

Network/MCP: unavailable. RAG validation was not called; recorded as `[MCP: TIMEOUT]` per assignment.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: caller_map.md]` - consumed; relevant calls/callers used: `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `settle`, `_drawReserveToMain`, Hook bucket calls, and locked-cooldown calls were cross-checked against the fallback caller map.
- `[GRAPH-ARTIFACT: callee_map.md]` - consumed; relevant callees used: ERC20 `safeTransfer/safeTransferFrom/balanceOf`, ERC4626 `convertToAssets/maxRedeem/previewWithdraw/redeem/deposit`, Yearn `deposit/redeem/maxRedeem`, Hook `post_deposit/post_withdraw`, and controller accrual/read sites.
- `[GRAPH-ARTIFACT: state_write_map.md]` - consumed; relevant state writes used: `reserveDepositInProgress`, `reserveVault`, `tranches`, `tranchesByPriority`, hook limits, factory deployment flags, and cooldown duration/window writes.
- `[GRAPH-ARTIFACT: function_summary.md]` - consumed; relevant functions used: dense rows for `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `settle`, `_drawReserveToMain`, `availableWithdrawLimit`, `startCooldown`, `_postWithdrawHook`, `_preTransferHook`, and Hook cap/bucket functions.

Graph status note: all four graph artifacts are marked `UNAVAILABLE: Slither unavailable; grep/parser fallback is approximate`, so direct source reads were used as authority.

## Finding [DT-1]: Settle/report split lets post-settlement entrants capture previously assigned profit

**Verdict**: CONFIRMED  
**Source**: INV-002, INV-004, TF-1, ZS-1, EA-2, CC-10, CC-17  
**Step Execution**: ✓1,2,3,4,5,5b,6,7,8,9,9d  
**Rules Applied**: [R4:✓, R5:✓, R6:✗(no role needed for depositor path), R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✗(no flash-loan-only precondition), R16:✗(no oracle)]  
**Depth Evidence**: [BOUNDARY:totalSupply=0 with pendingExcess>0 -> first depositor owns all realized excess], [BOUNDARY:totalSupply>0 with pendingExcess>0 -> entrant dilutes incumbents], [TRACE:settle profit L497-L514 -> pendingExcess excluded from liveAssets L316-L325/L593-L598 -> deposit mints against stale NAV through TrancheStrategy._strategyTotalAssets L97-L106 -> report realizes L447-L457], [REGRESS:dilution varies by supply -> root cause is split pendingExcess reader semantics]  
**Preferred Tag**: [CODE-TRACE]  
**Severity**: High  
**Location**: src/TrancheController.sol:447, src/TrancheController.sol:497, src/TrancheStrategy.sol:97  
**Description**: Profit settlement writes value to `tranche.pendingExcess` but `TrancheStrategy._strategyTotalAssets()` reports only `CONTROLLER.liveAssets(address(this))`. New deposits between `settle()` and the tranche's `report()` therefore mint shares against a NAV that excludes profit already assigned to the incumbent tranche cohort. At the empty-supply boundary this becomes the first-depositor capture: a registered tranche can hold pending/realized economic assets with no shares, and the first depositor mints at the inherited zero-supply rate.
**Impact**: Incumbents lose a measurable share of already-earned profit. Concrete trace: tranche has `liveAssets=100`, `pendingExcess=100`, and `totalSupply=100`. An attacker deposits `100` before report and receives about `100` shares because pricing sees only `liveAssets`. Report calls `realizeExcess`, moving the pending `100` into baseline. Total assets become `300` over `200` shares; attacker can redeem about `150`, gaining `50` assets that came from incumbents' pending profit. Empty boundary: if `totalSupply=0` and `pendingExcess=100`, a `1` asset depositor becomes sole share holder and can capture about `100` assets after realization. Operational implication checked: design_context explicitly says keeper ordering matters and pending excess remains excluded from live NAV until report; that confirms the mechanism, not that open deposits during the window are safe.
**Evidence**:
- `settle()` adds `share` to `pendingExcess` on profit at `TrancheController.sol:497-514`.
- `pendingExcess()` is explicitly "Not part of the Tranche's live NAV" at `TrancheController.sol:322-325`.
- `TrancheStrategy._strategyTotalAssets()` returns `CONTROLLER.liveAssets(address(this))` at `TrancheStrategy.sol:97-99`.
- `realizeExcess()` later zeroes pending and adds it to `baselineAssets` at `TrancheController.sol:447-457`.

### Precondition Analysis
**Missing Precondition**: None for a registered, deposit-open tranche with pending excess and delayed report.  
**Precondition Type**: TIMING / STATE  
**Why This Blocks**: Only atomic keeper ordering or closed deposit gates block the capture window.

### Postcondition Analysis
**Postconditions Created**: New shares exist before old profit enters share pricing.  
**Postcondition Types**: STATE / BALANCE  
**Who Benefits**: Any depositor entering after settlement and before the tranche report.

## Finding [DT-2]: Reserve value is counted as first-loss backing without enforcing synchronous ERC4626 deliverability

**Verdict**: CONFIRMED  
**Source**: INV-012, INV-013, TF-2, RT-1, EX-1, EX-2, CC-11, CC-12  
**Step Execution**: ✓1,2,3,4,5,5b,6,7,8,9,9d  
**Rules Applied**: [R4:✓, R5:✓, R6:✓, R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✗(external vault state, not flash-loan-only), R16:✗(no oracle)]  
**Depth Evidence**: [BOUNDARY:maxRedeem=0 while convertToAssets(balance)>0 -> reserveAssets reports backing but draw returns 0], [VARIATION:reserve vault standard synchronous -> async/throttled/fee/shutdown -> settlement goes from full support to tranche write-down or revert], [TRACE:setReserveVault only checks asset L220-L227 -> reserveAssets counts convertToAssets L339-L346 -> settle uses reserveAssets L523-L528 -> _drawReserveToMain bounded by maxRedeem/previewWithdraw L574-L585], [REGRESS:coverage overstatement varies by reserve implementation -> root cause is interface intent not enforced in setter]  
**Preferred Tag**: [CODE-TRACE]  
**Severity**: Medium  
**Location**: src/TrancheController.sol:220, src/TrancheController.sol:339, src/TrancheController.sol:523  
**Description**: `IReserveVault` states the reserve must be same-asset, low-risk, and synchronously redeemable, but `setReserveVault()` enforces only `asset() == ASSET` and old reserve emptiness. The controller then counts `reserveVault.convertToAssets(balanceOf(controller))` as backing and settlement first-loss capital. A same-asset ERC4626 with cooldowns, throttles, fees, paused redemption, or `maxRedeem=0` can satisfy the setter while failing the reserve semantics read sites rely on.
**Impact**: Reserve-backed coverage can be overstated, loss allocation can hit tranches while reserve value remains reported, and loss settlement can revert when the main vault refuses the reserve redeposit. Concrete trace: reserve reports `convertToAssets(balance)=100`, but `maxRedeem(controller)=0`. A `60` asset main-vault loss makes `fromReserve=60`; `_drawReserveToMain` computes `sharesToRedeem=0`, receives `0`, and `loss` remains `60`, so junior tranche balances are reduced despite `reserveAssets()` having shown enough coverage. If reserve redemption succeeds but `VAULT.deposit(received)` is paused/shutdown, `_drawReserveToMain` reverts and settlement cannot advance. Operational implication checked: design_context says the reserve is assumed redeemable enough for settlement draws and that this is a semi-trusted boundary; the code does not enforce that assumption.
**Evidence**:
- `IReserveVault` comment requires synchronous redeemability and disallows async/delayed redemption at `src/interfaces/IReserveVault.sol:4-6`.
- `setReserveVault()` checks only asset equality and old reserve emptiness at `TrancheController.sol:220-227`.
- `reserveAssets()` uses `convertToAssets(balanceOf(controller))` at `TrancheController.sol:339-341`.
- `_drawReserveToMain()` uses `maxRedeem`, `previewWithdraw`, `redeem`, then `VAULT.deposit` at `TrancheController.sol:574-585`.

### Precondition Analysis
**Missing Precondition**: Non-synchronous or unavailable reserve vault, or main Yearn vault deposit shutdown during loss settlement.  
**Precondition Type**: EXTERNAL / STATE  
**Why This Blocks**: With a fully synchronous, no-fee, live reserve and live main-vault deposit path, the reserve draw matches local assumptions.

### Postcondition Analysis
**Postconditions Created**: Coverage/read-site value diverges from executable loss support.  
**Postcondition Types**: EXTERNAL / BALANCE / STATE  
**Who Benefits**: Not a direct theft path; affected tranche holders bear earlier losses or stale settlement during incidents.

## Finding [DT-3]: Expired cooldown shares remain transfer-locked until explicit cleanup

**Verdict**: CONFIRMED  
**Source**: INV-015, ZS-2, CC-18  
**Step Execution**: ✓1,2,3,4,5,5b,6,7,8,9,9d  
**Rules Applied**: [R4:✗(local evidence sufficient), R5:✗(per-user bucket), R6:✗(no role), R8:✓, R10:✓, R11:✗(share lifecycle, no external token entry), R12:✓, R13:✓, R14:✓, R15:✗(no flash-loan precondition), R16:✗(no oracle)]  
**Depth Evidence**: [BOUNDARY:block.timestamp=windowEnd -> withdraw allowed; windowEnd+1 -> withdraw blocked but transfer still locked], [TRACE:startCooldown L156-L169 -> availableWithdrawLimit expires at L140-L145 -> _preTransferHook ignores expiry L223-L231], [VARIATION:cooldownDuration=0 or shutdown=true -> lock bypassed; normal active duration -> stale record blocks transfer]  
**Preferred Tag**: [CODE-TRACE]  
**Severity**: Low  
**Location**: src/LockedTrancheStrategy.sol:130, src/LockedTrancheStrategy.sol:214  
**Description**: `availableWithdrawLimit()` treats a cooldown as invalid after `windowEnd`, but `_preTransferHook()` blocks transfers based only on `cooldown.shares` and live balance. Expired records therefore no longer enable withdrawal but still reduce transferable shares until the user calls `cancelCooldown()` or starts a replacement cooldown.
**Impact**: User shares can remain non-transferable after the withdrawal window has expired. The user can recover by cleanup transaction, so this is operational lock friction rather than direct token loss.
**Evidence**:
- `availableWithdrawLimit()` returns `0` when `block.timestamp > cooldown.windowEnd` at `LockedTrancheStrategy.sol:142`.
- `_preTransferHook()` never checks `cooldownEnd` or `windowEnd`; it only computes `nonCooldownShares` from current balance and stored shares at `LockedTrancheStrategy.sol:223-231`.
- `Cooldown.t.sol` documents stale-after-window behavior for withdrawals, but not transfer unlock at `src/test/Cooldown.t.sol:76-84`.

### Precondition Analysis
**Missing Precondition**: User has an expired cooldown record with nonzero shares and cooldown is enabled.  
**Precondition Type**: STATE / TIMING  
**Why This Blocks**: `cooldownDuration == 0`, strategy shutdown, or explicit cleanup bypasses the stale lock.

### Postcondition Analysis
**Postconditions Created**: Nonzero `cooldowns[user].shares` continues to restrict transferability.  
**Postcondition Types**: STATE  
**Who Benefits**: No beneficiary; user availability loss.

## Finding [DT-4]: Open direct main-vault deposits can consume tranche ingress headroom without increasing controller exposure

**Verdict**: CONFIRMED  
**Source**: INV-018, EX-3, CC-13  
**Step Execution**: ✓1,2,3,4,5,5b,6,7,8,9,9d  
**Rules Applied**: [R4:✓, R5:✓, R6:✗(permissionless if open/allowed), R8:✓, R10:✓, R11:✓, R12:✓, R13:✓, R14:✓, R15:✓, R16:✗(no oracle)]  
**Depth Evidence**: [BOUNDARY:VAULT.totalAssets=depositLimit -> tranche maxDeposit=0], [VARIATION:open=false/unallowed -> direct deposit blocked; open=true or allowed=true -> direct deposit can fill shared cap], [TRACE:direct Yearn deposit increases VAULT.totalAssets -> Hook._vaultDepositLimit(address(VAULT)) L298-L302 -> depositCap min L176-L180 -> TrancheStrategy.availableDepositLimit L136-L138]  
**Preferred Tag**: [CODE-TRACE]  
**Severity**: Low  
**Location**: src/Hook.sol:176, src/Hook.sol:196, src/Hook.sol:298  
**Description**: Tranche deposit caps are minned with `_vaultDepositLimit(address(VAULT))`, and that limit subtracts `IVault(address(VAULT)).totalAssets()` rather than controller-owned vault assets. If the main vault is open or the depositor is allowed, unrelated Yearn deposits can fill the shared headroom and make tranche deposits return zero capacity.
**Impact**: External main-vault users can deny new tranche ingress capacity. They do not extract controller value and they must supply real assets to the Yearn vault, so the impact is availability, not fund theft.
**Evidence**:
- `available_deposit_limit()` allows direct main-vault deposits when `open` or `allowed` passes at `Hook.sol:196-208`.
- `depositCap()` takes the min of tranche and main-vault headroom at `Hook.sol:176-180`.
- `_vaultDepositLimit()` uses `IVault(_target).totalAssets()` at `Hook.sol:298-302`.
- Tests explicitly open the main vault for direct deposits in setup and validate direct deposits at `src/test/Tranche.t.sol:113-121`.

### Precondition Analysis
**Missing Precondition**: Main vault direct deposits must be open or the external depositor must be allowed.  
**Precondition Type**: ACCESS / BALANCE  
**Why This Blocks**: If direct Yearn ingress is gated closed, only controller-routed deposits affect the main-vault cap.

### Postcondition Analysis
**Postconditions Created**: Shared main-vault headroom falls to zero while controller-owned exposure is unchanged.  
**Postcondition Types**: BALANCE / STATE  
**Who Benefits**: External depositor can grief tranche deposit availability; no direct value extraction.

## Combination Discovery

| Chain | Result | Verdict |
|---|---|---|
| INV-002 + INV-004 | Same settle/report reader split at two supply boundaries. `totalSupply=0` converts stale pending/realized value into first-depositor capture; `totalSupply>0` converts it into incumbent dilution. | CONFIRMED, represented by DT-1 |
| INV-012 + INV-013 | Reserve read-site overstatement and reserve redeposit liveness compose: even a redeemable reserve cannot support losses if the downstream main vault deposit path is paused/shutdown. | CONFIRMED, represented by DT-2 |
| INV-005 + DT-2 | Reserve unavailable during settlement increases the stress window where exits are governed by main-vault deliverability rather than waterfall coverage. | PARTIAL composition; no new standalone finding beyond existing pre-settlement exit and reserve findings |
| INV-017 + DT-3 | Cooldown asset quotes are nominal and stale cooldown records can remain transfer locks, but both are lifecycle/UX issues unless paired with external liquidity failure. | No Medium+ standalone token loss trace found |

## Callback Selective Revert Analysis

| Path | External execution after value outcome? | Analysis |
|---|---:|---|
| `TrancheController.withdrawFromTranche` -> `VAULT.redeem` -> `ASSET.safeTransfer(msg.sender, received)` | Yes | [TRACE:withdrawFromTranche -> transfer to registered tranche -> received visible before transfer -> revert resets=YES -> retry=YES, but outcome only changes with Yearn/external liquidity state, not local randomness]. Reentrancy into tranche ERC4626 withdraw is blocked during TokenizedStrategy `nonReentrant` while the transfer occurs; after delegatecall returns, post hooks run with no value transfer. |
| `TokenizedStrategy._withdraw` inherited path -> asset transfer to user receiver before `LockedTrancheStrategy._postWithdrawHook` | Yes | [TRACE:inherited withdraw -> burn shares L1041 -> asset transfer L1044 -> post hook consumes cooldown L196-L210 after delegatecall -> receiver revert resets=YES]. Selective revert can reject a bad realized loss amount, but maxLoss already gives the user an explicit bound and revert rolls back controller debit, burn, transfer, and cooldown decrement. |
| `_drawReserveToMain` -> reserve `redeem` -> main `VAULT.deposit` | Yes | Receiver is controller, not attacker-controlled. If reserve or main vault reverts, settlement rolls back. The issue is liveness/enforceability of reserve semantics (DT-2), not selective outcome grinding. |
| `withdrawReserve` -> reserve-share `safeTransfer(_receiver, _shares)` | Yes | Governance-authorized sweep sends ERC20 shares after amount is fixed. Receiver revert only blocks its own sweep; no user-value random outcome. |
| ERC721/1155/777/1363/flash/ETH/low-level callbacks | Mostly absent locally | No local ERC721/1155 mints/transfers, no ERC1363 calls, no flash callbacks, no ETH `.call{value}`, and no low-level arbitrary calls in in-scope source. ERC777-style underlying transfer hooks are treated adversarially in the paths above; local state reverts atomically on callback revert. |

## Semantic Proof Checks

### DT-1 pending excess / deposit pricing
- Intended invariant: `pendingExcess` is an economic tranche claim counted by `totalClaims()` and `trancheCoverage()`, but must be excluded from `liveAssets()` until `realizeExcess()` during report.
- Read-site expectation: `totalClaims()` and coverage include pending at `TrancheController.sol:352-357` and `363-379`; `TrancheStrategy._strategyTotalAssets()` excludes it by reading `liveAssets` at `TrancheStrategy.sol:97-99`; inherited ERC4626 deposit pricing consumes `_strategyTotalAssets()`.
- Branch/formula matrix:
  | Condition | Formula/effect | Boundary inputs | Expected postcondition |
  |---|---|---|---|
  | `pnl > 0` | `pendingExcess += excess * excessShareBps / 10000` | `excess=0/1/MAX`, `excessShareBps=0/10000` | Assigned profit stays outside live NAV until report |
  | `realized == 0` | return without baseline update | pending `0` | no pricing change |
  | `realized > 0` | `pendingExcess=0; baselineAssets+=realized` | pending `1`, large pending | report raises NAV after deposits already minted |
  | `totalSupply == 0` inherited ERC4626 | first-deposit pricing ignores pre-existing controller value | supply `0`, pending/live value `>0` | first depositor owns realized value |
- Intent evidence/gap: comments and README prove delayed realization is intentional; no intent evidence found that deposits must remain open or fairly priced during the settle/report gap. Therefore DT-1 remains reportable.

### DT-2 reserve ERC4626 deliverability
- Intended invariant: `reserveAssets()` should be executable first-loss support during `settle()` loss path.
- Read-site expectation: `trancheCoverage()` uses `backingAssets() = vaultAssets() + reserveAssets()`; `settle()` uses `reserveAssets()` to decide `fromReserve`; `_drawReserveToMain()` expects redeemable reserve shares and a main vault that accepts redeposits.
- Branch/formula matrix:
  | Condition | Formula/effect | Boundary inputs | Expected postcondition |
  |---|---|---|---|
  | `reserveVault == 0` | `reserveAssets=0` | no reserve | tranche loss path starts immediately |
  | `convertToAssets(balance)>0 && maxRedeem=0` | `fromReserve>0`, `sharesToRedeem=0` | async/throttled reserve | reserve value counted but not delivered |
  | `received == 0` | skip main deposit, return 0 | zero redeem | loss remains for tranches |
  | `received > 0` and main vault deposit reverts | whole settle reverts | paused/shutdown main vault | no waterfall progress |
- Intent evidence/gap: `IReserveVault` explicitly says async/delayed redemption is not allowed, but `setReserveVault()` does not enforce it. This is missing enforcement, not proof of safety.

### DT-3 locked cooldown lifecycle
- Intended invariant: cooled shares constrain withdrawal timing and transferability while the cooldown is active; stale records require restart for withdrawal.
- Read-site expectation: `availableWithdrawLimit()` reads timestamps and shares as withdrawal eligibility; `_preTransferHook()` reads only shares as a transfer lock.
- Branch/formula matrix:
  | Condition | Formula/effect | Boundary inputs | Expected postcondition |
  |---|---|---|---|
  | `cooldownDuration == 0 || isShutdown()` | bypass cooldown | duration `0`, shutdown true | full base withdraw/transfer behavior |
  | `timestamp < cooldownEnd` | withdraw limit `0` | `cooldownEnd-1` | no withdrawal |
  | `timestamp == windowEnd` | convert cooled shares to assets | equality boundary | withdrawal still available |
  | `timestamp > windowEnd` | withdraw limit `0` | `windowEnd+1` | withdrawal unavailable |
  | `_preTransferHook` with expired `shares>0` | lock `cooldown.shares` regardless of expiry | expired record | transfer still blocked |
- Intent evidence/gap: tests confirm stale records block withdrawal, and comments say the user must restart after expiry. No concrete intent evidence says expired records should continue to block transfers; DT-3 remains Low.

### DT-4 hook main-vault deposit headroom
- Intended invariant: tranche deposits cannot exceed what the main vault will accept, and direct main-vault deposits are a separately gated Yearn path.
- Read-site expectation: `TrancheStrategy.availableDepositLimit()` trusts `hook.depositCap(tranche)`; `depositCap()` trusts `_vaultDepositLimit(address(VAULT))`; `_vaultDepositLimit` expects `totalAssets()` to represent cap consumption for that target.
- Branch/formula matrix:
  | Condition | Formula/effect | Boundary inputs | Expected postcondition |
  |---|---|---|---|
  | `_receiver != controller && !open && !allowed` | direct deposit limit `0` | closed/unallowed | external user cannot fill cap |
  | `open || allowed` | direct deposit allowed up to vault cap | open true | external deposits increase `VAULT.totalAssets()` |
  | `currentAssets >= limit` | deposit headroom `0` | equality `currentAssets=limit` | tranche `maxDeposit=0` |
  | `currentAssets < limit` | `limit-currentAssets` | `limit-1` | one unit headroom remains |
- Intent evidence/gap: comments and tests show direct deposits are intended when open. The availability hazard remains because the same `totalAssets` cap is shared with tranche-routed deposits.

## Token Flow Checklist

| Token | Entry Points | Exit Points | Tracking Var | `balanceOf(this)` Used? | Unsolicited Possible? |
|---|---|---|---|---:|---:|
| Underlying asset | inherited tranche deposit -> controller; reserve funding; reserve redeem side effect; direct main vault deposit | controller withdraw -> tranche; inherited user withdraw; reserve deposit into main vault | tranche `baselineAssets`, Yearn vault shares, reserve shares | Yes, balance deltas in withdraw/draw | Yes, but controller accounting does not credit unsolicited controller transfers |
| Main-vault shares | `VAULT.deposit(..., controller)` | `VAULT.redeem` | `VAULT.balanceOf(controller)` | Yes via `vaultAssets()` | ERC20 transfer to controller possible; would increase `vaultAssets()` and settle PnL |
| Reserve-vault shares | reserve `deposit`; unsolicited reserve-share transfer; governance sweep | `_drawReserveToMain`; `withdrawReserve` | `reserveVault.balanceOf(controller)` | Yes via `reserveAssets()` | Yes; donation increases reserve coverage, not attacker claim |
| Tranche shares | inherited ERC4626 deposit/mint | inherited withdraw/redeem/burn/transfer | TokenizedStrategy supply/balances plus cooldown bucket | Yes via `TokenizedStrategy.balanceOf` | Direct transfer governed by `_preTransferHook` |

## External Call Return Type Verification

| External Call | Expected Return | Verified Production Return | Match? |
|---|---|---|---|
| `VAULT.deposit(_amount, controller)` | main-vault shares to controller | UNVERIFIED; Yearn V3 interface assumed | ? |
| `VAULT.redeem(shares, controller, controller)` | underlying asset to controller | UNVERIFIED; local code measures balance delta | ? |
| `reserveVault.deposit(_amount, controller)` | reserve shares to controller | UNVERIFIED; same-asset only enforced | ? |
| `reserveVault.redeem(shares, controller, controller)` | underlying asset to controller | UNVERIFIED; local code measures balance delta | ? |
| `ASSET.safeTransfer/safeTransferFrom` | underlying transfer | UNVERIFIED for fee/rebase/ERC777 behavior | ? |

Because production external behavior is unavailable, external-dependency hypotheses are not refuted from mocks alone.

## Transfer Side Effects Analysis

| Token | On Transfer Side Effect | Verified? | Assumed Impact |
|---|---|---:|---|
| Underlying `ASSET` | UNKNOWN; could be ERC777/rebasing/fee-on-transfer | NO | Deposit and reserve funding credit raw `_amount` before/while relying on SafeERC20; withdrawals use balance deltas on vault redemption. Non-standard assets remain a deployment precondition. |
| Main-vault shares | UNKNOWN ERC20 receipt semantics | NO | Unsolicited transfer to controller increases `vaultAssets()` and can surface as profit at settlement. |
| Reserve-vault shares | UNKNOWN ERC20 receipt semantics | NO | Unsolicited transfer increases `reserveAssets()`; withdrawal sweep transfers shares, not assets. |
| Tranche shares | Yearn TokenizedStrategy ERC20 with local transfer hook | YES by local source | Expired cooldown share records can block transfers (DT-3). |

**Adversarial Default Applied**: underlying/reseve/main-vault external token side effects are treated as unverified; findings relying on external semantics are CONFIRMED only where local code fails to enforce the stated precondition.

## Second Opinion on Refuted / Non-Reportable Candidates

- Hook reserve bypass false-positive: refuted as a standalone wrong-bucket bug. The sentinel tuple is checked in both `available_deposit_limit()` and `post_deposit()`, and tests cover limit/rate-limit bypass during reserve settlement. Residual risk is external hook-order drift, folded into DT-2.
- Cooldown overwrite semantics: refuted as a bug by comments and `Cooldown.t.sol`; overwrite is explicit. Stale transfer lock after expiry is separate and remains DT-3.
- Withdraw receiver selective revert: non-reportable. Revert rolls back share burn, controller debit, asset transfer, hook usage, and cooldown decrement; no local randomness or hidden accounting advantage found.

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DT-1 | TrancheController.sol:447 / TrancheStrategy.sol:97 | Pending excess is excluded from deposit pricing until report realizes it | CONFIRMED | High | TIMING / STATE | BALANCE / STATE |
| DT-2 | TrancheController.sol:220 / 339 / 523 | Same-asset reserve setter does not enforce synchronous redeemability assumed by settlement | CONFIRMED | Medium | EXTERNAL / STATE | BALANCE / STATE |
| DT-3 | LockedTrancheStrategy.sol:130 / 214 | Transfer lock ignores cooldown expiry while withdrawal limit honors it | CONFIRMED | Low | TIMING / STATE | STATE |
| DT-4 | Hook.sol:176 / 298 | Shared deposit cap uses whole main-vault `totalAssets`, including non-controller deposits | CONFIRMED | Low | ACCESS / BALANCE | BALANCE / STATE |

Coverage: 8/8 finding cards.

Covered cards: INV-002, INV-004, INV-005, INV-012, INV-013, INV-015, INV-017, INV-018.
