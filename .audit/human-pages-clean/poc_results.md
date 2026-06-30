# Human Pages Clean PoC Results

## Test File

`.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol`

## Commands And Results

### Attempt 1

Command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin forge test --match-path .audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol -vvv
```

Result: not executed. `forge` was not found because the explicit PATH omitted `/Users/dudesahn/.foundry/bin`.

### Attempt 2

Command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:/Library/Frameworks/Python.framework/Versions/3.13/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/Library/Frameworks/Python.framework/Versions/3.9/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/Library/Apple/usr/bin:/usr/local/MacGPG2/bin:/Users/dudesahn/.local/bin:/Users/dudesahn/.codex/tmp/arg0/codex-arg0r6u2Id:/Users/dudesahn/.nvm/versions/node/v13.14.0/bin:/Users/dudesahn/.foundry/bin:/Users/dudesahn/Documents/GitHub/other/trueblocks-core/bin:/Applications/Codex.app/Contents/Resources forge test --match-path .audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol -vvv
```

Result: command exited 0 but Foundry reported no matching tests because `.audit/...` is outside the configured `src` source root.

Relevant output:

```text
No files changed, compilation skipped
Warning: no tests match the provided pattern:
        match-path: `.audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol`
```

### Attempt 3

Command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:/Library/Frameworks/Python.framework/Versions/3.13/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/Library/Frameworks/Python.framework/Versions/3.9/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/Library/Apple/usr/bin:/usr/local/MacGPG2/bin:/Users/dudesahn/.local/bin:/Users/dudesahn/.codex/tmp/arg0/codex-arg0r6u2Id:/Users/dudesahn/.nvm/versions/node/v13.14.0/bin:/Users/dudesahn/.foundry/bin:/Users/dudesahn/Documents/GitHub/other/trueblocks-core/bin:/Applications/Codex.app/Contents/Resources forge test --contracts .audit/human-pages-clean/poc_tests --match-contract HumanPagesCleanPoCs -vvv
```

Result: compiled successfully, then Forge panicked before test execution while initializing external trace identifiers on macOS.

Relevant output:

```text
Compiling 74 files with Solc 0.8.23
Compiler run successful!
The application panicked (crashed).
Message: Attempted to create a NULL object.
Location: system-configuration-0.6.1/src/dynamic_store.rs:154
```

### Final Passing Run

Command:

```bash
env PYTHONWARNINGS=ignore ETHERSCAN_API_KEY= PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:/Library/Frameworks/Python.framework/Versions/3.13/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/Library/Frameworks/Python.framework/Versions/3.9/bin:/usr/local/bin:/System/Cryptexes/App/usr/bin:/usr/bin:/bin:/usr/sbin:/sbin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/Library/Apple/usr/bin:/usr/local/MacGPG2/bin:/Users/dudesahn/.local/bin:/Users/dudesahn/.codex/tmp/arg0/codex-arg0r6u2Id:/Users/dudesahn/.nvm/versions/node/v13.14.0/bin:/Users/dudesahn/.foundry/bin:/Users/dudesahn/Documents/GitHub/other/trueblocks-core/bin:/Applications/Codex.app/Contents/Resources forge test --contracts .audit/human-pages-clean/poc_tests --match-contract HumanPagesCleanPoCs --offline -vv
```

Result: PASS.

Relevant output:

```text
Compiling 1 files with Solc 0.8.23
Compiler run successful!

Ran 7 tests for .audit/human-pages-clean/poc_tests/HumanPagesCleanPoCs.t.sol:HumanPagesCleanPoCs
[PASS] test_DG_01_revertingReserveRedeemBlocksLossSettlement() (gas: 2080559)
[PASS] test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss() (gas: 1841937)
[PASS] test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess() (gas: 1169901)
[PASS] test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess() (gas: 1596692)
[PASS] test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending() (gas: 244664)
[PASS] test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory() (gas: 6671198)
[PASS] test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff() (gas: 859110)
Suite result: ok. 7 passed; 0 failed; 0 skipped

Ran 1 test suite: 7 tests passed, 0 failed, 0 skipped (7 total tests)
```

Notes:

- The passing run uses `--contracts .audit/human-pages-clean/poc_tests` so Forge treats the assigned PoC directory as the source root for this test run.
- The run uses `--offline` and an empty `ETHERSCAN_API_KEY` to avoid the macOS Forge external identifier panic.
- Vyper warnings from the Yearn V3 test harness were emitted by FFI, but did not affect execution.
