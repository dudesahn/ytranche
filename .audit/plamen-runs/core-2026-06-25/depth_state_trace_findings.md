## DEPTH ANALYSIS: State Trace

Mode: core
Language: evm
Network/MCP: unavailable. RAG validation was not called; `[MCP: TIMEOUT]` / unavailable per assignment.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: caller_map.md]` - consumed; relevant calls/callers used:
  Grep-fallback map was read. It identified controller accounting entry points, reserve draw callees, hook post-deposit/post-withdraw callers, keeper settle/report ordering, and Authorizer role handoff call paths. Header status was `UNAVAILABLE: Slither unavailable`, so all rows were cross-checked against source.
- `[GRAPH-ARTIFACT: callee_map.md]` - consumed; relevant callees used:
  Grep-fallback map was read. It identified ERC20/ERC4626/Yearn external calls from deposit, withdraw, reserve draw, hook-cap, cooldown, and keeper paths. Header status was `UNAVAILABLE: Slither unavailable`, so direct Solidity line checks were used for final evidence.
- `[GRAPH-ARTIFACT: state_write_map.md]` - consumed; relevant state writes used:
  Grep-fallback map was read. It highlighted writes to `reserveDepositInProgress`, `reserveVault`, `tranches`, `tranchesByPriority`, cooldown config, factory addresses, and hook policy fields. Struct-member writes missed by the fallback were checked via source and semantic invariants.
- `[GRAPH-ARTIFACT: function_summary.md]` - consumed; relevant functions used:
  Grep-fallback summary was read. It guided review of `settle`, `_drawReserveToMain`, `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, `setTrancheExcessShareBps`, `startCooldown`, `_preTransferHook`, `post_deposit`, and `setHook`. Header status was `UNAVAILABLE: Slither unavailable`.

## Investigated Finding Cards

Coverage: 18/18 finding cards.

State-trace primary cards: INV-002, INV-003, INV-004, INV-005, INV-006, INV-009, INV-012, INV-013, INV-015, INV-017, INV-018.

Non-primary cards addressed for interaction/coverage: INV-001, INV-007, INV-008, INV-010, INV-011, INV-014, INV-016. These were mostly observability/configuration/integration cards and did not add a new state-trace issue beyond the inventory verdicts.

## Callback Selective Revert Analysis

No ERC721, ERC1155, ERC777, ERC1363, flash-loan, ETH `.call{value`, or low-level `.call` / `.delegatecall` paths exist in scoped production source.

Value-bearing external execution transfers reviewed:

- `[TRACE:depositFromTranche -> ASSET.safeTransferFrom -> VAULT.deposit -> outcome=baseline credited before external calls -> revert resets=YES -> retry=YES but deterministic]` `depositFromTranche` accrues and increments `baselineAssets` before ERC20 pull and Yearn deposit. Any token/vault revert rolls back the accounting write. No favorable outcome is visible to a callback in local state after a committed partial write.
- `[TRACE:withdrawFromTranche -> VAULT.redeem -> ASSET.safeTransfer -> outcome=baseline debited before external calls -> revert resets=YES -> retry=YES but bounded by same maxRedeem/previewWithdraw inputs]` A recipient tranche could reject the returned ERC20 transfer only by reverting its own withdrawal flow, which resets the debit. This is a grief/retry surface, not selective outcome gaming, because redeemed shares and received assets derive from Yearn state and `_amount`, not local randomness or branch-selectable allocation.
- `[TRACE:_drawReserveToMain -> reserveVault.redeem -> VAULT.deposit -> outcome=reserve support amount chosen before external calls -> revert resets=YES -> retry=YES but only keeper-authorized settlement]` Reserve-vault or main-vault revert resets `reserveDepositInProgress` and all loss writes. This supports INV-013 liveness risk when the main vault rejects deposits, but no attacker-controlled callback can accept only favorable settlement outcomes unless the reserve or Yearn vault itself is adversarial.
- `[TRACE:TrancheStrategy._postDepositHook/_postWithdrawHook -> hook.post_* -> outcome=Yearn share mint/burn already determined in inherited flow -> revert resets=YES -> retry=YES but hook policy deterministic]` Hook reverts can reject deposits/withdrawals after Yearn base math, but the transaction reverts atomically. The relevant risk is policy bucket keying, not selective random-outcome retry.

## Depth Findings

### [DEPTH-STATE-1] Post-settlement deposits mint against live NAV that excludes already-assigned pending excess

**Severity**: High
**Source**: INV-004, TA-1, EA-2, TF-1, CC-10
**Location**: src/TrancheController.sol:447-457, src/TrancheController.sol:497-518, src/TrancheStrategy.sol:97-106
**Verdict**: CONFIRMED / refined state trace

`settle()` writes profit into `pendingExcess` at `TrancheController.sol:511-514`, while `TrancheStrategy._strategyTotalAssets()` prices shares from `CONTROLLER.liveAssets(address(this))` at `TrancheStrategy.sol:97-98`. `liveAssets` explicitly excludes pending excess until `report()` calls `realizeExcess()` at `TrancheStrategy.sol:101-106`.

Intended invariant challenged: once `pendingExcess[tranche]` is written, incumbent holders should own that settlement profit and new deposits should not mint at a price that omits it. The read-site expectation disagrees: `totalClaims()` and `trancheCoverage()` include `pendingExcess`, but share pricing and `maxDeposit` use live NAV only.

Depth tags:

- `[BOUNDARY:pendingExcess=0 -> deposit price equals realized liveAssets; no dilution]`
- `[BOUNDARY:pendingExcess>0 with totalSupply>0 -> first post-settle depositor mints against stale totalAssets and then shares realized excess after report]`
- `[TRACE:settle profit -> pendingExcess += share -> deposit/mint before report uses liveAssets only -> report realizes pending into baseline -> new shares participate in old profit]`
- `[REGRESS:dilution varies with keeper lag and pendingExcess size -> root cause is lifecycle split where writer treats pendingExcess as claim value but share-pricing reader excludes it]`

Medium+ exploitation trace: suppose B has 20e18 live assets and 20e18 shares. A profitable `settle()` assigns B 1e18 pending excess. Before B reports, attacker deposits 20e18 and mints roughly 20e18 shares at the stale 1.0 price. B then reports, `realizeExcess()` moves 1e18 into `baselineAssets`, and total claim is 41e18 over 40e18 shares. The attacker receives about 0.5e18 of profit that was earned before their entry, diluting incumbents by the same amount.

Operational implication check: design_context states profit is intentionally split and keeper ordering matters. That does not refute the finding; it confirms the precondition. The harmful state is the user-accessible deposit window between `settle()` and `report()`.

Cross-domain dependencies: `[CROSS-DOMAIN-DEP: inherited Yearn ERC4626 share pricing]`, `[CROSS-DOMAIN-DEP: keeper/report timing]`, `[CROSS-DOMAIN-DEP: hook deposit caps]`.

### [DEPTH-STATE-2] Excess-share changes and tranche insertion can redirect unsettled historical profit

**Severity**: Medium
**Source**: INV-009, TA-2, CC-16
**Location**: src/TrancheController.sol:181-213, src/TrancheController.sol:244-252, src/TrancheController.sol:497-518
**Verdict**: CONFIRMED / refined state trace

`setTrancheTargetBps()` checkpoints old-rate accrual before changing target rate, but `setTrancheExcessShareBps()` directly overwrites `excessShareBps` without a settlement checkpoint. `registerTrancheAt()` inserts a new registered tranche with chosen priority and excess share while existing unsettled main-vault PnL remains unallocated until the next `settle()`.

Intended invariant challenged: allocation parameters should apply prospectively to profit earned after the parameter change. Actual writer/reader semantics allocate all accumulated `vaultAssets() - totalClaim` at the next `settle()` using the then-current tranche list and `excessShareBps`.

Depth tags:

- `[BOUNDARY:_newBps=0 -> tranche receives none of already-earned unsettled excess at next settle]`
- `[BOUNDARY:sum(excessShareBps)=10_000 -> all unsettled excess redirected by current configuration; equality passes MAX_BPS guard]`
- `[VARIATION:change excessShareBps before vs after settle -> before changes allocation of historical PnL; after only affects future unsettled PnL]`
- `[TRACE:vault earns profit -> no settle -> governance inserts/retunes tranche -> settle computes one aggregate pnl -> pendingExcess credited by new map]`

Medium+ exploitation trace: governance or an operator with governance authority waits while the main vault earns 10e18 unallocated profit, then inserts a newly controlled tranche with 100% excess share before settlement. On `settle()`, the new tranche receives up to 10e18 `pendingExcess` despite holding no economic exposure during the earning period. If then reported/deposited into, that value can be captured by the controlled tranche cohort.

Operational implication check: design_context says keeper timing matters and canonical order is governance registration. It does not state retroactive excess reallocation is an accepted governance power. Treat as confirmed governance/operations fairness risk, not permissionless theft.

Cross-domain dependencies: `[CROSS-DOMAIN-DEP: governance trust]`, `[CROSS-DOMAIN-DEP: keeper cadence]`, `[CROSS-DOMAIN-DEP: main-vault PnL timing]`.

### [DEPTH-STATE-3] Immutable tranche-local GOVERNANCE leaves hook rotation outside Authorizer handoff

**Severity**: High
**Source**: INV-003, AC-1, CC-06
**Location**: src/periphery/Authorizer.sol:91-127, src/TrancheStrategy.sol:60-80, src/TrancheFactory.sol:50-85
**Verdict**: CONFIRMED / state-boundary break

Authorizer governance handoff mutates AccessControl membership through pending roles, but deployed tranche strategies store `GOVERNANCE` as an immutable constructor argument. `TrancheStrategy.setHook()` checks only `msg.sender == GOVERNANCE` and never calls `AUTHORIZER`.

Intended invariant challenged: current protocol governance should control live tranche policy. Read-site expectation: controller and hook use `isAuthorized(GOVERNANCE_ROLE)` and follow Authorizer. Tranche hook rotation reads immutable `GOVERNANCE`, so old governance retains the only key for `setHook()` after a central handoff.

Depth tags:

- `[BOUNDARY:governance handoff not executed -> Authorizer governance and tranche immutable GOVERNANCE are aligned]`
- `[BOUNDARY:handoff executed once -> Authorizer governance changes, tranche immutable GOVERNANCE remains old address]`
- `[TRACE:old governance grants pending -> new governance claims Authorizer role -> old governance calls setHook(newHook) on existing tranche -> hook storage changes]`
- `[REGRESS:authority varies by contract -> root cause is mixing Authorizer roles with tranche-local immutable governance]`

Medium+ exploitation trace: old governance is compromised after handoff. It cannot call `TrancheController` governance setters through Authorizer, but it can rotate every existing tranche hook to a malicious `IHook`. That hook can return zero deposit/withdraw caps to freeze user flows or return permissive caps while mis-metering policy. This grants durable operational control over deposits and withdrawals for live tranche shares.

Operational implication check: design_context explicitly notes two distinct governance control planes and says misalignment can create surprising partial control. The code evidence demonstrates concrete retained capability.

Cross-domain dependencies: `[CROSS-DOMAIN-DEP: hook behavior]`, `[CROSS-DOMAIN-DEP: governance offboarding process]`, `[CROSS-DOMAIN-DEP: Yearn tranche inherited limit hooks]`.

### [DEPTH-STATE-4] Reserve accounting treats same-asset ERC4626 value as usable settlement backing

**Severity**: Medium
**Source**: INV-012, INV-013, EX-2, RT-1, TF-2, EA-3, EX-1, CC-11, CC-12
**Location**: src/TrancheController.sol:216-229, src/TrancheController.sol:338-346, src/TrancheController.sol:523-529, src/TrancheController.sol:574-585
**Verdict**: CONFIRMED / combined reserve-liveness state trace

`setReserveVault()` enforces only nonzero same-asset compatibility and old-reserve emptiness. `reserveAssets()` counts `convertToAssets(balanceOf(controller))` as backing. On negative PnL, `settle()` chooses `fromReserve = min(loss, reserveAssets())`, but `_drawReserveToMain()` can redeem only `min(maxRedeem, previewWithdraw(_amount))` shares and then must deposit received assets into the main Yearn vault.

Intended invariant challenged: reserveAssets included in coverage should be available to absorb settlement losses. Actual read/write semantics are weaker: reserve share value is a solvency view, while loss absorption depends on synchronous reserve redeemability and main-vault deposit liveness.

Depth tags:

- `[BOUNDARY:maxRedeem=0 with reserveAssets>0 -> fromReserve>0 but drawn=0; loss spills to tranches while coverage had shown reserve backing]`
- `[BOUNDARY:received>0 but main VAULT.deposit reverts -> entire settle reverts; no freeze/loss state can progress]`
- `[VARIATION:reserve vault standard liquid -> reserve absorbs first; cooldown/throttled/paused reserve -> reserveAssets overstates usable backstop]`
- `[TRACE:settle loss -> reserveAssets view -> _drawReserveToMain -> reserve redeem -> reserveDepositInProgress=true -> VAULT.deposit -> clear flag or revert atomically]`

Medium+ exploitation trace: with 10e18 reserveAssets and 5e18 main-vault loss, a reserve vault with `maxRedeem(controller)=0` causes `_drawReserveToMain` to draw 0. `settle()` then pushes the 5e18 loss into junior tranches even though `trancheCoverage()` previously included the 10e18 reserve. If the main vault is paused/shutdown for deposits, `VAULT.deposit(received)` reverts, leaving settlement, freeze, and loss recognition stale until external lifecycle state changes.

Operational implication check: design_context states the reserve vault is semi-trusted and assumed redeemable enough for settlement draws, and reserve draws bypass main-vault deposit gating narrowly. The finding is exactly a violation of that precondition, so it remains Medium rather than being refuted.

Cross-domain dependencies: `[CROSS-DOMAIN-DEP: reserve ERC4626 redeemability]`, `[CROSS-DOMAIN-DEP: main Yearn vault deposit lifecycle]`, `[CROSS-DOMAIN-DEP: hook reserve bypass caller identity]`.

### [DEPTH-STATE-5] Expired cooldown records no longer allow withdrawal but still block transfers

**Severity**: Low
**Source**: INV-015, ZS-2, CC-18
**Location**: src/LockedTrancheStrategy.sol:137-145, src/LockedTrancheStrategy.sol:213-231
**Verdict**: CONFIRMED / low-severity lifecycle mismatch

`availableWithdrawLimit()` returns zero after `block.timestamp > cooldown.windowEnd`, treating the record as stale. `_preTransferHook()` only checks `cooldown.shares != 0` and live balance; it does not check expiry. The user must call `cancelCooldown()` or overwrite the record before transferring shares that are no longer withdrawable under that cooldown.

Intent proof: README and tests state the stale record requires restart for redemption, and `cancelCooldown()` is the intended manual clear path. No intent evidence states stale records should keep blocking transfers after they cease to authorize withdrawals.

Depth tags:

- `[BOUNDARY:block.timestamp == windowEnd -> withdraw still allowed because only > windowEnd expires; transfer blocked for cooled shares]`
- `[BOUNDARY:block.timestamp == windowEnd + 1 -> withdraw denied; transfer still blocked until cancel/overwrite]`
- `[TRACE:startCooldown -> window expires -> availableWithdrawLimit returns 0 -> _preTransferHook sees shares>0 -> transfer above nonCooldownShares reverts]`
- `[VARIATION:cooldownDuration=0 or strategy shutdown -> transfer hook bypasses; normal active mode keeps stale lock]`

Impact is persistent user friction and an extra transaction requirement, not direct token loss. No Medium+ exploitation trace required.

Cross-domain dependencies: `[CROSS-DOMAIN-DEP: inherited ERC20 transfer hook ordering]`, `[CROSS-DOMAIN-DEP: strategy shutdown state]`.

## Combination Discovery

1. INV-004 + INV-009: retroactive excess-parameter change can set up a larger stale-pending window. Governance retunes or inserts before `settle()`, then an attacker deposits before `report()`, capturing value redirected by the changed map.
   - `[TRACE:retune/insertion -> settle pendingExcess assigned -> stale NAV deposit -> report realizes -> depositor captures redirected profit]`
   - Severity follows the higher High stale-NAV dilution impact when the post-settle depositor is not the same economically entitled cohort.

2. INV-003 + hook bucket/keying risks: stale old governance can rotate an existing tranche to a hook that changes `depositCap`, `withdrawCap`, or post-hook behavior. This can create the missing precondition for availability failures or policy bypasses even after central governance handoff.
   - `[TRACE:Authorizer handoff -> old GOVERNANCE retains setHook -> malicious hook returns zero caps or permissive caps -> user flows blocked/mis-metered]`
   - This is absorbed into DEPTH-STATE-3 rather than emitted as a separate live finding.

3. INV-012 + INV-013: reserve share value overstatement and main-vault deposit liveness combine into two failure modes for the same writer/reader mismatch: either reserve is counted but not drawn, or it is drawn but cannot be forwarded to the main vault.
   - `[TRACE:reserveAssets positive -> loss settle -> maxRedeem/deposit liveness boundary -> tranche write-down or settle revert]`
   - This is reported as DEPTH-STATE-4.

## Second Opinion On Refuted / Info Cards

- INV-001, INV-008, INV-011, INV-014, INV-016: Observability issues are correctly not independent state-trace exploit paths. They can worsen monitoring and incident response for DEPTH-STATE-2/4, but they do not create new write/read inconsistencies.
- INV-007 and INV-017: Confirmed as semantic/liquidity-surface mismatches rather than direct theft paths. Design_context explicitly says exit UX depends on Yearn liquidity and cooldown readiness is not guaranteed cash deliverability.
- INV-010: Factory fee-recipient misconfiguration is a deployment/configuration state issue, but not central to the requested state-trace domains beyond authority-plane drift already covered by DEPTH-STATE-3 and INV-006.
- INV-018: Direct Yearn deposits exhausting aggregate ingress limits remains an availability/integration issue. No deeper state write gap was found beyond `_vaultDepositLimit(address(VAULT))` reading `IVault.totalAssets()` by design.

## Semantic Proof Checks

### Pending excess and stale share pricing

- Intended invariant: after `settle()` writes `tranches[t].pendingExcess += share`, the value is an incumbent claim and should not be sold to new depositors at a price excluding it.
- Read-site expectation: `totalClaims()` and `trancheCoverage()` include `pendingExcess`; `liveAssets()` and `TrancheStrategy._strategyTotalAssets()` exclude it until `realizeExcess()`.
- Branch/formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| `pnl > 0` | `share = excess * excessShareBps / 10000`; add to `pendingExcess` | `excess=1`, `excessShareBps=0/1/10000` | assigned pending is excluded from live NAV until report |
| `realized == 0` | return without baseline write | `pendingExcess=0` | no share-pricing impact |
| `realized > 0` | `pendingExcess=0; baselineAssets += realized` | `pendingExcess=1/max` | profit enters live NAV/report |
| deposit before report | `_strategyTotalAssets() = liveAssets` | `pendingExcess>0` | depositor mints without paying for pending claim |

- Intent evidence/gap: code comments and README prove the split is intentional, but no evidence proves user deposits are intended to dilute incumbent pending excess during the split. Confirmed.

### Excess-share configuration and tranche insertion

- Intended invariant: economic parameter changes should not retroactively allocate already-earned but unsettled PnL unless explicitly documented as governance power.
- Read-site expectation: `settle()` reads current `tranchesByPriority` and current `excessShareBps` for the full accumulated `pnl`.
- Branch/formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| `_newBps + excluding <= MAX_BPS` | overwrite `excessShareBps` | `0`, `MAX_BPS`, equality at `MAX_BPS` | future `settle()` uses new share map |
| `_index <= length` | insert and shift priority list | `0`, `length`, middle index | next `settle()` includes new tranche |
| `pnl > 0` after delayed settlement | allocate all accumulated surplus by current map | profit earned before config change | historical PnL can be reassigned |

- Intent evidence/gap: `registerTrancheAt` comments say existing state remains and order changes; no docs/tests prove historical unsettled profit reassignment is intended. Confirmed governance fairness risk.

### Governance/management authority planes

- Intended invariant: current governance should control protocol-critical tranche policy.
- Read-site expectation: `Authorized.isAuthorized` follows Authorizer; `setHook` follows immutable `GOVERNANCE`.
- Branch/formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| Authorizer handoff pending role claimed | previous live role revoked, new governance sole Authorizer member | one handoff | controller/hook governance gates move |
| `setHook` caller equals immutable `GOVERNANCE` | hook storage overwritten | old governance after handoff | stale address can still rotate hook |
| `setHook` caller equals new Authorizer governance but not immutable | revert `!governance` | new governance after handoff | new central governor cannot rotate existing tranche hook |

- Intent evidence/gap: design_context documents the two-plane split as an operational implication. Code demonstrates retained capability. Confirmed.

### Reserve ERC4626 and main-vault redeposit path

- Intended invariant: reserve value counted in backing should be available as first-loss settlement support.
- Read-site expectation: `reserveAssets()` is used by coverage and `settle()` to size reserve support; `_drawReserveToMain()` actually depends on `maxRedeem`, `previewWithdraw`, `redeem`, and main `VAULT.deposit`.
- Branch/formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| `reserveVault == 0` | reserveAssets returns 0 | no reserve | no reserve absorption |
| `fromReserve > 0` and `maxRedeem=0` | sharesToRedeem=0; received=0 | positive reserveAssets | loss spills to tranches |
| `received > 0` | flag true, main vault deposit, flag false | received=1/max | reserve support reaches main vault or whole settle reverts |
| main vault deposit rejects | revert during `_drawReserveToMain` | paused/shutdown/deposit cap mismatch | settlement cannot progress |

- Intent evidence/gap: README/design_context explicitly assume same-asset reserve and redeemability, but code enforces only same asset. Confirmed precondition fragility.

### Cooldown record lifecycle

- Intended invariant: cooled shares block transfer while they can enforce withdrawal timing.
- Read-site expectation: `availableWithdrawLimit` treats post-window record as stale; `_preTransferHook` treats any nonzero `shares` as locked unless cooldown is globally disabled or strategy is shutdown.
- Branch/formula matrix:

| Condition | Formula / Effect | Boundary Inputs | Expected Postcondition |
|---|---|---|---|
| `block.timestamp < cooldownEnd` | withdraw limit 0 | just before maturity | transfer locked |
| `block.timestamp == cooldownEnd` | convert cooled shares to assets | equality | withdraw eligible and transfer locked |
| `block.timestamp == windowEnd` | still eligible because condition is `>` | equality | withdraw eligible and transfer locked |
| `block.timestamp > windowEnd` | withdraw limit 0 | `windowEnd+1` | stale record still transfer-locks |
| `cooldownDuration == 0` or shutdown | base limit and transfer bypass | operational mode switch | cooldown ignored |

- Intent evidence/gap: comments/tests prove stale records require restarting for redemption and can be cancelled. They do not prove expired non-withdrawable records should continue blocking transfers. Confirmed Low.

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DEPTH-STATE-1 | TrancheController.sol:447-457; 497-518; TrancheStrategy.sol:97-106 | `pendingExcess` is a claim in settlement reads but excluded from share-pricing reads until report | CONFIRMED | High | Keeper/report ordering delay | Incumbent profit diluted to post-settle depositor |
| DEPTH-STATE-2 | TrancheController.sol:181-213; 244-252; 497-518 | Current excess-share/order map allocates all accumulated unsettled PnL | CONFIRMED | Medium | Governance retunes before delayed settlement | Historical profit reassigned |
| DEPTH-STATE-3 | Authorizer.sol:91-127; TrancheStrategy.sol:60-80 | Tranche hook rotation reads immutable governance instead of Authorizer | CONFIRMED | High | Governance handoff or stale key compromise | Old governor retains hook-rotation capability |
| DEPTH-STATE-4 | TrancheController.sol:216-229; 338-346; 523-529; 574-585 | Same-asset reserve value is counted as backing without enforcing synchronous redeem/deposit liveness | CONFIRMED | Medium | Illiquid reserve or main vault deposit disabled | Reserve support shortfall or settlement revert |
| DEPTH-STATE-5 | LockedTrancheStrategy.sol:137-145; 213-231 | Expiry check exists in withdraw limit but not transfer lock | CONFIRMED | Low | User misses withdrawal window | Shares remain transfer-locked until clear/overwrite |
| INV-001 | TrancheController.sol:523-529; 574-585 | Reserve draw lacks granular event | INFO/covered | High | Loss settlement with reserve | Observability gap only |
| INV-005 | TrancheController.sol:363-380; 413-436; Hook.sol:183-189 | Withdrawal path ignores tranche coverage priority before settlement | CONFIRMED/covered | High | Stress window before keeper settlement | Faster exits consume shared main-vault liquidity |
| INV-006 | TrancheStrategy.sol:109-113; LockedTrancheStrategy.sol:107-118 | Yearn local management is separate from Authorizer | CONFIRMED/covered | High | Local manager drift | Ongoing tranche-local operational power |
| INV-007 | TrancheController.sol:328-380; Hook.sol:183-190 | Solvency views use NAV, not executable liquidity | INFO/covered | Medium | Yearn liquidity constrained | Integrator liquidity misread |
| INV-008 | EmergencyAdmin.sol:34-58 | Emergency wrapper lacks wrapper-level logs | INFO/covered | Medium | Emergency action | Forensic/monitoring gap |
| INV-010 | TrancheFactory.sol:26-28; 89-100 | Factory stores but does not apply fee recipient | CONFIRMED/covered | Medium | Fresh tranche deployment | Fee route misconfiguration |
| INV-011 | TrancheController.sol:447-457; 482-518 | Profit settlement lacks tranche-granular unfreeze/pending events | INFO/covered | Medium | Profit settlement | Monitoring gap |
| INV-014 | TrancheController.sol:181-213 | Priority insertion shifts incumbents silently | INFO/covered | Medium | Mid-list registration | Log-only seniority reconstruction gap |
| INV-016 | TrancheFactory.sol:89-95 | Future operator defaults change silently | INFO/covered | Low | Factory default update | Deployment traceability gap |
| INV-017 | LockedTrancheStrategy.sol:130-145; 156-167 | Cooldown readiness is nominal share-to-asset value, not cash guarantee | INFO/covered | Low | Yearn liquidity stress | UX/integration misread |
| INV-018 | Hook.sol:176-180; 298-302 | Main-vault aggregate cap reads totalAssets including direct deposits | CONFIRMED/covered | Low | Direct Yearn deposits allowed | Tranche ingress capacity exhausted |
| INV-002 | TrancheController.sol:188-203; 447-455 | Empty tranche can receive/realize value before first depositor mints | CONFIRMED/covered | High | Registered zero-supply tranche with pending/realized assets | First depositor captures stranded value |
| INV-012/013 | TrancheController reserve paths | Reserve assumptions depend on external ERC4626 and main-vault lifecycle | CONFIRMED in DEPTH-STATE-4 | Medium | Reserve/main-vault liveness mismatch | Loss support unavailable |

## Return

DONE: 5 depth findings for state trace (5 confirmed, 0 refined, 0 refuted, 0 contested)
