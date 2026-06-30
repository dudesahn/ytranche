# Human Pages Clean-Room Findings

## Method note

This report was assembled from the clean-run Human Pages artifacts only. I used `.audit/human-pages-clean/agent_outputs/*.md`, `.audit/human-pages-clean/static_analysis.md`, `.audit/human-pages-clean/poc_results.md`, `.audit/human-pages-clean/fp_gate_review.md`, `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol`, and source/dependency files needed to pin evidence. Prior audit outputs and synthesis artifacts were intentionally excluded.

Only validated or plausible findings are normalized below.

## Validation command

Primary PoC command:

```bash
env PYTHONWARNINGS=ignore ETHERSCAN_API_KEY= PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:/Library/Frameworks/Python.framework/Versions/3.13/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/Library/Frameworks/Python.framework/Versions/3.9/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/Library/Apple/usr/bin:/usr/local/MacGPG2/bin:/Users/dudesahn/.local/bin:/Users/dudesahn/.codex/tmp/arg0/codex-arg0r6u2Id:/Users/dudesahn/.nvm/versions/node/v13.14.0/bin:/Users/dudesahn/.foundry/bin:/Users/dudesahn/Documents/GitHub/other/trueblocks-core/bin:/Applications/Codex.app/Contents/Resources forge test --contracts .audit/human-pages-clean/poc_tests --match-contract HumanPagesCleanPoCs --offline -vv
```

Passing tests from that run:

- `test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending`
- `test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff`
- `test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss`
- `test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess`
- `test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess`
- `test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory`
- `test_DG_01_revertingReserveRedeemBlocksLossSettlement`

## Findings

### HP-SAC-01: pending core-role holder can assign arbitrary live governance/default admin and remain pending

- severity: Medium
- status: validated

Evidence:

- `grantRole()` routes core role claims through `_grantTwoStepRole()`: `src/periphery/Authorizer.sol:93-100`
- `_grantTwoStepRole()` never requires `account == msg.sender`, then revokes the pending role from `account` instead of the caller: `src/periphery/Authorizer.sol:114-123`
- the PoC proves a pending governance holder can install `eve`, remain pending, and later overwrite governance again with `bob`: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:50-69`

Impact:

A nominated pending governance or pending default-admin address can finalize the handoff to an arbitrary third party while keeping its own pending role. That leaves latent privileged authority after what should have been a one-time two-step transfer and breaks the single-holder invariant the handoff design implies.

Remediation:

Require `account == msg.sender` for core-role claims, or revoke the pending role from `msg.sender` after a successful claim. Apply the same fix to both governance and default-admin paths because they share the helper.

Validation:

- source trace: `src/periphery/Authorizer.sol:93-123`
- PoC: `test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending`

### TS-GOV-01: stale immutable tranche governance can still rotate hooks after Authorizer handoff

- severity: Medium
- status: validated

Evidence:

- each tranche stores an immutable `GOVERNANCE` address: `src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:60-66`
- `setHook()` authorizes only that immutable address: `src/TrancheStrategy.sol:77-82`
- the PoC transfers Authorizer governance to `carol`, shows `carol` cannot call `setHook()`, then proves the old `governance` address still can and can brick redemption with a blocking hook: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:72-98`

Impact:

Control-plane handoff through `Authorizer` does not move hook-rotation power. A stale old governor key can retain operational control over tranche exit policy even after the rest of the system considers governance transferred.

Remediation:

Remove the immutable local governance slot and key `setHook()` off `Authorizer`, or add a governed hook-rotation handoff path that can move tranche hook authority together with the shared governance plane.

Validation:

- source trace: `src/TrancheStrategy.sol:47-82`
- PoC: `test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff`

### EF-01: junior holders can redeem before settlement and avoid the intended loss waterfall

- severity: High
- status: validated

Evidence:

- `withdrawFromTranche()` debits only the caller tranche baseline and immediately redeems from the shared main vault: `src/TrancheController.sol:413-436`
- `settle()` is the only path that socializes loss reserve-first and junior-first: `src/TrancheController.sol:482-559`
- `Hook.withdrawCap()` does not check tranche coverage or unsettled losses: `src/Hook.sol:183-190`
- the PoC shows E-tranche shares redeemed before settlement return near principal, while the same shares redeemed after settlement return zero: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:100-132`

Impact:

Once a main-vault loss is economically real but before `controller.settle()` runs, junior holders can exit at pre-waterfall pricing and leave the loss to the remaining holders. This defeats the intended junior-first absorption order during operational settlement gaps.

Remediation:

Block or haircut withdrawals when tranche coverage is stale after vault loss events, or ensure loss recognition and controller settlement occur atomically before junior exits become possible. A weaker mitigation is to pause junior withdrawals around report/settlement operations.

Validation:

- source trace: `src/TrancheController.sol:413-436`, `src/TrancheController.sol:482-559`, `src/Hook.sol:183-190`
- PoC: `test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss`

### EF-02: entrants can deposit after settle and before report to capture historical pending excess

- severity: Medium
- status: validated

Evidence:

- profitable `settle()` writes excess to `pendingExcess`: `src/TrancheController.sol:497-514`
- `pendingExcess` is not live NAV until tranche `report()` calls `realizeExcess()`: `src/TrancheController.sol:447-457`, `src/TrancheStrategy.sol:101-106`
- the PoC settles profit, deposits a new entrant before report, then shows the entrant redeems more than deposited once report realizes the pending excess: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:134-166`

Impact:

Historical profit can be purchased at a stale price by an entrant who deposits after settlement but before report. That dilutes incumbents and lets the attacker harvest value they did not economically earn.

Remediation:

Either incorporate pending excess into mint pricing, disallow deposits whenever a tranche has nonzero pending excess, or make settlement plus all affected tranche reports atomic from the perspective of new entrants.

Validation:

- source trace: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-514`, `src/TrancheStrategy.sol:101-106`
- PoC: `test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess`

### EF-03: a zero-supply excess tranche can bank historical profit for its first later depositor

- severity: Medium
- status: validated

Evidence:

- settlement allocates profit by `excessShareBps` without requiring positive tranche supply: `src/TrancheController.sol:501-514`
- report realizes that pending excess into baseline even when supply was zero: `src/TrancheController.sol:447-457`
- the PoC shows E receives pending excess with zero supply, realizes it, then the first later depositor captures and withdraws that prior value: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:168-199`

Impact:

Any excess tranche that is empty during profitable settlements can accumulate value for a later first depositor, allowing the next entrant to take previously generated profit without having borne the strategy risk or time exposure.

Remediation:

Skip excess allocation to zero-supply tranches, or escrow unrealized excess until the tranche has nonzero supply and allocate only pro rata to then-current holders.

Validation:

- source trace: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:501-514`
- PoC: `test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess`

### TF-01: factory-created tranches keep TokenizedStrategy defaults and route performance fees to the factory

- severity: Medium
- status: validated

Evidence:

- the factory stores `performanceFeeRecipient` but never applies it to deployed strategies: `src/TrancheFactory.sol:27`, `src/TrancheFactory.sol:44`, `src/TrancheFactory.sol:97-100`
- the factory also never zeroes performance fee or profit unlock time, unlike the direct deployment script: `script/Deploy.s.sol:59-70`
- upstream TokenizedStrategy initializes `profitMaxUnlockTime = 10 days` and persists a nonzero `performanceFeeRecipient`: `lib/tokenized-strategy/src/TokenizedStrategy.sol:466-489`
- the PoC shows a factory-created tranche keeps 10% performance fee, 10-day unlock, and mints fee shares to the factory rather than the configured treasury: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:201-242`

Impact:

A factory-created tranche can go live with economically different behavior than the repo's intended deployment baseline, including unintended fee extraction to the factory address and delayed profit unlocking.

Remediation:

Normalize fresh strategies inside `_configureStrategy()` by explicitly setting fee recipient, performance fee, and profit unlock time, or remove the dead factory `performanceFeeRecipient` storage and document that post-deploy normalization is mandatory before registration.

Validation:

- source trace: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:97-100`, `script/Deploy.s.sol:59-70`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:466-489`
- PoC: `test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory`

### DG-01: unsupported reserve-vault behavior can revert loss settlement

- severity: Medium
- status: plausible

Evidence:

- `setReserveVault()` checks only that the reserve is same-asset and that the prior reserve is empty: `src/TrancheController.sol:220-227`
- during loss settlement the controller assumes reserve `redeem()` and redeposit into the main vault succeed synchronously: `src/TrancheController.sol:525-529`, `src/TrancheController.sol:574-584`
- the PoC uses a same-asset ERC-4626 reserve mock whose `redeem()` reverts and shows `controller.settle()` reverts before the loss waterfall can proceed: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:32-44`, `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:244-258`

Impact:

A reserve adapter with pause, blacklist, async redemption, or other redeem-time failure semantics can freeze loss settlement precisely when reserve support is needed most. That can delay accounting updates and downstream recovery actions during loss periods.

Remediation:

Constrain supported reserve adapters more tightly, add pre-registration/runtime checks for synchronous redeemability, or make settlement resilient to reserve draw failure by isolating reserve support from the tranche-loss accounting path.

Validation:

- source trace: `src/TrancheController.sol:220-227`, `src/TrancheController.sol:525-529`, `src/TrancheController.sol:574-584`
- PoC: `test_DG_01_revertingReserveRedeemBlocksLossSettlement`

## Omitted clean-room leads

The clean-run artifacts discussed several lower-confidence or deployment-specific ideas that were intentionally not normalized here, including direct main-vault donations to the controller, emergency pause recovery ergonomics, and fee-on-transfer/rebasing asset incompatibility. Those were excluded because the clean-room verifier did not support a concrete theft/loss path in this repo configuration.
