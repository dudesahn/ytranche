# Medium Findings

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
