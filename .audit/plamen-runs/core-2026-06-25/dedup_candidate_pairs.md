# Dedup Candidate Pairs

21 candidate pair(s) identified for LLM review.
Pairs are identified by five independent signals:
- **Source-ID subset**: one finding's depth source IDs are a proper subset of the other's (strongest — mechanical proof of containment)
- **PERT lineage**: perturbation finding shares depth source IDs with parent (strongest — documented derivative)
- **Location overlap**: same file + line ranges within 15 lines (primary for same-file)
- **Title overlap / shared identifiers**: same file + ≥0.50 token overlap (secondary)
- **Function-name match**: same file + same function name from Location field (tertiary)

| Finding A | Finding B | Title Score | Signal(s) | Same Sev? |
|-----------|-----------|-------------|-----------|-----------|
| INV-009: Excess-share updates and tranche insertion can ret | INV-21: Excess-share changes and tranche insertion can ret | 0.78 | location overlap (L188-213 vs L181-213) + title overlap 0.78 | Yes |
| INV-001: Automatic reserve consumption during loss settleme | INV-013: Reserve-backed loss settlement fails when the main | 0.50 | location overlap (L523-529 vs L523-529) + title overlap 0.50 | No |
| INV-004: Post-settlement deposits mint against stale NAV an | INV-011: Profit settlement omits tranche-level unfreeze and | 0.33 | location overlap (L447-457 vs L447-457) | No |
| INV-015: Expired cooldown records stop being withdrawable b | INV-017: Locked cooldown buckets expose nominal asset value | 0.22 | location overlap (L137-145 vs L130-145) | Yes |
| INV-012: Reserve accounting assumes synchronous ERC4626 red | INV-22: Reserve backing value is counted without enforcing | 0.12 | location overlap (L216-229 vs L220-227) | Yes |
| INV-005: Pre-settlement redemptions bypass tranche seniorit | INV-20: Post-settlement deposits can capture pending exces | 0.11 | location overlap (L363-380 vs L322-356) | Yes |
| INV-014: Silent priority rewiring when inserting a tranche  | INV-21: Excess-share changes and tranche insertion can ret | 0.11 | location overlap (L181-213 vs L181-213) | Yes |
| INV-009: Excess-share updates and tranche insertion can ret | INV-014: Silent priority rewiring when inserting a tranche  | 0.10 | location overlap (L188-213 vs L181-213) | Yes |
| INV-002: Empty tranches can accumulate realized assets and  | INV-009: Excess-share updates and tranche insertion can ret | 0.00 | location overlap (L188-203 vs L188-213) | No |
| INV-002: Empty tranches can accumulate realized assets and  | INV-012: Reserve accounting assumes synchronous ERC4626 red | 0.00 | location overlap (L188-203 vs L216-229) | No |
| INV-002: Empty tranches can accumulate realized assets and  | INV-014: Silent priority rewiring when inserting a tranche  | 0.00 | location overlap (L188-203 vs L181-213) | No |
| INV-002: Empty tranches can accumulate realized assets and  | INV-21: Excess-share changes and tranche insertion can ret | 0.00 | location overlap (L188-203 vs L181-213) | No |
| INV-005: Pre-settlement redemptions bypass tranche seniorit | INV-007: Controller solvency views expose main-vault NAV as | 0.00 | location overlap (L363-380 vs L328-380) | No |
| INV-007: Controller solvency views expose main-vault NAV as | INV-20: Post-settlement deposits can capture pending exces | 0.00 | location overlap (L328-380 vs L322-356) | No |
| INV-009: Excess-share updates and tranche insertion can ret | INV-012: Reserve accounting assumes synchronous ERC4626 red | 0.00 | location overlap (L188-213 vs L216-229) | Yes |
| INV-009: Excess-share updates and tranche insertion can ret | INV-22: Reserve backing value is counted without enforcing | 0.00 | location overlap (L188-213 vs L220-227) | Yes |
| INV-012: Reserve accounting assumes synchronous ERC4626 red | INV-014: Silent priority rewiring when inserting a tranche  | 0.00 | location overlap (L216-229 vs L181-213) | Yes |
| INV-012: Reserve accounting assumes synchronous ERC4626 red | INV-21: Excess-share changes and tranche insertion can ret | 0.00 | location overlap (L216-229 vs L181-213) | Yes |
| INV-014: Silent priority rewiring when inserting a tranche  | INV-22: Reserve backing value is counted without enforcing | 0.00 | location overlap (L181-213 vs L220-227) | Yes |
| INV-21: Excess-share changes and tranche insertion can ret | INV-22: Reserve backing value is counted without enforcing | 0.00 | location overlap (L181-213 vs L220-227) | Yes |
| INV-004: Post-settlement deposits mint against stale NAV an | INV-20: Post-settlement deposits can capture pending exces | 0.67 | title overlap 0.67 | Yes |
