# Fizz Run Summary

Date: 2026-06-30
Mode: automatic
Requested subagent tier: gpt-5.5

## What Was Generated

- `test/fizz/`: Fizz harness scaffold wired into the repo's existing tranche invariant fixture.
- `fizz_data/contracts.json`: ABI inventory extracted from `src/`.
- `fizz_data/entry-point-selection.json`: 5 selected contracts, 43 selected functions.
- `fizz_data/cost-estimate.md`: Fizz's high-tier cost analogue estimate.
- `medusa.json` and `echidna.yaml`: generated fuzzer configs, with Medusa adjusted for this repo.
- `fizz_data/corpus_medusa/`: Medusa corpus, logs, and coverage output from the campaign.

## Harness Notes

- `test/fizz/Base.sol` reuses the repo's existing `Setup` deployment graph and invariant `TrancheHandler`.
- The harness uses the repo-local mocked main vault path and etches TokenizedStrategy code when needed.
- Tranche `open` is set directly in packed `BaseHealthCheck` storage for Medusa compatibility; protocol code was not changed.
- `test/fizz/Properties.sol` ports conservative existing invariants:
  - backing equals vault assets plus reserve assets
  - total claims equals live assets plus pending excess
  - reserve does not exceed funded reserve
  - paused tranches do not accrue
  - live assets stay at or above baseline
  - excess shares stay within `MAX_BPS`
  - core governance/admin roles remain single-holder
  - cooled shares remain bounded for tracked actors when token balance reads are decodable

## Verification

Foundry build:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge build
```

Result: passed.

Foundry smoke:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --match-contract FoundryTester -vvv
```

Result: 1 test passed, 0 failed.

Medusa campaign:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH /Users/dudesahn/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/bin/node /Users/dudesahn/Documents/GitHub/codex/skill-research/pashov-skills/fizz/scripts/run_medusa.js /Users/dudesahn/Documents/GitHub/codex/review/ytranche --coverage-mode --min-seconds 30 --max-stagnant-lines 3 --grace-seconds 5 --timeout 180
```

Final result:

- 478,229 calls
- 3,748 branches
- 178 corpus sequences
- 88 tests passed
- 0 tests failed

## Coverage Output

- HTML: `fizz_data/corpus_medusa/coverage/coverage_report.html`
- LCOV: `fizz_data/corpus_medusa/coverage/lcov.info`
- Log: `fizz_data/corpus_medusa/medusa-run.log`

Medusa warned that generated coverage may be inaccurate due an internal coverage accounting condition and suggested `USE_FULL_BYTECODE=1`. A full-bytecode trial produced TokenizedStrategy fallback decoding artifacts in this repo-local harness, so the final passing result used normal Medusa mode.

Lowest reported main-contract line coverage from the normal run:

- `LockedTrancheStrategy.sol`: 29%
- `TrancheController.sol`: 48%
- `TrancheStrategy.sol`: 51%
- `Hook.sol`: 58%
- `Authorizer.sol`: 38%
- `EmergencyAdmin.sol`: 16%
- `Keeper.sol`: 0%
- `TrancheFactory.sol`: 0%

## Outcome

No Medusa assertion or property failures were found in the final Fizz campaign.
