# Deduped Audit Findings Report

Date: 2026-06-25

Repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`

Inputs synthesized:

- dot-context: `.context/outputs/1/audit-report.md`, `.context/outputs/1/findings.json`
- Plamen Light: `.audit/plamen-runs/light-forced-5.5/report_index.md`, `report_critical_high.md`, `report_medium.md`, `report_low_info.md`
- Plamen Core: `.audit/plamen-runs/core-2026-06-25/report_index.md`, `report_critical_high.md`, `report_medium.md`, `report_low_info.md`
- Plamen Core forced sonnet/haiku 5.5: `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/report_index.md`, `report_critical_high.md`, `report_medium.md`, `report_low_info.md`
- solidity-auditor: `.audit/findings/codex-xray-solidity-auditor-a24f859.md`
- Nemesis: `.audit/findings/nemesis-latest-schlag-a24f859.md`
- QuillShield: `.audit/quillshield-skills-run.md`
- Codex Security: `.audit/codex-security/a24f859da9d9_20260624T160843Z/report.md`, `findings.json`
- Human Pages: `.audit/human-pages/findings.md`, `.audit/human-pages/findings.jsonl`, `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol`
- Human Pages clean-room: `.audit/human-pages-clean/findings.md`, `.audit/human-pages-clean/findings.jsonl`, `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol`
- ZeroSkills: `.audit/zeroskills-ytranche-20260625.md`
- sc-auditor clean run: `.audit/sc-auditor/20260626T030051Z/REPORT.md`, `summary.json`, `findings-verified.json`, `findings-discarded.json`, `all-findings-with-da.json`

Core integration note: the normal Core run produced a broad set with many `CONTESTED` / report-blocked labels, while the forced sonnet/haiku 5.5 Core run produced a narrower set with two High and six Medium body findings. Both are integrated below, but contested Core-only items are marked as such instead of being treated as PoC-equivalent.

Clean-room note: the second Human Pages run was produced after the seeded Human Pages report was already stored. Discovery/validation/reporting were delegated to fresh `fork_context: false` subagents with prompts that excluded `.audit/human-pages/`, `.audit/synthesis/`, `.audit/findings/`, `.audit/plamen*`, `.scratchpad/`, `x-ray/`, and `AUDIT_REPORT-*` until the clean bundle was complete.

## Framing

Codex Security's threat model is useful as the report frame: the meaningful security boundaries are live governance handoff, tranche accounting and settlement timing, shared Yearn vault ingress/egress, factory activation defaults, emergency/keeper operations, and locked-tranche exit policy. The x-ray artifacts remain useful as the code map, while the threat model gives the risk map.

## Current HEAD Remediation Pass

Reviewed current HEAD `ee49dd8` (`fix: factory`) against the audited report baseline `a24f859`. The post-audit commit stack marks five report findings remediated:

- F-01 is remediated by `d902490`, which moves tranche hook rotation to the shared `Authorizer` path and updates both factory and direct deployment wiring to pass the shared authorizer into tranche constructors.
- F-02 is remediated by `c8c204c` and covered by additional tests in `d902490`, which make core role claims self-only and disable direct revocation of live core roles.
- F-05 is remediated by `ee49dd8` for the reported factory fee-recipient/default-performance-fee path: tranche constructors now zero `performanceFee`, so factory-created tranches cannot mint performance-fee shares to the factory or an unapplied recipient.
- F-16 is remediated by `e349f74`, then preserved through the `10ba9c8` rename from frozen/unfrozen state to accrual-paused state, by emitting the matching event when profitable settlement resumes accrual.
- F-23 is remediated by `b39a79f`, which makes the locked-tranche transfer hook ignore expired cooldown records.

No other finding is marked remediated in this pass. The remaining changed production paths are constructor plumbing, README/test coverage, behavior-locking coverage, CI hygiene, or terminology-only changes; the relevant production paths for the other findings remain materially open based on this review.

Local test note: focused `forge test` execution passed with `ETH_RPC_URL=https://ethereum.publicnode.com` for `test_factory_performanceFeeDefaultsToZero`, `test_expiredCooldown_doesNotLockTransfers`, and `test_sweep_protectsMainVaultToken`. The first attempt against the default Alchemy endpoint failed only because that endpoint returned HTTP 429 quota errors.

## Tool Scoring

This is a heuristic detection score, not an absolute quality ranking. It rewards deduped, source-backed findings and gives less weight to leads/watchlist items.

Scoring formula:

- High finding: 5 points
- Medium finding: 3 points
- Low finding: 1 point
- Hygiene/watchlist item: 0.5 points
- Confirmed or PoC-backed item: 1.0x
- Static/code-trace item: 0.8x
- Contested/report-blocked item: 0.6x
- Lead/watchlist/deferred item: 0.4x
- Unverified/appendix-only item: 0.25x

| Rank | Tool | Weighted Score | What It Was Best At | Notes |
|---:|---|---:|---|---|
| 1 | sc-auditor clean run | 37.0 | Fresh Map-Hunt-Attack pass with ATTACK PoCs plus skeptic/judge verification | Verified 13 findings with proof artifacts, discarded 3 hypotheses, promoted repeated-settlement retained-profit from suppressed to a report finding, and added stronger reserve/withdraw/cooldown corroboration. |
| 2 | Plamen Core | 28.1 | Broad Core-methodology pass across settlement, reserve, authority, control-plane, and observability issues | Highest breadth after integrating Core. Many body items are explicitly contested/report-blocked, so this is breadth-weighted rather than validation-weighted dominance. |
| 3 | Plamen Light | 26.8 | Broad coverage across authority, settlement, exits, factory, events, and operational surfaces | Highest breadth among the earlier runs, but Core supersedes some of its code-trace-only items. |
| 4 | Human Pages clean-room | 22.4 | Fresh source-only reproduction of authority/accounting/factory issues | Seven local PoCs passed. Independently reproduced F-01 through F-05, added the empty-tranche profit variant under F-03, and promoted reserve-adapter settlement liveness to a plausible finding. |
| 5 | Human Pages seeded | 22.4 | PoC validation of the highest-risk authority/accounting paths | Best incremental confidence boost in the seeded synthesis: it validated four High findings with local PoCs and added two lower-confidence leads. |
| 6 | Plamen Core forced sonnet/haiku 5.5 | 20.2 | Narrower Core run that strongly reinforced the two main settlement-accounting Highs | Less broad than normal Core, but cleaner on the top two Highs and useful for settlement/direct-deposit edge cases. |
| 7 | solidity-auditor | 17.8 | Sharp accounting and access-control candidates | Found the strongest `Authorizer` handoff issue and junior loss-window issue; also produced useful leads. |
| 8 | ZeroSkills | 17.4 | Focused storage-safety and paired-operation corroboration | No new standalone deduped finding, but independently reinforced F-02, F-03, F-04, F-07/F-08, F-12/F-13, and the repeated-settle semantics issue now promoted by sc-auditor. |
| 9 | Codex Security | 16.8 | Threat-model-driven authority, cooldown, and factory findings | Best structured threat model and clean final artifacts; runtime testing was blocked by missing `vyper` during that run. |
| 10 | dot-context | 10.0 | Focused high-confidence PoC findings | Small set, high signal: two High findings with PoCs. |
| 11 | Nemesis | 7.2 | Latest-commit/factory-focused regression review | Good for change-focused issues; found hook authority and factory fee defaults with isolated PoCs. |
| 12 | QuillShield | 4.3 | Rubric coverage, negative lanes, release/ops hygiene | Better as a checklist/rubric layer than as a standalone finding generator. |

Remediated-only ranking:

This table counts only findings currently marked `[REMEDIATED]`: F-01, F-02, F-05, F-16, and F-23. It uses the same base severity points above, but ignores still-open findings and does not apply confidence multipliers. The goal is to answer which tools found issues the protocol later fixed.

| Rank | Tool | Remediated Severity Score | Remediated Findings Count | Remediated Findings | Notes |
|---:|---|---:|---:|---|---|
| 1 | Human Pages clean-room | 13 | 3 | F-01, F-02, F-05 | Best remediation-confirmed overlap among fresh/PoC-backed runs. |
| 2 | Human Pages seeded | 13 | 3 | F-01, F-02, F-05 | Same remediated set as clean-room, but with the seeded-context caveat already noted above. |
| 3 | Codex Security | 13 | 3 | F-01, F-02, F-05 | Strong authority/factory overlap with issues later fixed. |
| 4 | solidity-auditor | 13 | 3 | F-01, F-02, F-05 | Hit the remediated authority and factory-fee themes. |
| 5 | Plamen Core | 10 | 4 | F-01, F-05, F-16, F-23 | Highest remediated finding count, with lower-severity observability/cooldown fixes included. |
| 6 | Nemesis | 8 | 2 | F-01, F-05 | Focused latest-commit review overlapped with both remediated factory/hook issues. |
| 7 | Plamen Core forced sonnet/haiku 5.5 | 7 | 3 | F-01, F-16, F-23 | Captured the remediated hook, event, and expired-cooldown items. |
| 8 | Plamen Light | 6 | 2 | F-01, F-16 | Broad early coverage caught hook authority and profit-path event remediation. |
| 9 | dot-context | 5 | 1 | F-01 | One High remediated hit. |
| 10 | ZeroSkills | 5 | 1 | F-02 | One High remediated hit. |

Tools not listed in the remediated-only table currently have zero findings marked `[REMEDIATED]`; this mostly reflects that their strongest confirmed items remain open rather than that they were low-signal overall.

Practical takeaway: use x-ray plus Codex Security threat model as shared orientation, then run the other tools independently for discovery. For final reporting, use the threat model to group findings by trust boundary and x-ray to keep references grounded in code structure.

## Human Pages Clean-Room Delta

The clean-room run is useful as an independence check. It found the same core authority and settlement/accounting issues without reading the seeded report, then added two materially useful refinements:

- F-03 now includes the zero-supply excess-tranche variant: profitable settlement can assign pending excess to an empty excess tranche, and the first later depositor can capture that historical value.
- Reserve-vault settlement liveness is no longer only deferred: the clean verifier produced a mock-backed PoC showing `settle()` reverts if a same-asset ERC4626 reserve reverts on `redeem()`. This remains deployment-conditional unless a production reserve has matching pause, blacklist, async, or revert behavior.
- The direct `receiver == controller` main-vault deposit lead should stay below standalone Medium without another value-extraction path. The clean verifier found it cost-negative by itself because the shares are minted to the controller, not the caller.

Clean-room finding map:

| Human Pages clean ID | Deduped placement | Integration note |
|---|---|---|
| HP-SAC-01 | F-02 | Validated redirect-and-retain handoff path; seeded Human Pages also covers pending-holder revoke/bricking. |
| TS-GOV-01 | F-01 | Validated old immutable tranche governance retaining hook-rotation power after `Authorizer` handoff. |
| EF-01 | F-04 | Validated junior pre-settlement exit before loss waterfall. |
| EF-02 | F-03 | Validated post-settle/pre-report pending-excess capture. |
| EF-03 | F-03 | Added zero-supply excess-tranche first-depositor capture variant. |
| TF-01 | F-05 | Validated factory-created tranche default fee/unlock drift and fee shares minted to the factory. |
| DG-01 | F-18 | Promoted reserve-vault redeem failure from deferred lead to deployment-conditional Medium. |

## Plamen Core Delta

The two completed Core runs mostly reinforced existing findings, but they added several useful deltas:

- Normal Core reinforced F-01, F-03, F-04, F-05, F-06, F-10, F-11, F-15, F-16, and F-18, and added the F-19 unsettled-profit configuration issue plus F-22/F-23 operational-observability items.
- Forced Core reinforced F-03, F-04, F-08, F-11, F-15, and F-16, contributed the F-20 manual-unfreeze and F-21 reserve-migration items, and kept hook-authority as an unverified Medium due to a missing verifier shard.
- Normal Core's reserve and event findings are often marked `CONTESTED`; this report preserves them as operational or observability findings unless another run supplied stronger proof.
- Forced Core's direct-controller-deposit finding is kept as F-08 context, but Human Pages clean-room still limits it below standalone Medium+ without a separate extraction path.

## ZeroSkills Delta

ZeroSkills was run as three focused lanes against the first-party yTranche source:

- `code-sleuth` reproduced the `Authorizer` pending-role storage integrity issue in F-02, the stale cooldown-record lifecycle issue in F-12/F-23, and the cooldown downcast/type-safety lead in F-13.
- `symmetry-sniper` reproduced the operation-pair asymmetry behind stale pending-excess capture in F-03, pre-settlement loss exits in F-04, and direct main-vault versus tranche capacity coupling in F-07/F-08. It also reached the repeated-settlement remainder behavior now promoted to F-24 after sc-auditor produced an ATTACK/VERIFY-sustained PoC.
- `vyper-vanguard` produced no first-party yTranche finding. The repo vendors Yearn V3 Vyper code and compiles it in tests, but there is no yTranche-authored `.vy` or `.vyi` source under `src/`; the relevant risks remain at the Solidity integration boundary already covered by F-07, F-08, F-11, and F-18.

ZeroSkills does not change the deduped finding count. Its main value is independent confidence on storage-state integrity and paired-operation symmetry classes.

## sc-auditor Delta

The clean sc-auditor run used the repo-local Map-Hunt-Attack pipeline over production Solidity under `src/`, with MAP and HUNT gates respected, one ATTACK lane per selected hotspot, and a skeptic/judge VERIFY pass. Its final bundle is `.audit/sc-auditor/20260626T030051Z/`.

Summary:

- 13 verified findings with Foundry PoC or counter-proof artifacts.
- 3 hypotheses discarded by ATTACK plus VERIFY/JUDGE: locked-tranche callback-before-consumption reentrancy, generic ERC4626 share-price donation profit, and persistent max-approval spender exposure.
- The run materially reinforces F-03, F-04, F-06, F-08, F-11, F-13, and F-18.
- The run promotes repeated settlement of retained excess from a suppressed product-semantics lead to F-24 because ATTACK and VERIFY both sustained a local PoC.

sc-auditor finding map:

| sc-auditor ID | Deduped placement | Integration note |
|---|---|---|
| ED-001 | F-03 | Verified settlement-to-report pending-excess capture with PoC. |
| HS-AD-002 | F-03 | Verified late deposits capturing staged `pendingExcess`; overlaps ED-001. |
| HS-AD-001 | F-04 / F-18 | Verified blocked reserve draw can extend the pre-loss-withdrawal window. |
| HS-AE-001 | F-04 | Verified pre-settlement exits shifting junior-first losses. |
| HS-CB-004 | F-06 | Verified batch helper rollback when one tranche report reverts. |
| HS-AE-004 | F-08 | Verified loose tranche balance deployment bypassing per-tranche deposit caps as a Low ingress-control subcase. |
| HS-CB-001 | F-11 | Verified hook withdraw-cap fail-closed behavior when the simulated strategy queue has a bad entry. |
| ED-003 | F-11 | Verified loss-tolerant vault capacity can overstate zero-loss tranche exits. |
| HS-CB-002 | F-18 | Verified reserve/main-vault external calls can block loss accounting before loss writes. |
| HS-TOS-002 | F-18 | Verified same-asset but illiquid reserve semantics can leave reserve counted while tranches absorb loss. |
| HS-TOS-003 | F-18 | Verified exact reserve funding assumptions around loose assets and fee-on-transfer/rebasing behavior as Low reserve/token-integration risk. |
| HS-SC-003 | F-13 | Verified unchecked `uint128` cooldown-share downcast with PoC. |
| HS-AE-002 | F-24 | Verified repeated settlement reallocating retained excess into tranche claims. |
| HS-CB-003 | Discarded | ATTACK and VERIFY both invalidated callback-before-consumption exploitability. |
| HS-TOS-001 | Discarded | ATTACK and VERIFY both invalidated generic ERC4626 donation/share-price profit. |
| HS-TOS-004 | Discarded | ATTACK and VERIFY both invalidated persistent max approvals as a standalone exploit. |

## Findings

### F-01 [REMEDIATED]: Old governance can still rotate tranche hooks after `Authorizer` handoff

Highest reported severity: High

Remediation status: Remediated by source review in latest commit `d902490` (`fix: read me and auth`).

Found by: dot-context, Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5, solidity-auditor, Nemesis, Codex Security, Human Pages seeded, Human Pages clean-room

Key references:

Current remediation evidence:

- `src/TrancheStrategy.sol:12` imports `Authorized`.
- `src/TrancheStrategy.sol:32` makes `TrancheStrategy` inherit `Authorized`.
- `src/TrancheStrategy.sol:64-72` accepts the shared authorizer in the constructor and initializes `Authorized(_authorizer)`.
- `src/TrancheStrategy.sol:91-97` gates `setHook()` with `isAuthorized(GOVERNANCE_ROLE)`.
- `src/TrancheFactory.sol:29-30` stores immutable `AUTHORIZER` instead of immutable governance.
- `src/TrancheFactory.sol:56-96` passes `AUTHORIZER` into new atomic and locked tranche deployments and emits it in deployment events.
- `script/Deploy.s.sol:116-140` passes `address(deployed.authorizer)` into direct tranche deployments.
- `src/test/Authorizer.t.sol:59-78` proves old governance cannot rotate the hook after `Authorizer` governance transfers, while the new governance can.
- `src/test/TrancheFactory.t.sol:182-192` proves factory-created atomic and locked tranches receive the shared authorizer.

Original validation artifacts:

- `src/periphery/Authorizer.sol:64-77` defines live role admin and `isAuthorized` semantics.
- `src/periphery/Authorizer.sol:93-127` implements mutable two-step governance/default-admin handoff.
- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:45-64` validates that new `Authorizer` governance cannot rotate the hook while old immutable governance still can.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:72-98` independently validates the same stale hook authority and blocked-redemption impact.

Description:

Original issue: most protocol control surfaces use the shared `Authorizer`, so after a governance handoff the new live governance should be the effective superuser. Tranche hook rotation did not follow that model. Each tranche stored the constructor-time governance address immutably and used it directly for `setHook()`. After `Authorizer` governance moved, the old governance address could still replace the hook, while the new governance could be unable to repair a bad hook.

Latest commit status: the tranche no longer stores a separate immutable governance address for hook rotation. `setHook()` now checks the shared `Authorizer` governance role, and both factory-created and directly deployed tranches receive the same deployed authorizer.

Impact:

The hook controls deposit caps, withdraw caps, and post-flow metering. A retired or compromised old governance key can freeze or distort tranche ingress/egress by setting a bad hook, and live governance cannot recover unless it also controls the old immutable address.

Suggested fix / remaining rollout note:

The recommended source-level fix has been applied for current and future deployments: hook rotation now uses the same live authority source as the rest of the protocol. Any tranche deployed from the pre-fix code would still need migration or redeployment so hook authority moves to the live authorizer.

### F-02 [REMEDIATED]: `Authorizer` two-step handoff lets pending holders redirect or brick core roles

Highest reported severity: High

Remediation status: Remediated by source review in post-audit commit `c8c204c` (`fix: authorizer`), with additional regression-test coverage in latest commit `d902490`.

Found by: solidity-auditor, Codex Security, Human Pages seeded, Human Pages clean-room, ZeroSkills code-sleuth

Key references:

Current remediation evidence:

- `src/periphery/Authorizer.sol:93-109` routes live governance/default-admin claims through `_grantTwoStepRole()` and keeps pending core roles single-holder.
- `src/periphery/Authorizer.sol:114-117` disables direct `revokeRole()` for live governance/default-admin roles.
- `src/periphery/Authorizer.sol:122-135` requires `account == msg.sender`, revokes the pending role from the claimant, revokes the previous live holder, and asserts the live role remains single-holder.
- `src/test/Authorizer.t.sol:112-158` covers pending-holder direct revoke and third-party claim rejection.
- `src/test/Authorizer.t.sol:176-233` covers self-pending no-op claims and one-live-holder retention.

Original validation artifacts:

- At audited baseline `a24f859`, `src/periphery/Authorizer.sol` let a pending core-role holder claim the live role for an arbitrary account and inherited direct live core-role revocation.
- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:8-25` validates redirect-and-retain behavior.
- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:28-42` validates pending-holder revoke bricking.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:50-69` independently validates redirect-and-retain behavior.

Description:

Original issue: the two-step role claim intends for a nominated pending holder to become the sole live governance or default-admin holder. Instead, a pending holder could call `grantRole(liveRole, arbitraryAccount)`. `_grantTwoStepRole` granted the live role to the arbitrary account and revoked the pending role from that arbitrary account, not from the pending caller. Separately, because pending roles administered live roles and `revokeRole` was inherited, a pending holder could revoke the only live holder and leave the live core role with zero members.

Current HEAD status: core role claims are now self-only, pending authority is cleared from the claimant, previous live holders are revoked through the guarded handoff path, and direct revocation of live governance/default-admin roles is disabled.

Impact:

A nominated or compromised pending core-role holder can install an unapproved third party, retain latent replacement authority, or brick governance/default-admin recovery. This is not public-user access, but it breaks the core handoff invariant exactly where handoff safety matters most.

Suggested fix / remaining rollout note:

The recommended source-level fix has been applied for current and future deployments. Any `Authorizer` deployed from the pre-fix code would still need migration or replacement because the bug is in persistent access-control logic.

### F-03: Stale profit accounting lets deposits capture profit they did not earn

Highest reported severity: High

Found by: dot-context, Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5, solidity-auditor lead, Human Pages seeded, Human Pages clean-room, ZeroSkills symmetry-sniper, sc-auditor

Key references:

- `src/TrancheController.sol:30-33` documents that pending excess is excluded from live NAV until report.
- `src/TrancheController.sol:67-70` stores `pendingExcess` outside live NAV.
- `src/TrancheController.sol:316-320` exposes `liveAssets`.
- `src/TrancheController.sol:447-457` realizes pending excess only during tranche `report()`.
- `src/TrancheController.sol:482-518` records settlement surplus into `pendingExcess`.
- `src/TrancheController.sol:592-598` computes live NAV from baseline and target accrual only.
- `src/TrancheStrategy.sol:97-106` prices total assets from `CONTROLLER.liveAssets` and realizes excess only in `_harvestAndReport`.
- `src/Hook.sol:176-180` and `src/Hook.sol:298-302` use tranche/current vault assets for deposit cap headroom.
- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:67-83` validates a post-settle/pre-report depositor capturing pending excess.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:134-166` independently validates post-settle/pre-report pending-excess capture.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:168-199` validates the zero-supply excess-tranche variant.
- `.audit/plamen-runs/core-2026-06-25/report_index.md` reports normal Core H-01 and related settlement-pricing variants.
- `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/report_index.md` reports forced Core H-02 and M-05 for pending-excess share pricing and cap accounting.
- `.audit/sc-auditor/20260626T030051Z/pocs/ed001/ED001PendingExcessPoC.t.sol` validates settlement-to-report pending-excess capture.
- `.audit/sc-auditor/20260626T030051Z/pocs/HS_AD_002.t.sol` validates late deposits capturing staged `pendingExcess`.

Description:

There are adjacent stale-profit windows. Before settlement, externally earned Yearn vault profit can exist in the main vault while tranche `totalAssets()` still reads only controller live assets. After settlement, profit can be assigned to a tranche as `pendingExcess`, but that amount is still excluded from live tranche NAV and cap calculations until the tranche reports. A depositor in either window can mint shares against a stale price and then participate in profit economically earned or assigned before they joined.

The clean-room run also validated a sibling zero-supply variant: `settle()` can assign `pendingExcess` to an excess-share tranche with no supply, then `report()` realizes that historical value into baseline before the first later depositor mints the entire supply.

Impact:

Existing holders can be diluted by new deposits during a keeper-created settle/report gap or before external vault profit is settled into tranche accounting. dot-context, Human Pages, and sc-auditor all verified the post-settle/pre-report variant with PoCs.

Suggested fix:

Choose one consistent accounting invariant and enforce it at every entrypoint. Strong options are: make settlement and all affected tranche reports atomic; block deposits into a tranche while `pendingExcess > 0`; include pending excess and already-earned vault surplus in the share-pricing view; or force settlement/report before deposits when controller vault assets exceed settled claims. Add regression tests that deposit between settle and report and before settlement of external profit.

### F-04: Junior or lower-priority holders may exit before unsettled loss waterfall is applied

Highest reported severity: High

Found by: solidity-auditor, Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5, Human Pages seeded, Human Pages clean-room, ZeroSkills symmetry-sniper, sc-auditor

Key references:

- `src/Hook.sol:183-190` caps tranche withdrawals by tranche rate limit and `CONTROLLER.vaultMaxWithdraw()`, not by priority coverage.
- `src/TrancheStrategy.sol:148-158` exposes the hook withdraw cap as tranche available withdraw limit.
- `src/TrancheController.sol:360-380` can compute priority-aware tranche coverage, but this is not used by withdrawal caps.
- `src/TrancheController.sol:413-436` debits the withdrawing tranche baseline and redeems from the main vault.
- `src/TrancheController.sol:519-559` applies losses later through reserve and reverse-priority tranche waterfall.
- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:86-106` validates a junior exit before settlement leaving the remaining loss to senior/remnant holders.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:100-132` independently validates the same junior pre-settlement loss exit.
- `.audit/plamen-runs/core-2026-06-25/report_index.md` reports normal Core H-02.
- `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/report_index.md` reports forced Core H-01.
- `.audit/sc-auditor/20260626T030051Z/pocs/HS-AE-001_poc.t.sol` validates pre-settlement exits shifting junior-first losses.
- `.audit/sc-auditor/20260626T030051Z/pocs/HS_AD_001_BlockedSettlementStaleWithdrawal.t.sol` validates the reserve-blocked settlement variant that extends the stale exit window.

Description:

The intended loss waterfall applies junior-first loss assignment during `settle()`. Before settlement, withdrawal limits are based on rate limits and main-vault deliverability. A lower-priority tranche may therefore exit against stale face-value claims before the controller applies the pending loss waterfall. The later settlement then assigns remaining loss to holders who stayed.

Impact:

This creates a timing incentive to exit before settlement when the shared vault has suffered losses. Human Pages and sc-auditor validated the path locally with PoCs: a lower-priority holder exits near face value before settlement, then settlement leaves the remaining loss with senior/remnant holders.

Suggested fix:

Force settlement before withdrawals when `backingAssets() < totalClaims()` or when vault loss conditions are detected. Alternatively, have `withdrawCap` include `trancheCoverage` so each tranche can only exit up to currently covered claim. Add tests where the main vault is impaired, junior withdraws before settlement, and the post-settlement loss allocation is checked.

### F-05 [REMEDIATED]: Factory-created tranches retain Yearn default fee settings unless repaired

Highest reported severity: Medium

Remediation status: Remediated for the reported factory fee-recipient/default-performance-fee path in latest commit `ee49dd8` (`fix: factory`). The fix zeros tranche `performanceFee` in the tranche constructor, making the previously unapplied `performanceFeeRecipient` irrelevant for factory-created tranches. This does not claim that factory deployments are fully production-configured; factory provenance/default synchronization concerns remain tracked under F-09/F-10/F-17.

Found by: Nemesis, solidity-auditor lead, Codex Security, Plamen Core, Human Pages seeded lead, Human Pages clean-room

Key references:

Current remediation evidence:

- `src/TrancheFactory.sol:31-33` no longer stores a `performanceFeeRecipient` default.
- `src/TrancheFactory.sol:98-101` configures keeper, emergency admin, and pending management for new tranches.
- `src/TrancheStrategy.sol:79-80` directly initializes TokenizedStrategy storage with `performanceFee = 0`.
- `src/test/TrancheFactory.t.sol:217-225` asserts factory-created atomic and locked tranches have zero performance fee.

Original validation artifacts:

- `lib/tokenized-strategy/src/BaseStrategy.sol:131-134` initializes management, performance fee recipient, and keeper to `msg.sender`.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:482-491` defaults to 10 day profit unlock and 1000 bps performance fee.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1268-1312` mints performance-fee shares to the configured recipient.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:201-242` validates retained defaults and fee shares minted to the factory.

Description:

Original issue: the factory stored a desired `performanceFeeRecipient`, but `_configureStrategy()` never applied it. Because factory deployment made the factory `msg.sender` to the inherited Yearn strategy constructor, factory-created tranches started with the factory as fee recipient and inherited default performance fee/profit unlock settings. Direct deployment scripts explicitly repaired these settings, which suggested factory output was not production-configured by default.

Current HEAD status: tranche construction now sets `performanceFee` to zero before any registration-sensitive management setter can be called. With a zero performance fee, profitable reports cannot mint fee shares to the factory or to an unapplied fee recipient.

Impact:

If operators register/open a factory-created tranche without manual repair, profitable reports can mint fee shares to the factory and dilute users. Fee value may also be stranded if the factory has no recovery path for strategy shares.

Suggested fix / remaining rollout note:

The source-level fee-dilution path has been closed for current and future tranche deployments. If nonzero performance fees are later intended, the factory should reintroduce explicit fee recipient/fee-bps parameters and tests. Factory deployment provenance, stale defaults, and production activation runbook concerns remain covered by F-09, F-10, and F-17.

### F-06: Batch `settleAndReport()` has brittle liveness assumptions

Highest reported severity: Medium / operational

Found by: Plamen Light, Plamen Core, Nemesis, QuillShield watchlist, sc-auditor

Key references:

- `src/periphery/Keeper.sol:19-28` settles once, then reports every tranche in one loop.
- `src/TrancheFactory.sol:97-100` sets an initial keeper, but strategy-local management can later change strategy keeper/emergency settings.
- `src/TrancheController.sol:482-563` makes `settle()` a standalone keeper entrypoint.
- `script/Deploy.s.sol:90-91` leaves keeper and emergency role setup as operator follow-ups.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_cb_004/HS_CB_004.t.sol` validates that one reverting tranche report rolls back the batch helper's settlement and prior report progress.

Description:

The batch helper assumes that every registered tranche can be reported by the shared keeper and that each report passes inherited strategy health checks. One diverged keeper, unconfigured health-check bound, or report revert rolls back the whole batch. This also matters because `settle()` is callable standalone; if operators use direct settlement without reports, it can create the stale pending-excess window in F-03.

Impact:

The issue is primarily liveness and operational safety. Failed batch reporting can delay settlement/report completion, and direct settle usage can expose timing windows that atomic settle-and-report would have avoided. sc-auditor verified the rollback property as a Low-severity keeper-liveness issue.

Suggested fix:

Define the supported operational path explicitly. Either make the production settlement path atomic and robust, or split settlement from reports with explicit state that blocks deposits while reports are pending. Add per-tranche report failure handling or preflight checks. Add tests for loss settlement, default health-check limits, divergent keeper settings, and large tranche counts.

### F-07: Direct main-vault withdrawals can consume capacity used for tranche exits

Highest reported severity: Medium

Found by: Codex Security, ZeroSkills symmetry-sniper

Key references:

- `src/Hook.sol:183-190` makes tranche withdraw cap depend on `CONTROLLER.vaultMaxWithdraw()`.
- `src/TrancheController.sol:333-336` computes controller deliverability from `VAULT.maxRedeem(address(this))`.
- `src/Hook.sol:211-219` applies the `withdrawRateLimit[address(VAULT)]` bucket to main-vault withdrawals.
- `src/Hook.sol:249-258` consumes the bucket keyed by `msg.sender`; for the main vault hook, that key is the vault.

Description:

Direct main-vault withdrawals and tranche exits can share the same main-vault withdraw-rate capacity. A direct main-vault holder can consume the `address(VAULT)` withdrawal bucket, reducing `VAULT.maxRedeem(controller)` and therefore reducing every tranche's observed exit capacity.

Impact:

Under finite main-vault withdraw limits, direct vault activity can temporarily deny tranche exits even when tranche-local limits have headroom. Codex Security rated this medium with medium confidence because product policy around shared egress capacity may be intentional.

Suggested fix:

Separate direct main-vault egress capacity from controller/tranche egress capacity. Options include distinct rate-limit buckets, reserving controller capacity, or making `vaultMaxWithdraw()` ignore direct-user bucket consumption when calculating tranche exit capacity. Add tests where direct vault withdraws happen before tranche exits.

### F-08: Direct main-vault deposits can bypass or consume tranche ingress controls

Highest reported severity: Medium / chain-dependent lead requiring validation

Found by: Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5, solidity-auditor lead, Human Pages seeded lead, ZeroSkills symmetry-sniper lead, sc-auditor; Human Pages clean-room rejected standalone Medium+

Key references:

- `src/Hook.sol:176-180` caps tranche deposit headroom by main-vault deposit headroom.
- `src/Hook.sol:196-208` skips `open` and `allowed` checks when `_receiver == address(CONTROLLER)`.
- `src/Hook.sol:227-244` meters deposits by `msg.sender`.
- `src/Hook.sol:298-302` calculates shared deposit-limit headroom from the target vault's total assets.
- `src/TrancheController.sol:581-584` temporarily sets `reserveDepositInProgress` for reserve-to-main deposits.
- `.audit/plamen-runs/core-forced-sonnet-haiku-5.5-2026-06-25/report_index.md` reports forced Core M-02 for direct controller deposits entering accounting as profit.
- `.audit/plamen-runs/core-2026-06-25/report_low_info.md` reports normal Core L-02 for open direct deposits exhausting tranche ingress headroom without increasing controller exposure.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_ae_004/HS_AE_004.t.sol` validates a Low-severity loose-tranche-balance path where direct-transferred assets are swept during a small allowed deposit and bypass per-tranche deposit caps.

Description:

The main-vault deposit hook treats `receiver == controller` as a trusted controller-routed deposit path. That is appropriate for tranche deposits and explicit reserve movement, but if an unintended direct main-vault deposit can set `receiver` to the controller, it bypasses the main-vault `open`/allowlist branch. Separately, normal Core noted that ordinary direct main-vault deposits can consume the same shared main-vault ingress headroom used by tranche deposits, delaying tranche ingress even when tranche-local limits still have room. sc-auditor added a distinct Low-severity ingress-control subcase: pre-existing loose assets in a tranche can be swept into controller baseline during a small capped deposit, so the amount credited to tranche baseline can exceed the amount actually checked by the deposit cap.

Impact:

Exploitability depends on exact Yearn vault hook behavior and whether external users can deposit to the controller receiver. The conservative risk is an admission-control blind spot and potential forced accounting injection.

Clean-room update: the verifier rejected the direct `receiver == controller` path as a standalone Medium+ finding. A direct user deposit with `receiver == controller` mints main-vault shares to the controller, not the caller, so the direct action is cost-negative unless combined with a separate extraction path. The sc-auditor loose-balance variant is kept here as a verified Low cap-bypass/risk-limit issue, not as a free-value mint.

Suggested fix:

Narrow the controller-receiver exception. Require a controller-owned in-progress flag for every controller-receiver main-vault deposit, or check the caller/source so only expected tranche/controller flows bypass `open` and `allowed`. For tranche deposits, meter and credit exactly the assets being checked by the cap, or explicitly separate loose-balance sweep/donation handling from capped deposits. Add tests for closed vault, unallowed receiver, reserve deposit, direct `receiver == controller` attempts, and pre-existing loose tranche balances.

### F-09: Factory deployment provenance and operator defaults can be mistaken for canonical membership

Highest reported severity: Medium/watchlist

Found by: Plamen Light, QuillShield

Key references:

- `src/TrancheFactory.sol:50-58` deploys arbitrary controller/hook tranches and marks `isDeployedTranche`.
- `src/TrancheFactory.sol:64-81` does the same for locked tranches.
- `src/TrancheFactory.sol:89-94` lets factory-local `management` update factory defaults.
- `src/periphery/Authorizer.sol:75-77` defines protocol authorization separately from factory-local management.

Description:

Factory deployment mappings indicate factory provenance, not canonical membership in a specific controller/hook system. The factory also keeps local defaults that are not automatically synchronized with `Authorizer` role migrations.

Impact:

Downstream integrations, UIs, keepers, or allowlists could mistake factory provenance for safe protocol membership. Future factory deployments can also inherit stale manager/keeper/default values after protocol authority has moved.

Suggested fix:

Either enforce canonical controller and hook in the factory, or rename/document mappings as provenance only. Consider making factory defaults read from `Authorizer` or requiring explicit deployment manifests for production tranches. Add tests and deployment assertions that registered tranches use the expected controller, hook, keeper, management, and emergency admin.

### F-10: Tranche-local Yearn management can drift from central protocol authority

Highest reported severity: High contested / Medium operational

Found by: Plamen Light, Plamen Core

Key references:

- `src/periphery/EmergencyAdmin.sol:21-23` documents that the shared emergency admin must be set as each strategy's emergency admin.
- `src/periphery/EmergencyAdmin.sol:34-58` forwards emergency actions to target vaults/strategies.
- `src/TrancheFactory.sol:97-100` initially configures emergency admin on factory-created strategies.
- `src/LockedTrancheStrategy.sol:107-118` exposes cooldown and withdrawal-window controls through tranche-local Yearn management.
- `script/Deploy.s.sol:61-72` explicitly sets emergency admin for direct deployments.
- `.audit/plamen-runs/core-2026-06-25/report_index.md` reports normal Core H-04 as a contested control-plane mismatch.

Description:

The shared `EmergencyAdmin` contract is only effective if target vaults/strategies recognize it as their emergency authority. Strategy-local Yearn management can later change inherited strategy emergency admin, keeper, fee recipient, and management settings, while locked tranches also expose cooldown controls through local management. If those settings drift from the central `Authorizer` authority model, protocol-level roles may no longer reflect who can affect operational safety and exits.

Impact:

During an incident, the shared emergency path can be unavailable for a tranche, and central governance/operator assumptions can be wrong about who controls strategy-local settings. Normal Core rated the broader control-plane mismatch High but contested; this report keeps it as operational unless deployment intent says all authority must follow `Authorizer`.

Suggested fix:

Add monitoring and invariant tests that every registered tranche still points to the shared emergency admin. Consider restricting or wrapping emergency-admin changes for production tranches, or having `EmergencyAdmin` expose preflight checks that reject unsupported targets before operators rely on them.

### F-11: `maxWithdraw()` / withdraw-cap signaling can overstate executable no-loss withdrawals

Highest reported severity: Medium

Found by: Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix, sc-auditor

Key references:

- `src/Hook.sol:183-190` reports tranche withdraw cap from rate limit and controller deliverability.
- `src/TrancheController.sol:333-336` derives deliverability from `VAULT.maxRedeem(controller)`.
- `src/TrancheController.sol:428-436` redeems from the main vault and transfers only what was received.
- `src/libraries/VaultV3WithdrawLimit.sol:17-70` mirrors Yearn queue withdraw-limit logic with `_maxLoss`.
- `src/TrancheStrategy.sol:148-158` exposes hook cap through the strategy's available withdraw limit.
- `.audit/sc-auditor/20260626T030051Z/pocs/ed003/ED003WithdrawCapLossBound.t.sol` validates that tranche caps can overstate zero-loss exit capacity under latent main-vault loss.
- `.audit/sc-auditor/20260626T030051Z/pocs/HS_CB_001.t.sol` validates that hook-side withdraw-limit simulation can fail-close on one bad strategy queue entry before idle withdrawal sizing.

Description:

The hook/controller capacity path can indicate positive withdraw capacity even when the inherited standard asset-denominated withdraw path may revert under no-loss semantics or deliver less than the requested amount through loss-aware redemption behavior. sc-auditor also verified a liveness subcase where hook-side queue simulation can revert on one inactive/reverting strategy entry before the parent vault checks whether a small requested withdrawal could be served from idle liquidity. Together these are integration mismatches between capacity signaling, queue simulation, and the exact callable withdraw route.

Impact:

Routers and frontends can show an executable `maxWithdraw`-style amount that fails or behaves unexpectedly when the underlying Yearn exit realizes loss. A bad strategy queue entry can also temporarily deny otherwise idle-covered withdrawals until operators repair the queue or hook configuration.

Suggested fix:

Align reported withdraw capacity with the no-loss semantics of the standard withdraw overload, or route users toward `redeem`/loss-tolerant withdrawal flows. Make hook-side queue simulation fail softly where possible, skipping inactive/reverting strategy views instead of reverting the whole hook for idle-covered exits. Add tests under impaired vault conditions covering `maxWithdraw`, `withdraw`, `redeem`, max-loss variants, and bad strategy queue entries.

### F-12: Stale cooldown records can be reused after cooldowns are disabled and re-enabled

Highest reported severity: Medium

Found by: Codex Security, ZeroSkills code-sleuth

Key references:

- `src/LockedTrancheStrategy.sol:107-111` allows management to set `cooldownDuration`.
- `src/LockedTrancheStrategy.sol:130-145` bypasses cooldown limits when duration is zero.
- `src/LockedTrancheStrategy.sol:156-169` creates cooldown records.
- `src/LockedTrancheStrategy.sol:214-220` transfer hook returns early when cooldowns are disabled.

Description:

When management sets `cooldownDuration` to zero, transfers bypass cooldown enforcement and stale user cooldown records remain. A user can start a cooldown, transfer shares while cooldown is disabled, reacquire shares before the old window expires, and use the old record to withdraw without a fresh cooldown.

Impact:

The locked-tranche exit delay can be bypassed across a temporary disable/re-enable cycle. This requires management action, but cooldown toggles are plausible operational events.

Suggested fix:

Version cooldown records with a `cooldownEpoch` and increment it whenever cooldown settings are disabled or materially changed. Treat old-epoch records as invalid. Alternatively, clear cooldown records on disable or continue enforcing/clearing transfer-side records even when duration is zero. Add tests for start, disable, transfer, re-enable, reacquire, and withdraw.

### F-13: Cooldown casts and window bounds can corrupt records at extreme values

Highest reported severity: Low/Medium depending assumptions

Found by: QuillShield, Plamen Light, ZeroSkills code-sleuth, sc-auditor

Key references:

- `src/LockedTrancheStrategy.sol:69-72` stores cooldown fields as `uint64`, `uint64`, and `uint128`.
- `src/LockedTrancheStrategy.sol:95-98` bounds cooldown duration max and withdrawal window min only.
- `src/LockedTrancheStrategy.sol:114-118` bounds withdrawal window min only.
- `src/LockedTrancheStrategy.sol:163-167` casts timestamps and shares into narrowed fields.
- `src/LockedTrancheStrategy.sol:206-210` subtracts `uint128(_shares)`.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_sc_003/HS_SC_003_Truncation.t.sol` validates unchecked cooldown-share truncation.

Description:

`startCooldown(uint256)` accepts a `uint256` share amount, but stores it as `uint128`. Timestamps are also narrowed to `uint64`, while `withdrawalWindow` has no upper bound. At extreme balances or settings, records can truncate or wrap into invalid cooldown state.

Impact:

Practical reachability may be low under realistic asset supplies, but this is a defensive type-safety issue in an exit-control component. sc-auditor kept it Low after proving the truncation shape.

Suggested fix:

Use `SafeCast` or explicit checks for `_shares <= type(uint128).max` and timestamp/window values within `uint64`. Consider widening storage fields to `uint256` if packing is not essential. Add fuzz tests around maximum shares, maximum window, and timestamp boundary behavior.

### F-14: Cooldown consumption lacks replayable lifecycle events

Highest reported severity: Medium / observability

Found by: Plamen Light, Plamen Core forced sonnet/haiku 5.5 appendix

Key references:

- `src/LockedTrancheStrategy.sol:37-40` emits start and cancel events only.
- `src/LockedTrancheStrategy.sol:156-176` emits on start/cancel.
- `src/LockedTrancheStrategy.sol:196-210` reduces or deletes cooldown shares after withdrawal without emitting an event.

Description:

Off-chain systems can observe cooldown start and cancel, but not partial or full consumption during withdrawal. Event-only replay cannot reconstruct the actual locked-share lifecycle without storage reads at the right moments.

Impact:

Indexers, dashboards, monitoring, and forensic tooling can become inconsistent with contract state, especially when users partially withdraw cooled shares.

Suggested fix:

Emit a cooldown-consumption event from `_postWithdrawHook` whenever cooldown shares are reduced or deleted. Include owner, shares consumed, remaining shares, and relevant timestamps.

### F-15: Reserve movement events have ambiguous units or incomplete draw telemetry

Highest reported severity: High contested / Medium observability

Found by: Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix

Key references:

- `src/TrancheController.sol:50-51` defines `ReserveSwept(address indexed receiver, uint256 amount)`.
- `src/TrancheController.sol:280-288` transfers reserve-vault shares and emits `_shares` as `amount`.
- `src/TrancheController.sol:338-346` reports reserve/backing values in underlying asset units.
- `src/TrancheController.sol:523-529` draws reserve support during loss settlement.
- `src/TrancheController.sol:574-585` redeems reserve shares and deposits received assets into the main vault without a reserve-draw event.
- `.audit/plamen-runs/core-2026-06-25/report_index.md` reports normal Core H-05 as a contested reserve-consumption telemetry finding.

Description:

`withdrawReserve()` transfers ERC4626 reserve-vault shares, but the event field is named generically as `amount`. Nearby accounting views use underlying asset units. Consumers can reasonably misread the event amount as assets. Normal Core also noted that automatic reserve consumption during loss settlement has no first-party event stating requested reserve support, redeemed shares, assets actually received, or remaining loss after reserve draw.

Impact:

Reserve migration accounting, solvency dashboards, and incident monitoring may misstate value moved if the reserve share price is not 1:1, or may fail to distinguish reserve absorption from tranche impairment during stressed settlement.

Suggested fix:

Rename the sweep event field to `shares`, or emit both `shares` and `assets`. Add a dedicated reserve-draw event in settlement with requested support, redeemed shares, received assets, and residual loss. Update indexer schemas and tests to assert the intended units.

### F-16 [REMEDIATED]: Profit-path auto-unfreeze omits the matching unfreeze event

Highest reported severity: Low / observability

Remediation status: Remediated by source review in post-audit commit `e349f74` (`fix: review`), then preserved through `10ba9c8` (`chore: change frozen to pause accrual`).

Found by: Plamen Light, Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix

Key references:

Current remediation evidence:

- `src/TrancheController.sol:48` defines `TrancheAccrualPausedSet(address indexed tranche, bool accrualPaused)`.
- `src/TrancheController.sol:255-264` explicit management `resumeAccrual()` emits `TrancheAccrualPausedSet(_tranche, false)`.
- `src/TrancheController.sol:505-509` profitable settlement emits `TrancheAccrualPausedSet(trancheAddress, false)` when it resumes accrual.
- `src/TrancheController.sol:553-560` loss settlement emits `TrancheAccrualPausedSet(trancheAddress, true)` only when the state actually changes.

Original validation artifacts:

- At audited baseline `a24f859`, `src/TrancheController.sol` explicit management unfreeze emitted `TrancheFrozenSet(..., false)`, while profitable settlement cleared `tranche.frozen` without emitting the matching transition.

Description:

Original issue: loss settlement emitted freeze events, and management unfreeze emitted an unfreeze event. Profit settlement could also unfreeze a tranche, but it did so silently.

Current HEAD status: the state is now named accrual-paused rather than frozen, and both manual resume and profitable settlement emit the same `TrancheAccrualPausedSet(..., false)` transition event.

Impact:

Event-driven monitoring can miss a frozen-to-unfrozen transition and report stale tranche state until it polls storage.

Suggested fix / remaining rollout note:

The source-level event gap has been closed. Indexers and dashboards should migrate from the old frozen/unfrozen terminology to the current accrual-paused event surface.

### F-17: Deployment and CI surfaces need release hardening

Highest reported severity: Hygiene

Found by: QuillShield

Key references:

- `script/Deploy.s.sol:25-31` reads critical deployment addresses from environment variables.
- `script/Deploy.s.sol:84-91` prints critical operator follow-ups instead of asserting them on-chain.
- `foundry.toml:9-10` enables FFI and repo-wide read permissions.
- `.github/workflows/test.yml:18-25` uses floating action/toolchain versions.
- `.github/workflows/test.yml:33-35` uses fork-test secret input.
- `.github/workflows/lint.yaml:20-27` uses old Node setup and deprecated `set-output`.
- `.github/workflows/slither.yml:21-24` runs Slither action with `fail-on: medium`.

Description:

The deployment path depends on correct env wiring and manual post-deploy steps. CI uses broad FFI/read permissions and several floating or older actions/toolchains.

Impact:

This is release/process risk rather than a direct contract exploit. Miswired deployments or stale CI dependencies can create avoidable operational failures.

Suggested fix:

Add chain ID, deployer, and nonzero/code assertions before broadcast. Encode post-deploy checks or a generated checklist artifact that verifies hook wiring, keeper roles, emergency roles, queue/debt setup, fee settings, and reserve vault. Pin toolchain/action versions where practical, modernize deprecated workflow commands, and isolate FFI-required jobs from ordinary lint/static jobs.

### F-18: Unsupported or illiquid reserve-vault behavior can distort or block loss settlement

Highest reported severity: Medium / deployment-conditional

Found by: Codex Security deferred lead, Human Pages clean-room, Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix, sc-auditor

Key references:

- `src/TrancheController.sol:220-227` checks only same-asset compatibility and old-reserve emptiness when setting the reserve vault.
- `src/TrancheController.sol:525-529` draws reserve during loss settlement before applying tranche losses.
- `src/TrancheController.sol:574-584` assumes `reserveVault.redeem()` and the follow-up main-vault deposit succeed synchronously.
- `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:244-258` validates that a same-asset ERC4626 reserve that reverts on `redeem()` causes `controller.settle()` to revert.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_cb_002/HS_CB_002.t.sol` validates that reserve-vault or main-vault deposit reverts block loss accounting before tranche loss writes.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_tos_002/HS_TOS_002.t.sol` validates that same-asset but illiquid reserve semantics can leave reserve assets counted while tranches absorb loss.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_tos_003/HS_TOS_003.t.sol` validates exact-amount reserve funding assumptions around loose controller assets and fee-on-transfer/rebasing behavior.

Description:

The controller accepts any same-asset ERC4626-style reserve vault, but the loss-settlement path assumes reserve shares are synchronously redeemable and usable at the counted asset value. If the configured reserve pauses, blacklists the controller or main vault, implements async exits, or otherwise reverts on `redeem()`, settlement reverts before reserve support or tranche loss accounting can proceed. sc-auditor also showed a partial-liquidity semantic mismatch: a same-asset reserve can continue reporting assets while only part of the intended support is redeemable, causing tranches to absorb residual loss while reserve assets remain counted. A lower-severity token-integration subcase exists when exact reserve funding assumes non-fee/rebasing transfers and no loose controller-asset interference.

Impact:

This is not a pure internal theft path, but it is a liveness and accounting-freshness failure in the incident path. During a loss, an unsupported reserve adapter can block accounting updates and delay downstream recovery actions exactly when settlement is most important. If the adapter is same-asset but illiquid, tranche losses can be applied while reserve value remains stranded or still reported.

Suggested fix:

Restrict supported reserve adapters to synchronous, non-reverting, full-liquidity redemption semantics, add pre-registration/runtime compatibility checks, or make settlement resilient to reserve draw failure by separating reserve support from the tranche-loss accounting path. If reserve assets are counted for first-loss support, settlement should either deliver the full counted amount or defer/branch explicitly rather than charging the shortfall to tranches while reserve value remains reported. For production, validate the exact reserve vault's pause, blacklist, maxRedeem, redeem, async-withdraw, fee/rebase, and transfer semantics before relying on it.

### F-19: Unsettled profit can be reassigned by configuration changes before settlement

Highest reported severity: Medium contested

Found by: Plamen Core

Key references:

- `src/TrancheController.sol:181-213` can insert a tranche into the priority list without forcing settlement first.
- `src/TrancheController.sol:244-252` changes `excessShareBps` without first settling already-earned profit.
- `src/TrancheController.sol:482-518` allocates positive PnL using the current tranche ordering and current excess-share values.

Description:

Normal Core reported that profit is settled against whatever tranche ordering and `excessShareBps` configuration exists at `settle()` time, not necessarily the configuration that existed while the profit accrued. `setTrancheTargetBps()` accrues before changing target rates, but `setTrancheExcessShareBps()` and mid-list tranche insertion do not first settle or checkpoint excess-profit ownership.

Impact:

Governance can change excess distribution or insert a tranche after profit has economically accrued but before settlement, causing the profit to be assigned under the new configuration. This is primarily a distribution-integrity and governance-boundary issue; it becomes more serious if tranche users rely on stable profit rights between reports.

Suggested fix:

Force settlement before any mutation that changes excess distribution or priority ordering, especially `setTrancheExcessShareBps()` and `registerTrancheAt()`. Alternatively, introduce epoch-based accounting so pre-change profit is distributed under the configuration that existed while it accrued.

### F-20: Manual unfreeze can restart accrual without recovery checks

Highest reported severity: Medium

Found by: Plamen Core forced sonnet/haiku 5.5

Key references:

- `src/TrancheController.sol:255-263` lets management clear `frozen` and reset `lastAccrual`.
- `src/TrancheController.sol:592-603` resumes target-rate accrual once a tranche is not frozen.
- `src/TrancheController.sol:505-508` auto-unfreezes during profitable settlement, tying automatic recovery to positive PnL.

Description:

The manual `unfreeze()` path can clear a loss-hit tranche's frozen flag without checking whether the main vault has recovered or whether the tranche's claim is covered again. Once unfrozen, the tranche resumes target accrual from the reset timestamp. The automatic profit-settlement path has an implicit recovery condition, while manual unfreeze is a management action with no equivalent solvency guard.

Impact:

Semi-trusted management can restart accrual for a tranche after a loss before recovery has occurred, potentially shifting value or withdrawal priority relative to the intended frozen-loss state. The harm is bounded by the management trust model and later settlement, but it is a real control-surface mismatch.

Suggested fix:

Require manual unfreeze to satisfy the same recovery condition as automatic settlement, or split it into an explicit governance/emergency override with a dedicated event and documented risk acceptance. Add tests for loss settlement, manual unfreeze, resumed accrual, and later settlement.

### F-21: Dust reserve-share transfers can block non-atomic reserve-vault migration

Highest reported severity: Medium contested / operational

Found by: Plamen Core forced sonnet/haiku 5.5

Key references:

- `src/TrancheController.sol:220-227` requires the old reserve-vault balance to be zero before setting a new reserve vault.
- `src/TrancheController.sol:280-288` sweeps old reserve-vault shares out to a receiver.

Description:

Forced Core reported an operational migration risk: if governance sweeps old reserve-vault shares and updates the reserve-vault pointer in separate transactions, an outside holder of old reserve shares can transfer dust back to the controller before the pointer update. The zero-balance guard then blocks `setReserveVault()`.

Impact:

Reserve-vault migration can be delayed or require additional cleanup if the operation is not executed atomically. This does not create direct theft, but it is a liveness risk around reserve offboarding.

Suggested fix:

Make reserve-vault migration atomic, for example by combining the final sweep and pointer update in one governance action. If batching is assumed, encode that assumption in the runbook and tests. Consider adding a migration helper that sends residual shares to a controlled sink or tolerates dust with explicit accounting.

### F-22: Operational control-plane events are incomplete

Highest reported severity: Medium / observability

Found by: Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix, ZeroSkills code-sleuth

Key references:

- `src/periphery/EmergencyAdmin.sol:34-58` forwards privileged emergency actions without wrapper-level events.
- `src/TrancheController.sol:181-213` can shift incumbent tranche priority during mid-list insertion while only emitting the newly registered tranche.
- `src/Hook.sol:277-284` consumes rolling rate-limit buckets without emitting consumption events.
- `src/TrancheFactory.sol:89-94` changes future deployment defaults without dedicated per-field events.

Description:

Core surfaced several event-completeness gaps beyond the reserve and cooldown event findings already listed. Emergency wrapper calls have no canonical protocol-level event, mid-waterfall tranche insertion does not emit incumbent priority shifts, hook bucket consumption is silent, and factory default changes are not fully replayable from dedicated events.

Impact:

On-chain enforcement remains intact, but off-chain monitoring, governance review, incident response, and historical reconstruction become weaker. These are observability issues, not direct exploit primitives.

Suggested fix:

Emit canonical events for every privileged wrapper action and every economically meaningful ordering/configuration mutation. For priority insertion, emit either incumbent shift events or a complete post-update ordering digest. For hook buckets, emit consumed amounts and remaining headroom when practical. For factory defaults, emit old and new values per field.

### F-23 [REMEDIATED]: Expired or stale cooldown records can keep outdated lock state

Highest reported severity: Low / operational

Remediation status: Remediated by source review in commit `b39a79f` (`fix: transfer hook`).

Found by: Plamen Core, Plamen Core forced sonnet/haiku 5.5 appendix

Key references:

Current remediation evidence:

- `src/LockedTrancheStrategy.sol:137-145` still returns zero withdrawable assets after `windowEnd`.
- `src/LockedTrancheStrategy.sol:223-230` now returns early from `_preTransferHook()` when a cooldown record has expired.
- `src/test/Cooldown.t.sol:87-100` asserts an expired cooldown no longer blocks share transfer while still preventing redemption.

Original validation artifacts:

- At audited baseline `a24f859`, `src/LockedTrancheStrategy.sol:213-231` treated recorded cooldown shares as transfer-locked without checking expiry.

Description:

Original issue: Normal Core reported that once a cooldown record expires, `availableWithdrawLimit()` returns zero, but `_preTransferHook()` could still treat the stale record as locking shares until the user cancelled or otherwise cleared it. Forced Core also retained a related appendix note that existing cooldown records can preserve old policy after management changes.

Current HEAD status: expired cooldown records no longer lock transfers. The transfer hook now treats records past `windowEnd` as inactive for transfer-lock purposes.

Impact:

This can create user-facing liveness friction: a holder who misses the withdrawal window may temporarily lose both withdrawability and transferability until they explicitly cancel the stale record. It does not let another actor seize value, so it is lower priority than the cooldown bypass in F-12.

Suggested fix / remaining rollout note:

The expired-record transfer-lock path has been closed. Broader cooldown-epoch concerns around disable/re-enable cycles remain tracked separately under F-12.

### F-24: Repeated settlement can reallocate retained excess profit into tranche claims

Highest reported severity: Medium

Found by: solidity-auditor, Plamen Core forced sonnet/haiku 5.5, ZeroSkills symmetry-sniper, sc-auditor

Key references:

- `src/TrancheController.sol:482-518` computes positive PnL from current vault assets minus current claims, then allocates only configured tranche `excessShareBps` portions to `pendingExcess`.
- `src/TrancheController.sol:517-518` documents that unallocated excess stays in the main vault and will appear in a later settlement.
- `src/TrancheController.sol:447-457` later realizes `pendingExcess` into tranche baseline during report.
- `.audit/sc-auditor/20260626T030051Z/pocs/hs_ae_002/RepeatedSettlementPoC.t.sol` validates repeated settlement reallocating retained excess into tranche claims.

Description:

When total `excessShareBps` is below 100%, a profitable settlement allocates only the configured slice to tranche `pendingExcess`; the unallocated remainder stays in the main vault. Because the retained remainder is not checkpointed as already-seen residual profit, a later settlement can treat the same value as fresh PnL and allocate another slice into tranche claims. Repeating settlement, or settlement/report cycles, can progressively move value that was configured to remain unassigned into tranche `pendingExcess` and then baseline.

Impact:

This changes the economic meaning of retained excess. If unallocated profit is intended to stay outside tranche claims, repeated keeper settlement can gradually distribute it anyway. The issue is governance/configuration-dependent but sc-auditor verified it with a PoC and skeptic/judge pass.

Suggested fix:

Persist unallocated excess in an explicit residual bucket, include previously retained residual in the next `totalClaim`/PnL calculation, or require total `excessShareBps` to equal 100% if all positive surplus is intended to be distributable. Add tests that call settlement repeatedly with total excess share below 100% and assert retained residual is not reallocated unless that is the documented product behavior.

## Suppressed or Deferred Items

### Repeated settlement reallocates retained profit when total excess share is below 100%

Found by: solidity-auditor, Plamen Core forced sonnet/haiku 5.5, ZeroSkills symmetry-sniper; refreshed by sc-auditor.

Status: Promoted to F-24 as a Medium configuration/economic-integrity finding.

Reason:

The solidity-auditor PoC showed repeated settlement increasing allocated pending excess when total excess share is below 100%. Forced Core and ZeroSkills also reached the same mechanism. Codex Security previously suppressed the candidate because `src/TrancheController.sol:517-518` explicitly documents that remainder stays in the main vault and surfaces again on later settlement. sc-auditor re-ran the path cleanly and sustained it through ATTACK plus VERIFY with a local PoC, so it is now listed as F-24 while still noting that final severity depends on product intent for retained excess.

### Reserve-vault settlement candidate

Found by: Codex Security; refreshed by Human Pages clean-room and sc-auditor.

Status: Promoted to F-18 as a deployment-conditional Medium and expanded with sc-auditor's illiquid-reserve and exact-funding subcases.

Reason:

The clean-room run added a mock-backed PoC proving same-asset reserve `redeem()` failure reverts `settle()`. sc-auditor added PoCs for reserve/main-vault call reverts before loss writes, same-asset but illiquid reserve accounting, and exact-funding assumptions with loose assets or nonstandard token behavior. It remains deployment-conditional until the concrete production reserve vault and asset are checked for equivalent pause, blacklist, async, liquidity, fee, or rebase behavior.

### Human Pages clean-room omitted leads

Found by: Human Pages clean-room.

Status: Deferred or folded into existing context.

Reason:

The clean-room report intentionally did not normalize direct main-vault donations to the controller, emergency pause recovery ergonomics, or fee-on-transfer/rebasing asset incompatibility as standalone findings. The direct-controller deposit path is retained only as F-08 context because the clean verifier found it cost-negative without a separate extraction path. The sc-auditor loose-tranche-balance variant is now folded into F-08 as a Low cap-bypass issue, and exact reserve-funding/nonstandard-asset assumptions are folded into F-18 as Low reserve/token-integration risk. Emergency-pause recovery ergonomics remain a deployment/runbook check unless a concrete production configuration creates a reachable loss or liveness path.

## Recommended Remediation Order

1. Closed in current HEAD: F-01, F-02, F-05, F-16, and F-23 are marked remediated.
2. Fix settlement/report/share-pricing and loss-waterfall windows: F-03, F-04, F-19, F-20, and F-24.
3. Fix factory provenance and activation runbook: F-09.
4. Harden keeper/emergency/reserve operations: F-06, F-10, F-18, and F-21.
5. Clarify Yearn ingress/egress capacity semantics: F-07, F-08, and F-11.
6. Fix cooldown correctness and event replay: F-12, F-13, and F-14.
7. Clean up observability and release hygiene: F-15, F-17, and F-22.
