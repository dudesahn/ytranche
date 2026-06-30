# Composition Coverage Map

Input mode: fallback. `chain_candidate_pairs.md` and `variable_finding_map.md` were absent, so this phase evaluated the highest-signal cross-state interactions recorded by Chain Agent 1 plus the partial/live hypotheses with explicit missing state, under the bounded exploration rule.

All pairs not listed below are summarized as deferred because there was no pre-filter artifact proving shared state/type. The evaluated set prioritized branch+effect, shared-state lifecycle, and write/read meaning-drift pairs around controller Yearn-share balance, `pendingExcess`, `frozen`, hook authority, hook buckets, cooldown state, and Yearn withdraw caps.

| Finding A | Finding B | Explored? | Result | Notes |
|---|---|---:|---|---|
| INV-002 / H-02 | INV-004 / H-04 | Yes | COMPOSED: CH-1 | Branch+effect and write/read meaning drift. B writes/increases controller Yearn-share balance via direct deposit; A reads that balance as settlement PnL and later prices deposits before `pendingExcess` is realized. |
| INV-007 / H-07 | INV-004 / H-04 | Yes | COMPOSED: CH-2 | Branch+effect. B creates positive settlement state; A turns unrealized pending excess into understated aggregate cap usage because `totalAssets()` omits pending excess. |
| INV-013 / H-14 | INV-004 / H-04 | Yes | COMPOSED: CH-3 | Shared-state lifecycle. B can make the profit branch reachable; A observes that the branch clears `frozen` and mutates allocation state without the manual unfreeze/per-tranche event surface. |
| INV-006 / H-06 | INV-004 / H-04 | Yes | REJECTED | Donation can feed positive PnL and unallocated remainder recycling, but the combined impact does not exceed INV-006 standalone unless governance has already configured `sum(excessShareBps) < MAX_BPS`; B is an input amount, not a distinct missing precondition. |
| INV-009 / H-10 | INV-010 / H-11 | Yes | REJECTED | Both concern cooldown lifecycle state, but ordering does not create a stronger terminal effect. Stored absolute endpoints determine eligibility, and withdrawal consumption mutates shares after enforcement; event staleness and policy staleness remain separate Low issues. |
| SC-1 / H-16 | INV-010 / H-11 | Yes | REJECTED | Shared exit lifecycle was explored. A stale cooldown window can leave a user eligible under old terms, but `availableWithdrawLimit` still takes the min of `hook.withdrawCap()` and cooled-share assets. Yearn zero-loss liquidity mismatch is not enabled by cooldown policy staleness. |
| BSC-001 / H-08 | INV-008 / H-09 | Yes | EXPLORED | Shared hook policy authority. Stale immutable `GOVERNANCE` can rotate hooks, and a changed hook/window can affect active buckets; more evidence is needed that the old authority can set a malicious or materially different hook under the deployment trust model. |
| BSC-001 / H-08 | INV-012 / H-13 | Yes | EXPLORED | Shared hook lifecycle. Authority drift can select the hook that emits or omits bucket-consumption events, but the event-completeness issue does not become a larger economic terminal effect without a malicious hook not present in local source. |
| INV-001 / H-01 | INV-014 / H-15 | Yes | REJECTED | Shared loss-settlement lifecycle. Withdrawal-before-settle loss shifting can co-occur with silent reserve draw, but the reserve event gap neither enables the withdrawal nor increases economic impact beyond H-01. |
| INV-005 / H-05 | INV-013 / H-14 | Yes | REJECTED | Shared `frozen` lifecycle. Manual unfreeze and automatic profit unfreeze are separate writers to the same state. The manual path emits an event; the automatic path's missing event does not enable the management bypass. |

## Semantic Coverage

| Pattern | Coverage Status | Notes |
|---|---|---|
| Branch precondition + arithmetic/rounding/terminal-effect | COMPOSED | CH-1 and CH-2 compose donation-created positive PnL with settle/report pricing and deposit-cap terminal effects. |
| Shared-state lifecycle pair | COMPOSED | CH-3 composes donation-created profit branch reachability with silent `frozen` lifecycle mutation. Cooldown and freeze lifecycle alternatives were explored and rejected. |
| Write/read meaning drift | COMPOSED | CH-1 is the strongest drift: a direct share-balance write/donation is later read as protocol profit and then omitted from tranche pricing until report. |

## Deferred / Excluded Coverage

| Finding A | Finding B | Explored? | Result | Notes |
|---|---|---:|---|---|
| All other inventory/hypothesis pairs | All other inventory/hypothesis pairs | No | DEFERRED: 143 pairs | Fallback mode had 18 grouped hypotheses and no `chain_candidate_pairs.md`; after 10 high-signal evaluations, the remaining 153 total unordered pairs minus 10 evaluated pairs were deferred by bounded prioritization. No shared-state/type pre-filter was available to mark them mechanically excluded. |

Unexplored pairs remaining: 143.
