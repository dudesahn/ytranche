# External Interaction Depth Findings

Mode: core
Language: evm
Network/MCP: unavailable. [MCP: TIMEOUT] No MCP/RAG, curl, wget, or HTTP was used; analysis is direct code review.

Coverage: 9/9 finding cards.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: caller_map.md]` - consumed; relevant calls/callers used:
  `TrancheController._drawReserveToMain`, `depositFromTranche`, `withdrawFromTranche`, `TrancheStrategy` hook calls, `Hook` bucket calls, `Keeper.settleAndReport`, and `VaultV3WithdrawLimit.maxWithdraw`.
- `[GRAPH-ARTIFACT: callee_map.md]` - consumed; relevant callees used:
  reserve ERC4626 `previewWithdraw/maxRedeem/redeem`, main Yearn `deposit/redeem/maxRedeem/convertToAssets`, `IHook.post_*`, `IHook.*Cap`, and inherited strategy `report`.
- `[GRAPH-ARTIFACT: state_write_map.md]` - consumed; relevant state writes used:
  `reserveVault`, `reserveDepositInProgress`, tranche `baselineAssets/pendingExcess/frozen`, hook limit buckets, tranche `hook`, and cooldown records.
- `[GRAPH-ARTIFACT: function_summary.md]` - consumed; relevant functions used:
  externally callable controller settlement/routing functions, `Hook` cap and post-hook functions, `LockedTrancheStrategy` cooldown functions, `Keeper.settleAndReport`, and reserve/withdraw-limit helpers.

## Live Finding EXT-001: Atomic settle-and-report helper can revert all settlement on a single tranche report health-check failure

Severity: Medium
Location: `src/periphery/Keeper.sol:19-26`, `src/TrancheStrategy.sol:101-106`, `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:138-168`, `src/test/utils/Setup.sol:256-270`, `src/TrancheFactory.sol:97-100`

Root Cause: `Keeper.settleAndReport()` calls `CONTROLLER.settle()` and then every tranche `report()` in one atomic transaction, but tranche reports inherit `BaseHealthCheck` and can revert after settlement-dependent asset changes; the helper does not disable health checks, catch failures, or allow partial settlement progress.

Depth techniques:
- [BOUNDARY: inherited Yearn strategy report boundary] The controller's local settlement result crosses into each external tranche strategy's inherited `report()` implementation. That report is gated by Yearn `onlyKeepers` and by `BaseHealthCheck`.
- [TRACE: settle -> report revert -> rollback] A later tranche report revert unwinds the prior controller `settle()` because all calls are in one transaction.
- [REGRESS: test/helper divergence] Test helper `_reportTranches()` explicitly disables health checks before reports, while production `Keeper.settleAndReport()` does not.

Concrete exploitation / loss trace:
1. Tranches have nonzero shares and the main vault experiences material PnL that requires `settle()` to update `pendingExcess`, `baselineAssets`, or `frozen`.
2. Keeper calls the intended batch helper `Keeper.settleAndReport()`.
3. `CONTROLLER.settle()` computes and writes the waterfall state.
4. The helper then calls `report()` on each tranche. `TrancheStrategy._harvestAndReport()` calls `CONTROLLER.realizeExcess()` and returns controller `liveAssets()`.
5. Inherited `BaseHealthCheck.harvestAndReport()` checks the returned total assets against limits and can revert with `healthCheck`. The code defaults loss limit to zero and only tests manually widen or disable limits before reporting.
6. The revert rolls back the whole transaction, including the earlier `settle()`. Loss recognition, reserve draw, frozen flags, and pending excess realization do not land.
7. If operations rely on the helper as the keeper surface, settlement can remain stale until management separately disables health checks or calls lower-level functions in the correct sequence. During that delay, stale coverage and stale withdrawal limits can continue to influence user exits.

Impact: Settlement/report ordering becomes a liveness dependency on every registered tranche report. A single misconfigured, health-check-reverting, or keeper-misaligned tranche can prevent helper-based waterfall settlement for all tranches, delaying loss recognition and reserve usage during stress.

Notes:
- The controller's standalone `settle()` is not itself broken. The issue is the production helper's atomic coupling and missing health-check handling.
- Operational implication checked: `design_context.md` states keeper ordering matters and that reports may lag after settlement. This finding adds that the bundled helper can make settlement fail entirely, not merely lag.

## Live Finding EXT-002: Reserve backstop accounting relies on unenforced synchronous ERC4626 redeemability and main-vault deposit liveness

Severity: Medium
Location: `src/interfaces/IReserveVault.sol:4-13`, `src/TrancheController.sol:220-227`, `src/TrancheController.sol:338-346`, `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`, `src/Hook.sol:196-240`

Root Cause: The reserve interface and design require same-asset, synchronously redeemable ERC4626 behavior, but `setReserveVault()` only checks `asset()`. During loss settlement `_drawReserveToMain()` must redeem reserve shares and then deposit the received assets into the main Yearn vault, so reserve support also depends on the main vault accepting deposits and matching the hook bypass tuple.

Depth techniques:
- [BOUNDARY: reserve ERC4626 and main Yearn vault] The loss waterfall crosses two external contracts after computing a value-bearing outcome: reserve `redeem()` and main vault `deposit()`.
- [VARIATION: reserve maxRedeem/previewWithdraw/deposit liveness] Tested conceptually across full redeem, partial redeem, zero maxRedeem, fee/throttle/cooldown reserve, paused main vault, shutdown main vault, and hook caller identity drift.
- [TRACE: negative PnL -> reserveAssets view -> draw -> external liveness failure] Trace reaches either inflated coverage views, partial reserve draw, or full settlement revert.

Concrete exploitation / loss trace:
1. Governance installs a same-asset ERC4626 reserve that reports positive `convertToAssets(balanceOf(controller))`, but has cooldowns, fees, throttles, low `maxRedeem`, or liveness constraints not visible from `asset()`.
2. `trancheCoverage()` and `backingAssets()` count the reported reserve value as backing.
3. Main vault PnL turns negative and keeper calls `settle()`.
4. The controller computes `fromReserve = min(loss, reserveAssets())`, but `_drawReserveToMain()` can redeem only `min(maxRedeem, previewWithdraw(fromReserve))` shares and may receive less than the reported reserve value.
5. If the reserve returns less, downstream tranche baselines are written down earlier than coverage views implied. If reserve `redeem()` or the subsequent main-vault `deposit()` reverts, settlement cannot progress.
6. In a main-vault pause/shutdown incident, the reserve can be redeemable yet unusable because the bridge always redeposits into the main vault before reducing the loss.

Impact: Reserve-backed solvency can be overstated and loss settlement can stall exactly when reserve support is needed. This creates measurable downstream tranche loss or delayed loss recognition despite positive reserve accounting.

Notes:
- This absorbs and deepens inventory cards `INV-012` and `INV-013`.
- Intent evidence exists for the stricter invariant: `IReserveVault` says async/delayed redemption is not allowed, and README says the reserve must be same-asset ERC4626 and is a settlement backstop. The enforcement gap is that only same-asset identity is checked.

## Callback And External-Call Analysis

- `depositFromTranche`: writes tranche baseline before `ASSET.safeTransferFrom` and `VAULT.deposit`. ERC777/ERC1363 or malicious token callbacks would revert atomically if they fail; there is no committed half-state. Reentrancy into controller accounting is limited by `onlyTranche`, but a registered tranche is a semi-trusted boundary. No new live finding beyond dependency trust assumptions.
- `withdrawFromTranche`: debits baseline before `VAULT.redeem` and transfers only measured received assets back to the tranche. This is intentional per README and tests: redemption losses are borne by the withdrawing tranche/user, not the reserve. Selective vault revert unwinds the debit; partial delivery is accepted by design and covered by existing liquidity/coverage findings.
- `_drawReserveToMain`: computes reserve support, calls reserve `redeem`, then sets `reserveDepositInProgress` only around the main-vault `deposit`. The sentinel lines up with `Hook.available_deposit_limit` and `Hook.post_deposit` for the expected Yearn caller tuple, but any reserve/main-vault/hook liveness failure reverts or reduces settlement support. This is live in EXT-002.
- `Hook.post_deposit/post_withdraw`: unauthenticated by design and keyed by `msg.sender`. Boundary substitution with arbitrary callers only lets a caller consume its own bucket; it cannot consume another tranche's or the main vault's bucket. No new finding because comments and call sites consistently document caller-keying.
- `Keeper.settleAndReport`: performs external strategy reports after settlement. A later report revert rolls back settlement. This is live in EXT-001.

## Semantic Proof Checks

### EXT-001 - Keeper helper atomicity and report health checks

Intended invariant: `settleAndReport()` should settle the controller first, then realize pending excess through each tranche report without making the settlement itself dependent on every report's inherited health-check success.

Read-site expectation: Controller settlement writes are read by `TrancheStrategy._harvestAndReport()` through `CONTROLLER.realizeExcess()` and `CONTROLLER.liveAssets(address(this))`. Tokenized Strategy then reads that returned total assets as the new report value and applies health-check limits.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `settle()` succeeds, all reports pass | `pendingExcess -> baselineAssets`, Tokenized Strategy totalAssets updates | small PnL within health limits | settlement and reports land |
| `settle()` succeeds, one report reverts `healthCheck` | whole transaction reverts | large profit/loss, default or tight health limits | no settlement state persists |
| tranche `report()` caller is not Yearn keeper/management | `onlyKeepers` reverts | Keeper helper not set as tranche keeper | no settlement state persists |
| management pre-disables health check | `setDoHealthCheck(false)` bypasses one report and resets to true | operational pre-step | settlement/report can land |

Intent evidence / gap: Tests explicitly disable health checks before reporting settlement swings in `_reportTranches()`, proving expected settlement-driven report values may exceed normal health limits. Production `Keeper.settleAndReport()` lacks equivalent handling. No intent evidence was found that helper-level settlement rollback is desired.

### EXT-002 - Reserve synchronous redeemability and bridge deposit liveness

Intended invariant: `reserveAssets()` should represent reserve value that can be synchronously drawn into the main vault during loss settlement.

Read-site expectation: `backingAssets()` and `trancheCoverage()` consume `reserveAssets()` as backing. `settle()` consumes `reserveAssets()` to decide how much loss the reserve should absorb before tranche write-downs.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| no reserve vault | `reserveAssets() = 0`; no draw | `reserveVault == address(0)` | loss goes directly to tranches |
| full synchronous reserve | `sharesToRedeem = previewWithdraw(loss)` and received approximately loss | standard ERC4626, sufficient liquidity | reserve absorbs first |
| partial reserve liquidity | `sharesToRedeem = maxRedeem < previewWithdraw(loss)` | reserve throttle/cooldown | only actual received assets reduce loss |
| reserve redeem reverts | `_drawReserveToMain` reverts | async/delayed reserve, paused reserve | settlement reverts |
| main vault deposit reverts | `VAULT.deposit(received)` reverts | paused/shutdown main vault or hook mismatch | settlement reverts after rollback |
| hook bypass tuple matches | `reserveDepositInProgress == true`, sender/receiver controller | Yearn deposit hook calls as expected | no deposit cap/rate consumption |

Intent evidence / gap: Interface comments prohibit async/delayed reserve redemption and design context describes reserve as a settlement backstop. Enforcement checks only same `asset()` and old reserve emptiness, leaving an unresolved boundary gap for redeemability and main-vault liveness.

### Hook bucket keying candidate

Intended invariant: tranche user flows consume buckets keyed by tranche address; direct main-vault flows consume the main-vault bucket; reserve bridge deposits bypass main-vault deposit buckets only during the controller sentinel window.

Read-site expectation: `depositCap(address(this))` and `withdrawCap(address(this))` are read by tranche strategies before user flows. `available_deposit_limit`, `available_withdraw_limit`, `post_deposit`, and `post_withdraw` are read/called by the Yearn main vault.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| tranche deposit post-hook | `_consume(depositRateLimit[msg.sender], assets)` | `msg.sender == tranche` | tranche bucket consumed |
| main-vault direct deposit | `_consume(depositRateLimit[msg.sender], assets)` | `msg.sender == VAULT` | main-vault bucket consumed |
| reserve bridge deposit | return before `_consume` | `msg.sender == VAULT`, sender/receiver controller, sentinel true | no bucket consumed |
| arbitrary external caller | consumes own bucket or reverts | `msg.sender == attacker` | cannot consume another bucket |

Intent evidence: `Hook` comments repeatedly state bucket keying by `msg.sender`; `TrancheStrategy` calls hook post-functions from the tranche contract; reserve bypass tests cover deposit-limit and rate-limit bypass. No new live finding in this pass.

### Cooldown lifecycle candidate

Intended invariant: cooled shares stay economically active, are withdrawable only during the window, and are transfer-blocked while a cooldown record reserves them.

Read-site expectation: `availableWithdrawLimit(owner)` reads `cooldowns[owner]` and converts stored shares to current assets; `_preTransferHook` reads the same stored shares against live balance.

Branch-formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| cooldown disabled or strategy shutdown | return base hook limit | `cooldownDuration == 0` or shutdown | no cooldown gate |
| before maturity | return 0 | `block.timestamp < cooldownEnd` | cannot withdraw |
| inside window | `min(hook cap, convertToAssets(cooled shares))` | current PPS and hook cap | can withdraw cooled value |
| after expiry | return 0 | `block.timestamp > windowEnd` | cannot withdraw without restart |
| transfer with active record | require transfer amount <= non-cooled shares | stored shares vs live balance | cooled shares blocked |

Intent evidence: README and tests state cooldown records can be overwritten, remain economically active, and expire after the withdrawal window. Existing `INV-015` remains valid as low-severity stale transfer friction; no new Medium+ external finding was produced.

## Combination Discovery

- Reserve bridge plus main-vault emergency state: confirmed as EXT-002. Reserve redemption alone is insufficient because the bridge must redeposit into a vault that may be paused or shut down.
- Settlement plus inherited report health checks: confirmed as EXT-001. The production helper can roll back settlement due to a later tranche report health-check failure.
- Hook caller-keying plus reserve sentinel: no new finding. Expected caller identities are documented and local callers align; remaining risk is dependency drift in Yearn hook semantics, already captured as an operational trust assumption.
- Cooldown plus external liquidity caps: no new Medium+ finding. Cooldown readiness is only a temporal/share gate and final exit remains bounded by hook and Yearn deliverability; existing low/informational cards cover stale/nominal UX risk.
- Direct main-vault deposits plus deposit limits: existing `INV-018` remains confirmed as Low. Open Yearn direct deposits can consume aggregate main-vault deposit headroom without increasing controller exposure, but this is availability impact rather than direct token loss.

## Second Opinion On Refuted Or Absorbed Domain Findings

- `INV-012` and `INV-013`: absorbed into EXT-002 with stronger boundary and branch evidence.
- `INV-017` and `INV-007`: not promoted. The design explicitly says reserve is not a redemption source and exit UX depends on Yearn liquidity, so nominal-vs-deliverable mismatch is real but primarily UX/integration risk unless paired with settlement liveness failure.
- `INV-015`: confirmed Low, not promoted. Tests document stale-after-window semantics; transfer friction after expiry is real but user can clear or restart the record.
- `INV-018`: confirmed Low, not promoted. Direct deposits can exhaust ingress capacity, but no user funds are lost and the effect is availability-oriented.
- `INV-003` and `INV-006`: authority-boundary issues remain confirmed, but this pass found no new external-interaction exploit path beyond the existing stale-governance/local-management findings.

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| EXT-001 | `Keeper.sol:19-26`; `BaseHealthCheck.sol:138-168` | Atomic helper makes controller settlement depend on every tranche report health-check succeeding | Confirmed | Medium | Operational configuration / inherited strategy report boundary | Settlement rollback and delayed loss/profit recognition |
| EXT-002 | `TrancheController.sol:220-227,523-529,574-585`; `IReserveVault.sol:4-13` | Reserve value is counted as backing without enforcing synchronous redeemability or main-vault redeposit liveness | Confirmed | Medium | External ERC4626 / Yearn vault liveness | Overstated coverage, partial reserve absorption, or settlement revert |
| INV-018 | `Hook.sol:176-180,298-302` | Main-vault aggregate deposit cap keys off total vault assets including third-party deposits | Confirmed existing | Low | Open direct main-vault deposit | Tranche ingress denial |
| INV-015 | `LockedTrancheStrategy.sol:137-145,213-231` | Expired cooldown record is not withdrawable but still transfer-blocks stored shares | Confirmed existing | Low | User misses withdrawal window | Transfer friction until cancel/restart |
| Hook bucket keying candidate | `Hook.sol:227-259`; `TrancheStrategy.sol:111-123` | Caller-keyed buckets depend on expected tranche/vault caller identity | No new live finding | Informational | Yearn/tranche hook call-path alignment | Dependency drift risk only |
| Withdraw deliverability candidate | `TrancheController.sol:413-436`; `Hook.sol:183-190` | Withdrawals use main-vault deliverability rather than tranche coverage or reserve backing | Existing coverage only | Informational | Yearn liquidity stress | UX/integration mismatch, not new exploit |
| Cooldown nominal value candidate | `LockedTrancheStrategy.sol:130-145` | Cooled shares convert to current asset value but still require hook/vault deliverability | Existing coverage only | Informational | Matured cooldown during stress | Nominal-readiness mismatch |
| Authority boundary candidate | `TrancheStrategy.sol:77-83`; `Authorizer.sol:75-127` | Tranche hook rotation uses immutable governance outside shared Authorizer handoff | Existing confirmed | High | Governance handoff | Stale governor retains hook power |
| Yearn withdraw-limit mirror candidate | `VaultV3WithdrawLimit.sol:17-70`; `Hook.sol:211-219` | Local queue/loss mirror must stay aligned with deployed Yearn semantics | Unresolved dependency risk | Informational | Upstream Yearn semantic drift | Hook cap mismatch |
