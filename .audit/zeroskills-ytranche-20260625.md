# ZeroSkills yTranche Review

Date: 2026-06-25

Repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`

ZeroSkills source:

- `skill-research/ZeroSkills/code-sleuth/SKILL.md`
- `skill-research/ZeroSkills/symmetry-sniper/SKILL.md`
- `skill-research/ZeroSkills/vyper-vanguard/SKILL.md`

Scope:

- First-party Solidity contracts under `src/`
- Test/dependency files only when needed to check applicability or integration assumptions
- Existing audit outputs were used only for final dedupe/integration, not as the source of the lane hypotheses

## Executive Summary

ZeroSkills did not add a new standalone deduped finding to the existing synthesis. It did add useful independent support for the storage-safety and paired-operation classes already represented in the final report.

Most useful lanes:

- `code-sleuth`: reproduced the `Authorizer` two-step role handoff storage bug and cooldown stale-record hazards.
- `symmetry-sniper`: reproduced the main settlement/share-pricing and pre-settlement loss-exit findings, and reinforced shared main-vault ingress/egress asymmetry leads.
- `vyper-vanguard`: no first-party finding. The repo vendors Yearn V3 Vyper contracts and uses Vyper in tests, but the audited yTranche source under `src/` is Solidity. No `.vy`/`.vyi` first-party yTranche contract was in scope.

## Lane Results

| ZeroSkills lane | Result | Synthesis placement |
|---|---|---|
| `code-sleuth` | 1 High, 1 Medium, 1 Low/Medium type-safety lead | F-02, F-12/F-23, F-13 |
| `symmetry-sniper` | 2 High, 1 Medium, 1 lead/suppressed context | F-03, F-04, F-07, F-08, suppressed repeated-settle context |
| `vyper-vanguard` | No first-party yTranche finding | Applicability note only |

## ZS-CS-01: Pending core-role claimant can redirect live authority and retain pending authority

ZeroSkills lane: `code-sleuth`

Severity: High

Synthesis placement: F-02

Status: Duplicate / independently corroborated

Storage-safety framing:

`Authorizer` uses AccessControl storage for live and pending core roles. Pending core roles are configured as the admin of the corresponding live role. The custom claim path then grants the live role to the `account` argument and revokes the pending role from `account`, not from the pending caller.

Evidence:

- `src/periphery/Authorizer.sol:64-67` makes pending core roles the admins of live core roles.
- `src/periphery/Authorizer.sol:93-100` routes live governance/default-admin grants through `_grantTwoStepRole`.
- `src/periphery/Authorizer.sol:114-127` grants the live role to arbitrary `account`, revokes `pendingRole` from `account`, and revokes the previous live holder.
- `src/periphery/Authorizer.sol:140-144` disables `renounceRole`, but does not override inherited `revokeRole`.

Why this matches `code-sleuth`:

- Persistent role mappings are mutated.
- The final storage slot/key affected by the live-role grant is influenced by caller-supplied `account`.
- The cleanup write deletes the wrong pending-role holder when the pending caller chooses a third-party `account`.
- The result has clear authority/state-integrity impact: unauthorized role redirection, latent pending authority retention, and possible zero-live-holder bricking through inherited revoke.

Integration note:

This is the same root cause as synthesis F-02. ZeroSkills improves confidence by classifying it as a storage-state integrity bug rather than only an access-control handoff bug.

## ZS-CS-02: Cooldown records survive policy disable/re-enable and can be reused

ZeroSkills lane: `code-sleuth`

Severity: Medium

Synthesis placement: F-12, with related stale-record context in F-23

Status: Duplicate / independently corroborated

Storage-safety framing:

`LockedTrancheStrategy` stores per-user cooldown records. Management can set `cooldownDuration` to zero, which disables withdrawal-limit and transfer-lock enforcement, but the existing `cooldowns[user]` record is not cleared or versioned. When cooldowns are later re-enabled, the old record is trusted again.

Evidence:

- `src/LockedTrancheStrategy.sol:107-111` lets management set `cooldownDuration`.
- `src/LockedTrancheStrategy.sol:130-145` returns the base withdraw limit when cooldowns are disabled.
- `src/LockedTrancheStrategy.sol:156-169` creates the stored cooldown record.
- `src/LockedTrancheStrategy.sol:213-220` skips transfer locking while cooldowns are disabled.
- `src/LockedTrancheStrategy.sol:223-231` later trusts the old stored record when cooldowns are enabled.

Why this matches `code-sleuth`:

- The relevant persistent mapping is not invalidated when the policy state changes.
- The stale record can later authorize exit behavior or restrict transfer behavior under a different policy epoch than the one in which it was created.

Integration note:

This is the same root cause as synthesis F-12. It also supports F-23's lower-priority stale/expired cooldown lifecycle concern.

## ZS-CS-03: Cooldown records downcast shares and timestamps into packed fields

ZeroSkills lane: `code-sleuth`

Severity: Low / Medium depending supply and timestamp assumptions

Synthesis placement: F-13

Status: Duplicate lead / independently corroborated

Storage-safety framing:

`startCooldown(uint256 _shares)` accepts full-width share input and stores it as `uint128`; timestamp values are stored as `uint64`. The contract bounds cooldown duration max and withdrawal-window minimum, but does not bound maximum withdrawal window or share amount against the packed field widths.

Evidence:

- `src/LockedTrancheStrategy.sol:69-72` defines `UserCooldown` as `uint64`, `uint64`, `uint128`.
- `src/LockedTrancheStrategy.sol:95-98` bounds initial cooldown duration max and withdrawal-window min.
- `src/LockedTrancheStrategy.sol:107-118` bounds cooldown duration max and withdrawal-window min on updates.
- `src/LockedTrancheStrategy.sol:156-169` casts `cooldownEnd`, `windowEnd`, and `_shares` into the packed record.
- `src/LockedTrancheStrategy.sol:206-210` later subtracts burned shares after casting `_shares` to `uint128`.

Why this matches `code-sleuth`:

- Persistent storage can record truncated values for economically meaningful fields.
- Practical reachability depends on supply and timestamp bounds, so this remains a lower-priority defensive type-safety lead rather than a top finding.

Integration note:

This maps to synthesis F-13.

## ZS-SS-01: Deposit/report symmetry breaks around pending excess

ZeroSkills lane: `symmetry-sniper`

Severity: High

Synthesis placement: F-03

Status: Duplicate / independently corroborated

Symmetry framing:

Deposits mint against `TrancheStrategy._strategyTotalAssets()`, which reads `CONTROLLER.liveAssets(address(this))`. Settlement can assign already-earned profit to `pendingExcess`, but pending excess is deliberately excluded from live assets until the tranche reports and calls `realizeExcess()`. The deposit and report sides therefore do not mirror around settled-but-unreported profit.

Evidence:

- `src/TrancheController.sol:30-33` documents pending excess as excluded from live NAV until report.
- `src/TrancheController.sol:67-70` stores pending excess outside live NAV.
- `src/TrancheController.sol:316-325` exposes live assets and pending excess separately.
- `src/TrancheController.sol:447-457` realizes pending excess only when the tranche calls `realizeExcess()`.
- `src/TrancheController.sol:497-518` records positive settlement PnL into `pendingExcess`.
- `src/TrancheStrategy.sol:97-106` prices strategy total assets from live assets and realizes excess only during report.

Why this matches `symmetry-sniper`:

- Deposit/report are paired operations around share price and entitlement realization.
- The state credited by settlement is not reflected in the paired deposit pricing path.
- A user can enter between settle and report and receive shares that later claim profit assigned before entry.

Integration note:

This maps to synthesis F-03. ZeroSkills reinforces the issue as an operation-pair asymmetry rather than only a stale-accounting issue.

## ZS-SS-02: Withdraw capacity ignores loss-waterfall priority before settlement

ZeroSkills lane: `symmetry-sniper`

Severity: High

Synthesis placement: F-04

Status: Duplicate / independently corroborated

Symmetry framing:

Loss settlement walks tranches junior-first and can compute priority-aware coverage, but pre-settlement withdrawals use hook/controller deliverability instead of coverage. The exit path therefore does not mirror the loss-allocation path during a main-vault loss window.

Evidence:

- `src/Hook.sol:183-190` computes tranche withdraw cap from tranche rate-limit headroom and controller vault deliverability.
- `src/TrancheStrategy.sol:148-158` exposes hook withdraw cap as the strategy withdrawal limit.
- `src/TrancheController.sol:360-380` computes priority-aware tranche coverage, but that value is not used by `withdrawCap`.
- `src/TrancheController.sol:413-436` debits the withdrawing tranche and redeems from the main vault.
- `src/TrancheController.sol:519-559` applies loss later through reserve and reverse-priority tranche waterfall.

Why this matches `symmetry-sniper`:

- Exit and settlement should conserve priority-order entitlement.
- The withdraw side permits an exit against stale face-value deliverability before the loss side applies junior-first impairment.
- Remaining holders can inherit loss that should have belonged to the exiting lower-priority tranche.

Integration note:

This maps to synthesis F-04.

## ZS-SS-03: Direct main-vault flows and tranche flows share asymmetric capacity buckets

ZeroSkills lane: `symmetry-sniper`

Severity: Medium for egress; lead/context for ingress

Synthesis placement: F-07 and F-08

Status: Duplicate / independently corroborated for F-07; lead-only for F-08

Symmetry framing:

The main vault and tranche strategies use the same hook surface, but direct main-vault flows and tranche-routed flows do not have fully isolated capacity accounting.

Egress evidence:

- `src/Hook.sol:211-219` makes the main-vault withdraw hook depend on `withdrawRateLimit[address(VAULT)]`.
- `src/Hook.sol:249-258` consumes the bucket keyed by `msg.sender`; for main-vault hook calls, that key is the vault.
- `src/Hook.sol:183-190` makes tranche withdraw capacity depend on `CONTROLLER.vaultMaxWithdraw()`.
- `src/TrancheController.sol:333-336` derives controller deliverability from `VAULT.maxRedeem(address(this))`, which is affected by main-vault withdrawal constraints.

Ingress evidence:

- `src/Hook.sol:196-208` treats `receiver == address(CONTROLLER)` as admitted through the main-vault deposit hook.
- `src/Hook.sol:227-244` consumes deposit capacity by `msg.sender`.
- `src/Hook.sol:176-180` makes each tranche deposit cap depend on shared main-vault deposit headroom.
- `src/Hook.sol:298-302` computes main-vault headroom from the vault's total assets and configured bucket.

Why this matches `symmetry-sniper`:

- Direct and tranche-routed paths look like variants of the same value-flow operation, but their capacity checks and bucket effects are not isolated.
- Direct withdrawals can consume capacity that tranche exits later need.
- Direct controller-receiver deposits remain a lower-confidence ingress lead because clean-room validation found the direct action cost-negative without an additional extraction path.

Integration note:

The egress path maps to F-07. The ingress path remains F-08 context rather than a standalone Medium+ finding.

## ZS-SS-04: Repeated settlement with unallocated excess remains a product-semantics lead

ZeroSkills lane: `symmetry-sniper`

Severity: Deferred / product-semantics review

Synthesis placement: Suppressed or Deferred Items

Status: Suppressed lead

Symmetry framing:

When total excess-share BPS is below 100%, settlement leaves the remainder in the main vault. A later settlement can surface the same remainder again as positive PnL. This looks like an accounting symmetry issue, but the source explicitly documents this behavior.

Evidence:

- `src/TrancheController.sol:497-518` allocates each tranche's configured excess-share slice and leaves any remainder in the main vault.
- `src/TrancheController.sol:517-518` documents that the remainder surfaces again on the next settlement as profit.

Integration note:

Because the behavior is explicitly documented, this remains a product/economic-semantics review item rather than a clean vulnerability. It is not promoted beyond the existing suppressed item.

## ZS-VV-00: Vyper Vanguard applicability

ZeroSkills lane: `vyper-vanguard`

Status: No first-party finding

Applicability result:

- No first-party yTranche `.vy` or `.vyi` contracts were found under `src/`.
- The repo vendors Yearn V3 Vyper contracts under `lib/yearn-vaults-v3/contracts/` and test setup compiles those contracts through `VyperDeployer`.
- Those upstream contracts are dependency/test fixtures for this review, not yTranche-authored first-party source.

Notes:

- `lib/yearn-vaults-v3/contracts/VaultV3.vy` contains Vyper-specific primitives such as `unsafe_*`, but no ZeroSkills finding was attributed to yTranche from this dependency review alone.
- yTranche's first-party risk remains at the Solidity integration boundary: hook capacity semantics, Yearn withdraw-limit mirroring, and reserve/main-vault assumptions. Those are already represented in F-07, F-08, F-11, and F-18.

## Integration Decisions

| ZeroSkills ID | Final synthesis placement | Action |
|---|---|---|
| ZS-CS-01 | F-02 | Add `ZeroSkills code-sleuth` as corroborating source. |
| ZS-CS-02 | F-12 / F-23 | Add `ZeroSkills code-sleuth` as corroborating source. |
| ZS-CS-03 | F-13 | Add `ZeroSkills code-sleuth` as corroborating source. |
| ZS-SS-01 | F-03 | Add `ZeroSkills symmetry-sniper` as corroborating source. |
| ZS-SS-02 | F-04 | Add `ZeroSkills symmetry-sniper` as corroborating source. |
| ZS-SS-03 | F-07 / F-08 | Add `ZeroSkills symmetry-sniper` to F-07 and F-08 context. |
| ZS-SS-04 | Suppressed repeated-settle item | Add `ZeroSkills symmetry-sniper` as a suppressed corroborating lead. |
| ZS-VV-00 | Applicability note | No finding; do not add Vyper dependency issues to yTranche synthesis. |

## Bottom Line

ZeroSkills was most useful as a focused independent lens, not as a replacement for the broader audit frameworks. It did not change the deduped finding count. It did strengthen confidence that the top yTranche risks are storage-state integrity around role/cooldown records and paired-operation asymmetry around settlement, reporting, and main-vault capacity.
