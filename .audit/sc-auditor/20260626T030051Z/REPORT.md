# sc-auditor Report

Run ID: 20260626T030051Z
Repository: /Users/dudesahn/Documents/GitHub/codex/review/ytranche
Scope: production Solidity under src/ (16 files), excluding tests/scripts/libs/mocks/caches/prior outputs except as build dependencies.
Method: RESOLVE -> SETUP -> MAP -> HUNT -> ATTACK -> VERIFY -> JUDGE -> REPORT.

## Executive Summary

- Verified findings with PoC/proof artifacts: 13
- Confirmed unproven findings: 0
- Detected candidates: 0
- Discarded hypotheses: 3
- Verified severity split: HIGH 4, MEDIUM 4, LOW 5

## Proved Findings

### ED-001: Deposits can capture settlement profit staged outside live tranche NAV

- Severity: HIGH
- Confidence: Likely
- Category: design_tradeoff
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:510-518, src/TrancheStrategy.sol:510-518, src/Hook.sol:510-518, src/periphery/Keeper.sol:510-518
- Proof: foundry_poc (.sc-auditor-work/pocs/ed001/ED001PendingExcessPoC.t.sol)
- Description: TrancheController.settle() records profitable settlement surplus into each tranche's pendingExcess, while liveAssets() and TrancheStrategy._strategyTotalAssets() continue to report only baselineAssets plus target accrual until the tranche report calls realizeExcess(). Because standalone settle() is externally callable by a keeper and user deposits price shares through totalAssets/liveAssets during the gap, a depositor can enter after profit has already been staged but before it is realized, receive shares at stale NAV, and then share in that old profit after report moves pendingExcess into baselineAssets.
- Impact: Existing tranche holders can be diluted out of settlement profit that economically accrued before a new depositor entered. The extractable value is the attacker's pro-rata share of pendingExcess realized after their deposit, bounded by deposit capacity, pendingExcess size, and profit unlock timing.
- Remediation: Prevent share issuance and exits from using a NAV that excludes claimable pendingExcess. Practical options are to include pendingExcess in totalAssets/share pricing and deposit caps, block deposits/mints/withdrawals while pendingExcess is nonzero, force settle() to atomically report all affected tranches, or snapshot pendingExcess to the pre-settlement share supply.
- Verification notes: Proof command passed: forge test --contracts .sc-auditor-work/pocs/ed001 --match-contract ED001PendingExcessPoC --match-test test_exploit_ED_001_depositCapturesPendingExcess -vvv. An initial Setup-based PoC was blocked by missing vyper for the repository's Vyper Yearn vault harness, so the final witness uses a Solidity-only mock main vault while exercising production TrancheController, TrancheStrategy, Hook, and Authorizer. Solodit contrastive searches for matching confirmed and false-positive delayed-profit patterns returned empty result sets, with no timeout.

### HS-AD-001: Blocked settlement lets junior tranches exit before loss waterfall

- Severity: HIGH
- Confidence: Confirmed
- Category: state_machine_gap
- Judge verdict: verified
- DA chain: attack escalated; verify escalated
- Affected code: src/TrancheController.sol:413-585, src/Hook.sol:413-585, src/LockedTrancheStrategy.sol:413-585, src/TrancheStrategy.sol:413-585
- Proof: foundry_poc (.sc-auditor-work/pocs/HS_AD_001_BlockedSettlementStaleWithdrawal.t.sol)
- Description: Loss assignment is not a precondition to tranche withdrawal. In the loss branch, settle() computes a deficit and, if reserve assets exist, calls _drawReserveToMain() before writing tranche loss state. _drawReserveToMain() performs reserveVault.redeem() and VAULT.deposit(); if either external path reverts, the whole settlement reverts before pendingExcess, baselineAssets, or frozen are updated. During that stale window, a junior or equity tranche holder whose cooldown window is open can redeem through the normal tranche withdrawal path. Hook.withdrawCap only checks the tranche's rolling bucket and CONTROLLER.vaultMaxWithdraw(), and TrancheController.withdrawFromTranche() only caps to the caller tranche's stale baseline before redeeming main-vault shares. It does not call settle(), require a successful recent settlement, or bound the withdrawal by trancheCoverage(). The exiting junior holder can therefore receive main-vault assets even when current backing would give that tranche zero coverage, shifting the eventual junior-first loss to remaining senior or tranche holders once settlement later succeeds.
- Impact: At-risk junior/equity holders can avoid losses that the waterfall would assign to them, extracting main-vault liquidity and shifting those losses to remaining tranche holders. The amount is bounded by the stale tranche baseline, the open cooldown bucket, the tranche withdraw rate limit, and CONTROLLER.vaultMaxWithdraw().
- Remediation: Make loss freshness a withdrawal precondition. For example, store a settlement freshness marker and require withdrawals to occur only after successful settlement for the current loss state, or cap withdrawFromTranche by trancheCoverage(msg.sender).covered instead of stale baselineAssets. Consider restructuring settlement so local loss assignment cannot be blocked by optional reserve draw or main-vault deposit failures.
- Verification notes: Proof command: forge test --contracts .sc-auditor-work/pocs/HS_AD_001_BlockedSettlementStaleWithdrawal.t.sol --match-test test_exploit_HS_AD_001 -vvv. Result: PASS, 1 test. Solodit contrastive searches for confirmed and disputed stale-withdrawal/loss-settlement patterns returned no matching results, so no Solodit slug was added.

### HS-AD-002: Late deposits can capture pendingExcess staged before report

- Severity: HIGH
- Confidence: Likely
- Category: accounting_entitlement
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:447-518, src/TrancheStrategy.sol:447-518, src/Hook.sol:447-518, src/periphery/Keeper.sol:447-518
- Proof: foundry_poc (.sc-auditor-work/pocs/HS_AD_002.t.sol)
- Description: Profitable settlement records tranche profit in tranches[].pendingExcess while TrancheStrategy share pricing continues to read CONTROLLER.liveAssets(address(this)), whose _liveAssetsView path excludes pendingExcess. A user who deposits after settle() but before that tranche's report() receives shares priced against live baseline only, then the next report() calls CONTROLLER.realizeExcess() and moves the whole tranche-level pendingExcess into baselineAssets for the now-current share supply. The result is value transfer from pre-settlement holders to late depositors. The path is amplified when excessShareBps sums below MAX_BPS because unallocated profit remains in the main vault and later standalone settlements can progressively reallocate that residual into pendingExcess before report.
- Impact: Late depositors can dilute incumbent tranche holders and extract a pro-rata portion of profit that economically accrued before they entered. The extractable amount is bounded by pendingExcess, deposit capacity/rate limits, and profit unlock timing, but can be material whenever settlement stages large profit before report.
- Remediation: Preserve economic ownership of pendingExcess across the settlement-to-report window: either make settlement and report atomic for all profit allocations, prevent deposits while pendingExcess is nonzero, snapshot pendingExcess to the pre-settlement share supply, or include pendingExcess in totalAssets/deposit-cap accounting until realization.
- Verification notes: Foundry PoC passed with: forge test --contracts .sc-auditor-work/pocs/HS_AD_002.t.sol --match-test test_exploit_HS_AD_002 -vvv. The test stages 100e18 pendingExcess, deposits 100e18 after settlement, reports, and verifies the attacker redeems 150e18, capturing 50e18 of pre-deposit profit. Initial precise Solodit searches for pending-profit late-deposit cases returned no results; broader first-depositor inflation searches found analogous incomplete-asset-base share-pricing precedents.

### HS-AE-001: Pre-settlement tranche exits can shift junior-first losses to senior holders

- Severity: HIGH
- Confidence: Likely
- Category: design_tradeoff
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:413-437, src/TrancheStrategy.sol:413-437, src/Hook.sol:413-437, src/LockedTrancheStrategy.sol:413-437
- Proof: foundry_poc (.sc-auditor-work/pocs/HS-AE-001_poc.t.sol)
- Description: Tranche withdrawals are gated by tranche baseline, Hook rate limits, optional locked-tranche cooldowns, and main-vault deliverable liquidity, but they do not force settlement or cap the exit by post-waterfall trancheCoverage. When backingAssets is already below total tranche claims before keeper settlement, a junior or equity holder can redeem before settle(), causing TrancheController.withdrawFromTranche to debit only that tranche's baseline and pull assets from the main vault. The later settle() computes loss against the remaining claims, so the withdrawn first-loss tranche no longer absorbs the loss it would have absorbed under the junior-first waterfall.
- Impact: A junior or equity tranche holder can avoid losses that should be absorbed first by their tranche and shift those losses to remaining tranches, including more senior holders, whenever a deficit exists before keeper settlement and withdrawal caps allow exit.
- Remediation: Force settlement before tranche withdrawals that can affect coverage, or compute per-tranche withdraw caps from current backingAssets and trancheCoverage so junior/equity tranches cannot withdraw more than their post-waterfall covered amount. The Hook/controller cap should include reserve and senior-claim priority semantics, not only shared vault liquidity.
- Verification notes: Foundry proof passed with: forge test --contracts .sc-auditor-work/pocs/HS-AE-001_poc.t.sol --match-test test_exploit_HS_AE_001 -vvv. Solodit contrastive searches for matching confirmed and invalid/disputed precedents returned no results, so no Solodit references were added.

### HS-AE-002: Repeated settlement reallocates unassigned excess profit into tranche claims

- Severity: MEDIUM
- Confidence: Likely
- Category: design_tradeoff
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:482-518, src/periphery/Keeper.sol:482-518
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_ae_002/RepeatedSettlementPoC.t.sol)
- Description: TrancheController.settle() computes pnl as vaultAssets() minus the sum of tranche baselineAssets plus pendingExcess. On positive pnl it credits each tranche pendingExcess by its configured excessShareBps, but when the sum of excessShareBps is below MAX_BPS the unassigned remainder stays in the main vault rather than being checkpointed in a residual bucket. Because totalClaims only increases by the allocated slice, a later settlement sees the same residual as fresh positive pnl and allocates another slice into pendingExcess. This repeats across direct keeper settlement and also across settle/report cycles, because report realization moves pendingExcess into baselineAssets but still only increases totalClaims by the prior allocated slice. Over time, value intended to remain unassigned in the main vault can be progressively converted into tranche claims.
- Impact: Repeated keeper settlement can progressively transfer an unassigned main-vault surplus into tranche pendingExcess and then baselineAssets, increasing tranche holder claims and reducing the residual surplus that was configured not to be distributed by excessShareBps.
- Remediation: Persist unassigned excess in a residual accounting bucket or include previously-unassigned residual in totalClaim/pnl calculation so it is not repeatedly treated as new profit. Alternatively require total excessShareBps to equal MAX_BPS if all positive surplus is intended to be distributed.
- Verification notes: Foundry PoC passed with repo-matching compiler: `forge test --root .sc-auditor-work/pocs/hs_ae_002 -C . --use 0.8.23 --remappings @openzeppelin/=lib/openzeppelin-contracts/ --remappings @yearn-vaults/=lib/yearn-vaults-v3/contracts/ --match-test test_exploit_HS_AE_002_repeatedSettlementReallocatesSameProfit -vvv` => 1 passed, 0 failed. Earlier default-root run compiled but did not discover hidden-path tests; broader -C . run was abandoned because it swept unrelated dependency/prior PoC sources. Solodit contrastive searches for confirmed and invalid repeated-profit-allocation findings returned empty result sets.

### HS-CB-001: Withdraw hook fail-closes on bad strategy queue before idle withdrawal sizing

- Severity: MEDIUM
- Confidence: Likely
- Category: other
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/Hook.sol:211-219, src/libraries/VaultV3WithdrawLimit.sol:211-219
- Proof: foundry_poc (.sc-auditor-work/pocs/HS_CB_001.t.sol)
- Description: Hook.available_withdraw_limit is called by the Yearn main vault before the vault checks whether the requested withdrawal can be served from idle assets. The hook then computes the owner's full max-withdrawable amount through VaultV3WithdrawLimit.maxWithdraw, which iterates the entire selected strategy queue whenever the owner's full balance exceeds totalIdle. A single inactive queue entry or an active strategy whose maxRedeem, balanceOf, or convertToAssets view reverts therefore reverts the hook and the parent withdrawal, even for a small withdrawal that would otherwise be covered by idle vault liquidity. The issue is a liveness failure rather than direct theft: withdrawable idle liquidity can be made inaccessible until the queue, hook, or strategy is fixed.
- Impact: Temporary withdrawal denial of service for owners whose full vault balance exceeds idle liquidity. Idle assets that could satisfy small withdrawals are blocked until the queue, bad strategy, or hook configuration is repaired. No direct asset theft was shown.
- Remediation: Make the hook-side queue simulation fail softly: skip inactive entries and use low-level/staticcall wrappers around strategy maxRedeem, balanceOf, and convertToAssets so a bad strategy contributes zero additional liquidity rather than reverting the entire hook. Preserve the accumulated idle/successful-strategy amount and let the vault's actual withdrawal path enforce hard failures when a requested amount truly needs the bad strategy.
- Verification notes: Proof command passed: forge test --contracts .sc-auditor-work/pocs --match-test test_exploit_HS_CB_001 -vvv. Solodit corroboration searches returned no directly relevant precedent; the finding rests on local source anchors and the Foundry PoC.

### HS-CB-002: Synchronous reserve and main-vault calls can block loss settlement before tranche losses commit

- Severity: MEDIUM
- Confidence: Likely
- Category: design_tradeoff
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:523-585
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_cb_002/HS_CB_002.t.sol)
- Description: On the loss path, TrancheController.settle() computes the reserve draw and calls _drawReserveToMain() before it reduces tranche pendingExcess, baselineAssets, or frozen flags. _drawReserveToMain() synchronously calls the configured reserve vault and then the main vault. If any of reserveVault.maxRedeem, reserveVault.previewWithdraw, reserveVault.redeem, or VAULT.deposit reverts, the whole settlement reverts and the loss waterfall is not committed, leaving stale tranche loss state until the external dependency recovers or governance changes configuration.
- Impact: A reverting reserve-vault or main-vault path can indefinitely delay loss settlement, leaving stale tranche loss accounting and requiring dependency recovery or governance intervention before the junior-first waterfall can be applied. The standalone issue is primarily liveness/accounting freshness; it can become more severe when composed with exits that rely on stale pre-settlement tranche state.
- Remediation: Decouple loss accounting from reserve movement failure. Options include an explicit reserve-draw failure branch that commits a deterministic fallback loss treatment, a staged settlement state machine that records loss before external movement and finalizes reserve recovery separately, or stronger governance/runtime validation that the configured reserve vault and main-vault path cannot revert during required synchronous settlement.
- Verification notes: Foundry PoC passed: forge test --root .sc-auditor-work/pocs/hs_cb_002 --match-test test_exploit_HS_CB_002 -vvv. Two tests show reserveVault.redeem and VAULT.deposit reverts both leave baselineAssets at 100 ether and frozen false, while the same reserve scenario succeeds and reduces baselineAssets to 90 ether once the revert is cleared. Solodit contrastive searches for ERC4626 reserve settlement DoS and external-call-before-accounting settlement DoS returned no matching results.

### HS-TOS-002: Illiquid same-asset reserve vault can remain counted while tranches absorb settlement loss

- Severity: MEDIUM
- Confidence: Likely
- Category: config_dependent
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:220-584, src/interfaces/IReserveVault.sol:220-584, src/Hook.sol:220-584
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_tos_002/HS_TOS_002.t.sol)
- Description: TrancheController accepts any nonzero reserve vault whose ERC4626 asset equals ASSET, but the settlement path later treats reserveVault.convertToAssets(balanceOf(controller)) as immediately usable first-loss backing. If the selected same-asset ERC4626 reports positive assets while maxRedeem is lower than previewWithdraw for the intended draw, _drawReserveToMain redeems only the available shares and settle subtracts only the actual received amount from loss. The residual loss is then charged to junior-to-senior tranche claims even though reserveAssets can still report backing held by the controller. The repository documents the reserve as synchronously redeemable, but that stronger semantic requirement is not enforced at selection or settlement time.
- Impact: During a loss settlement, junior and then senior tranches can absorb loss and freeze even while the controller still reports reserve assets that were expected to absorb first. This can prematurely reduce tranche claims, distort coverage/backing views, and leave reserve backing stranded until separate operator action or future liquidity restores redemption.
- Remediation: Constrain reserveVault to an explicitly supported synchronous reserve implementation or allowlist, and make settlement atomic with the reserve accounting assumption. If reserveAssets is counted for loss absorption, _drawReserveToMain should either deliver the full counted amount or revert/defer loss allocation rather than charging the shortfall to tranches while the reserve remains reported.
- Verification notes: DA verdict sustained with total score -1. Foundry proof command `forge test --contracts .sc-auditor-work/pocs/hs_tos_002 --match-test test_exploit_HS_TOS_002_reserveClaimCanRemainWhileTrancheAbsorbsLoss -vvv` passed: 1 test passed, 0 failed, 0 skipped. Initial `forge test --match-path .sc-auditor-work/pocs/hs_tos_002/HS_TOS_002.t.sol --match-test test_exploit_HS_TOS_002_reserveClaimCanRemainWhileTrancheAbsorbsLoss -vvv` compiled but did not discover tests because the PoC directory is outside Foundry's default test source roots. Anchored Solodit searches for ERC4626 reserve-vault liquidity/invalid variants returned no results and did not time out.

### ED-003: Tranche withdraw limit overstates zero-loss exit capacity under latent main-vault loss

- Severity: LOW
- Confidence: Likely
- Category: economic_differential
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/Hook.sol:183-190, src/TrancheController.sol:183-190, src/TrancheStrategy.sol:183-190, src/libraries/VaultV3WithdrawLimit.sol:183-190
- Proof: foundry_poc (.sc-auditor-work/pocs/ed003/ED003WithdrawCapLossBound.t.sol)
- Description: TrancheStrategy.availableWithdrawLimit delegates to Hook.withdrawCap, which caps tranche exits by the tranche's rolling bucket and TrancheController.vaultMaxWithdraw. The controller computes vaultMaxWithdraw with VAULT.maxRedeem(address(this)), whose Yearn V3 default max_loss is MAX_BPS, so the cap reflects loss-tolerant redemption capacity. The main vault direct hook path has a separate maxLoss-aware available_withdraw_limit using VaultV3WithdrawLimit.maxWithdraw, but tranche withdrawals cannot pass the caller's maxLoss into Hook.withdrawCap. Under a latent main-vault loss, the direct vault zero-loss limit can be 0 while the tranche still advertises the full loss-tolerant amount; a zero-loss tranche withdrawal then reverts in TokenizedStrategy._withdraw after the controller receives less than requested, and a high-maxLoss caller receives the under-delivered amount.
- Impact: Zero-loss tranche exits can be over-advertised during latent main-vault loss states, causing failed withdrawals for conservative callers and under-delivery for callers that explicitly tolerate the loss. No profitable attacker path was identified.
- Remediation: Make Hook.withdrawCap or TrancheController.vaultMaxWithdraw conservative with respect to losses, for example by using the main vault's maxWithdraw(address(this), 0) or an equivalent maxLoss-aware helper. If loss-tolerant caps are intentionally desired, expose a separate loss-tolerant preview and keep the ERC4626-style maxWithdraw path no-loss conservative.
- Verification notes: PoC command passed: forge test --contracts .sc-auditor-work/pocs/ed003 --match-test test_exploit_ED003_trancheCapIgnoresCallerLossBound -vvv. Result: 1 test passed, 0 failed. Initial setup-based PoC compiled but could not run because vyper was not installed; rewritten PoC uses a local mock vault to exercise production TrancheStrategy, TrancheController, and Hook logic. Solodit contrastive searches for confirmed and disputed maxWithdraw/maxLoss patterns returned no results.

### HS-AE-004: Loose tranche balances bypass per-tranche deposit caps and desync controller accounting

- Severity: LOW
- Confidence: Likely
- Category: accounting_entitlement
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheStrategy.sol:89-90, src/TrancheController.sol:89-90, src/Hook.sol:89-90
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_ae_004/HS_AE_004.t.sol)
- Description: TokenizedStrategy deposits transfer the user's explicit assets, then call deployFunds with the strategy's entire loose asset balance. TrancheStrategy forwards that full loose balance to TrancheController.depositFromTranche, and the controller increments the tranche baseline by the full amount before depositing it into the main vault. Hook deposit caps and post-deposit metering, however, are evaluated against the explicit deposit and the tranche totalAssets view before the loose balance has been swept. As a result, an allowed depositor can direct-transfer assets to a tranche, make a small capped deposit, and cause the controller to credit baselineAssets above the configured per-tranche deposit cap while TokenizedStrategy.lastTotalAssets initially increases only by the explicit deposit. This is not direct theft because the attacker supplies the loose assets, but it bypasses an opt-in risk/exposure cap and can turn the unmetered loose balance into share-backed NAV for a first or sole tranche holder.
- Impact: An allowed depositor can exceed a configured per-tranche aggregate deposit cap and temporarily split controller baseline accounting from TokenizedStrategy deposit accounting. The path does not mint free value; the attacker supplies the loose assets. The security impact is risk-limit bypass and possible redistribution of future tranche accrual/profit toward existing or first-depositor shares above the intended cap.
- Remediation: Do not let a normal capped deposit deploy pre-existing loose balances as tranche principal without metering them. Practical fixes are to pass only the explicit deposit amount to controller.depositFromTranche, sweep loose donations through a separate explicit donation/report path, or make Hook/controller consume and enforce caps against the actual amount credited to baselineAssets.
- Verification notes: Proof command succeeded: forge test --contracts .sc-auditor-work/pocs/hs_ae_004 --match-test test_exploit_HS_AE_004_looseBalanceBypassesTrancheDepositLimit -vvv => 1 passed, 0 failed. Initial hidden-path discovery command compiled but matched no tests; a setup-based PoC attempt was blocked by missing vyper, so the final witness uses a standalone Solidity main-vault mock. Solodit targeted searches for exact loose-balance cap bypass returned no results; broader donation/inflation searches returned only contrastive precedents.

### HS-CB-004: Batch keeper report loop rolls back settlement when any tranche report reverts

- Severity: LOW
- Confidence: Likely
- Category: callback_liveness
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/periphery/Keeper.sol:19-28
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_cb_004/HS_CB_004.t.sol)
- Description: Keeper.settleAndReport first calls CONTROLLER.settle and then synchronously calls report on every tranche returned by getTranchesByPriority. The helper has no try/catch, no range selection, and no ability to skip a failing tranche. If any registered tranche report reverts, the revert bubbles through the helper and rolls back the prior settlement and any earlier successful reports in the same transaction. A real tranche report can revert through the inherited BaseHealthCheck path when the reported assets are outside configured profit/loss bounds, so this is not limited to malicious mock tranches. The impact is a low-severity keeper liveness failure because the helper is authorized and operators can bypass it with direct settlement and targeted remediation of the failing report.
- Impact: A temporarily reverting tranche report prevents Keeper.settleAndReport from making any settlement/report progress, delaying accounting updates and excess realization until operators bypass or remediate the failing tranche.
- Remediation: Decouple settlement from the report loop, or isolate each tranche report with try/catch and emit per-tranche failure events so one reverting report does not roll back settlement and earlier report progress.
- Verification notes: Proof command passed: forge test --contracts .sc-auditor-work/pocs/hs_cb_004 --match-test test_exploit_HS_CB_004_batchReportRevertRollsBackSettle -vvv. Result: 1 test passed, 0 failed. An integration-style Setup-based witness was attempted first but was blocked before execution by missing local vyper for Yearn V3 FFI, so the retained witness uses scratchpad mocks around the production Keeper helper to prove the rollback property.

### HS-SC-003: Unchecked cooldown share downcast truncates enforced cooldown amount

- Severity: LOW
- Confidence: Likely
- Category: semantic_consistency
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/LockedTrancheStrategy.sol:156-167
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_sc_003/HS_SC_003_Truncation.t.sol)
- Description: LockedTrancheStrategy.startCooldown accepts a uint256 share amount and only checks that the caller owns at least that many strategy shares. It then stores the amount as uint128 without a range check. For a caller with more than type(uint128).max shares, the cooldown record keeps only the low 128 bits while the event and call input represent the full amount. Later cooldown enforcement in availableWithdrawLimit, _postWithdrawHook, and _preTransferHook uses the truncated cooldown.shares value, so only the low 128 bits are treated as cooled. This is a cooldown policy/accounting mismatch rather than direct asset theft, because the caller must already own an extraordinary share balance and the truncated high bits are not withdrawable as matured cooldown shares.
- Impact: A high-supply holder can create a cooldown request/event for more than type(uint128).max shares while only the low 128 bits are stored and enforced. This can make cooldown status and transfer/withdraw enforcement diverge for oversized balances, but it does not by itself extract protocol assets and requires an extraordinary share balance.
- Remediation: Range-check _shares before constructing UserCooldown or use OpenZeppelin SafeCast.toUint128(_shares). If uint128 storage is only a packing optimization, reject values above type(uint128).max rather than silently truncating them.
- Verification notes: Proof command: forge test --root .sc-auditor-work/pocs/hs_sc_003 --match-test test_exploit_HS_SC_003_uint128TruncatesCooldownShares -vvv. Outcome: PASS, 1 test passed and 0 failed. Solodit contrastive searches for confirmed and disputed unsafe downcast/cooldown-share patterns returned empty result sets, so no Solodit precedent was added.

### HS-TOS-003: Exact reserve funding can consume loose controller assets or revert with fee-on-transfer assets

- Severity: LOW
- Confidence: Likely
- Category: token_integration
- Judge verdict: verified
- DA chain: attack sustained; verify sustained
- Affected code: src/TrancheController.sol:271-401
- Proof: foundry_poc (.sc-auditor-work/pocs/hs_tos_003/HS_TOS_003.t.sol)
- Description: TrancheController routes caller-supplied asset amounts through exact downstream deposits without measuring the actual ASSET balance delta received by the controller. In fundReserve(uint256), a nonstandard underlying that takes a fee when transferring to the controller can make the controller receive less than _amount; the subsequent reserveVault.deposit(_amount, address(this)) either reverts because the controller is short or consumes any loose controller ASSET balance to satisfy the exact deposit. depositFromTranche(uint256) has the same exact-amount pull/deposit shape after crediting tranche.baselineAssets, though direct calls are restricted to registered tranches. This is a token-integration failure rather than a broad profit exploit: it requires a deployment with fee-on-transfer/rebasing/balance-changing ASSET behavior, and the proven public reserve path does not grant the funder a claim on the consumed loose assets.
- Impact: Deployments using fee-on-transfer, rebasing, blacklistable, or otherwise balance-changing underlying assets can have reserve funding or tranche deposit routing revert. If the controller has loose ASSET, exact downstream deposits can consume that loose balance to make a caller-supplied amount succeed, so accounting/events reflect _amount rather than the actual fresh asset delta. The proven public reserve path has no direct attacker profit, so severity is low.
- Remediation: Either explicitly reject unsupported token models in deployment/configuration documentation and runtime checks, or use balance-delta accounting in fundReserve and depositFromTranche. For support, compute received by measuring ASSET.balanceOf(address(this)) before/after transferFrom, approve/deposit received, and update tranche/reserve accounting based on received. If exact standard ERC20 behavior is required, revert when received != _amount.
- Verification notes: DA checkpoint written to .sc-auditor-work/checkpoints/attack-HS-TOS-003-da.json. Foundry command `forge test --contracts .sc-auditor-work/pocs/hs_tos_003 --match-contract HS_TOS_003_Test -vvv` passed: 2 tests passed, 0 failed, 0 skipped. Earlier default hidden-path invocations compiled but matched no tests, so the successful command uses --contracts to point Foundry at the assigned PoC directory. Solodit contrastive searches after local anchoring returned no results for `fee-on-transfer token ERC4626 deposit exact amount vault accounting` and `fee-on-transfer token finding invalid false positive unsupported token`.

## Confirmed (Unproven)

None.

## Detected Candidates

None.

## Design Tradeoffs

- ED-001 (HIGH): Deposits can capture settlement profit staged outside live tranche NAV. Tradeoff: TrancheController.settle() records profitable settlement surplus into each tranche's pendingExcess, while liveAssets() and TrancheStrategy._strategyTotalAssets() continue to report only baselineAssets plus target accrual until the tranche report calls realizeExcess(). Because standalone settle() is externally callable by a keeper and user deposits price shares through totalAssets/liveAssets during the gap, a depositor can enter after profit has already been staged but before it is realized, receive shares at stale NAV, and then share in that old profit after report moves pendingExcess into baselineAssets.
- HS-AE-001 (HIGH): Pre-settlement tranche exits can shift junior-first losses to senior holders. Tradeoff: Tranche withdrawals are gated by tranche baseline, Hook rate limits, optional locked-tranche cooldowns, and main-vault deliverable liquidity, but they do not force settlement or cap the exit by post-waterfall trancheCoverage. When backingAssets is already below total tranche claims before keeper settlement, a junior or equity holder can redeem before settle(), causing TrancheController.withdrawFromTranche to debit only that tranche's baseline and pull assets from the main vault. The later settle() computes loss against the remaining claims, so the withdrawn first-loss tranche no longer absorbs the loss it would have absorbed under the junior-first waterfall.
- HS-AE-002 (MEDIUM): Repeated settlement reallocates unassigned excess profit into tranche claims. Tradeoff: TrancheController.settle() computes pnl as vaultAssets() minus the sum of tranche baselineAssets plus pendingExcess. On positive pnl it credits each tranche pendingExcess by its configured excessShareBps, but when the sum of excessShareBps is below MAX_BPS the unassigned remainder stays in the main vault rather than being checkpointed in a residual bucket. Because totalClaims only increases by the allocated slice, a later settlement sees the same residual as fresh positive pnl and allocates another slice into pendingExcess. This repeats across direct keeper settlement and also across settle/report cycles, because report realization moves pendingExcess into baselineAssets but still only increases totalClaims by the prior allocated slice. Over time, value intended to remain unassigned in the main vault can be progressively converted into tranche claims.
- HS-CB-002 (MEDIUM): Synchronous reserve and main-vault calls can block loss settlement before tranche losses commit. Tradeoff: On the loss path, TrancheController.settle() computes the reserve draw and calls _drawReserveToMain() before it reduces tranche pendingExcess, baselineAssets, or frozen flags. _drawReserveToMain() synchronously calls the configured reserve vault and then the main vault. If any of reserveVault.maxRedeem, reserveVault.previewWithdraw, reserveVault.redeem, or VAULT.deposit reverts, the whole settlement reverts and the loss waterfall is not committed, leaving stale tranche loss state until the external dependency recovers or governance changes configuration.

## Discarded

### HS-CB-003: Locked tranche withdrawal callback executes before cooldown state is consumed

- Original severity: MEDIUM
- Attack status: invalidated_by_attack
- Skeptic verdict: refuted
- Judge verdict: discarded
- DA chain: attack invalidated; verify invalidated
- Dismissal reason: ATTACK and VERIFY both invalidated the finding.

### HS-TOS-001: ERC4626 share-price reads directly drive settlement profit and loss accounting

- Original severity: MEDIUM
- Attack status: invalidated_by_attack
- Skeptic verdict: refuted
- Judge verdict: discarded
- DA chain: attack invalidated; verify invalidated
- Dismissal reason: ATTACK and VERIFY both invalidated the finding.
- Negative/counter witness: .sc-auditor-work/pocs/hs_tos_001/HS_TOS_001_DonationWitness.t.sol

### HS-TOS-004: Persistent maximum approvals expose all held underlying to immutable external spenders

- Original severity: LOW
- Attack status: invalidated_by_attack
- Skeptic verdict: refuted
- Judge verdict: discarded
- DA chain: attack invalidated; verify invalidated
- Dismissal reason: ATTACK and VERIFY both invalidated the finding.
- Negative/counter witness: .sc-auditor-work/pocs/hs_tos_004/HS_TOS_004_Invalidation.t.sol

## Static Analysis Summary

- Slither: available; counts {"critical":0,"high":0,"medium":8,"low":29,"informational":1}.
- Aderyn: available; counts {"critical":0,"high":5,"medium":0,"low":11,"informational":0}.
- Checklist: loaded; items 370.
- Warnings: solc-select not found; skipped compiler switch to 0.8.23..
- Static-analysis output was treated as input signal only. Reported findings above are ATTACK/VERIFY/JUDGE outputs; raw scanner noise remains in the artifact bundle.

## System Map Summary

- Components: 17
- External surfaces: 87
- Auth surfaces: 29
- External call sites: 57
- Value-flow edges: 14
- Protocol invariants: 14
- Audit units: 36

## Artifact Index

- `summary.json`: machine-readable run summary.
- `findings-verified.json`: verified findings with attack, verify, and judge records.
- `findings-discarded.json`: discarded hypotheses with attack, verify, and judge records.
- `all-findings-with-da.json`: all attack, verify, and judge records.
- `checkpoints/`: full current-run sc-auditor checkpoints.
- `raw/`: current-run raw static-analysis artifacts.
- `pocs/`: PoC and counter-proof test files produced during ATTACK/VERIFY.

