# Chain Agent 2 Synthesis

## Inputs and Method

Read-only inputs reviewed: `hypotheses.md`, `finding_mapping.md`, `enabler_results.md`, and `findings_inventory.md`. `chain_candidate_pairs.md` and `variable_finding_map.md` were missing, so this phase used fallback bounded matching. Source review was limited to the relevant sections of `Hook.sol`, `TrancheController.sol`, `TrancheStrategy.sol`, `LockedTrancheStrategy.sol`, and `Authorizer.sol`.

MCP/RAG tools were unavailable in this runtime. Recorded fallback status: `[MCP: TIMEOUT]`. No external search or historical precedent upgrade was applied.

## Enabler and Grouping Context

Chain Agent 1 grouped the audit into 18 hypotheses. The most chain-relevant dangerous states were:

| State | Finding(s) | Composition role |
|---|---|---|
| S-02 | INV-002/BSC-002 | Terminal settle/report pricing window; needs positive pending excess. |
| S-04 | INV-004/BSC-003 | Enabler state: unsolicited main-vault shares held by controller. |
| S-07 | INV-007/SPEC-1 | Terminal cap-control gap; needs pending excess before report. |
| S-14 | INV-013/EVT-2 | Lifecycle/event terminal effect in profitable settlement branch. |
| S-08 | BSC-001 | Potential hook-policy authority enabler; explored but not composed. |
| S-10/S-11/S-16 | INV-009/INV-010/SC-1 | Exit lifecycle and Yearn liquidity semantics; explored and rejected for chain upgrade. |

## Chain Results

Three chains were identified:

| Chain | Composition | Result |
|---|---|---|
| CH-1 | INV-004 enables INV-002 | Strong. Direct controller-receiver deposits increase `vaultAssets()` without increasing claims; raw `settle()` records `pendingExcess`; deposits before `report()` mint against NAV that omits that value. Severity remains High. |
| CH-2 | INV-004 enables INV-007 | Moderate. The same donation-created pending excess is omitted from tranche `totalAssets()` used by aggregate deposit caps. Severity remains Medium. |
| CH-3 | INV-004 enables INV-013 | Moderate. Donation-created positive PnL can trigger the profit branch that clears `frozen` and mutates allocation detail without a matching unfreeze/per-tranche event. Chain-context severity upgrade candidate: Low to Medium. |

The common root is write/read meaning drift in controller Yearn-share accounting: a third-party transfer/deposit writes additional main-vault shares to the controller, and settlement later reads the resulting balance as protocol PnL rather than distinguishing organic yield, tranche-routed principal, reserve support, or unsolicited donation. Once `settle()` records that surplus as `pendingExcess`, multiple downstream components intentionally continue to read live tranche assets without pending excess until `report()`.

## Rejections and Explored Non-Chains

| Pair | Decision | Reason |
|---|---|---|
| INV-006 + INV-004 | Rejected | Donation can supply positive PnL, but unallocated profit recycling still depends on governance setting aggregate excess shares below 100%; no combined effect beyond INV-006 standalone was identified. |
| INV-009 + INV-010 | Rejected | Cooldown event staleness and policy staleness share lifecycle state but do not enable each other; on-chain checks still use stored timestamps and shares. |
| SC-1 + INV-010 | Rejected | A stale cooldown window can leave a user eligible, but `availableWithdrawLimit` still takes the min with hook/Yearn capacity; cooldown staleness does not create the Yearn zero-loss mismatch. |
| BSC-001 + INV-008/INV-012 | Explored | Stale hook authority can affect hook policy surfaces, but local evidence does not show a concrete stronger terminal effect without assuming malicious hook replacement outside the current source. |
| INV-001 + INV-014 | Rejected | Loss-shift and reserve event attribution can co-occur but the event gap does not enable or amplify the withdrawal-before-settle economic exploit. |
| INV-005 + INV-013 | Rejected | Both write `frozen`, but manual unfreeze emits an event and is already the privileged bypass; automatic unfreeze event omission does not enable it. |

## Severity and Verification Implications

Severity upgrade candidates: 1.

| Finding | Previous Severity | Chain Context | Verification Priority |
|---|---|---|---|
| INV-002 / H-02 | High | CH-1 makes the positive-PnL precondition actor-influenceable through donation, but highest severity remains High absent quantified Critical economics. | 1 |
| INV-007 / H-07 | Medium | CH-2 confirms cap-headroom understatement can be deliberately staged through the same donation-settle gap. | 2 |
| INV-013 / H-14 | Low | CH-3 raises branch reachability; verify whether stale frozen/allocation state can affect user-facing or accounting decisions enough for Medium. | 3 |
| INV-004 / H-04 | Medium | Acts as an upstream enabler for settlement-state manipulation and should be verified alongside all three chains. | 1 |

## Verification Priority

1. CH-1: set up controller-receiver main-vault deposit, call raw `settle()`, deposit into tranche before `report()`, then call `report()` and measure value captured by the late depositor.
2. CH-2: repeat donation-derived settlement, inspect `depositCap()` before and after `report()`, and verify whether aggregate cap can be exceeded by the pending excess amount.
3. CH-3: freeze a tranche through loss, donate enough main-vault shares to make settlement profitable, settle, and verify `frozen` is cleared without a corresponding unfreeze event while allocation detail is not emitted per tranche.

No report, verification execution, or subsequent chain iteration was performed in this phase.
