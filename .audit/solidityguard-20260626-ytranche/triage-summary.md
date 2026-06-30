# SolidityGuard run: ytranche

## Scope

- Framework: `/Users/dudesahn/Documents/GitHub/codex/skill-research/SolidityGuard`
- Output directory: `.audit/solidityguard-20260626-ytranche/`
- Scanner scope: production Solidity sources copied to `.audit/solidityguard-20260626-ytranche/scope/src/`
- Excluded from scan scope: `src/test/`, `lib/`, `out/`, `cache/`, and pre-existing `.audit/` contents

## Command

```bash
python3 /Users/dudesahn/Documents/GitHub/codex/skill-research/SolidityGuard/apps/openclaw-skill/scripts/solidity_guard.py \
  .audit/solidityguard-20260626-ytranche/scope/src \
  --output json \
  -f .audit/solidityguard-20260626-ytranche/solidityguard-patterns.json \
  --tools patterns
```

Report command:

```bash
python3 /Users/dudesahn/Documents/GitHub/codex/skill-research/SolidityGuard/apps/openclaw-skill/scripts/report_generator.py \
  .audit/solidityguard-20260626-ytranche/solidityguard-patterns.json \
  --output .audit/solidityguard-20260626-ytranche/solidityguard-report.md \
  --project ytranche \
  --client local
```

## Raw Result

- Total hits: 86
- Critical: 19
- High: 44
- Medium: 7
- Low: 16
- Informational: 0
- SolidityGuard score: 0/100

The raw score should not be treated as an audit conclusion. This detector run is regex-heavy and includes unverified false positives.

## Detector Buckets

- `ETH-098 Missing Input Validation`: 37 hits, confidence 0.60. These are below SolidityGuard's own 0.70 acceptance threshold and include interface declarations and view helpers. Reject as findings unless separately proven.
- `ETH-071 Floating Pragma`: 16 hits. Mostly repo policy/style, not an exploit by itself.
- `ETH-006 Missing Access Control`: 12 hits. Several are false positives because the scanner does not recognize the repo's `isAuthorized(...)` modifier. `TrancheStrategy.setHook()` remains a real review target because it checks immutable `GOVERNANCE` directly.
- `ETH-024 Price Calculation via balanceOf`: 7 hits. These are accounting-surface review targets, not automatically oracle-manipulation bugs. Some are ordinary ERC4626 accounting or before/after balance-diff patterns.
- `ETH-013 Unsafe Integer Downcast`: 4 hits. Worth checking bounds around rate-limit and cooldown storage packing.
- `ETH-066 Unbounded Loop`: 3 hits. Worth checking governance-bounded tranche count and gas assumptions.

## Higher-Signal Review Targets

- `src/TrancheStrategy.sol:77` `setHook(address)`: scanner flagged access control. The function checks `msg.sender == GOVERNANCE`; review should focus on whether immutable constructor governance can diverge from current Authorizer governance.
- `src/Hook.sol:279` and `src/Hook.sol:284`: scanner flagged downcasts to `uint64` and `uint128`. The `uint128` cast is bounded by `_bucket.rateLimit`; the timestamp cast is only a far-future edge.
- `src/LockedTrancheStrategy.sol:167` and `src/LockedTrancheStrategy.sol:209`: scanner flagged cooldown/share downcasts. Review needs bounds from token supply and cooldown duration/window configuration.
- `src/TrancheController.sol:330` and `src/TrancheController.sol:341`: scanner flagged `balanceOf(address(this))` based accounting. Review as donation/accounting semantics rather than generic price-oracle manipulation.
- `src/TrancheController.sol:354`, `src/TrancheController.sol:369`, and `src/periphery/Keeper.sol:24`: scanner flagged loops over tranche arrays. Review whether tranche count is governance-bounded enough for gas safety.

## Generated Files

- `solidityguard-patterns.json`: raw SolidityGuard JSON
- `solidityguard-report.md`: generated Markdown report
- `scope/src/`: copied production-source scan scope
- `triage-summary.md`: this triage note
