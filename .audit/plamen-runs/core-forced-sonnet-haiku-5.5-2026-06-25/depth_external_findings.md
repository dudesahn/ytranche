# Phase 4b Depth External Findings

Agent: depth-external
Project: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Mode: core
Network/MCP: unavailable. `[MCP: TIMEOUT]` RAG validation and live Yearn/production reserve checks were not attempted; this pass used local code and scratchpad artifacts only.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - `.scratchpad/caller_map.md` was absent; direct source tracing used `TrancheStrategy._deployFunds/_freeFunds`, Yearn hook surfaces, and keeper paths instead.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - `.scratchpad/callee_map.md` was absent; direct source tracing used local callees in `TrancheController`, `Hook`, `TrancheStrategy`, `LockedTrancheStrategy`, and `VaultV3WithdrawLimit`.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - `.scratchpad/state_write_map.md` was absent; fallback used `.scratchpad/semantic_invariants.md`, source reads, and the alternate `.scratchpad/slither/state_write_map.md` location only as context, not as the mandated artifact.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - `.scratchpad/function_summary.md` was absent; fallback used `.scratchpad/function_list.md`, source reads, and the alternate `.scratchpad/slither/function_summary.md` location only as context, not as the mandated artifact.

## Investigated Cards

Coverage: 8/8 finding cards.

| Card | Status | External-domain result |
|---|---|---|
| INV-002 | ADDRESSED | Confirmed by inventory; external pass found no additional external-call primitive beyond settle/report ordering already captured. |
| INV-003 | ADDRESSED | Partial; reserve-share transfer grief remains preconditioned on governance not batching sweep plus rotation atomically. |
| INV-004 | ADDRESSED | Confirmed and refined below as DEPTH-EXTERNAL-1. |
| INV-007 | ADDRESSED | Confirmed by inventory; same settle/report timing root as INV-002, cap-specific impact. |
| INV-008 | ADDRESSED | Partial/Low; active bucket reinterpretation is real but trusted-management policy drift, not an external exploit. |
| INV-010 | ADDRESSED | Partial/Low; existing cooldown timestamp policy is explicitly one-bucket fixed-term behavior. |
| INV-014 | ADDRESSED | Event/accounting observability only; no extra external transfer exploit found. |
| INV-015 | ADDRESSED | Informational integration precondition; local reserve under-delivery and Yearn shortfall paths account for measured receipts or revert. |

## Confirmed External Finding

### Finding [DEPTH-EXTERNAL-1]: Controller-receiver Yearn deposits bypass the main-vault depositor gate and enter settlement as untracked profit

**Severity**: Medium

**Location**: `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-330`, `src/TrancheController.sol:482-518`

**Refines**: INV-004 / TF-1

**Root Cause**: The Yearn main-vault deposit hook treats `_receiver == address(CONTROLLER)` as sufficient to bypass the closed/allow-list gate, but the controller later values all Yearn shares it holds through `VAULT.balanceOf(address(this))` without distinguishing tranche-routed shares from third-party receiver-targeted shares.

**Trace**:

1. A direct user calls the Yearn main vault deposit flow with `receiver = address(CONTROLLER)`.
2. The hook `available_deposit_limit(address _receiver)` only applies the closed/allow-list gate when `_receiver != address(CONTROLLER)`; therefore a controller receiver bypasses `open == false` and `allowed[_receiver] == false` at `Hook.sol:202-208`.
3. The post-deposit path does not recognize this as a reserve draw unless `msg.sender == VAULT`, `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and `reserveDepositInProgress()` is true. For a third-party sender, it falls through and consumes `depositRateLimit[msg.sender]`, which is the main-vault bucket when called by the Yearn vault at `Hook.sol:235-243`.
4. The controller has no explicit principal ledger for Yearn shares. `vaultAssets()` is `VAULT.convertToAssets(VAULT.balanceOf(address(this)))` at `TrancheController.sol:328-330`.
5. On `settle()`, the donated/controller-targeted shares increase `vaultAssets()` against `totalClaim`; any positive `pnl` enters the profit branch, can clear `frozen`, and adds `pendingExcess` by configured shares at `TrancheController.sol:497-514`.

**Depth Evidence**:

- `[TRACE:VAULT.deposit(attackerAssets, CONTROLLER) -> Hook.available_deposit_limit(receiver=CONTROLLER) -> closed gate skipped at Hook.sol:202-208 -> vault shares credited to controller -> vaultAssets() increases at TrancheController.sol:328-330 -> settle() profit branch at TrancheController.sol:497-514]`
- `[BOUNDARY:open=false, allowed[attacker]=false, receiver=CONTROLLER -> deposit limit is _vaultDepositLimit(address(VAULT)), not 0; receiver!=CONTROLLER boundary flips result to 0 when closed and not allowlisted]`
- `[BOUNDARY:excessShareBps=0 -> donation remains unallocated and resurfaces on later settlement; excessShareBps>0 -> pendingExcess increases; frozen=true with any positive pnl -> frozen=false at TrancheController.sol:505-507]`
- `[VARIATION:reserveDepositInProgress=false for third-party direct deposit -> rate bucket consumed; reserveDepositInProgress=true and sender=CONTROLLER -> reserve draw exempt at Hook.sol:235-240]`

**Impact**: The attacker must donate real assets or transferable Yearn shares, so this is not a direct theft path. The material impact is policy and accounting control bypass: a non-allowlisted depositor can target the controller while the main vault is closed, consume the main-vault ingress bucket, inject untracked profit into the tranche waterfall, and dust-unfreeze loss-hit tranches through the positive-PnL branch. That can restart target accrual and alter pending-excess distribution without a tranche deposit, management unfreeze, or keeper `settleAndReport` discipline.

**Exploitability**: Medium. Preconditions are that the Yearn main vault uses this hook, direct main-vault deposits are otherwise gated, and the main-vault aggregate/rate bucket has room. Economic profit to the attacker is not direct, but grief/control impact is reachable by an untrusted depositor and can be amplified by timing around frozen tranches or settlement/report gaps.

**Recommended Fix**: In `available_deposit_limit`, do not exempt controller receivers solely by receiver. Require the Yearn hook arguments to distinguish controller-routed deposits by sender as well, or reject direct deposits whose receiver is the controller unless `reserveDepositInProgress` is true or sender is the controller. If donations are intentionally supported, track them separately and do not let them clear `frozen` or enter pending-excess allocation automatically.

## Semantic Proof Checks

### DEPTH-EXTERNAL-1 / INV-004

Intended invariant challenged: only controller-routed tranche deposits and reserve draws should create controller-held main-vault shares that affect tranche settlement, while direct main-vault deposit gating should prevent non-allowed third parties from entering the controller accounting path.

Reachable write paths tested:

- `TrancheStrategy._deployFunds()` calls `CONTROLLER.depositFromTranche(_amount)`; controller accrues the registered tranche, increments `baselineAssets`, pulls assets from the tranche, then deposits into Yearn at `TrancheController.sol:391-401`.
- `_drawReserveToMain()` sets `reserveDepositInProgress = true`, deposits received reserve assets into Yearn, then clears the flag at `TrancheController.sol:581-584`.
- A direct Yearn `deposit(assets, CONTROLLER)` is outside controller code but is admitted by `Hook.available_deposit_limit` because the gate keys on receiver, and the resulting Yearn shares are read by `vaultAssets()`.

Read-site expectation check:

- `vaultAssets()` reads all controller-held Yearn shares at `TrancheController.sol:328-330` and is trusted by `backingAssets`, `totalClaims` comparison in `settle`, and `trancheCoverage`.
- `settle()` expects positive `vaultAssets() - totalClaim` to be economic system profit at `TrancheController.sol:494-514`.
- Writer semantics diverge from reader expectation for direct controller-receiver deposits: the writer is an external depositor, not a registered tranche or reserve draw, but the reader has no provenance check and treats the balance as waterfall profit.

Branch/formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition checked |
|---|---|---|---|
| `_receiver == CONTROLLER && reserveDepositInProgress == true` in `available_deposit_limit` | return `type(uint256).max` | reserve draw with `received > 0` | Intended bypass for reserve settlement; flag is set and reset around `VAULT.deposit`. |
| `_receiver == CONTROLLER && reserveDepositInProgress == false` | skip closed/allow-list gate and return `_vaultDepositLimit(address(VAULT))` | attacker receiver is controller, `open=false`, `allowed[attacker]=false` | Gate bypass persists; this is the failing boundary. |
| `_receiver != CONTROLLER && open=false && !allowed[_receiver]` | return `0` | ordinary non-allowed depositor | Gate works for non-controller receivers. |
| `post_deposit` reserve exemption requires `_sender == CONTROLLER` and flag true | return without consuming bucket | reserve draw | Intended no-consumption path. |
| third-party direct deposit with `_sender != CONTROLLER` | `_consume(depositRateLimit[msg.sender], _assets)` | `msg.sender == VAULT` in Yearn hook | Consumes main-vault bucket but still admits shares. |
| `pnl > 0` in `settle` | clear `frozen`, add `excess * bps / 10000` to `pendingExcess` | dust positive pnl; bps 0 and bps > 0 | Dust can clear frozen; bps controls allocation but not unfreeze side effect. |

Intent evidence: Comments at `Hook.sol:202-203` say the controller is admitted because "Tranche-routed deposits" are already gated at the tranche level. Comments at `TrancheController.sol:30-33` and `TrancheController.sol:464-480` show settlement profit is meant to be system profit recorded as pending excess, not arbitrary direct receiver-targeted deposits. This supports the finding rather than refuting it.

### INV-015 Reserve ERC4626 Behavior

Intended invariant challenged: reserve shares should provide same-asset, synchronous first-loss support during settlement without letting under-delivery create silent accounting gain.

Read-site expectation check: `reserveAssets()` reads `reserveVault.convertToAssets(balanceOf(controller))` at `TrancheController.sol:338-342`; `settle()` sizes reserve support as `min(loss, reserveAssets())` at `TrancheController.sol:523-528`; `_drawReserveToMain()` measures actual received underlying by balance delta at `TrancheController.sol:577-579`.

Branch/formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition checked |
|---|---|---|---|
| `reserveVault == address(0)` | `reserveAssets() = 0` | no reserve configured | Loss goes directly to reverse-priority tranches. |
| `fromReserve == 0` | skip draw | zero reserve, maxRedeem zero, or zero loss | No reserve flag writes; tranche loss branch still runs if loss remains. |
| `received > 0` in `_drawReserveToMain` | set flag, deposit received into Yearn, clear flag | partial or full redeem | Only actual received assets reduce loss. |
| `received < fromReserve` | `loss -= min(loss, drawn)` | fee/cap/rounding underdelivery | Remaining loss still reaches tranche waterfall; no silent forgiveness. |
| reserve `redeem` reverts | entire `settle()` reverts | paused/async reserve | Liveness/integration risk, not a local theft path. |

Intent evidence: `src/interfaces/IReserveVault.sol:5` says async/delayed redemption is not allowed; controller comments at `TrancheController.sol:569-572` explain share-exact redemption to avoid ERC4626 rounding reverts. Local code supports "non-reportable integration precondition" rather than a confirmed accounting exploit.

### Yearn V3 Withdraw-Limit Mirroring

Intended invariant challenged: hook-reported withdrawal capacity should not exceed what the controller/main vault can deliver under Yearn queue and max-loss semantics.

Read-site expectation check: `TrancheStrategy.availableWithdrawLimit()` returns `hook.withdrawCap(address(this))` at `TrancheStrategy.sol:148-158`; locked tranches additionally min this with cooled-share value at `LockedTrancheStrategy.sol:130-145`; `withdrawFromTranche()` then redeems from Yearn and measures received assets at `TrancheController.sol:430-436`.

Branch/formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition checked |
|---|---|---|---|
| vault paused | `VaultV3WithdrawLimit.maxWithdraw = 0` | paused true | Hook main-vault withdraw limit returns 0. |
| `maxAssets <= totalIdle` | return owner share assets | all idle | No queue reliance. |
| strategy inactive | `require(params.activation != 0)` | stale queue entry | Hook view reverts, exposing misconfiguration rather than over-quoting. |
| unrealized loss and `_maxLoss` exceeded | break loop | `_maxLoss=0`, lossy strategy | Capacity stops before unacceptable-loss strategy. |
| mirror overquotes due external Yearn version drift | execution path still redeems and TokenizedStrategy max-loss checks actual underdelivery | deployed Yearn differs from local mirror | Residual integration risk; no local proof of theft without production divergence. |

Intent evidence gap: live Yearn implementation and production queue semantics were not checked due MCP/network unavailability. Local vendored code and tests indicate the library is intended to mirror Yearn V3; classify residual risk as non-reportable integration dependency.

### Hook Bucket Keying

Intended invariant challenged: configured buckets should be consumed by the same address used as hook caller for tranche and main-vault flows.

Read-site expectation check: `depositCap` and `withdrawCap` read buckets keyed by target tranche or `address(VAULT)` at `Hook.sol:176-189`; `post_deposit` and `post_withdraw` consume `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` at `Hook.sol:243` and `Hook.sol:258`. Tranche strategy hooks call `hook.post_*` directly, making `msg.sender` the tranche at `TrancheStrategy.sol:111-123`; Yearn main-vault hook calls make `msg.sender` the vault.

Branch/formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition checked |
|---|---|---|---|
| caller is registered tranche strategy | consume tranche bucket | tranche deposit/withdraw | Matches `depositCap(_tranche)` and `withdrawCap(_tranche)`. |
| caller is Yearn vault | consume `address(VAULT)` bucket | direct main-vault deposit/withdraw hook | Matches main-vault ingress/withdraw buckets. |
| arbitrary caller invokes `post_deposit` directly | consumes caller's own zero/default bucket and reverts unless configured | attacker direct call | Cannot consume another target's bucket. |
| `rateLimitWindow` changed mid-window | old `used/windowStart` reinterpreted | shorten/lengthen window | Confirmed Low policy drift under INV-008, not a new external exploit. |

Intent evidence: Design context states hook buckets are keyed by contract address and depend on expected `msg.sender`. Source comments at `Hook.sol:222-226` explicitly describe this model. No new reportable issue beyond INV-008/INV-004.

### Locked Cooldown Share Lifecycle

Intended invariant challenged: cooled shares should remain a subset of the owner's balance and should cap withdrawals only after maturity and before expiry.

Read-site expectation check: `availableWithdrawLimit` returns 0 before `cooldownEnd`, 0 after `windowEnd`, and otherwise min(base hook cap, converted cooled shares) at `LockedTrancheStrategy.sol:130-145`; `_preTransferHook` blocks transfer of active cooled shares at `LockedTrancheStrategy.sol:213-231`; `_postWithdrawHook` deletes or decrements the cooldown bucket after burns at `LockedTrancheStrategy.sol:196-210`.

Branch/formula matrix:

| Condition | Formula/effect | Boundary inputs | Expected postcondition checked |
|---|---|---|---|
| `cooldownDuration == 0` or strategy shutdown | return base hook cap | disabled/shutdown | Cooldown intentionally bypassed. |
| `shares == 0` | withdraw limit 0 | no record | No phantom withdraw capacity. |
| `block.timestamp < cooldownEnd` | withdraw limit 0 | just before maturity | No early exit. |
| `block.timestamp == cooldownEnd` | eligible | equality boundary | Mature at exact timestamp. |
| `block.timestamp > windowEnd` | withdraw limit 0 | expired | Stale record remains but cannot withdraw. |
| `_shares >= cooldown.shares` after burn | delete record | full consume or over-burn | No retained capacity. |
| `_shares < cooldown.shares` | subtract burned shares | partial redeem | Remaining cooled shares persist. |

Intent evidence: Contract-level comments at `LockedTrancheStrategy.sol:17-30` explicitly document overwrite, maturity, expiry, cancel, and fixed cooldown/window terms. Existing stale-policy candidates remain Low/non-reportable in this external pass.

## Callback / Selective Revert Analysis

No ERC721, ERC1155, ERC777, ERC1363, flash-loan callback, Uniswap V4 hook, native ETH low-level transfer, or arbitrary low-level `.call`/`delegatecall` patterns were found in scoped production source. External execution transfers are ERC20/ERC4626/Yearn calls:

- `ASSET.safeTransferFrom` and `ASSET.safeTransfer` in controller deposit/withdraw/reserve paths.
- `VAULT.deposit` and `VAULT.redeem` in controller deposit, withdraw, and reserve draw paths.
- `reserveVault.deposit`, `reserveVault.redeem`, and reserve-share `safeTransfer`.

Selective-revert outcome: value-bearing state can be written before external vault calls, but Solidity transaction atomicity reverts the local writes if the external call reverts. The material risk is not retrying randomized outcomes; it is external liveness/semantic drift and the controller-receiver deposit admission described in DEPTH-EXTERNAL-1.

`[TRACE:depositFromTranche -> baselineAssets += amount -> ASSET.safeTransferFrom/VAULT.deposit -> external revert resets=YES -> retry=NO value-randomness]`

`[TRACE:_drawReserveToMain -> reserveDepositInProgress=true only after reserve redeem -> VAULT.deposit -> external revert resets=YES -> retry=NO value-randomness]`

## Non-Reportable / Absorbed Candidates

- INV-003 reserve migration dust grief: confirmed as partial and preconditioned. The zero-balance guard at `TrancheController.sol:224-225` can be griefed by unsolicited old reserve shares, but governance can atomically sweep and rotate. Keep as inventory partial, not a new external finding.
- INV-007 pending excess excluded from tranche caps: confirmed in inventory. This is a settle/report accounting-cap issue, not a separate external-interaction primitive beyond DEPTH-EXTERNAL-1.
- INV-008 rate window reinterpretation: real Low policy drift. Trusted-management setter and no direct bypass beyond configured retroactive policy effect; no new external finding.
- INV-010 cooldown stale duration/window: real Low policy drift. The comments document fixed per-record terms; no new external finding.
- INV-014 reserve draw event mismatch: observability only. `_drawReserveToMain` uses measured balance deltas; no token movement exploit found.
- INV-015 external preconditions: reserve and Yearn behavior remain deployment constraints. Under-delivery is measured or reverts; live production semantics were unavailable, recorded as `[MCP: TIMEOUT]`.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| DEPTH-EXTERNAL-1 | `Hook.sol:196-208`; `TrancheController.sol:328-330,497-514` | Controller receiver bypasses direct-deposit gate while controller share balance is settlement backing | CONFIRMED | Medium | Yearn main vault wired to Hook; bucket headroom; third-party can deposit with receiver controller | Untracked Yearn shares become settlement profit, consume bucket, may unfreeze tranches |
| INV-003 | `TrancheController.sol:220-227,280-288` | Reserve rotation requires old reserve share balance zero | PARTIAL | Medium | Attacker can source old reserve shares and interleave with non-atomic governance | Rotation delayed until swept again |
| INV-007 | `Hook.sol:176-180,298-302`; `TrancheController.sol:322-357` | Deposit cap reads live assets but pending excess is a claim outside live NAV until report | CONFIRMED | Medium | Profitable settle before tranche report | Aggregate cap can be exceeded after report |
| INV-008 | `Hook.sol:125-129,267-285` | Global window update reinterprets active buckets | PARTIAL | Low | Trusted management changes window mid-bucket | Early refill or extended exhaustion |
| INV-010 | `LockedTrancheStrategy.sol:107-118,156-169` | Cooldown records store absolute timestamps | PARTIAL | Low | Trusted management changes cooldown/window after record creation | Existing records keep old terms |
| INV-015 | `TrancheController.sol:220-227,574-585`; `VaultV3WithdrawLimit.sol:17-70` | Generic external reserve/Yearn behavior is a deployment precondition | INFO | Informational | Nonstandard reserve or Yearn semantic/version drift | Liveness/quote mismatch; no local exploit proven |

## Coverage Gaps

- Production Yearn V3 vault and strategy implementation parity could not be validated without network/MCP. `[MCP: TIMEOUT]`
- Production reserve-vault behavior could not be validated for async, fee-on-withdraw, pause, or preview/redeem divergence. `[MCP: TIMEOUT]`
- The mandated graph artifacts were absent at the exact required root paths, so direct source tracing substituted for caller/callee/write-site maps.

DONE: 1 new/refined external finding, 0 new combinations, 3 residual coverage gaps, 0 REFUTED updates
