# Validation Sweep Findings

Mode: core
Language: evm
Network/MCP: unavailable. `[MCP: TIMEOUT]` recorded for methodology steps that would require MCP/RAG; this sweep used direct source and existing scratchpad artifacts only.

Inputs reviewed: `depth_token_flow_findings.md`, `depth_state_trace_findings.md`, `depth_edge_case_findings.md`, `depth_external_findings.md`, `findings_inventory.md`, `attack_surface.md`, `design_context.md`, `semantic_invariants.md`, graph fallback artifacts, and in-scope production Solidity. Graph artifacts were grep/parser fallbacks, so production source lines are authoritative.

## Live Findings

### [VS-001] Post-settlement deposits can capture pending excess that share pricing excludes

**Severity**: High  
**Verdict**: CONFIRMED  
**Consolidates**: DT-1, DEPTH-STATE-1, DEPTH-EDGE-1, INV-002, INV-004  
**Location**: `src/TrancheController.sol:322-356`, `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-514`, `src/TrancheStrategy.sol:97-106`

`settle()` records positive PnL into `pendingExcess` at `src/TrancheController.sol:511-514`, and that pending amount is counted in claim/coverage views at `src/TrancheController.sol:352-356`. The same value is explicitly excluded from live NAV at `src/TrancheController.sol:322-324`, and tranche share pricing reads only `CONTROLLER.liveAssets(address(this))` at `src/TrancheStrategy.sol:97-98`. A depositor entering after `settle()` and before `report()` therefore mints against stale NAV, then shares in the old profit once `realizeExcess()` moves it into baseline at `src/TrancheController.sol:447-457`.

Zero-supply tranches are the strongest boundary: registration initializes `baselineAssets` and `pendingExcess` to zero at `src/TrancheController.sol:195-203`, but later settlement/report can create realized assets while `totalSupply == 0`; the first depositor then receives the only shares against inherited baseline value. This is the same root cause as stale-NAV dilution, not a separate independent bug.

Precondition Type: TIMING / STATE  
Postcondition Type: BALANCE / STATE

### [VS-002] Excess-share changes and tranche insertion can retroactively redirect unsettled profit

**Severity**: Medium  
**Verdict**: CONFIRMED  
**Consolidates**: DEPTH-STATE-2, INV-009, C-EDGE-1  
**Location**: `src/TrancheController.sol:181-213`, `src/TrancheController.sol:244-252`, `src/TrancheController.sol:482-518`

`setTrancheTargetBps()` checkpoints old accrual before changing target rate at `src/TrancheController.sol:234-241`, but `setTrancheExcessShareBps()` overwrites the excess share without a settlement checkpoint at `src/TrancheController.sol:244-252`. `registerTrancheAt()` can insert a new tranche into priority order while preserving existing state at `src/TrancheController.sol:181-213`. The next `settle()` computes one aggregate `pnl` from current `vaultAssets()` and current tranche claims at `src/TrancheController.sol:482-495`, then allocates the whole positive excess using the then-current tranche list and `excessShareBps` at `src/TrancheController.sol:497-514`.

This is governance/operations scoped, but source supports the fairness risk: accumulated pre-change PnL is allocated under post-change parameters.

Precondition Type: GOVERNANCE / TIMING  
Postcondition Type: BALANCE / STATE

### [VS-003] Governance handoff does not rotate immutable tranche hook authority

**Severity**: High  
**Verdict**: CONFIRMED  
**Consolidates**: DEPTH-STATE-3, INV-003  
**Location**: `src/periphery/Authorizer.sol:75-78`, `src/periphery/Authorizer.sol:91-127`, `src/TrancheStrategy.sol:46-83`, `src/TrancheFactory.sol:50-85`

Authorizer-controlled gates treat the current `GOVERNANCE_ROLE` holder as superuser at `src/periphery/Authorizer.sol:75-78`, and the two-step handoff revokes the prior live governance holder at `src/periphery/Authorizer.sol:91-127`. Existing tranche strategies do not consult Authorizer for hook rotation: they store immutable `GOVERNANCE` at construction and require `msg.sender == GOVERNANCE` in `setHook()` at `src/TrancheStrategy.sol:46-83`. The factory passes its immutable `GOVERNANCE` into each deployed tranche at `src/TrancheFactory.sol:50-85`.

After an Authorizer governance handoff, old governance can still rotate hooks on existing tranches, while new Authorizer governance cannot unless it is also the tranche immutable governance address. Hook rotation controls deposit/withdraw caps and post-flow metering.

Precondition Type: GOVERNANCE HANDOFF / STALE KEY  
Postcondition Type: ACCESS / STATE

### [VS-004] Reserve backing value is counted without enforcing executable settlement deliverability

**Severity**: Medium  
**Verdict**: CONFIRMED  
**Consolidates**: DT-2, DEPTH-STATE-4, EXT-002, INV-012, INV-013  
**Location**: `src/TrancheController.sol:220-227`, `src/TrancheController.sol:338-346`, `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`

`setReserveVault()` only enforces same underlying asset and old reserve emptiness at `src/TrancheController.sol:220-227`. `reserveAssets()` values reserve shares with `convertToAssets(balanceOf(controller))` at `src/TrancheController.sol:338-346`, and `settle()` uses that value to size first-loss reserve support at `src/TrancheController.sol:523-529`. Actual support requires `_drawReserveToMain()` to redeem shares via `maxRedeem/previewWithdraw/redeem` and then deposit received assets into the main vault at `src/TrancheController.sol:574-585`.

If the reserve is throttled, paused, fee-bearing, async, or has `maxRedeem == 0`, reserve accounting can overstate usable support. If the main vault rejects deposits during an incident, settlement can revert even after reserve redemption would otherwise be possible.

Precondition Type: EXTERNAL / STATE  
Postcondition Type: BALANCE / STATE / LIVENESS

### [VS-005] Keeper `settleAndReport` can roll back settlement on one tranche report failure

**Severity**: Medium  
**Verdict**: CONFIRMED  
**Consolidates**: EXT-001  
**Location**: `src/periphery/Keeper.sol:19-28`, `src/TrancheStrategy.sol:101-106`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:93-97`, `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:138-168`

`Keeper.settleAndReport()` calls `CONTROLLER.settle()` and then loops through every tranche `report()` in one transaction at `src/periphery/Keeper.sol:19-28`. Tranche report realizes pending excess at `src/TrancheStrategy.sol:101-106`, but the inherited report path delegates through BaseHooks at `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:93-97`, then BaseHealthCheck can revert if the reported total assets fall outside configured bounds at `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:138-168`. The default loss limit is zero at `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:43-47`.

A single tranche report revert rolls back the earlier settlement because the helper is atomic. Test setup widens or disables health checks before reporting settlement swings at `src/test/utils/Setup.sol:191-204` and `src/test/utils/Setup.sol:256-270`, but the production helper does not.

Precondition Type: OPERATIONAL CONFIGURATION / INHERITED REPORT BOUNDARY  
Postcondition Type: STATE ROLLBACK / DELAYED RECOGNITION

### [VS-006] Expired cooldown records remain transfer locks until cleanup

**Severity**: Low  
**Verdict**: CONFIRMED  
**Consolidates**: DT-3, DEPTH-STATE-5, DEPTH-EDGE-2, INV-015  
**Location**: `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-176`, `src/LockedTrancheStrategy.sol:213-231`

`availableWithdrawLimit()` returns zero after `block.timestamp > cooldown.windowEnd` at `src/LockedTrancheStrategy.sol:130-145`, matching the comment that the user must restart after expiry at `src/LockedTrancheStrategy.sol:23-27`. `_preTransferHook()` ignores `cooldownEnd` and `windowEnd`; it blocks transfers based only on nonzero `cooldown.shares` and live balance at `src/LockedTrancheStrategy.sol:213-231`. Users can clear the stale lock through `cancelCooldown()` at `src/LockedTrancheStrategy.sol:172-176`, so this remains Low transfer-friction rather than direct value loss.

Precondition Type: TIMING / STATE  
Postcondition Type: STATE / AVAILABILITY

### [VS-007] Open direct main-vault deposits can consume tranche ingress headroom

**Severity**: Low  
**Verdict**: CONFIRMED  
**Consolidates**: DT-4, INV-018  
**Location**: `src/Hook.sol:176-180`, `src/Hook.sol:196-208`, `src/Hook.sol:298-302`

Tranche deposits are capped by the min of tranche headroom and main-vault headroom at `src/Hook.sol:176-180`. Direct main-vault deposits are allowed when `open` or `allowed[_receiver]` passes at `src/Hook.sol:196-208`. The shared main-vault headroom is computed from `IVault(address(VAULT)).totalAssets()` at `src/Hook.sol:298-302`, not controller-owned vault assets. Third-party deposits can therefore consume tranche ingress capacity without adding controller exposure.

Precondition Type: ACCESS / BALANCE  
Postcondition Type: BALANCE / AVAILABILITY

## SAFE / Consistency Review Rows

| Area | Verdict | Evidence | Notes |
|---|---|---|---|
| Controller accounting write-site completeness | SAFE | `baselineAssets` writes at `src/TrancheController.sol:397`, `426`, `455`, `548`, `601`; `pendingExcess` writes at `src/TrancheController.sol:513`, `542`, `454`; `lastAccrual` writes at `src/TrancheController.sol:200`, `261`, `603`; `frozen` writes at `src/TrancheController.sol:201`, `260`, `507`, `555`. | No missing write site found. Risks are semantic timing gaps already captured in VS-001/VS-002. |
| Target-rate accumulator checkpointing | SAFE | Target-rate update calls `_accrue(tranche)` before overwrite at `src/TrancheController.sol:234-241`; `_accrue` updates baseline and `lastAccrual` at `src/TrancheController.sol:600-603`; `_liveAssetsView` uses `baselineAssets`, rate, and elapsed time at `src/TrancheController.sol:592-597`. | Old target rate is checkpointed before rate changes. |
| Loss waterfall order | SAFE | Loss path draws reserve first at `src/TrancheController.sol:523-529`, then iterates reverse priority at `src/TrancheController.sol:534-559`, consuming pending before baseline at `src/TrancheController.sol:540-549`. | Order matches design context. Reserve deliverability remains VS-004. |
| Reserve hook sentinel branch alignment | SAFE | Controller sets `reserveDepositInProgress` only around main-vault reserve redeposit at `src/TrancheController.sol:581-584`; Hook bypasses deposit limit for controller receiver and active flag at `src/Hook.sol:196-199`; Hook skips bucket consumption for vault caller, controller sender/receiver, and active flag at `src/Hook.sol:235-240`. | Local branch predicates align. External Yearn hook caller semantics remain an assumption. |
| Hook caller-keyed buckets | SAFE | Comments and code key buckets by `msg.sender` at `src/Hook.sol:222-243` and `src/Hook.sol:246-258`; tranche post-hooks call from the tranche contract at `src/TrancheStrategy.sol:111-123`. | No cross-bucket consumption path found under local call graph. |
| Rate-limit lazy rollover | SAFE | `_rateLimitAvailable` virtually resets expired `used` at `src/Hook.sol:267-273`; `_consume` resets storage on use after rollover at `src/Hook.sol:277-284`; setters only change limits/window at `src/Hook.sol:125-147`. | Semantics are lazy but internally consistent; no independent exploit path found. |
| Event coverage for balance-affecting controller writes | MIXED | Events exist for registration, tranche parameter changes, reserve funding/sweep, settlement, realized excess, frozen state, and tranche loss at `src/TrancheController.sol:42-53`, emitted at `src/TrancheController.sol:213`, `229`, `241`, `252`, `263`, `277`, `288`, `457`, `556-562`. | Observability gaps in INV-001/011/014 are valid informational/operational issues, but not promoted to live exploit findings in this sweep. |
| Cooldown write-site completeness | SAFE | Config writes at `src/LockedTrancheStrategy.sol:107-119`; user record write/delete at `src/LockedTrancheStrategy.sol:156-176`; partial/full consumption at `src/LockedTrancheStrategy.sol:196-210`. | No missing write site found. Expiry mismatch is VS-006. |
| Direct main-vault withdraw deliverability vs coverage | SAFE as designed | Hook withdraw cap uses controller vault deliverability at `src/Hook.sol:183-189`; controller withdrawal debits tranche baseline and transfers only received assets at `src/TrancheController.sol:413-436`; design context states reserve is settlement-only. | This validates INV-007/017 as integration/UX warnings, not new live findings. |
| Factory fee-recipient configuration | CONSISTENT WITH INVENTORY | Factory stores `performanceFeeRecipient` at `src/TrancheFactory.sol:26-28` and updates it at `src/TrancheFactory.sol:89-95`, but `_configureStrategy()` only sets keeper, emergency admin, and pending management at `src/TrancheFactory.sol:97-100`. | INV-010 remains confirmed configuration risk; not re-expanded by depth agents, but source evidence is consistent. |

## Cross-Agent Consistency Notes

- DT-1, DEPTH-STATE-1, and DEPTH-EDGE-1 describe one accounting root cause: pending/realized value not priced for post-settle or first zero-supply entrants. The sweep keeps one High finding, VS-001.
- DT-2, DEPTH-STATE-4, EXT-002, INV-012, and INV-013 are one reserve deliverability class. The sweep keeps one Medium finding, VS-004.
- DT-3, DEPTH-STATE-5, DEPTH-EDGE-2, and INV-015 are the same cooldown expiry mismatch. The sweep keeps one Low finding, VS-006.
- DT-4 and INV-018 are the same direct-deposit ingress-cap availability issue. The sweep keeps one Low finding, VS-007.
- EXT-001 is independently source-supported and not duplicated by other depth agents. It is kept as VS-005.
- DEPTH-STATE-3 and INV-003 are source-supported and kept as VS-003. INV-006 is related authority-plane drift but not identical; it remains an inventory-confirmed access-control risk outside this sweep's primary live list.
- INV-001, INV-008, INV-011, INV-014, INV-016, INV-007, and INV-017 remain observability/integration/UX concerns. This sweep did not find additional source evidence to promote them beyond their inventory characterization.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| VS-001 | `TrancheController.sol:322-356,447-457,497-514`; `TrancheStrategy.sol:97-106` | Pending excess is a claim in settlement views but excluded from share pricing until report | CONFIRMED | High | TIMING / STATE | BALANCE / STATE |
| VS-002 | `TrancheController.sol:181-213,244-252,482-518` | Current tranche order/excess-share map allocates all accumulated unsettled PnL | CONFIRMED | Medium | GOVERNANCE / TIMING | BALANCE / STATE |
| VS-003 | `Authorizer.sol:75-127`; `TrancheStrategy.sol:46-83`; `TrancheFactory.sol:50-85` | Existing tranches use immutable governance for hook rotation outside Authorizer handoff | CONFIRMED | High | GOVERNANCE HANDOFF / STALE KEY | ACCESS / STATE |
| VS-004 | `TrancheController.sol:220-227,338-346,523-529,574-585` | Reserve value is counted as backing without enforcing synchronous redeem plus main-vault redeposit liveness | CONFIRMED | Medium | EXTERNAL / STATE | BALANCE / STATE / LIVENESS |
| VS-005 | `Keeper.sol:19-28`; `TrancheStrategy.sol:101-106`; `BaseHooks.sol:93-97`; `BaseHealthCheck.sol:138-168` | Atomic helper makes settlement depend on every tranche report health check succeeding | CONFIRMED | Medium | OPERATIONAL CONFIGURATION / INHERITED REPORT BOUNDARY | STATE ROLLBACK / DELAYED RECOGNITION |
| VS-006 | `LockedTrancheStrategy.sol:130-145,156-176,213-231` | Withdraw expiry predicate is not mirrored by transfer-lock predicate | CONFIRMED | Low | TIMING / STATE | STATE / AVAILABILITY |
| VS-007 | `Hook.sol:176-180,196-208,298-302` | Main-vault aggregate deposit cap reads total vault assets including third-party deposits | CONFIRMED | Low | ACCESS / BALANCE | BALANCE / AVAILABILITY |
| SAFE-001 | `TrancheController.sol:397,426,455,513,542,548,601-603` | Controller write sites were complete for baseline/pending/accrual fields | SAFE | Informational | N/A | N/A |
| SAFE-002 | `Hook.sol:196-199,235-240`; `TrancheController.sol:581-584` | Reserve bridge sentinel predicates align across controller and Hook local code | SAFE | Informational | N/A | N/A |
| SAFE-003 | `Hook.sol:222-258`; `TrancheStrategy.sol:111-123` | Hook bucket metering is consistently caller-keyed in local call paths | SAFE | Informational | N/A | N/A |
| SAFE-004 | `LockedTrancheStrategy.sol:107-119,156-176,196-210` | Cooldown record write sites are complete | SAFE | Informational | N/A | N/A |

Coverage: 18 inventory findings cross-checked; 7 live sweep findings retained; 4 SAFE rows included in chain summary plus additional consistency rows above.
