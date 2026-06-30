# PoC Results

PoC file:

- `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol`

Final command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --offline --contracts .audit/human-pages/poc_tests --match-contract HumanPagesHighPoCs
```

Final result:

```text
Ran 5 tests for .audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:HumanPagesHighPoCs
[PASS] test_HP01_PendingGovernanceCanRedirectClaimAndRetainPendingRole()
[PASS] test_HP02_PendingGovernanceCanRevokeSoleLiveGovernanceAndBrickClaimPath()
[PASS] test_HP03_OldGovernanceCanRotateTrancheHookAfterAuthorizerHandoff()
[PASS] test_HP04_PostSettlePreReportDepositCapturesAssignedPendingExcess()
[PASS] test_HP05_JuniorCanExitBeforeSettlementAndLeaveLossForSenior()
Suite result: ok. 5 passed; 0 failed; 0 skipped
```

Setup notes:

- A direct `--match-path .audit/...` run produced "no tests match" because Foundry did not discover tests outside the configured source root.
- `--contracts .audit/human-pages/poc_tests` compiled the PoC directory.
- Running without `--offline` triggered a Foundry macOS system proxy crash in external trace identifier setup.
- Running with `--offline` and no Vyper on `PATH` failed in `setUp()` because Yearn V3 Vyper fixtures need `vyper`.
- Using existing `.audit/plamen-py312-venv/bin/vyper` read-only on `PATH` unblocked the run.

Repo-level verification:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --offline
```

Result: `104 tests passed, 0 failed, 1 skipped (105 total)`.
