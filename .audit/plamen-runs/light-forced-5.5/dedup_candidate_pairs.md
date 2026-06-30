# Dedup Candidate Pairs

2 candidate pair(s) identified for LLM review.
Pairs are identified by five independent signals:
- **Source-ID subset**: one finding's depth source IDs are a proper subset of the other's (strongest — mechanical proof of containment)
- **PERT lineage**: perturbation finding shares depth source IDs with parent (strongest — documented derivative)
- **Location overlap**: same file + line ranges within 15 lines (primary for same-file)
- **Title overlap / shared identifiers**: same file + ≥0.50 token overlap (secondary)
- **Function-name match**: same file + same function name from Location field (tertiary)

| Finding A | Finding B | Title Score | Signal(s) | Same Sev? |
|-----------|-----------|-------------|-----------|-----------|
| INV-004: Junior holders can exit against stale face-value c | INV-007: Pending excess is excluded from tranche NAV and ca | 0.00 | location overlap (L413-437 vs L447-457) | Yes |
| INV-006: maxWithdraw() can overstate standard-withdraw succ | INV-011: Main-vault direct-deposit gating bypasses open and | 0.00 | location overlap (L183-190 vs L196-208) | No |
