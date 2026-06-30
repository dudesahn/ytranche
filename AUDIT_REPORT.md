# Security Audit Report — ytranche

**Date**: 2026-06-25
**Auditor**: Automated Security Analysis (Plamen V2)
**Scope**: /Users/dudesahn/Documents/GitHub/codex/review/ytranche

---

## Executive Summary

This security audit examined `ytranche`. The audit identified **8 findings**: 0 Critical, 2 High, 6 Medium, 0 Low, 0 Informational.

The most severe issues:

_No Critical findings._

Findings should be addressed in the **Priority Remediation Order** at the end of this report. Critical and High findings warrant immediate attention before any further deployment activity.

## Summary

| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 2 |
| Medium | 6 |
| Low | 0 |
| Informational | 0 |
| **Total** | **8** |

### Components Audited

| Component | Source | Status |
|-----------|--------|--------|
| `Deploy.s.sol` | `script/Deploy.s.sol` | In scope |
| `Hook.sol` | `src/Hook.sol` | In scope |
| `LockedTrancheStrategy.sol` | `src/LockedTrancheStrategy.sol` | In scope |
| `TrancheController.sol` | `src/TrancheController.sol` | In scope |
| `TrancheFactory.sol` | `src/TrancheFactory.sol` | In scope |
| `TrancheStrategy.sol` | `src/TrancheStrategy.sol` | In scope |
| `IHook.sol` | `src/interfaces/IHook.sol` | In scope |
| `IReserveVault.sol` | `src/interfaces/IReserveVault.sol` | In scope |
| `ITrancheController.sol` | `src/interfaces/ITrancheController.sol` | In scope |
| `ITrancheStrategy.sol` | `src/interfaces/ITrancheStrategy.sol` | In scope |
| `VaultV3WithdrawLimit.sol` | `src/libraries/VaultV3WithdrawLimit.sol` | In scope |
| `Authorized.sol` | `src/periphery/Authorized.sol` | In scope |
| `Authorizer.sol` | `src/periphery/Authorizer.sol` | In scope |
| `EmergencyAdmin.sol` | `src/periphery/EmergencyAdmin.sol` | In scope |
| `Keeper.sol` | `src/periphery/Keeper.sol` | In scope |
| `Roles.sol` | `src/periphery/Roles.sol` | In scope |
| `IAuthorizer.sol` | `src/periphery/interfaces/IAuthorizer.sol` | In scope |
| `Authorizer.t.sol` | `src/test/Authorizer.t.sol` | In scope |
| `Cooldown.t.sol` | `src/test/Cooldown.t.sol` | In scope |
| `EmergencyAdmin.t.sol` | `src/test/EmergencyAdmin.t.sol` | In scope |
| `Fork.t.sol` | `src/test/Fork.t.sol` | In scope |
| `Hook.t.sol` | `src/test/Hook.t.sol` | In scope |
| `Illustration.t.sol` | `src/test/Illustration.t.sol` | In scope |
| `Invariants.t.sol` | `src/test/Invariants.t.sol` | In scope |
| `Keeper.t.sol` | `src/test/Keeper.t.sol` | In scope |
| `Registry.t.sol` | `src/test/Registry.t.sol` | In scope |
| `Spark.t.sol` | `src/test/Spark.t.sol` | In scope |
| `Tranche.t.sol` | `src/test/Tranche.t.sol` | In scope |
| `TrancheFactory.t.sol` | `src/test/TrancheFactory.t.sol` | In scope |
| `MockERC20.sol` | `src/test/mocks/MockERC20.sol` | In scope |
| `MockFactory.sol` | `src/test/mocks/MockFactory.sol` | In scope |
| `MockReserveVault.sol` | `src/test/mocks/MockReserveVault.sol` | In scope |
| `MockStrategy.sol` | `src/test/mocks/MockStrategy.sol` | In scope |
| `Setup.sol` | `src/test/utils/Setup.sol` | In scope |

---

## High Findings

### [H-01] Verification

**Severity**: High

**Location**: `src/TrancheController.sol:413-437; src/TrancheController.sol:482-562`

**Description**:
The verified code path shows that a tranche withdrawal updates only the caller's own accounting before the controller's settlement waterfall is applied. The withdrawal path accrues the caller, caps the requested amount to that tranche's baseline, subtracts it from `baselineAssets`, redeems from the shared vault, and transfers out whatever assets are received. It does not invoke settlement or otherwise run the reverse-priority loss allocation before the caller's baseline is reduced. Because this finding is report-blocked by the manifest for insufficient evidence, this section should be treated as a conservative structural observation rather than a fully executable exploit claim.

```solidity
function withdrawFromTranche(uint256 _amount) external onlyTranche {
 if (_amount == 0) return;

 Tranche storage tranche = tranches[msg.sender];
 _accrue(tranche);

 if (_amount > tranche.baselineAssets) {
 _amount = tranche.baselineAssets;
 }

 if (_amount == 0) return;
 tranche.baselineAssets -= _amount;

 uint256 sharesToRedeem = _min(VAULT.maxRedeem(address(this)), VAULT.previewWithdraw(_amount));

 uint256 balanceBefore = ASSET.balanceOf(address(this));
 VAULT.redeem(sharesToRedeem, address(this), address(this));
 uint256 received = ASSET.balanceOf(address(this)) - balanceBefore;

 ASSET.safeTransfer(msg.sender, received);
}
```

The settlement path performs the loss waterfall separately. It first computes system PnL from vault assets against total tranche claims, then draws reserve assets, and only then applies remaining losses from lower-priority tranches upward by reducing `pendingExcess` and `baselineAssets`. This split means a withdrawal can alter the accounting base before a later settlement decides where a reflected vault loss belongs.

**Impact**:
If a reflected vault loss exists before settlement and a lower-priority tranche exits first, that tranche's baseline can be reduced before the loss waterfall charges it. A later settlement may then allocate the remaining loss across the claims that still exist, shifting part of the unsettled loss away from the tranche that exited and toward remaining tranches. The verification artifact did not execute a PoC, so the impact is supported by code-trace reasoning and should be validated against deployment keeper timing and withdrawal controls before final triage.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Make withdrawals observe the same solvency ordering as settlement. A conservative fix is to require settlement before tranche withdrawals whenever the vault's live assets can differ from recorded claims, or to fold equivalent loss-accounting into `withdrawFromTranche()` before debiting the caller's baseline. The withdrawal cap should be based on the caller's post-waterfall claim, not solely the caller's pre-settlement `baselineAssets`; otherwise, accounting state can be changed before priority losses are allocated.

### [H-02] Verification

**Severity**: High

**Location**: `src/TrancheController.sol:447-457; src/TrancheController.sol:497-515; src/TrancheStrategy.sol:97-106; src/periphery/Keeper.sol:19-26`

**Description**:
The verified code path shows a split between profitable settlement and tranche report realization. During settlement, positive PnL is assigned to each tranche as `pendingExcess`, but the tranche strategy's live asset view continues to return controller live assets until a later report calls `realizeExcess()`. The keeper helper provides an atomic `settleAndReport()` sequence, but the controller's settlement function is independently callable by an authorized keeper, so the source permits an intermediate state where profit has been assigned but is not yet reflected in strategy pricing. Because this finding is report-blocked by the manifest for insufficient evidence, this section states the ordering risk conservatively and does not assume exploitability beyond the proved code sequence.

```solidity
if (pnl > 0) {
 uint256 excess = uint256(pnl);

 for (uint256 i = 0; i < numberOfTranches; ++i) {
 address trancheAddress = tranchesByPriority[i];
 Tranche storage tranche = tranches[trancheAddress];

 uint256 share = (excess * tranche.excessShareBps) / MAX_BPS;
 if (share > 0) {
 tranche.pendingExcess += share;
 }
 }
}
```

```solidity
function _strategyTotalAssets() internal view override returns (uint256) {
 return CONTROLLER.liveAssets(address(this));
}

function _harvestAndReport() internal override returns (uint256) {
 CONTROLLER.realizeExcess();
 return _strategyTotalAssets();
}
```

The realization function later moves all caller `pendingExcess` into `baselineAssets`. A deposit that prices shares after profitable settlement but before report can therefore be evaluated against live assets that omit already assigned pending profit, and a subsequent report can realize that profit into a share supply that now includes the later depositor.

**Impact**:
Pending profit can be transferred from pre-settlement share owners to accounts that deposit in the settlement-to-report window. In the zero-supply variant described by the verifier, stale pending profit can remain assigned while no shares exist, allowing a later first depositor to mint against live assets that exclude the pending profit and then receive the benefit when report realizes it. The verification artifact did not execute a PoC, so the impact remains a structural code-trace finding that should be validated against keeper permissions, report cadence, and Yearn V3 deposit/report ordering in deployment.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Eliminate the externally observable gap between profitable settlement and report realization. The controller can require the keeper path to settle and report all tranches atomically, make standalone settlement inaccessible when pending profit would be created, or include pending excess in share-pricing NAV until it is realized. For zero-supply cases, clear or explicitly assign pending excess before accepting the next first deposit so stale settled profit cannot be captured by new supply.

---

## Medium Findings

### [M-01] Verification

**Severity**: Medium

**Location**: src/TrancheController.sol:220-227; src/TrancheController.sol:280-288

**Description**:
The cited code path shows that reserve-vault migration is split between a sweep function and a pointer update. The pointer update checks that the controller holds zero shares of the current reserve vault before accepting a new reserve vault, while the sweep path transfers existing reserve-vault shares out to a receiver. The verified trace did not execute an interleaving harness, so the evidence remains preconditioned: the concern requires governance to perform the sweep and pointer update as separate public transactions, and it also requires an outside actor to hold or source shares of the old reserve vault. Under those assumptions, a dust transfer of old reserve shares back to the controller could make the zero-balance guard fail and delay migration. Because those assumptions were not mechanically proven in an executable test, this section is report-blocked and should be treated as an operational-risk trace rather than a confirmed exploit.

**Impact**:
Reserve-vault migration or offboarding could be delayed when governance uses non-atomic sequencing and an outside holder can reintroduce old reserve-vault shares before the pointer update. The impact is operational disruption rather than direct asset theft, and it is avoidable if the sweep and pointer update are executed atomically.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Make reserve-vault migration atomic from the protocol's perspective. For example, combine the final sweep and reserve-vault pointer update into one governance action, or move residual old-vault shares to a controlled sink before checking the old balance. If the protocol intentionally relies on batched governance execution, document that operational requirement and enforce it in the administrative runbook.

### [M-02] Verification

**Severity**: Medium

**Location**: src/Hook.sol:196-208; src/Hook.sol:227-244; src/TrancheController.sol:328-346

**Description**:
The cited hook logic treats deposits whose receiver is the controller differently from ordinary user deposits. The trace indicates that a main-vault deposit sent directly to the controller can pass the receiver-based gate even when direct deposits are otherwise closed or restricted, while the reserve-specific post-deposit exemption is narrower and does not cover a third-party main-vault deposit to the controller. The controller's accounting then reads its main-vault share balance through balance-based NAV, without a separate principal ledger that excludes unsolicited shares. As a result, donated main-vault shares can appear in settlement accounting as positive value even though they did not enter through the tranche deposit route. The verifier characterized this as structural and did not execute a Yearn V3 hook harness, so this section remains report-blocked despite the code trace.

**Impact**:
An actor contributing value could consume main-vault deposit bucket capacity, inject untracked profit into controller accounting, and trigger settlement side effects without using a tranche-routed deposit path. This is not presented as direct theft because the actor must supply the deposited assets.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Apply the same direct-deposit gating to controller-receiver deposits unless the controller is performing an explicitly tracked internal operation. Consider adding an internal flag or callback context for authorized reserve deposits, and reject or quarantine unsolicited main-vault shares so they cannot be treated as ordinary settlement profit.

### [M-03] Verification

**Severity**: Medium

**Location**: src/TrancheController.sol:256-263; src/TrancheController.sol:592-603

**Description**:
The cited management function can unfreeze a registered tranche by clearing its frozen flag and resetting its last-accrual timestamp. Separately, the live-assets view holds a frozen tranche at its baseline amount, but once the tranche is unfrozen it resumes target-rate accrual based on elapsed time and the configured target rate. The trace also notes that the automatic settlement path has a recovery condition before frozen tranches are unfrozen, whereas the manual management path does not contain the same profit or recovery check. The verifier did not construct an executable stateful scenario with loss settlement, role timing, withdrawal behavior, and later reports, so the finding is report-blocked. The code still shows a governance-controlled path that can restart accrual for a loss-hit tranche earlier than the automatic path would allow.

**Impact**:
Semi-trusted management could resume claim accrual for a tranche after a loss before the main vault has recovered enough to justify automatic unfreezing. The practical harm is bounded by the management trust model, target rate, elapsed time, available liquidity, and later settlement, but it may shift value or withdrawal priority relative to the intended loss-state accounting.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Require the manual unfreeze path to satisfy the same recovery condition used by automatic settlement, or require an explicit governance override with event emission and documented risk acceptance. If manual unfreeze is intended as an emergency tool, separate it from ordinary management authority and make the preconditions visible to off-chain operators.

### [M-04] Verification

**Severity**: Medium

**Location**: src/TrancheController.sol:245-252; src/TrancheController.sol:482-518; src/TrancheController.sol:352-357

**Description**:
The cited configuration path allows aggregate excess-share percentages to be less than the maximum basis-point denominator, rather than requiring all positive profit to be fully assigned or explicitly retained. During positive settlement, only the configured share of profit is added to tranche pending excess, while any remainder is left in the main vault. The trace states that the remaining surplus is not represented as a separate liability in total claims, so later settlements can observe that same remainder as new positive profit and allocate another fraction to configured recipients. The verifier used structural arithmetic rather than an executable settlement harness, so this section remains report-blocked. The core accounting concern is that "unallocated" profit may not remain permanently unallocated across repeated settlement calls.

**Impact**:
If governance configures partial excess shares, repeated settlements can gradually recycle the leftover surplus into future allocations for configured recipients. For example, a partial allocation can leave value in the main vault after one settlement, then treat that remainder as fresh profit in later settlements, converging toward additional allocation instead of preserving the intended residual surplus.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Track unallocated surplus as an explicit accounting bucket or require total configured excess shares to equal the full basis-point denominator. If partial allocation is intentional, exclude retained surplus from future profit calculations until governance explicitly releases or reallocates it.

### [M-05] Verification

**Severity**: Medium

**Location**: src/Hook.sol:176-180; src/Hook.sol:298-302; src/TrancheController.sol:322-357

**Description**:
The cited hook cap calculation uses the target vault's current total assets to compute remaining deposit headroom. The controller separately exposes pending excess as settlement value awaiting realization and treats a tranche's full claim as live assets plus pending excess, but the hook-side cap path does not include that pending excess before it is reported into the tranche vault. This creates an ordering-sensitive gap: after settlement allocates pending excess but before report realizes it, deposits can still be allowed based only on live vault assets. The verifier did not run a full tranche strategy and vault harness, so the finding is report-blocked. The trace nevertheless identifies a mismatch between economic claim accounting and the value used for aggregate deposit caps.

**Impact**:
Deposits made between settlement and report can cause a tranche to exceed its intended aggregate cap once pending excess is realized. The impact is temporary or ordering-dependent cap overrun rather than direct theft, but it can undermine configured risk limits and capacity controls.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Include pending excess in the tranche aggregate cap calculation, or block tranche deposits while pending excess exists until the relevant report has realized it. Another option is to make settlement and report atomic for capacity purposes so user deposits cannot exploit the intermediate accounting state.

### [M-06] Immutable tranche hook authority survives Authorizer governance handoff

**Severity**: Medium

**Location**: src/TrancheStrategy.sol:46-80; src/TrancheFactory.sol:23-85; src/periphery/Authorizer.sol:75-127; src/periphery/Authorized.sol:27-36

**Description**:
The manifest marks this entry as report-blocked and indicates that the referenced verification file was not produced. The available manifest data identifies an authority-boundary concern involving tranche strategy construction, factory deployment, authorizer governance transfer, and authorized access checks, but it does not provide a verifier narrative or executable proof. Because the assigned inputs do not include a completed verification artifact for this finding, this section does not assert exploitability beyond the manifest's stated title and locations. Treat this as an insufficient-evidence item requiring manual review of whether immutable hook authority can remain effective after the Authorizer governance handoff.

**Impact**:
The potential impact, if confirmed, would be a mismatch between governance expectations and the authority that remains attached to tranche hooks after the handoff. The assigned evidence is not sufficient to quantify the effect or confirm a concrete privilege bypass.

**Evidence Tag**: CODE-TRACE

**Recommendation**:
Manually review the deployment and handoff flow at the cited locations. Confirm whether tranche hook authority is intentionally immutable, whether the Authorizer handoff is expected to revoke or supersede that authority, and whether any privileged hook action remains callable by an entity outside the post-handoff governance model. If the authority is intended to move with governance, add an explicit migration or authorization update mechanism.

---

## Priority Remediation Order

1. **H-01** — Junior tranches can withdraw before settlement and bypass the loss waterfall *(Before launch)*
2. **H-02** — Pending excess excluded from share pricing lets late or first deposits capture settled profit *(Before launch)*
3. **H-09** — Low *(Before launch)*
4. **H-10** — Low *(Before launch)*
5. **H-11** — Low *(Before launch)*
6. **H-12** — Low *(Before launch)*
7. **H-13** — Low *(Before launch)*
8. **H-14** — Low *(Before launch)*
9. **H-15** — Low *(Before launch)*
10. **H-16** — Low *(Before launch)*
11. **H-17** — Low *(Before launch)*
12. **H-18** — Informational *(Before launch)*
13. **M-01** — Dust reserve-share transfers can repeatedly block reserve-vault migration *(Before launch)*
14. **M-02** — Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit *(Before launch)*
15. **M-03** — Management can manually unfreeze loss-hit tranches without recovery checks *(Before launch)*
16. **M-04** — Partial excess-share configurations recycle unallocated profit into recipients *(Before launch)*
17. **M-05** — Pending excess is excluded from tranche aggregate deposit caps until report *(Before launch)*
18. **M-06** — Immutable tranche hook authority survives Authorizer governance handoff *(Before launch)*


---

## Appendix A: Excluded Findings

| Severity | Title | Exclusion Reason |
|----------|-------|------------------|
| Low | Changing the global rate-limit window reinterprets active hook buckets | APPENDIX_ONLY: partial operational capacity/policy-staleness issue; no direct bypass of current on-chain bucket enforcement. |
| Low | Cooldown withdrawals mutate cooldown records without update or cancel events | APPENDIX_ONLY: confirmed event-derived UX/monitoring stale-state issue; on-chain cooldown enforcement remains intact. |
| Low | Existing cooldowns keep stale duration and window policy after management changes | APPENDIX_ONLY: partial policy-staleness issue bounded by trusted management, max cooldown, and cancel/restart ability. |
| Low | Factory future-deployment authority and config changes are silent | APPENDIX_ONLY: privileged future-deployment observability issue; no direct user fund-loss or privilege-escalation path. |
| Low | Hook rolling bucket consumption is not emitted | APPENDIX_ONLY: confirmed rate-limit monitoring/UX stale-state issue; on-chain bucket enforcement remains intact. |
| Low | Profitable settlement clears frozen flags without an unfreeze event | APPENDIX_ONLY: operational observability gap for auto-unfreeze and pending-excess allocation; no direct exploit path independent of settlement accounting findings. |
| Low | Reserve draw during loss settlement is silent while Settled(pnl) reports pre-draw PnL | APPENDIX_ONLY: accounting/monitoring attribution issue; settlement loss handling remains locally enforced. |
| Low | Yearn withdraw-limit mirror can overstate zero-loss withdraw path | APPENDIX_ONLY: dependency-version-sensitive semantic consistency risk; no confirmed local exploit path in verifier aggregate. |
| Low | EmergencyAdmin privileged forwards have no local action events | APPENDIX_ONLY: incident-response observability issue requiring target-log monitoring; emergency calls are privileged. |
| Informational | Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit | APPENDIX_ONLY: integration-assumption note; local code review did not confirm silent theft or accounting bypass by itself. |
| Low | Cooldown and hook bucket state mutations are not event-complete | APPENDIX_ONLY: split across H-10 and H-13 so both cooldown lifecycle and hook bucket terminal mechanisms are retained. |