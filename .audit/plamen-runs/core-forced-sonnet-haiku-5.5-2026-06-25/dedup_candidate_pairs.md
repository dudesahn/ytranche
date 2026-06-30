# Dedup Candidate Pairs

14 candidate pair(s) identified for LLM review.
Pairs are identified by five independent signals:
- **Source-ID subset**: one finding's depth source IDs are a proper subset of the other's (strongest — mechanical proof of containment)
- **PERT lineage**: perturbation finding shares depth source IDs with parent (strongest — documented derivative)
- **Location overlap**: same file + line ranges within 15 lines (primary for same-file)
- **Title overlap / shared identifiers**: same file + ≥0.50 token overlap (secondary)
- **Function-name match**: same file + same function name from Location field (tertiary)

| Finding A | Finding B | Title Score | Signal(s) | Same Sev? |
|-----------|-----------|-------------|-----------|-----------|
| INV-17: Profitable settlement silently unfreezes tranches  | INV-18: EmergencyAdmin privileged forwards have no local a | 0.17 | source-ID subset (EVT-2 ⊂ EVT-1, EVT-2, EVT-3) | Yes |
| INV-16: TrancheFactory.setAddresses silently rotates futur | INV-18: EmergencyAdmin privileged forwards have no local a | 0.00 | source-ID subset (EVT-1 ⊂ EVT-1, EVT-2, EVT-3) | Yes |
| INV-006: Partial excess-share configurations recycle unallo | INV-20: Partial excess-share configs repeatedly recycle un | 0.75 | location overlap (L245-252 vs L245-245) + title overlap 0.75 | Yes |
| INV-013: Profitable settlement clears frozen flags without  | INV-17: Profitable settlement silently unfreezes tranches  | 0.43 | location overlap (L497-515 vs L497-497) | Yes |
| INV-011: Factory future-deployment authority and config cha | INV-16: TrancheFactory.setAddresses silently rotates futur | 0.43 | location overlap (L89-95 vs L89-89) | Yes |
| INV-013: Profitable settlement clears frozen flags without  | INV-19: Settled profit can be captured by deposits before  | 0.20 | location overlap (L497-515 vs L497-497) | No |
| INV-17: Profitable settlement silently unfreezes tranches  | INV-19: Settled profit can be captured by deposits before  | 0.20 | location overlap (L497-497 vs L497-497) | No |
| INV-013: Profitable settlement clears frozen flags without  | INV-014: Reserve draw during loss settlement is silent whil | 0.14 | location overlap (L497-515 vs L523-529) | Yes |
| INV-003: Dust reserve-share transfers can repeatedly block  | INV-015: Reserve and Yearn external preconditions remain de | 0.12 | location overlap (L220-227 vs L220-227) | No |
| INV-001: Junior tranches can withdraw before settlement and | INV-002: Pending excess excluded from share pricing lets la | 0.00 | location overlap (L413-437 vs L447-457) | Yes |
| INV-005: Management can manually unfreeze loss-hit tranches | INV-006: Partial excess-share configurations recycle unallo | 0.00 | location overlap (L256-263 vs L245-252) | Yes |
| INV-005: Management can manually unfreeze loss-hit tranches | INV-20: Partial excess-share configs repeatedly recycle un | 0.00 | location overlap (L256-263 vs L245-245) | Yes |
| INV-004: Main-vault deposits to the controller bypass direc | INV-012: Hook rolling bucket consumption is not emitted | 0.00 | location overlap (L196-208 vs L222-259) | No |
| INV-002: Pending excess excluded from share pricing lets la | INV-19: Settled profit can be captured by deposits before  | 0.60 | title overlap 0.60 | Yes |
