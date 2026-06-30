# Verification Queue Manifest
| Queue # | Finding ID | Expected Output File | Severity | Title | Bug Class | Preferred Tag | Location | Primary Artifact | PoC Class |
|---------|------------|----------------------|----------|-------|-----------|---------------|----------|------------------|-----------|
| 4 | H-07 | verify_H-07.md | High | Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage | Withdrawal gating is based on the caller tranche's rate bucket and aggregate main-vault deliverability, not on tranche coverage or configured seniority. | accounting | src/TrancheController.sol:363-380, src/TrancheController.sol:413-436, src/Hook.sol:183-189 | EA-1, CC-09 | structural |
| 5 | H-12 | verify_H-12.md | High | Automatic reserve consumption during loss settlement is not emitted | _drawReserveToMain() performs economically material reserve redemption and redeposit steps without any controller-level event describing the draw. | observability | src/TrancheController.sol:523-529, src/TrancheController.sol:574-585 (+1 more) | EV-3, CC-03 | structural |
Total: 2 findings | Expected verify_<ID>.md files: 2
