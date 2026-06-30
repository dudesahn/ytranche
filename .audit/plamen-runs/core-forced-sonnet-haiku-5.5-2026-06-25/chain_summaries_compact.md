# Chain Summaries (extracted by driver)

### Source: depth_edge_case_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413`, `src/TrancheController.sol:482` | Withdrawals debit caller baseline before the settlement waterfall observes loss | CONFIRMED existing | High | Reflected loss before keeper settlement; withdraw liquidity/caps | Junior claim removed before loss allocation |
| INV-002 | `src/TrancheController.sol:447`, `src/TrancheStrategy.sol:97`, `src/periphery/Keeper.sol:19` | Settled pending excess is claim-side but not share-pricing-side until report | CONFIRMED existing | High | Standalone/delayed settle-report window | Late/first depositor captures pre-existing pending excess |
| INV-003 | `src/TrancheController.sol:220`, `src/TrancheController.sol:284` | Reserve rotation requires exact zero old share balance | PARTIAL existing | Medium | Attacker has transferable old reserve shares and can interleave governance txs | Reserve migration reverts until swept |
| INV-004 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/TrancheController.sol:328` | Controller-receiver main-vault deposits are admitted without sender being controller | CONFIRMED existing | Medium | Third party deposits to main vault with receiver controller | Donation enters settlement as profit and can affect frozen flags/buckets |
| INV-005 | `src/TrancheController.sol:256`, `src/TrancheController.sol:593` | Manual unfreeze lacks coverage/profit recovery guard | CONFIRMED existing | Medium | Management unfreezes loss-hit tranche early | Unfunded target accrual resumes |
| INV-006 | `src/TrancheController.sol:245`, `src/TrancheController.sol:497`, `src/TrancheController.sol:352` | Unallocated positive PnL is not tracked as liability/surplus | CONFIRMED existing | Medium | Aggregate excess shares between 1 and 9999 | Repeated settlements reclassify remainder as fresh PnL |
| INV-007 | `src/Hook.sol:176`, `src/Hook.sol:298`, `src/TrancheController.sol:322` | Deposit cap uses live `totalAssets()` and excludes pending excess | CONFIRMED existing | Medium | Profitable settle before report with cap headroom | Tranche can exceed aggregate cap after report |
| INV-008 | `src/Hook.sol:125`, `src/Hook.sol:267` | Global window update reinterprets active buckets | PARTIAL existing | Low | Management changes window mid-bucket | Early refill or prolonged exhaustion |
| INV-009 | `src/LockedTrancheStrategy.sol:196` | Cooldown post-withdraw mutations are not evented | CONFIRMED existing | Low | Partial/full cooled withdrawal | Off-chain cooldown state stale |
| INV-010 | `src/LockedTrancheStrategy.sol:107`, `src/LockedTrancheStrategy.sol:156` | Cooldown terms are absolute snapshots | PARTIAL existing | Low | Management changes duration/window after user starts cooldown | Existing records keep old terms |
| INV-011 | `src/TrancheFactory.sol:89` | Factory future-deployment config setter emits no event | CONFIRMED existing | Low | Management changes defaults | Off-chain deployment monitors miss changes |
| INV-012 | `src/Hook.sol:222`, `src/Hook.sol:276` | Hook bucket consumption/reset is silent | CONFIRMED existing | Low | Deposits/withdrawals consume buckets | Off-chain limit views stale |
| INV-013 | `src/TrancheController.sol:497` | Profit-path unfreeze writes flag without unfreeze event | CONFIRMED existing | Low | Profit settlement after prior freeze | Off-chain frozen state stale |
| INV-014 | `src/TrancheController.sol:523`, `src/TrancheController.sol:574`, `src/TrancheController.sol:562` | Reserve draw is silent while settlement emits pre-draw PnL | CONFIRMED existing | Low | Loss settlement draws reserve | Off-chain reserve attribution incomplete |
| INV-015 | `src/TrancheController.sol:220`, `src/TrancheController.sol:574`, `src/Hook.sol:183` | Reserve/Yearn semantics are critical external preconditions | INFO existing | Informational | Nonstandard reserve/Yearn behavior | Liveness/compatibility risk, no local exploit proven |

---

### Source: depth_external_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| DEPTH-EXTERNAL-1 | `Hook.sol:196-208`; `TrancheController.sol:328-330,497-514` | Controller receiver bypasses direct-deposit gate while controller share balance is settlement backing | CONFIRMED | Medium | Yearn main vault wired to Hook; bucket headroom; third-party can deposit with receiver controller | Untracked Yearn shares become settlement profit, consume bucket, may unfreeze tranches |
| INV-003 | `TrancheController.sol:220-227,280-288` | Reserve rotation requires old reserve share balance zero | PARTIAL | Medium | Attacker can source old reserve shares and interleave with non-atomic governance | Rotation delayed until swept again |
| INV-007 | `Hook.sol:176-180,298-302`; `TrancheController.sol:322-357` | Deposit cap reads live assets but pending excess is a claim outside live NAV until report | CONFIRMED | Medium | Profitable settle before tranche report | Aggregate cap can be exceeded after report |
| INV-008 | `Hook.sol:125-129,267-285` | Global window update reinterprets active buckets | PARTIAL | Low | Trusted management changes window mid-bucket | Early refill or extended exhaustion |
| INV-010 | `LockedTrancheStrategy.sol:107-118,156-169` | Cooldown records store absolute timestamps | PARTIAL | Low | Trusted management changes cooldown/window after record creation | Existing records keep old terms |
| INV-015 | `TrancheController.sol:220-227,574-585`; `VaultV3WithdrawLimit.sol:17-70` | Generic external reserve/Yearn behavior is a deployment precondition | INFO | Informational | Nonstandard reserve or Yearn semantic/version drift | Liveness/quote mismatch; no local exploit proven |

---

### Source: depth_state_trace_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413-437,482-562` | Withdrawals debit baseline before unsettled waterfall losses are applied. | CONFIRMED existing | High | Keeper settlement delay; withdrawable junior baseline; vault liquidity | Junior exits face value; residual loss redistributed in later settlement |
| INV-002 | `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`, `src/periphery/Keeper.sol:19-29` | Pending excess is excluded from live share pricing until report. | CONFIRMED existing | High | Standalone settle/report gap; deposit before report | Late depositor shares in pre-existing settled profit |
| INV-003 | `src/TrancheController.sol:220-227,280-288` | Reserve rotation requires old reserve share balance zero across separate sweep/update steps. | PARTIAL existing | Medium | Attacker has old reserve shares; non-atomic governance rotation | Migration transaction can be repeatedly blocked |
| INV-004 | `src/Hook.sol:196-208,227-244`, `src/TrancheController.sol:328-346` | Controller receiver bypass permits direct main-vault deposit accounting as vault profit. | CONFIRMED existing | Medium | Direct vault deposits possible with receiver controller | Donation changes PnL/buckets/auto-unfreeze behavior |
| INV-005 | `src/TrancheController.sol:256-263` | Manual unfreeze lacks recovery/solvency condition. | CONFIRMED existing | Medium | Trusted management clears freeze after loss | Target accrual can resume before economic recovery |
| INV-006 | `src/TrancheController.sol:245-252,497-518,352-357` | Unallocated profit remainder is not tracked as liability/surplus. | CONFIRMED existing | Medium | Excess-share sum below 100%; repeated settlements | Remainder can be reclassified and allocated over time |
| INV-007 | `src/Hook.sol:176-180,298-302`, `src/TrancheController.sol:322-357` | Deposit caps read live totalAssets excluding pending excess. | CONFIRMED existing | Medium | Profitable settle before report | Aggregate cap can be exceeded after report realizes pending |
| INV-008 | `src/Hook.sol:125-129,267-285` | Global rateLimitWindow reinterprets existing bucket timestamps. | PARTIAL existing | Low | Management changes window during active bucket | Capacity opens early or remains constrained longer |
| INV-009 | `src/LockedTrancheStrategy.sol:196-210` | Cooldown consumption mutates records without lifecycle event. | CONFIRMED existing | Low | User withdraws cooled shares | Event-derived cooldown state becomes stale |
| INV-010 | `src/LockedTrancheStrategy.sol:107-118,156-169` | Existing cooldown records keep absolute old endpoints. | PARTIAL existing | Low | Management changes cooldown/window | Pending exits retain old policy |
| INV-011 | `src/TrancheFactory.sol:89-95` | Future deployment config changes emit no event. | CONFIRMED existing | Low | Factory management updates defaults | Monitors miss changed future deployment authorities |
| INV-012 | `src/Hook.sol:222-259,276-285` | Bucket consumption and reset are silent. | CONFIRMED existing | Low | Deposits/withdrawals consume rate limit | Event-derived headroom stale |
| INV-013 | `src/TrancheController.sol:497-515` | Profit-path auto-unfreeze clears flag without event. | CONFIRMED existing | Low | Frozen tranche plus profitable settle | Off-chain freeze status stale |
| INV-014 | `src/TrancheController.sol:523-529,574-585,562` | Reserve draw has no event while Settled emits pre-draw PnL. | CONFIRMED existing | Low | Loss settlement uses reserve | Off-chain accounting cannot attribute reserve support |
| INV-015 | `src/TrancheController.sol:220-227,574-585`, `src/Hook.sol:183-219` | Reserve/Yearn behavior is an external semantic precondition. | INFO existing | Informational | Nonstandard reserve or Yearn semantic drift | Integration/liveness risk, no local exploit confirmed |

---

### Source: depth_token_flow_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| INV-001 | `src/TrancheController.sol:413`, `src/TrancheController.sol:482` | Withdrawals debit tranche baseline before keeper settlement applies junior-first loss waterfall. | CONFIRMED existing | High | Keeper timing, unsettled loss, vault liquidity/caps | Junior exits reduce later loss-absorbing claim base |
| INV-002 | `src/TrancheController.sol:447`, `src/TrancheStrategy.sol:101`, `src/periphery/Keeper.sol:19` | `pendingExcess` is a settlement claim but not strategy NAV until report. | CONFIRMED existing | High | Standalone `settle()` before reports and deposit capacity | Settled profit redistributed to post-settle share minters |
| INV-003 | `src/TrancheController.sol:220`, `src/TrancheController.sol:284` | Old reserve-vault share balance must be zero but shares are transferable to controller. | PARTIAL existing | Medium | Attacker has old reserve shares and can interleave governance txs | Reserve rotation repeatedly fails |
| INV-004 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/TrancheController.sol:328` | Receiver-based controller bypass lets third-party main-vault shares enter controller accounting. | CONFIRMED existing | Medium | Main vault deposit with receiver = controller | Untracked donation becomes main-vault PnL / capacity consumption |
| INV-006 | `src/TrancheController.sol:501`, `src/TrancheController.sol:517` | Unallocated profit remainder stays in main vault and is remeasured as future PnL. | CONFIRMED existing | Medium | Sum excess share BPS below 10000 | Repeated settlement drifts unallocated surplus into recipients |
| INV-007 | `src/Hook.sol:298`, `src/TrancheController.sol:324`, `src/TrancheStrategy.sol:97` | Deposit cap reads strategy `totalAssets()`/live NAV excluding pending excess. | CONFIRMED existing | Medium | Profit settled but not reported | Aggregate cap headroom is overstated until report |
| INV-008 | `src/Hook.sol:125`, `src/Hook.sol:267` | Mutable global rate-limit window reinterprets existing bucket state. | PARTIAL existing | Low | Management changes window while buckets active | Capacity opens early or remains constrained longer |
| INV-009 | `src/LockedTrancheStrategy.sol:196` | Cooldown bucket is decremented/deleted after burn without lifecycle event. | CONFIRMED existing | Low | Cooled withdrawal executed | Event-only trackers become stale; on-chain accounting remains correct |
| INV-010 | `src/LockedTrancheStrategy.sol:107`, `src/LockedTrancheStrategy.sol:156` | Existing cooldown records store absolute timestamps and are not migrated on policy changes. | PARTIAL existing | Low | Management changes duration/window with active cooldowns | Active exits keep old timing policy |
| INV-014 | `src/TrancheController.sol:523`, `src/TrancheController.sol:574`, `src/TrancheController.sol:562` | Reserve draw has no event while `Settled(pnl)` emits pre-draw PnL. | CONFIRMED existing | Low | Loss settlement uses reserve | Off-chain accounting cannot attribute reserve support from protocol events |
| INV-015 | `src/TrancheController.sol:574`, `src/Hook.sol:211`, `src/libraries/VaultV3WithdrawLimit.sol:17` | Local code depends on external reserve and Yearn V3 semantics. | INFO existing | Informational | External vault/reserve semantic drift | Compatibility/liveness risk, no local theft trace confirmed |
| INV-005 | `src/TrancheController.sol:256` | Management unfreeze lacks recovery check. | Non-domain interaction only | Medium | Trusted management action | No new token-flow chain beyond existing role risk |
| INV-011 | `src/TrancheFactory.sol:89` | Factory config changes are silent. | Non-domain interaction only | Low | Management update | Monitoring only |
| INV-012 | `src/Hook.sol:222`, `src/Hook.sol:276` | Bucket consumption is not evented. | Non-domain interaction only | Low | Any rate-limited flow | Monitoring only |
| INV-013 | `src/TrancheController.sol:497` | Auto-unfreeze is not evented. | Non-domain interaction only | Low | Profitable settlement after freeze | Monitoring only |

---

### Source: blind_spot_a_findings.md

## Chain Summary

| Chain ID | Surface | Source -> Sink | Verdict | Severity | Evidence |
|---|---|---|---|---|---|
| A-01 | Underlying `ASSET` deposits | Tranche strategy deploys funds -> controller pulls exact `_amount` -> Yearn vault deposit | SAFE: exact amount is credited before transfer, but revert atomicity prevents persistent overcredit on failed transfer/deposit; fee/rebase token compatibility remains an external precondition already covered by INV-015 | Informational | `src/TrancheStrategy.sol:89-95`, `src/TrancheController.sol:391-402`, `.scratchpad/findings_inventory.md:159-167` |
| A-02 | Underlying `ASSET` withdrawals | Controller debits baseline -> redeems Yearn shares -> transfers received delta | EXISTING: local debit-before-settle supports INV-001; SAFE against overpay because transfer amount is measured by balance delta | High existing / SAFE delta | `src/TrancheController.sol:413-437`, `.scratchpad/findings_inventory.md:19-27` |
| A-03 | Yearn V3 share donations | Third party deposits main vault with receiver = controller -> controller `vaultAssets()` increases -> `settle()` classifies as PnL | EXISTING: direct controller receiver bypass and balance-based NAV are INV-004 | Medium existing | `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-330`, `src/TrancheController.sol:482-515`, `.scratchpad/findings_inventory.md:49-57` |
| A-04 | Reserve ERC4626 shares | Reserve share balance -> `convertToAssets` -> reserve draw during loss -> Yearn deposit | SAFE locally for partial/short draw because only received assets reduce loss; migration dust grief remains existing INV-003 | Medium existing / SAFE draw | `src/TrancheController.sol:220-227`, `src/TrancheController.sol:338-346`, `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585` |
| A-05 | Tranche strategy shares | TokenizedStrategy share balance/cooldown -> withdraw limit -> post-withdraw cooldown decrement | SAFE locally: cooled shares are transfer-locked while active and burned shares decrement/delete the bucket; event/policy staleness are existing lows | Low existing / SAFE lifecycle | `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-169`, `src/LockedTrancheStrategy.sol:196-210`, `src/LockedTrancheStrategy.sol:213-232` |
| A-06 | Target rates | Governance setter accrues old rate before setting new target | SAFE: no parameter regression below accumulated state via target-rate setter | Informational | `src/TrancheController.sol:232-241`, `src/TrancheController.sol:592-603` |
| A-07 | Excess share BPS | Governance register/set -> total excess share bound -> profit allocation | EXISTING/Safe split: BPS cannot exceed 100%; partial sums intentionally recycle unallocated profit and are already INV-006 | Medium existing / SAFE bound | `src/TrancheController.sol:188-193`, `src/TrancheController.sol:244-252`, `src/TrancheController.sol:501-518` |
| A-08 | Deposit caps/rate limits | Hook target config -> `depositCap`/main hook -> caller-keyed bucket consumption | EXISTING/Safe split: pending-excess cap gap and window reinterpretation are existing; exact bucket keying matches strategy and main-vault caller model in local code | Medium/Low existing / SAFE keying | `src/Hook.sol:118-147`, `src/Hook.sol:176-189`, `src/Hook.sol:196-244`, `src/TrancheStrategy.sol:109-123` |
| A-09 | Withdraw limits | Tranche `availableWithdrawLimit` -> Hook `withdrawCap` -> controller `vaultMaxWithdraw` | SAFE locally for reserve exclusion by design; Yearn mirror parity remains external precondition | Informational | `src/TrancheStrategy.sol:141-158`, `src/Hook.sol:183-189`, `src/TrancheController.sol:333-336`, `src/libraries/VaultV3WithdrawLimit.sol:17-70` |
| A-10 | Authority parameters | `Authorized.isAuthorized` -> governance superuser; immutable tranche `GOVERNANCE` rotates Hook | SAFE under stated trust model; no untrusted parameter setter found | Informational | `src/periphery/Authorized.sol:27-36`, `src/periphery/Authorizer.sol:75-78`, `src/TrancheStrategy.sol:76-83`, `.scratchpad/design_context.md:35-57` |

---

### Source: blind_spot_b_findings.md

## Chain Summary

| ID | Surface | Entry / Caller | Guard or Override Checked | Result |
|---|---|---|---|---|
| BSB-001 | Main-vault direct deposit gate | Any Yearn vault depositor choosing `receiver = controller` | `Hook.available_deposit_limit` receiver bypass for controller | **Medium issue**: direct main-vault deposits can bypass closed/allowlist gate and enter controller accounting as vault profit. |
| BSB-002 | Tranche hook rotation authority | Factory-provided immutable `GOVERNANCE` | `TrancheStrategy.setHook` ignores shared `Authorizer` governance role | **Low issue**: governance handoff in `Authorizer` does not move existing tranche hook-rotation authority. |
| SAFE-001 | Controller asset-routing hooks | Registered tranche strategy only | `onlyTranche` on deposit/withdraw/realize | Safe: external users cannot call controller routing directly unless their address was governance-registered as a tranche. |
| SAFE-002 | Settlement/report ordering guard | Keeper role via controller or Keeper helper | `isAuthorized(KEEPER_ROLE)` and sequential reports | Safe on visibility/authorization; economic ordering issues remain covered by inventory. |
| SAFE-003 | Locked cooldown lifecycle | User ERC4626 withdraw/redeem/transfer | inherited max withdraw/redeem plus `_preTransferHook` | Safe against uncooled withdrawal/transfer under normal non-shutdown cooldown mode. |
| SAFE-004 | Hook bucket keying | Main vault and tranche post hooks | `msg.sender` bucket identity | Safe against caller-supplied bucket injection; arbitrary callers can only consume their own bucket. |
| SAFE-005 | Yearn V3 withdraw-limit mirroring | Main vault withdraw hook | Yearn resolves queue before hook and passes same queue | Safe at the local integration boundary; exact mirror remains dependency-version risk, not local guard bypass. |
| SAFE-006 | Reserve ERC4626 guard path | Governance reserve config and internal draw | same-asset check, old reserve empty check, internal bypass flag | Safe against untrusted direct flag injection; reserve behavior remains an external compatibility constraint. |

### Finding [BSB-001]: Controller receiver bypass lets direct main-vault deposits skip closed/allowlist gating

**Severity**: Medium

**Affected locations**

- `src/Hook.sol:196-208`
- `src/Hook.sol:227-244`
- `src/TrancheController.sol:328-346`

**Issue**

The main-vault deposit gate treats `receiver == address(CONTROLLER)` as always admitted unless the special reserve-deposit branch is active. In `available_deposit_limit`, the closed-vault/allowlist check is only applied when `_receiver != address(CONTROLLER)` (`src/Hook.sol:202-205`), then the function returns the main-vault deposit headroom (`src/Hook.sol:208`). The stricter reserve-deposit bypass at `src/Hook.sol:196-199` only gates the unlimited bypass, not the general controller receiver admission.

During the actual post-deposit hook, the reserve-specific exemption requires `msg.sender == address(VAULT)`, `_sender == address(CONTROLLER)`, `_receiver == address(CONTROLLER)`, and `reserveDepositInProgress()` (`src/Hook.sol:235-240`). But non-reserve direct deposits with `receiver = controller` still pass the earlier `available_deposit_limit` gate and only consume the main-vault deposit bucket through `_consume(depositRateLimit[msg.sender], _assets)` (`src/Hook.sol:243`).

The controller accounts main-vault backing by `VAULT.convertToAssets(VAULT.balanceOf(address(this)))` (`src/TrancheController.sol:328-330`), then includes that in `backingAssets()` (`src/TrancheController.sol:344-346`). Therefore a third party that deposits directly to the Yearn main vault with receiver set to the controller can add vault shares to controller backing without going through a tranche deposit.

**Impact**

This is not a direct theft path because the depositor donates value to the controller, but it bypasses the intended direct-deposit closed/allowlist semantics, consumes the main-vault ingress bucket, and can perturb settlement PnL by increasing controller-held vault shares. This matches the existing inventory issue INV-004 and remains live under the guard review.

**Evidence**

- Direct main-vault gate skips closed/allowlist enforcement for the controller receiver: `src/Hook.sol:202-205`.
- The function still returns main-vault headroom for that receiver: `src/Hook.sol:208`.
- Only the post-deposit rate-limit exemption is reserve-specific: `src/Hook.sol:235-240`.
- Controller vault assets are balance-based, so newly received vault shares are counted: `src/TrancheController.sol:328-330`.

**Recommended fix**

Restrict the controller receiver bypass to controller-originated deposits, not only controller receiver deposits. For example, require the reserve/internal path conditions for any gated bypass, and otherwise apply `open || allowed[...]` to direct deposits even when `_receiver == address(CONTROLLER)`. If Yearn's `available_deposit_limit` does not expose sender, move the policy to a hook surface that can validate sender or prevent direct receiver-to-controller deposits operationally at the vault level.

### Finding [BSB-002]: Existing tranches keep hook-rotation power with immutable factory governance after Authorizer handoff

**Severity**: Low

**Affected locations**

- `src/TrancheStrategy.sol:46-80`
- `src/periphery/Authorized.sol:27-36`
- `src/periphery/Authorizer.sol:75-78`
- `src/TrancheFactory.sol:23-28`
- `src/TrancheFactory.sol:50-60`
- `src/TrancheFactory.sol:64-86`

**Issue**

Most protocol governance and management gates use the shared `Authorized` modifier, which queries the current `AUTHORIZER.isAuthorized(role, msg.sender)` (`src/periphery/Authorized.sol:27-30`). The `Authorizer` treats the current `GOVERNANCE_ROLE` holder as a superuser for all `isAuthorized` checks (`src/periphery/Authorizer.sol:75-78`) and supports governance handoff through its role system.

Tranche hook rotation is different. Each tranche stores an immutable `GOVERNANCE` address (`src/TrancheStrategy.sol:46-47`) and `setHook` only checks `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:77-80`). The factory has its own immutable `GOVERNANCE` (`src/TrancheFactory.sol:23-28`) and passes it into every newly deployed base or locked tranche (`src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-86`).

As a result, an `Authorizer` governance transfer updates controller, hook, keeper, and emergency-admin `isAuthorized` callers, but it does not update `setHook` authority on existing tranches. The old immutable governance address can retain hook-rotation power, while the new `Authorizer` governance holder may be unable to rotate hooks unless it is also the immutable tranche governance address.

**Impact**

This is an authority-boundary drift rather than an untrusted-user exploit. If governance rotation is used for normal operations or incident response, existing tranches can be left with stale hook authority. Since the hook controls deposit caps, withdrawal caps, and post-flow metering (`src/TrancheStrategy.sol:136-158`, `src/TrancheStrategy.sol:111-124`), stale authority can cause loss of operational control or allow a retired governance address to block or weaken tranche policy by rotating to a different hook.

**Evidence**

- Shared guarded contracts defer to `AUTHORIZER.isAuthorized`: `src/periphery/Authorized.sol:27-30`.
- `Authorizer.isAuthorized` follows current role membership: `src/periphery/Authorizer.sol:75-78`.
- `TrancheStrategy.setHook` uses immutable direct-address governance: `src/TrancheStrategy.sol:46-80`.
- Factory deployment fixes that governance address into each tranche at construction: `src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-86`.

**Recommended fix**

Make tranche hook rotation use the same Authorizer-backed governance boundary as the controller and hook, or add a controlled migration path for tranche hook authority during governance handoff. If immutable authority is intentional, document that `GOVERNANCE` must be a durable timelock/executor whose address will not be replaced by `Authorizer` governance handoffs.

---

### Source: blind_spot_c_findings.md

## Chain Summary

| Chain | Entry / Actor | Capability Boundary | Accounting / Reachability Effect | Conclusion |
|---|---|---|---|---|
| C-1 | Former strategy `GOVERNANCE` after Authorizer governance handoff | `TrancheStrategy.setHook()` checks immutable `GOVERNANCE`, not `Authorizer.GOVERNANCE_ROLE` | Old governance can still rotate the hook for deployed tranches; new Authorizer governance cannot unless it is also the immutable address | Live issue, Medium |
| C-2 | `KEEPER_ROLE` holder | `TrancheController.settle()` is directly keeper-gated; `Keeper.settleAndReport()` is only an optional helper | Keeper can create a settle/report gap where settled profit is pending but excluded from tranche NAV | Live issue, High, overlaps INV-002 |
| C-3 | Any Yearn main-vault depositor choosing `receiver = controller` | Hook direct-deposit gate bypasses all non-controller receivers, but does not require sender/controller call provenance | Third party can route main-vault shares to controller and alter controller balance-based PnL/accounting state | Live issue, Medium, overlaps INV-004 |
| C-4 | Arbitrary caller to `Hook.post_deposit/post_withdraw` | Buckets are keyed by `msg.sender` | Public callers can only consume their own bucket, not the vault or registered tranche buckets | SAFE |
| C-5 | `DEFAULT_ADMIN_ROLE`, `GOVERNANCE_ROLE`, `MANAGEMENT_ROLE` | Authorizer two-step core-role lifecycle and admin chain | Core handoffs are single-holder and role-admin changes cannot rewrite core admin roles | SAFE for shared Authorizer boundary |
| C-6 | `EMERGENCY_ROLE` / `MANAGEMENT_ROLE` through `EmergencyAdmin` | Authorized emergency calls forward arbitrary targets | Local code intentionally delegates target validity to Yearn-side permissions; no local accounting mutation or role escalation found | SAFE with operational caveat |
| C-7 | Locked-tranche users and management | Cooldown config and records | Cooldown does not expose a role-escalation path; stale/config-change semantics are policy/lifecycle issues already inventoried | SAFE for authority boundary |

### Finding [BSC-001]: Immutable strategy governance survives Authorizer governance handoff and retains hook-rotation power

**Severity**: Medium

**Location**: `src/TrancheStrategy.sol:46-80`, `src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`, `src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`, `src/periphery/Authorized.sol:27-36`

**Description**: Deployed tranche strategies do not consult the shared `Authorizer` for hook rotation. Each strategy stores an immutable `GOVERNANCE` address and `setHook()` requires `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:46-80`). The factory also stores an immutable `GOVERNANCE` and passes it into every new base or locked tranche (`src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`). Separately, the shared `Authorizer` implements two-step governance handoff for `GOVERNANCE_ROLE` and the rest of the system's `isAuthorized` checks defer to `AUTHORIZER.isAuthorized(...)` (`src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`, `src/periphery/Authorized.sol:27-36`).

After a governance handoff in `Authorizer`, the old governance address can remain the only account able to rotate hooks on already deployed tranches, while the new `GOVERNANCE_ROLE` holder cannot rotate those hooks through the shared authority. Hook rotation is security-sensitive because the hook supplies deposit caps, withdrawal caps, and post-flow metering for every tranche (`src/TrancheStrategy.sol:109-158`), and the hook's own policy state is management/governance-controlled (`src/Hook.sol:118-167`, `src/Hook.sol:176-189`, `src/Hook.sol:227-259`).

**Impact**: A retired governance signer can retain live policy-control over deployed tranches by setting a permissive, blocking, or otherwise incompatible hook. This can bypass intended rate-limit/aggregate-cap policy, block deposits or exits through reverting caps/hooks, or leave the new governance unable to perform emergency hook rotation. Because exploitation requires a former governance key or governance-process mismatch, this is an authority-lifecycle issue rather than an untrusted-user exploit.

**Evidence**:
- Strategy hook authority is immutable and address-based: `GOVERNANCE` is immutable and `setHook()` requires `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:46-80`).
- Factory makes that immutable address the authority for all future strategies (`src/TrancheFactory.sol:23-47`, `src/TrancheFactory.sol:50-85`).
- Authorizer governance is separately transferable through pending/live roles (`src/periphery/Authorizer.sol:39-46`, `src/periphery/Authorizer.sol:93-127`).
- Shared `Authorized` contracts use the Authorizer path, not a fixed address (`src/periphery/Authorized.sol:27-36`).

**Recommendation**: Gate `setHook()` through the shared `Authorizer` or through a governance executor address that is guaranteed not to change during Authorizer handoffs. If immutable address-based governance is intentional, document it as a separate authority root and include an explicit migration/rotation procedure before any governance handoff.

### Finding [BSC-002]: Keeper can separate settlement from tranche reports and expose settled-profit timing extraction

**Severity**: High

**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:482-518`, `src/periphery/Keeper.sol:19-29`, `src/TrancheStrategy.sol:101-106`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1420`

**Description**: The keeper boundary exposes both an atomic helper and the raw settlement primitive. `TrancheController.settle()` is directly callable by any account authorized for `KEEPER_ROLE` (`src/TrancheController.sol:482-518`). The periphery `Keeper.settleAndReport()` performs `CONTROLLER.settle()` and then calls each tranche's `report()` (`src/periphery/Keeper.sol:19-29`), but it is not the only reachable settlement path. Pending excess created by a profitable settlement stays outside tranche live NAV until the tranche's report calls `realizeExcess()` (`src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`). Yearn TokenizedStrategy `report()` is itself a keeper/management-controlled function (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1420`).

This means a keeper can call `settle()` alone, leaving allocated profit in `pendingExcess` while tranche share pricing still uses live assets that exclude that pending value. This is the same value-transfer window recorded as INV-002, but the role-lifecycle root is that the semi-trusted keeper role owns the timing boundary between waterfall settlement and report realization.

**Impact**: A keeper, or an actor coordinating with keeper timing, can create a window where new deposits mint against NAV that omits settled profit and later share in that profit once reports execute. If supply has reset to zero, this can also create first-depositor capture of stale pending excess. Impact is bounded by pending excess, deposit caps/rate limits, tranche supply state, and keeper/report timing, but the boundary is economically material.

**Evidence**:
- Direct settlement is keeper-gated and publicly reachable through the controller (`src/TrancheController.sol:482-518`).
- Positive settlement records profit into `pendingExcess` rather than live NAV (`src/TrancheController.sol:497-515`).
- `realizeExcess()` moves pending excess into baseline only when called by the tranche during report (`src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`).
- The helper proves the intended atomic sequence but does not force it for all keeper settlement (`src/periphery/Keeper.sol:19-29`).

**Recommendation**: Either make settlement and reporting atomic for keepers, restrict raw `settle()` to governance/emergency flows, or pause/meter deposits between settlement and required tranche reports. At minimum, document standalone `settle()` as an economically privileged timing action.

### Finding [BSC-003]: Main-vault hook controller-receiver bypass is reachable by third-party direct deposits

**Severity**: Medium

**Location**: `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-356`, `src/TrancheController.sol:482-518`

**Description**: The hook's direct main-vault deposit gate allows any deposit whose receiver is the controller, except for rate-limit/deposit-limit checks. `available_deposit_limit()` skips the closed/allow-list gate when `_receiver == address(CONTROLLER)` (`src/Hook.sol:196-208`). The post-deposit hook only bypasses rate-limit consumption for reserve deposits when `msg.sender == address(VAULT)`, sender and receiver are the controller, and `reserveDepositInProgress()` is true; otherwise it consumes the vault bucket (`src/Hook.sol:227-244`). There is no requirement that the sender be the controller for the allow-list bypass.

Because controller accounting is balance-based, Yearn vault shares sent to the controller increase `VAULT.balanceOf(address(this))`, which feeds `vaultAssets()` and then `totalClaims()`/settlement PnL (`src/TrancheController.sol:328-356`, `src/TrancheController.sol:482-518`). A third party can therefore deposit directly into the Yearn main vault with receiver set to the controller and cause those shares to be treated as controller backing/profit.

**Impact**: The depositor donates assets rather than stealing directly, but the path bypasses the intended direct-deposit receiver gate, consumes the main-vault bucket, and can perturb settlement ordering and freeze/unfreeze/accounting state. This overlaps INV-004 and is included here because the reachable hook boundary is the enabling capability.

**Evidence**:
- Closed-vault gate is skipped for controller receivers (`src/Hook.sol:202-208`).
- Reserve bypass is narrower and sender-aware, but ordinary controller-receiver deposits still only consume the caller bucket (`src/Hook.sol:235-244`).
- Controller main-vault NAV uses its vault-share balance (`src/TrancheController.sol:328-330`).
- Settlement compares that NAV against tranche claims and records any positive PnL as pending excess (`src/TrancheController.sol:482-518`).

**Recommendation**: For controller-receiver deposits, require reserve-in-progress or a controller-originated sender path before bypassing direct-deposit gating. If third-party donations are intentionally allowed, separate them from waterfall PnL accounting or add an explicit donation flow.

---

### Source: validation_sweep_findings.md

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

---

### Source: niche_callback_safety_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|--------------------|
| None | N/A | No new callback receiver safety issue beyond existing inventory | SAFE | Informational | N/A | N/A |

---

### Source: niche_event_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| EVT-1 | `src/TrancheFactory.sol:89-95` | Future deployment authorities are updated without emitting any factory event. | Live | Low | Authorized management calls `setAddresses`. | Off-chain monitors cannot reconstruct factory authority changes from logs. |
| EVT-2 | `src/TrancheController.sol:497-515` | Profit settlement mutates tranche `frozen`/`pendingExcess` state while emitting only aggregate `Settled`. | Live | Low | Keeper calls profitable `settle()` after one or more tranches are frozen or have excess share. | Event-derived tranche status/allocation can be stale or incomplete. |
| EVT-3 | `src/periphery/EmergencyAdmin.sol:34-59` | Central emergency forwards rely on target events and emit no local action event. | Live | Low | Authorized emergency/management role calls a forwarding function. | Incident monitors must infer initiating protocol action across target logs. |

---

### Source: niche_semantic_consistency_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SC-1 | `TrancheController.vaultMaxWithdraw` / `Hook.withdrawCap` / `TrancheStrategy.availableWithdrawLimit` | Tranche withdrawal caps inherit VaultV3 `maxRedeem` full-loss semantics while `withdraw` paths default to zero max loss. | Live | Low | Main vault has unrealised strategy loss or loss-constrained withdrawal path; user or integrator relies on `maxWithdraw` / `availableWithdrawLimit`. | Preview/cap can overstate zero-loss `withdraw` amount, causing revert or requiring users to switch to explicit loss-tolerant `redeem`. |

---

### Source: niche_semantic_gap_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| None | N/A | No exploitable semantic gap confirmed | N/A | N/A | N/A | N/A |

Return: DONE: 6 sync gaps, 1 accumulation exposures, 8 conditional writes, 1 cluster gaps - 16 total flags dispositioned, 0 exploitable

---

### Source: niche_spec_compliance_findings.md

## Chain Summary

| Chain ID | Finding IDs | Theme | Impact Path |
|---|---|---|---|
| SPEC-C1 | [SPEC-1] | Hook per-tranche deposit cap undercounts assigned but unrealized profit | Profitable settle assigns `pendingExcess` -> strategy `totalAssets()` still excludes pending excess before report -> `Hook.depositCap(tranche)` computes remaining aggregate capacity from `IVault(tranche).totalAssets()` -> users can deposit above the documented cap by up to unrealized pending excess. |

