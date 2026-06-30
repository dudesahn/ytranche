# Chain Hypotheses

MCP/RAG status: `[MCP: TIMEOUT]` / unavailable in this runtime. No live Solodit or unified-vuln-db validation was performed; severity is based on local postcondition/precondition composition and source review.

## Chain Summary Table

| Chain ID | Finding A | Missing Precondition | Finding B | Postcondition Match | Chain Severity |
|---|---|---|---|---|---|
| CH-1 | INV-002 / H-02: pending excess pricing capture | Positive PnL must exist before a raw settle/report gap can be exploited | INV-004 / H-04: direct main-vault share donation to controller | Donation increases controller Yearn share balance; `settle()` measures this as positive PnL and records `pendingExcess` before `report()` realizes it | High |
| CH-2 | INV-007 / H-07: deposit cap excludes pending excess | Positive pending excess must exist before cap headroom is understated | INV-004 / H-04: direct main-vault share donation to controller | Donation creates the profit branch; cap calculation reads `IVault(_tranche).totalAssets()` which omits `pendingExcess` | Medium |
| CH-3 | INV-013 / H-14: profitable settlement silently clears frozen/allocation detail | A profitable settlement branch must be reached after a prior freeze or before per-tranche allocation tracking matters | INV-004 / H-04: direct main-vault share donation to controller | Donation can force or amplify positive PnL, causing silent `frozen=false` and `pendingExcess` allocation without per-tranche event | Medium |

## Detailed Chain Hypotheses

## Chain Hypothesis CH-1
### Blocked Finding (A)
- ID: INV-002 / H-02, Title: Pending excess excluded from share pricing lets late or first deposits capture settled profit
- Original Verdict: CONFIRMED, Missing Precondition: positive PnL and a raw `settle()` before tranche `report()`, Type: STATE/TIMING
### Enabler Finding (B)
- ID: INV-004 / H-04, Title: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit
- Original Verdict: CONFIRMED, Postcondition Created: controller receives additional Yearn main-vault shares not sourced through tranche deposit or reserve draw, Type: BALANCE/EXTERNAL
### Chain Match
- Match Strength: STRONG
- Match Reasoning: `Hook.available_deposit_limit` allows `receiver == controller` even when the sender is not the controller. `TrancheController.settle()` computes `pnl = vaultAssets() - totalClaim`; donated shares increase `vaultAssets()` without increasing claims, so a later keeper `settle()` records positive `pendingExcess`. `TrancheStrategy.totalAssets()` continues to use `liveAssets()` until `report()` calls `realizeExcess()`.
### Combined Attack Sequence
1. Enabler action: a depositor sends main-vault shares to the controller by depositing with `receiver = controller`.
2. State transition: keeper calls raw `settle()`, converting the donation-derived surplus into per-tranche `pendingExcess`.
3. Terminal action: attacker deposits into the affected tranche before `report()`, minting against NAV that omits settled pending excess, then benefits when `report()` realizes it.
4. Impact: donation capital can be used to manufacture or amplify the settled-profit window. The attacker still needs capital and keeper timing, but the pair raises confidence that H-02 can be deliberately staged instead of waiting for organic vault profit.
### Severity Reassessment
High. Highest constituent severity is High and the chain makes the profit precondition attacker-influenceable, but it does not justify Critical without a quantified >$100k, >2x profitability proof.

## Chain Hypothesis CH-2
### Blocked Finding (A)
- ID: INV-007 / H-07, Title: Pending excess is excluded from tranche aggregate deposit caps until report
- Original Verdict: CONFIRMED, Missing Precondition: positive `pendingExcess` existing before report, Type: STATE/TIMING
### Enabler Finding (B)
- ID: INV-004 / H-04, Title: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit
- Original Verdict: CONFIRMED, Postcondition Created: positive PnL can be created or amplified in the controller by unsolicited main-vault shares, Type: BALANCE/EXTERNAL
### Chain Match
- Match Strength: MODERATE
- Match Reasoning: the same donation-induced `pnl > 0` branch records `pendingExcess`; `Hook._vaultDepositLimit` computes aggregate cap headroom from `IVault(_tranche).totalAssets()`, and tranche `totalAssets()` is `liveAssets()` until report. This makes cap headroom appear larger during the settle/report gap.
### Combined Attack Sequence
1. Enabler action: third party sends main-vault shares to the controller.
2. State transition: keeper settlement records donation-derived excess as tranche `pendingExcess`.
3. Terminal action: deposits enter through apparent cap headroom before report.
4. Impact: aggregate exposure can exceed management's configured deposit cap by the unrealized pending excess. The terminal effect is risk-limit weakening, not direct theft.
### Severity Reassessment
Medium. No upgrade beyond the existing Medium cap-control impact; composition improves reachability evidence but does not exceed H-02's direct value-shift severity.

## Chain Hypothesis CH-3
### Blocked Finding (A)
- ID: INV-013 / H-14, Title: Profitable settlement clears frozen flags without an unfreeze event
- Original Verdict: CONFIRMED, Missing Precondition: profitable settlement after a prior freeze or before observers need per-tranche allocation detail, Type: STATE/LIFECYCLE
### Enabler Finding (B)
- ID: INV-004 / H-04, Title: Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit
- Original Verdict: CONFIRMED, Postcondition Created: donation-derived surplus can force the settlement profit branch, Type: BALANCE/EXTERNAL
### Chain Match
- Match Strength: MODERATE
- Match Reasoning: `settle()` clears `tranche.frozen` and updates `pendingExcess` in the profit branch without the manual unfreeze event path. Direct Yearn-share donations are a concrete way to make that branch reachable even if organic vault profit is absent or insufficient.
### Combined Attack Sequence
1. Enabler action: donate main-vault shares to the controller.
2. State transition: keeper settles; profit branch clears `frozen` and records allocation detail silently.
3. Terminal effect: event-derived frontends or accounting systems keep stale frozen/allocation state while on-chain accrual and pending-excess state changed.
### Severity Reassessment
Medium. This upgrades the operational/event issue from Low to Medium for verification priority when paired with an external branch trigger that can affect user-facing state, but the impact remains observability and lifecycle correctness rather than direct fund extraction.

## Findings Status Update

| Finding | Chain Impact | Status Update |
|---|---|---|
| INV-002 / H-02 | CH-1 gives a concrete balance enabler for the profit precondition | Remains High; verification should include donation-derived profit, raw settle, deposit before report, and report realization. |
| INV-004 / H-04 | Acts as enabler for three downstream effects | Keep as Medium standalone, but verify as a source of settlement-state manipulation rather than only donation/accounting disturbance. |
| INV-007 / H-07 | CH-2 confirms the cap gap can be staged through direct controller-receiver deposits | Remains Medium; no severity upgrade. |
| INV-013 / H-14 | CH-3 raises branch reachability and monitoring risk | Upgrade candidate from Low to Medium for verification triage; final severity depends on frontend/accounting reliance. |

Severity upgrades counted for this phase: 1 candidate upgrade (`INV-013`/H-14 Low -> Medium in chain context).

## Verification Priority Order

1. CH-1: donation-derived surplus -> raw `settle()` -> deposit before `report()` -> report realization.
2. CH-2: donation-derived surplus -> raw `settle()` -> deposit-cap headroom before `report()`.
3. CH-3: frozen tranche -> donation-derived profitable `settle()` -> missing unfreeze/allocation events.
