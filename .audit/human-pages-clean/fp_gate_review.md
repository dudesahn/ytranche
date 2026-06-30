# Human Pages Clean False-Positive Gate Review

## Scope And Evidence

Clean-room inputs used:

- `.audit/human-pages-clean/agent_outputs/*.md`
- Source, tests, deployment, and dependency files under `src/`, `script/`, `lib/`, `README.md`, and `foundry.toml`
- Executed PoCs in `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol`

RAG/historical exploit validation: unavailable in this Codex session because the verifier RAG MCP tools were not exposed. Verdicts below rely on `[POC-PASS]` and direct `[CODE]` evidence only.

## Evidence Audit

| Claim | Evidence Source | Tag | Supports Verdict |
|---|---|---:|---|
| Pending governance can grant live governance to a third party and remain pending | `Authorizer._grantTwoStepRole`; `test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending` | [CODE], [POC-PASS] | YES |
| Old immutable strategy governance can rotate hooks after Authorizer governance moves | `TrancheStrategy.GOVERNANCE`; `test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff` | [CODE], [POC-PASS] | YES |
| Junior holder can receive assets before settlement that settlement-first path returns as zero | `TrancheController.withdrawFromTranche`; `TrancheController.settle`; `test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss` | [CODE], [POC-PASS] | YES |
| Post-settle/pre-report entrant can capture pending excess | `pendingExcess` excluded from `liveAssets`; `realizeExcess`; `test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess` | [CODE], [POC-PASS] | YES |
| Empty excess tranche first depositor can capture prior realized excess | `settle` assigns pending to zero-supply tranche; `report` realizes it; `test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess` | [CODE], [POC-PASS] | YES |
| Factory-created tranches keep TokenizedStrategy defaults and pay fees to factory | `TrancheFactory._configureStrategy`; TokenizedStrategy initialization defaults; `test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory` | [CODE], [POC-PASS] | YES |
| Reverting reserve `redeem` blocks loss settlement | `_drawReserveToMain`; mock same-asset ERC4626 in `test_DG_01_revertingReserveRedeemBlocksLossSettlement` | [CODE], [MOCK], [POC-PASS] | YES, conditional on selected reserve behavior |

## PoC Ledger

| ID | PoC Required | Class | Attempted | Test | Result | Evidence |
|---|---:|---|---:|---|---|---|
| HP-SAC-01 | YES | unit | YES | `test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending` | PASS | [POC-PASS] |
| TS-GOV-01 | YES | unit | YES | `test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff` | PASS | [POC-PASS] |
| EF-01 | YES | integration | YES | `test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss` | PASS | [POC-PASS] |
| EF-02 | YES | integration | YES | `test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess` | PASS | [POC-PASS] |
| EF-03 | YES | integration | YES | `test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess` | PASS | [POC-PASS] |
| TF-01 | YES | integration | YES | `test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory` | PASS | [POC-PASS] |
| DG-01 | YES | integration | YES | `test_DG_01_revertingReserveRedeemBlocksLossSettlement` | PASS | [POC-PASS] with [MOCK] external reserve |

## Verdicts

### HP-SAC-01: Pending Core-Role Holder Can Install Third Party And Retain Pending

Verdict: CONFIRMED, Medium.

The PoC proves a pending governance holder can call `grantRole(GOVERNANCE_ROLE, thirdParty)`, making the third party live governance while the pending holder remains `pendingGovernance`. The same pending holder can then overwrite live governance again. This violates the intended two-step single-holder handoff invariant and leaves latent privileged authority.

### TS-GOV-01: Immutable TrancheStrategy Governance Survives Authorizer Governance Handoff

Verdict: CONFIRMED, Medium.

After Authorizer governance moves to a new account, the old immutable `GOVERNANCE` address on a `TrancheStrategy` can still rotate the hook. The new Authorizer governor cannot rotate the hook. The PoC sets a blocking hook from the old address and proves an A-tranche holder can no longer redeem. This is an admin/key-rotation risk, not a permissionless path.

### EF-01: Junior Exit Before Settlement Avoids Loss Waterfall

Verdict: CONFIRMED, High.

The PoC creates a main-vault loss, snapshots the pre-settlement state, and compares two branches. In the pre-settlement branch, the junior E holder redeems near principal. In the settlement-first branch, redeeming the same shares returns zero assets because the loss waterfall wipes E first. Preconditions are a gap between main-vault loss recognition and controller settlement, plus redeemable/matured junior shares.

### EF-02: Post-Settle/Pre-Report Deposit Captures Pending Excess

Verdict: CONFIRMED, Medium.

The PoC configures an atomic tranche with excess share, settles profit so excess is pending, then deposits before report. Because pending excess is excluded from live NAV, the entrant mints at the pre-pending price. Reporting realizes historical pending into NAV, and the entrant can immediately redeem more than they deposited. The deployed B/E tranches add cooldown timing, but the accounting defect is generic to any tranche with pending excess.

### EF-03: Empty-Tranche Pending Excess Capture

Verdict: CONFIRMED, Medium.

The PoC leaves E with zero supply while settlement assigns it historical pending excess. Reporting realizes that excess into E baseline with zero supply. The first later E depositor mints the entire supply and redeems materially more than their deposit after cooldown. This is configuration-sensitive: it requires an excess-share tranche to be empty or near empty during profitable settlements.

### TF-01: Factory-Created Tranches Retain TokenizedStrategy Defaults

Verdict: CONFIRMED, Medium/Low depending deployment use.

The factory stores `performanceFeeRecipient`, but `_configureStrategy` never applies it to the deployed strategy and never clears TokenizedStrategy defaults. The PoC proves a factory-created tranche keeps 10% performance fee, 10 day profit unlock, and `performanceFeeRecipient == address(factory)`, then realizes profit and mints fee shares to the factory instead of the configured treasury. If the factory is only a convenience tool and every created tranche is manually normalized before use, severity drops to Low/ops. If factory-created tranches can be registered and used as-is, Medium is justified.

### DG-01: Reverting Reserve Redeem Blocks Loss Settlement

Verdict: CONFIRMED as deployment-conditional, Medium.

The PoC uses a same-asset ERC4626 mock reserve whose `redeem` reverts. During loss settlement, `_drawReserveToMain` calls `reserveVault.redeem`, causing `settle()` to revert before reserve draw and tranche loss accounting. Because the harmful external behavior is mock evidence, this should be reported as a reserve-adapter compatibility requirement unless a production reserve with equivalent pause/blacklist/async redeem behavior is identified.

## Downgraded Or Rejected Candidates

### Direct Main-Vault Deposit With Receiver = Controller

Verdict: Rejected as standalone Medium+.

`Hook.available_deposit_limit` permits `_receiver == controller` so tranche-routed deposits and reserve deposits can enter the main vault. A direct user deposit with `receiver = controller` would mint main-vault shares to the controller, not the depositor. That can donate value into controller NAV, but by itself it is cost-negative for the caller and does not bypass tranche accounting to withdraw value. It can be an enabler for donation-style value shifts, not a standalone theft path.

### Emergency Pause Without EmergencyAdmin Unpause Wrapper

Verdict: Downgraded to operational/admin risk.

Clean output correctly notes `EmergencyAdmin.pauseVault` only exposes pause, while unpause requires direct Yearn management/emergency authority on the target vault/strategy. This is not permissionless and is only harmful if role operations assume EmergencyAdmin is the only recovery surface. Document as deployment runbook/role-design risk unless production roles lack an independent unpause-capable holder.

### Fee-On-Transfer/Rebasing Asset Accounting

Verdict: Contested/deployment-conditional, not mechanically confirmed here.

The source assumes exact asset deltas through ERC20 and ERC4626 flows. That is a real compatibility constraint, but the clean run did not identify a production non-standard asset in scope. A mock fee token would only prove the expected incompatibility of a non-plain ERC20. For plain underlying assets, this is not a confirmed protocol bug.

## Summary

Validated Medium+ findings: HP-SAC-01, TS-GOV-01, EF-01, EF-02, EF-03, TF-01, and DG-01. DG-01 should be phrased as deployment-conditional reserve compatibility because the reverting reserve behavior is mock/external. Direct main-vault controller-receiver deposit, emergency pause recovery, and non-standard ERC20 behavior should not be reported as standalone Medium+ findings without additional production-specific evidence.
