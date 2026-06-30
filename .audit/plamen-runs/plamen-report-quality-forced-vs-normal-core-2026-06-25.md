# Forced Core vs Normal Core Report Quality

Date: 2026-06-25

This note ignores time, cost, and PoC count. It compares whether the forced Core report is qualitatively better than the normal Core report.

## Short Answer

Forced Core is better as a prioritized finding set.

Normal Core is better as a raw coverage inventory.

Neither assembled `AUDIT_REPORT` is clean enough to ship unedited.

## What Forced Core Does Better

- The top findings are sharper and more directly tied to core accounting risk:
  - H-01: junior tranches can withdraw before settlement and bypass the loss waterfall.
  - H-02: pending excess excluded from share pricing lets late or first deposits capture settled profit.
- Severity calibration is better. Forced Core keeps the body focused on accounting/control issues instead of promoting many operational/observability issues to High.
- The report is easier to triage: 8 body findings instead of 14.
- The finding set is more coherent around settlement ordering, pending excess, deposit accounting, and tranche lifecycle semantics.
- The forced `report_index.md` has better titles and a clearer main-body story than the normal Core assembled report headings suggest.

## What Normal Core Does Better

- It has broader coverage and is better as a research inventory.
- It preserved several plausible secondary issues that forced Core demoted, excluded, or omitted from the main body:
  - reserve redeemability / ERC4626 liveness assumptions,
  - `settleAndReport()` rollback on one tranche report failure,
  - factory performance-fee recipient drift,
  - emergency-wrapper event coverage,
  - silent priority rewiring,
  - cooldown and direct-deposit low-severity cases.
- Its Medium/Low assembled body sections are more descriptive than forced Core's Medium section.
- Its `report_index.md` has stronger consolidation maps for the broader issue set.

## Raw Report Problems

Both assembled reports have mechanical report-generation issues:

- Normal Core assembled High headings are generic:
  - `Impact Premise`
  - `Claim`
- Forced Core assembled headings are worse across most body findings:
  - `Verification`
- Forced Core assembled `Components Audited` includes `src/test` and mocks despite the intended scope excluding tests except for coverage/context.
- Both assembled reports have priority-remediation ordering artifacts where appendix/internal IDs can appear before Medium body findings.
- Forced Core M-06 is explicitly weak as a body finding because it was promoted as a live hypothesis without a verifier shard.

## Practical Recommendation

Use forced Core first when asking "what should I actually care about?"

Use normal Core second as the coverage backstop.

For a human-edited final report, start from the forced Core issue selection, then manually review normal Core's omitted/demoted items and decide which should be added as Medium/Low or appendix items. In particular, re-check:

- normal Core M-02: reserve redeemability assumptions,
- normal Core M-03: `settleAndReport()` rollback coupling,
- normal Core M-05: factory performance-fee recipient drift,
- normal Core M-07: silent priority rewiring,
- normal Core L-01/L-02: cooldown/direct-deposit operational edge cases.

Do not use either assembled `AUDIT_REPORT` raw as the final deliverable. Use `report_index.md` plus the body files as source material, then retitle findings and repair the remediation order.

## Bottom Line

Forced Core did not merely save space; it produced a more useful high-level prioritization. Normal Core produced more exploratory coverage. If the goal is "best report basis," choose forced Core. If the goal is "maximum candidate coverage," keep normal Core alongside it.
