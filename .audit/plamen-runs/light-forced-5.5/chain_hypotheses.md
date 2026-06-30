# Chain Hypotheses

RAG validation: MCP/unified-vuln-db and network search were unavailable in this runtime, so no historical-precedent upgrade was applied. Chain severities below use only semantic composition and the Impact x Likelihood matrix.

## Chain Summary Table

| Chain ID | Finding A | Missing Precondition | Finding B | Postcondition Match | Chain Severity |
|---|---|---|---|---|---|
| CH-1 | INV-007: pending excess excluded from tranche NAV/caps between `settle()` and `report()` | A durable post-settle/pre-report gap, especially one caused by report failure after settlement has been applied | INV-002: tranche manager can break shared `settleAndReport()` automation | Manager-controlled local keeper drift makes the batch report path revert; operators may then use standalone `settle()` and leave one or more tranche `report()` calls unresolved | High |
| CH-2 | INV-007: pending excess excluded from tranche NAV/caps between `settle()` and `report()` | Profit has already entered the controller's vault position and then is assigned into `pendingExcess` without immediate tranche reports | INV-008: pre-settlement vault profit is outside tranche NAV | The same unassigned profit that supports stale pre-settlement deposits becomes `pendingExcess` after `settle()`, extending stale-pricing/cap effects into the report gap | High |
| CH-3 | INV-008 / INV-007: stale profit accounting before and after settlement | Exogenous or attacker-created main-vault shares/profit for the controller while direct main-vault deposits are intended to be gated | INV-011: receiver-controller direct deposit bypass | Any caller can deposit to the main vault with the controller as receiver, creating/increasing controller vault shares that later surface as pre-settlement profit and post-settle `pendingExcess` | Medium |

## Detailed Chain Hypotheses

## Chain Hypothesis CH-1

### Blocked Finding (A)
- ID: INV-007, Title: Pending excess is excluded from tranche NAV and caps between `settle()` and `report()`
- Original Verdict: CONFIRMED, Missing Precondition: A durable gap after settlement where at least one tranche report does not complete, Type: TIMING/STATE

### Enabler Finding (B)
- ID: INV-002, Title: A tranche manager can break the shared `settleAndReport()` automation path
- Original Verdict: CONFIRMED, Postcondition Created: Batch maintenance can fail at per-tranche `report()` authorization because `report()` is `onlyKeepers` and tranche-local management can rotate the Yearn keeper, Type: ACCESS/TIMING

### Chain Match
- Match Strength: STRONG
- Match Reasoning: `Keeper.settleAndReport()` calls `CONTROLLER.settle()` and then each tranche `report()`. Yearn `report()` requires `onlyKeepers`, while strategy-local management can call `setKeeper`. This creates the exact report-failure condition that prolongs INV-007's post-settlement `pendingExcess` state when operators fall back to standalone controller settlement and cannot complete all tranche reports atomically.

### Combined Attack Sequence
1. A tranche manager rotates one tranche's local Yearn keeper away from the shared batch keeper.
2. The canonical `settleAndReport()` path becomes non-executable for the full tranche set, forcing lower-level maintenance or manual sequencing.
3. A keeper/operator calls `settle()` or otherwise reaches a partial-maintenance state where profit is recorded as `pendingExcess`.
4. The affected tranche cannot be reported by the expected keeper path, so deposits during the gap mint against stale `totalAssets()` and hook caps.
5. Existing holders are diluted and cap limits admit excess deposits while the assigned profit remains outside tranche NAV.

### Severity Reassessment
Medium + Medium composes to High. The combined path converts an operational keeper-drift issue into a stronger economic stale-accounting window by supplying a concrete reason the report leg can remain unavailable after settlement.

## Chain Hypothesis CH-2

### Blocked Finding (A)
- ID: INV-007, Title: Pending excess is excluded from tranche NAV and caps between `settle()` and `report()`
- Original Verdict: CONFIRMED, Missing Precondition: Profit has been assigned during settlement but not yet realized by tranche `report()`, Type: TIMING/STATE

### Enabler Finding (B)
- ID: INV-008, Title: Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS
- Original Verdict: CONFIRMED, Postcondition Created: Controller vault assets exceed tranche claims before settlement, Type: BALANCE/TIMING

### Chain Match
- Match Strength: STRONG
- Match Reasoning: INV-008's state is exactly the profit input consumed by `settle()`. `settle()` computes positive PnL from `vaultAssets() - totalClaim` and records each tranche share into `pendingExcess`; `TrancheStrategy.totalAssets()` remains based on `CONTROLLER.liveAssets()` until `report()` calls `realizeExcess()`.

### Combined Attack Sequence
1. Yearn profit or a vault-share increase accrues to the controller before settlement while tranche NAV still uses stale live claims.
2. An attacker deposits into a tranche before settlement to mint against the stale PPS.
3. A keeper calls `settle()`, assigning the profit into `pendingExcess` instead of immediately increasing tranche `totalAssets()`.
4. Before `report()` realizes the excess, the attacker or other late entrants can deposit again against stale NAV and deposit-cap metering.
5. The same profit pool is exposed across two adjacent timing windows, increasing dilution and cap-overadmission risk.

### Severity Reassessment
Medium + Medium composes to High under the chain matrix. Verification should quantify whether the combined two-window sequence materially increases extractable value above either standalone stale-pricing window.

## Chain Hypothesis CH-3

### Blocked Finding (A)
- ID: INV-008 / INV-007, Title: Stale profit accounting before settlement and pending-excess accounting after settlement
- Original Verdict: CONFIRMED, Missing Precondition: Main-vault profit or controller-owned vault shares exist despite direct-deposit gate policy, Type: BALANCE/EXTERNAL

### Enabler Finding (B)
- ID: INV-011, Title: Main-vault direct-deposit gating bypasses `open` and `allowed` when receiver is the controller
- Original Verdict: CONFIRMED, Postcondition Created: Any caller can mint Yearn vault shares to the controller by setting `_receiver == CONTROLLER`, Type: ACCESS/BALANCE

### Chain Match
- Match Strength: MODERATE
- Match Reasoning: The Hook permits direct deposits to the main vault when `_receiver == address(CONTROLLER)` unless reserve top-up-specific logic is involved. Those shares increase the controller's `VAULT.balanceOf`, which `vaultAssets()` later treats as controller NAV. This can feed the same balance state needed by INV-008 and then INV-007, but the enabler is donation-funded and profitability depends on follow-on deposit timing and tranche share distribution.

### Combined Attack Sequence
1. The attacker deposits assets directly into the main Yearn vault with the controller as receiver, bypassing the intended direct-deposit open/allow gate.
2. The controller's vault-share position increases before the tranche waterfall assigns that value to tranches.
3. The attacker times tranche deposits before `settle()` or after `settle()` but before `report()` to mint against stale tranche accounting.
4. The donation or external profit is redistributed through tranche share pricing and pending-excess realization, perturbing waterfall accounting and cap usage.

### Severity Reassessment
The chain remains Medium. INV-011 supplies a concrete balance-state enabler for INV-008/INV-007, but the direct-deposit leg requires the attacker to supply assets and does not prove a >2x profitable extraction without additional tranche distribution assumptions.

## Findings Status Update

| Finding | Chain impact | Updated status |
|---|---|---|
| INV-002 | Becomes a concrete enabler for the INV-007 economic timing window | Still confirmed Medium standalone; CH-1 raises the composed path to High |
| INV-007 | Gains two composed paths: keeper/report drift and continuation from pre-settle profit | Still confirmed Medium standalone; CH-1 and CH-2 are High-priority verification targets |
| INV-008 | Feeds directly into the post-settle pending-excess window | Still confirmed Medium standalone; CH-2 is High-priority verification target |
| INV-011 | Supplies an external balance-injection path into the stale-profit states | Still confirmed Low standalone; CH-3 raises its verification relevance but not severity by itself |

Severity upgrades: 2 chain-level upgrades, CH-1 and CH-2, both to High. No standalone finding severity was overwritten at this phase.

## Verification Priority Order

1. CH-1: prove the exact operational fallback path where keeper drift prevents full `report()` completion after settlement and leaves `pendingExcess` stale.
2. CH-2: quantify whether deposits across both pre-settle and post-settle windows can extract more than either standalone window.
3. CH-3: model the donation-funded direct-deposit path and determine profitability bounds under realistic tranche distributions.
