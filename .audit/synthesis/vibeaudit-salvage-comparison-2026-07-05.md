# VibeAudit Salvage vs Deduped yTranche Synthesis

Date: 2026-07-05

Baseline report: `.audit/synthesis/deduped-findings-report.md` on the `review` branch.

Compared report: VibeAudit salvage run `va-20260705-022232-3db6`, final report at `/Users/dudesahn/Documents/GitHub/codex/skill-research/vibeaudit/.vibeaudit/runs/va-20260705-022232-3db6/report.md`.

## Executive Summary

The VibeAudit run is mostly a corroboration layer for the existing yTranche synthesis, not a replacement for it. Its strongest signals reinforce the same settlement/accounting cluster already tracked as F-03, F-04, F-06, F-08, and F-24.

The one item that does not cleanly map to a standalone baseline finding is VibeAudit H-03: post-settlement stale ERC4626 accounting after losses. It is adjacent to F-04, F-06, and F-11, but it describes a different timing window: losses have already been settled into controller baseline, while tranche ERC4626 accounting may still be stale or health-check-clamped. Treat it as a new high-priority validation lead until a local PoC confirms or falsifies it.

VibeAudit found no new authority, factory-fee, cooldown, reserve-vault, deployment-hardening, or control-plane findings beyond what the baseline report already tracks.

## Source Quality Notes

- VibeAudit run summary: 7 rendered findings: 3 High, 2 Medium, 2 Low.
- VibeAudit source shape: 16 imported completed Codex reports from the stuck run plus 2 fresh ZeroCool Symmetry Sniper Codex attempts.
- VibeAudit validation level: source-confirmed / spec-gated in the final report. The salvage report does not add new local Foundry PoCs.
- VibeAudit metadata issue: `target_commit` is `unknown` because the target snapshot `.git` pointer could not be resolved.
- Baseline quality: the yTranche synthesis includes PoC-backed Human Pages, sc-auditor, Codex Security, Plamen, ZeroSkills, and other runs. When VibeAudit severity conflicts with baseline severity, prefer the baseline unless a new PoC changes the risk.

## Finding Map

| VibeAudit ID | VibeAudit title | Baseline placement | Relationship | Integration recommendation |
|---|---|---|---|---|
| H-01 | Coverage-blind withdrawals can bypass settlement loss waterfall | F-04: Junior or lower-priority holders may exit before unsettled loss waterfall is applied | Direct duplicate / strong corroboration | Add VibeAudit as another provenance source for F-04. No baseline severity change. |
| H-02 | Deposits can capture pending excess before tranche pricing updates | F-03: Stale profit accounting lets deposits capture profit they did not earn | Direct duplicate / strong corroboration | Add VibeAudit as another provenance source for F-03. No baseline severity change. |
| H-03 | Settled losses can leave ERC4626 accounting stale for early redeemers | New validation lead; adjacent to F-04, F-06, and F-11 | Potentially new standalone variant | Write a focused Foundry PoC before promoting. If confirmed, either add as a new finding or fold into F-06/F-11 with a clearer loss-after-settlement exploit path. |
| M-01 | Controller receiver bypasses the main-vault direct-deposit gate | F-08: Direct main-vault deposits can bypass or consume tranche ingress controls | Already covered as F-08 context | Keep below standalone Medium unless a value-extraction path is found. Baseline already notes Human Pages rejected standalone Medium+ because shares are minted to the controller, not the caller. |
| M-02 | Keeper settleAndReport can revert on expected settlement deltas | F-06: Batch settleAndReport() has brittle liveness assumptions | Direct duplicate / sharper health-check framing | Add as corroboration for F-06, especially the deploy/test health-check mismatch. No separate finding needed. |
| L-01 | Repeated settlements can reallocate unallocated excess-share remainder | F-24: Repeated settlement can reallocate retained excess profit into tranche claims | Direct duplicate / lower-severity corroboration | Keep baseline F-24 as Medium because sc-auditor sustained it with PoC. VibeAudit supports the same mechanism but rates it spec-gated Low. |
| L-02 | Tranche deposit caps exclude pending excess from exposure usage | F-03 primarily; F-08 secondarily | Cap-accounting subcase of stale pendingExcess | Fold into F-03 as an additional cap/exposure consequence. Only split out if product explicitly defines deposit caps as full-claim exposure limits. |

## VibeAudit Coverage Against Baseline

VibeAudit covered these baseline findings well:

- F-03, stale profit / pendingExcess capture.
- F-04, junior or lower-priority withdrawal before loss waterfall.
- F-06, brittle settle-and-report liveness and health-check assumptions.
- F-08, direct main-vault ingress / controller-receiver edge cases.
- F-24, repeated settlement of retained excess.

VibeAudit did not materially cover:

- Remediated authority/factory items: F-01, F-02, F-05.
- Direct main-vault egress capacity: F-07.
- Factory provenance, control-plane drift, observability, and release hygiene: F-09, F-10, F-14, F-15, F-16, F-17, F-22.
- Locked-tranche cooldown findings: F-12, F-13, F-23.
- Reserve-vault / reserve-adapter findings: F-18, F-21.
- Governance/configuration timing items: F-19, F-20.

This makes the run useful as a settlement/accounting confirmation pass, but not as broad coverage over the entire existing report.

## H-03 Validation Note

VibeAudit H-03 deserves the most follow-up. The candidate claims:

- `settle()` can reduce tranche baseline after a loss.
- Tranche `lastTotalAssets` / ERC4626 conversion accounting may remain stale until a successful report/accrual path.
- BaseHealthCheck default loss bounds can clamp reported strategy assets back toward prior accounting.
- An early redeemer in the post-settle/pre-report state may exit closer to par, leaving the remaining holders with the settled shortfall.

This is not the same as F-04's pre-settlement junior exit. F-04 exits before the waterfall is applied. H-03 exits after the controller has applied the waterfall, but before the tranche ERC4626 accounting has synchronized the loss. That difference is important enough to validate directly.

Suggested PoC target:

1. Set up one tranche with two equal holders and reported total assets of 100.
2. Impair the main vault and call standalone `TrancheController.settle()` so controller baseline falls to 50.
3. Ensure the affected tranche report path is blocked, stale, or health-check-clamped under default loss bounds.
4. Have one holder redeem half the shares.
5. Assert whether the first redeemer receives more than their pro-rata post-loss value and whether the second holder absorbs the remaining loss.

If the PoC succeeds, promote H-03 as a new finding or expand F-06/F-11 with this exploit path. If it fails because TokenizedStrategy accrual or controller redemption observes the reduced baseline correctly, mark it as a discarded Trail of Bits / VibeAudit lead.

## Practical Integration

Recommended edits to the baseline synthesis:

- Add VibeAudit `va-20260705-022232-3db6` to the input list.
- Add VibeAudit provenance to F-03, F-04, F-06, F-08, and F-24.
- Add a short appendix entry for H-03 as "pending validation" rather than immediately adding it to the body.
- Do not change the severity of F-08 based on M-01 without a separate extraction path.
- Do not lower F-24 because VibeAudit rates it Low; the baseline has stronger PoC-backed support for Medium.

