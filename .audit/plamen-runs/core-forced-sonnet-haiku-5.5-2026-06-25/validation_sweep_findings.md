# Validation Sweep Findings

Role: Plamen Phase 4b Validation Sweep Agent  
Mode: core  
Network/MCP: unavailable; direct source analysis only

Scope reviewed: `findings_inventory.md`, `design_context.md`, `semantic_invariants.md`, `function_list.md`, `state_variables.md`, `emit_list.md`, and in-scope source under `src/` excluding `lib/`, `out/`, `cache/`, and `src/test/` except targeted coverage checks.

## Chain Summary

| Chain | Verdict | Evidence | Notes |
|---|---|---|---|
| Tranche waterfall accounting | ISSUE | `src/TrancheController.sol:413-437`, `src/TrancheController.sol:482-562` | Withdrawals debit the caller tranche before the next waterfall settlement, so unsettled losses are not enforced at exit time. |
| Settle/report ordering | ISSUE | `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:97-106`, `src/periphery/Keeper.sol:19-26` | Standalone `settle()` creates pending excess outside live strategy NAV until a later `report()`. |
| Repeated settle without report | SAFE | `src/TrancheController.sol:487-495`, `src/test/Invariants.t.sol:184-197` | Pending excess is included in `totalClaim`, preventing redistribution of the same settled surplus on a second settle. |
| Frozen accrual checkpointing | SAFE | `src/TrancheController.sol:488-491`, `src/TrancheController.sol:592-603`, `src/TrancheController.sol:505-508` | `_accrue()` checkpoints `lastAccrual` before profitable auto-unfreeze, so frozen time is not retroactively accrued. |
| Reserve ERC4626 draw | SAFE with monitoring gap | `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`, `src/test/Invariants.t.sol:199-224` | Reserve is drawn before tranche loss and deposited into the main vault; event attribution is incomplete but accounting path is bounded by received-asset delta. |
| Yearn V3 withdraw-limit mirror | SAFE with dependency assumption | `src/Hook.sol:183-189`, `src/Hook.sol:211-219`, `src/libraries/VaultV3WithdrawLimit.sol:17-70`, `src/test/Hook.t.sol:277-342` | Local tests compare the hook mirror to the pinned vault behavior, including paused and unrealized-loss cases. External semantic drift remains a deployment constraint. |
| Hook bucket keying | ISSUE / SAFE split | `src/Hook.sol:222-259`, `src/TrancheStrategy.sol:111-123`, `src/test/Hook.t.sol:144-203` | Caller-keyed buckets are intentional for tranche/main-vault callers, but consumption is silent and global window changes reinterpret active buckets. |
| Locked cooldown lifecycle | ISSUE / SAFE split | `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-210`, `src/LockedTrancheStrategy.sol:213-232`, `src/test/Cooldown.t.sol:18-93` | Cooldown transfer and redemption gates are enforced; post-withdraw cooldown mutation lacks event coverage. |
| Authority boundaries | SAFE within trust model | `src/periphery/Authorized.sol:27-35`, `src/periphery/Authorizer.sol:75-78`, `src/TrancheStrategy.sol:76-82`, `src/TrancheFactory.sol:89-95` | Governance superuser and immutable tranche hook governance are explicit trust boundaries; silent factory defaults remain a monitoring issue, not an untrusted escalation. |

## Live Findings

### Finding [VS-001]: Junior exits can beat the settlement waterfall

**Severity**: High

**Status**: CONFIRMED, matches inventory `INV-001`.

**Evidence**:
- `withdrawFromTranche()` is callable by any registered tranche and first accrues only that tranche, then caps `_amount` to `tranche.baselineAssets` and subtracts it from that same baseline at `src/TrancheController.sol:413-426`.
- The withdrawal redeems shared main-vault shares and transfers whatever assets were received back to the tranche at `src/TrancheController.sol:428-436`.
- Loss ordering is applied only inside `settle()`: all tranches are accrued and totaled at `src/TrancheController.sol:482-495`, reserve is drawn at `src/TrancheController.sol:523-529`, and remaining losses are absorbed junior-to-senior at `src/TrancheController.sol:531-558`.

**Impact**:
If the Yearn main-vault NAV drops before a keeper settlement, a junior or equity tranche can redeem from its own baseline while shared vault liquidity remains. That reduces the junior claim before the loss loop runs, so later settlement pushes more residual loss toward remaining claims, including senior tranches. The reserve is not a withdrawal source by design (`src/TrancheController.sol:404-411`), so this is not mitigated by `backingAssets()` coverage views.

**Validation Notes**:
Hook withdrawal caps bound exits by the main-vault deliverable at `src/Hook.sol:183-189`, but they do not compare the exiting tranche against current waterfall coverage. `trancheCoverage()` computes senior-first coverage as a view at `src/TrancheController.sol:363-380`, yet `withdrawFromTranche()` never consults it.

### Finding [VS-002]: Settled profit can be captured by deposits before report

**Severity**: High

**Status**: CONFIRMED, matches inventory `INV-002`.

**Evidence**:
- Profitable settlement adds each tranche's share to `pendingExcess` at `src/TrancheController.sol:497-515`.
- `pendingExcess` is explicitly excluded from live NAV until the tranche calls `realizeExcess()` during report; live assets come from `_strategyTotalAssets()` calling `CONTROLLER.liveAssets(address(this))` at `src/TrancheStrategy.sol:97-106`.
- `realizeExcess()` clears pending and adds it to baseline only when called by the tranche at `src/TrancheController.sol:447-457`.
- The keeper helper provides atomic `settle()` plus per-tranche `report()` at `src/periphery/Keeper.sol:19-26`, but `TrancheController.settle()` remains independently callable by any authorized keeper at `src/TrancheController.sol:482`.

**Impact**:
During the gap after standalone settlement and before tranche reports, deposits mint against live NAV that omits already-settled profit. Those shares later participate when `report()` realizes the pending value into baseline. If supply reaches zero before report, the next depositor also gets first-depositor pricing against a tranche with stale pending excess.

**Validation Notes**:
The accounting intentionally prevents double allocation on repeated settlement because `totalClaim` includes `pendingExcess` at `src/TrancheController.sol:487-495`. Existing test coverage asserts the second settle leaves B/E pending unchanged at `src/test/Invariants.t.sol:184-197`. That refutes double-counting but not the deposit-before-report redistribution window.

### Finding [VS-003]: Partial excess-share configs repeatedly recycle unallocated profit

**Severity**: Medium

**Status**: CONFIRMED, matches inventory `INV-006`.

**Evidence**:
- Governance can set each tranche's excess share as long as the aggregate excluding the target remains `<= MAX_BPS` at `src/TrancheController.sol:245-252`; there is no requirement that the aggregate equal `MAX_BPS`.
- Positive settlement allocates only `excess * tranche.excessShareBps / MAX_BPS` into pending excess at `src/TrancheController.sol:497-515`.
- The source comment states any remainder stays in the main vault and surfaces again on the next settlement at `src/TrancheController.sol:517-518`.
- Future PnL is recomputed as `vaultAssets() - totalClaim` at `src/TrancheController.sol:494-495`, while `totalClaims()` includes only live assets plus pending excess at `src/TrancheController.sol:349-357`.

**Impact**:
When aggregate excess shares are below 100%, "unallocated" surplus remains in the main vault without a separate surplus liability. Because claims exclude that unallocated remainder, repeated settlements reclassify it as new profit and allocate another fraction to configured recipients. This converges toward allocating most or all of an intended reserve/surplus remainder over repeated keeper calls.

### Finding [VS-004]: Direct main-vault deposits to the controller bypass receiver gating and become accounting profit

**Severity**: Medium

**Status**: CONFIRMED, matches inventory `INV-004`.

**Evidence**:
- The main-vault deposit hook always permits receiver `address(CONTROLLER)` even when the vault is not open and the receiver is not allowlisted at `src/Hook.sol:202-208`.
- The reserve-specific bypass only applies when `reserveDepositInProgress()` is true and sender/receiver are the controller at `src/Hook.sol:196-199` and `src/Hook.sol:235-240`; the general controller receiver bypass has no sender check.
- Controller settlement measures main-vault NAV from actual vault-share balance at `src/TrancheController.sol:328-330` and compares it with claims at `src/TrancheController.sol:487-495`.

**Impact**:
An external party can deposit directly into the Yearn main vault with receiver set to the controller. That actor donates value rather than extracting it, but it can consume the main-vault ingress bucket, create untracked profit, and potentially trigger the positive settlement branch that clears frozen flags at `src/TrancheController.sol:505-508`.

### Finding [VS-005]: Cooldown and hook bucket state mutations are not event-complete

**Severity**: Low

**Status**: CONFIRMED, consolidates event-coverage portions of `INV-009` and `INV-012`.

**Evidence**:
- Cooldown start and explicit cancel emit events at `src/LockedTrancheStrategy.sol:169` and `src/LockedTrancheStrategy.sol:176`.
- Withdrawals mutate cooldown records by deleting or decrementing `cooldowns[_owner]` at `src/LockedTrancheStrategy.sol:202-210` without an event.
- Hook bucket consumption updates `windowStart`, resets `used`, and stores the new used amount at `src/Hook.sol:276-285`, while only configuration setters emit events at `src/Hook.sol:35-41` and `src/Hook.sol:118-167`.

**Impact**:
On-chain enforcement is intact, but event-derived frontends and monitors cannot reconstruct remaining cooled shares or rolling rate-limit headroom from protocol events alone. They must poll storage/views, or they can overstate cooldown availability and remaining bucket capacity.

## SAFE Coverage Reviews

### SAFE: Auto-unfreeze does not accrue the frozen interval

`semantic_invariants.md` flagged a possible `lastAccrual`/`frozen` lifecycle gap. Direct source review refutes the accounting part.

Evidence:
- `settle()` first loops over all tranches and calls `_accrue(tranche)` before PnL is calculated at `src/TrancheController.sol:482-491`.
- `_accrue()` writes `baselineAssets = _liveAssetsView(_tranche)` and then always updates `lastAccrual = block.timestamp` at `src/TrancheController.sol:600-603`.
- `_liveAssetsView()` returns exactly `baselineAssets` while frozen at `src/TrancheController.sol:592-597`.
- The positive branch clears `frozen` only after the checkpointing loop at `src/TrancheController.sol:497-508`.

Conclusion: a previously frozen tranche has its `lastAccrual` moved to the profitable settlement timestamp before `frozen` is cleared, so the later live-assets formula accrues only from the unfreeze settlement forward. The event gap remains separately covered by the inventory, but the accumulator bug is not live.

### SAFE: Pending excess prevents repeated settlement double-counting

The settle/report split is exploitable for deposits before report, but repeated `settle()` without `report()` does not redistribute the same positive PnL again.

Evidence:
- The settlement loop includes `tranche.pendingExcess` in `totalClaim` at `src/TrancheController.sol:487-491`.
- PnL is measured against that claim at `src/TrancheController.sol:494-495`.
- Existing coverage stores B/E pending after the first settle, calls `_settle()` again, and asserts both pending values are unchanged at `src/test/Invariants.t.sol:184-197`.

Conclusion: no double-settle accumulator issue was found. The live risk is the user-share pricing gap before `report()`, not repeated allocation of the same pending bucket.

### SAFE: Reserve draw is accounting-bounded by received assets

No local exploit was found where a same-asset synchronous ERC4626 reserve silently overcredits loss absorption.

Evidence:
- `reserveAssets()` uses `reserveVault.convertToAssets(reserveVault.balanceOf(address(this)))` and returns zero when no reserve vault is configured at `src/TrancheController.sol:338-342`.
- Loss settlement caps the intended reserve draw to the smaller of current loss and `reserveAssets()` at `src/TrancheController.sol:523-526`.
- `_drawReserveToMain()` redeems reserve shares, measures the actual `ASSET` balance delta, deposits only the received amount into the main vault, and returns `received` at `src/TrancheController.sol:574-585`.
- The remaining loss is reduced only by the actual drawn amount through `loss -= _min(loss, drawn)` at `src/TrancheController.sol:527-528`.

Conclusion: under-delivery by the reserve vault leaves residual loss for the tranche waterfall instead of crediting nonexistent assets. The deployment still assumes same-asset synchronous ERC4626 behavior, and reserve draws remain under-evented.

### SAFE: Yearn V3 withdraw mirror is locally consistent with the pinned test surface

No source-local divergence was found between hook withdrawal caps and the tested Yearn V3 behavior.

Evidence:
- Tranche exits are capped by `CONTROLLER.vaultMaxWithdraw()` through `Hook.withdrawCap()` at `src/Hook.sol:183-189`.
- The main-vault hook computes the minimum of its bucket headroom and `VaultV3WithdrawLimit.maxWithdraw(...)` at `src/Hook.sol:211-219`.
- The mirror checks paused state, owner share value, total idle, strategy debt, per-strategy withdraw limits, unrealized loss, and max-loss break conditions at `src/libraries/VaultV3WithdrawLimit.sol:17-70`.
- Existing tests compare hook output against vault `maxWithdraw`/`maxRedeem`, queue resolution, paused behavior, and unrealized-loss behavior at `src/test/Hook.t.sol:277-342`.

Conclusion: this sweep found no direct local bug in the mirror. The remaining risk is external dependency drift: if the deployed Yearn V3 implementation differs from the pinned/tested semantics, hook caps can become inaccurate.

### SAFE: Locked cooldown share lifecycle enforces ownership bounds

The locked cooldown path has an event gap, but the main share lifecycle constraints are enforced.

Evidence:
- `startCooldown()` requires a positive share amount, cooldown enabled, and `_shares <= TokenizedStrategy.balanceOf(msg.sender)` before writing the single user record at `src/LockedTrancheStrategy.sol:156-169`.
- `availableWithdrawLimit()` returns zero before `cooldownEnd`, after `windowEnd`, or when no shares are cooled, and otherwise caps by the converted cooled shares at `src/LockedTrancheStrategy.sol:130-145`.
- `_preTransferHook()` blocks transfers that would move active cooled shares by comparing transfer amount to `balance - cooldown.shares` at `src/LockedTrancheStrategy.sol:213-232`.
- Tests cover non-transferability, partial redeem cap, overwrite semantics, stale-window rejection, and unchanged economic NAV during cooldown at `src/test/Cooldown.t.sol:18-93`.

Conclusion: no bypass was found that lets a user redeem or transfer more than the current cooled-share constraints allow, outside the explicit `cooldownDuration == 0` or shutdown bypass at `src/LockedTrancheStrategy.sol:133-135` and `src/LockedTrancheStrategy.sol:219-220`.

### SAFE: Authority boundaries are explicit and do not show untrusted escalation

No untrusted caller path was found into settlement, controller config, hook config, or emergency operations in the reviewed source.

Evidence:
- `Authorized.isAuthorized(role)` requires the shared authorizer to approve the caller at `src/periphery/Authorized.sol:27-30`.
- `Authorizer.isAuthorized()` allows either the requested role or governance at `src/periphery/Authorizer.sol:75-78`, matching the documented governance-superuser trust model.
- Controller registration, reserve rotation, target/excess changes, and settlement are role-gated at `src/TrancheController.sol:164-185`, `src/TrancheController.sol:220-256`, and `src/TrancheController.sol:482`.
- Hook policy setters are management-gated at `src/Hook.sol:118-167`.
- Strategy hook rotation is explicitly controlled by immutable `GOVERNANCE` at `src/TrancheStrategy.sol:76-82`.

Conclusion: authority concerns in this sweep are trust-model and monitoring concerns rather than untrusted escalation findings. The silent factory default setter at `src/TrancheFactory.sol:89-95` remains a governance transparency issue already captured in inventory.

## Write-Site Completeness Notes

- `baselineAssets` write sites reviewed: registration initializes zero (`src/TrancheController.sol:195-203`), deposits increase it (`src/TrancheController.sol:391-401`), withdrawals decrease it (`src/TrancheController.sol:413-426`), report realization increases it (`src/TrancheController.sol:447-457`), loss settlement decreases it (`src/TrancheController.sol:546-548`), and `_accrue()` checkpoints it (`src/TrancheController.sol:600-603`).
- `pendingExcess` write sites reviewed: registration initializes zero (`src/TrancheController.sol:195-203`), `realizeExcess()` clears it (`src/TrancheController.sol:451-455`), profit settlement increases it (`src/TrancheController.sol:510-514`), and loss settlement decreases it before baseline (`src/TrancheController.sol:540-543`).
- `frozen` write sites reviewed: registration initializes false (`src/TrancheController.sol:195-203`), manual unfreeze clears and checkpoints (`src/TrancheController.sol:256-263`), profit settlement clears without event (`src/TrancheController.sol:505-508`), and loss settlement sets true with events (`src/TrancheController.sol:552-558`).
- Hook bucket write sites reviewed: rate limits are configured at `src/Hook.sol:134-147`, `rateLimitWindow` is configured at `src/Hook.sol:125-129`, and consumption mutates `used/windowStart` at `src/Hook.sol:276-285`.
- Cooldown write sites reviewed: config setters at `src/LockedTrancheStrategy.sol:107-118`, start overwrite at `src/LockedTrancheStrategy.sol:156-169`, cancel delete at `src/LockedTrancheStrategy.sol:172-176`, and post-withdraw decrement/delete at `src/LockedTrancheStrategy.sol:196-210`.

## Residual Assumptions

- The reserve vault must be same-asset, synchronous, and ERC4626-compatible. The controller validates `asset()` on set at `src/TrancheController.sol:220-227`, but it cannot enforce fee-free or non-rebasing semantics beyond balance-delta accounting during draws.
- The Yearn V3 withdrawal mirror is only as strong as the pinned implementation and queue semantics used in deployment.
- Governance, management, keeper, and emergency actors are trusted or bounded as documented in `design_context.md`; this sweep did not treat malicious governance as an exploit.
