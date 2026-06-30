# Verification Queue Manifest
| Queue # | Finding ID | Expected Output File | Severity | Title | Bug Class | Preferred Tag | Location | Primary Artifact | PoC Class |
|---------|------------|----------------------|----------|-------|-----------|---------------|----------|------------------|-----------|
| 1 | H-1 | verify_H-1.md | High | Governance handoff does not migrate tranche hook authority | Tranches store an immutable GOVERNANCE address for setHook() authorization instead of consulting the shared Authorizer governance role that supports handoff. | access-control | src/TrancheStrategy.sol:46-47, src/TrancheStrategy.sol:60-80, src/TrancheFactory.sol:23-25, src/TrancheFactory.sol:50-76, src/periphery/Authorizer.sol:52-78, src/periphery/Authorizer.sol:93-127 | MG-1, CC-09 | structural |
Total: 1 findings | Expected verify_<ID>.md files: 1
