# Recon-style Fizz coverage run summary

Date: 2026-07-01

Scope:
- Baseline project: `.audit/fizz-xray-5_5/project`
- Comparison project: `.audit/recon-fizz-coverage/project`
- Agent notes: `.audit/recon-fizz-coverage/agent-notes`
- Finding note: `.audit/recon-fizz-coverage/findings/locked-cooldown-uint128-truncation.md`

## Execution path

Native Recon Magic execution was only partially available in this environment:

- `opencode` was not installed and no visible model API key was present, so the framework's native OPENCODE agent step could not run.
- Program-side Recon/Fizz prep did run: the isolated project was built, target functions were exported to `magic/target-functions.json`, build-info was filtered, and `sol-context` generated `context_output/`.
- Five Codex subagents were launched with `gpt-5.5` for the Recon-style review lanes:
  - coverage gaps
  - shortcut handlers
  - handler improvements
  - meaningful values
  - novel properties/findings

## Baseline Echidna

Command:

```sh
echidna . --contract FuzzTester --config echidna.yaml --format text --timeout 180 --test-limit 100000 --disable-slither
```

Result:

- 81 functions passing
- 0 failures
- 100,220 total calls
- 53,937 unique instructions
- 13 unique codehashes
- 38 corpus sequences
- Log: `.audit/recon-fizz-coverage/project/fizz_data/recon_echidna_baseline.log`
- LCOV: `.audit/recon-fizz-coverage/project/fizz_data/corpus_echidna/covered.1782943411.lcov`

## Recon-guided harness changes

Implemented in the isolated comparison project only:

- Clamped A/B deposit and mint handlers to live `maxDeposit` / `maxMint` values.
- Clamped strategy `setProfitLimitRatio` calls into the valid `1..type(uint16).max` range.
- Made locked-tranche transfer handlers avoid active cooled shares.
- Made locked-tranche `startCooldown` restore a nonzero cooldown duration before the clamped path.
- Clamped controller excess-share updates to remaining aggregate BPS headroom.
- Temporarily aligned TokenizedStrategy keepers with `keeperContract` for `keeper_settleAndReport_clamped`.

## After-run Echidna

Command:

```sh
echidna . --contract FuzzTester --config echidna.yaml --format text --timeout 180 --test-limit 100000 --disable-slither --corpus-dir fizz_data/corpus_echidna_recon_after
```

Result:

- 81 functions passing
- 0 failures
- 100,330 total calls
- 55,470 unique instructions
- 13 unique codehashes
- 44 corpus sequences
- Log: `.audit/recon-fizz-coverage/project/fizz_data/recon_echidna_after.log`
- LCOV: `.audit/recon-fizz-coverage/project/fizz_data/corpus_echidna_recon_after/covered.1782943806.lcov`

Delta versus baseline:

- +1,533 unique instructions
- +6 corpus sequences
- No Echidna assertion/property failures

The comparison seeds differ, so this is not a perfect A/B coverage proof, but the after-run did produce materially better instruction coverage under the same time and test-call budget.

## Novel issue check

The novel-properties subagent flagged a cooldown truncation edge in `LockedTrancheStrategy`: `startCooldown(uint256)` accepts a `uint256` share amount but stores it in `UserCooldown.shares` as `uint128`.

I added and ran a Foundry repro. The committed copy is:

- `test/fizz/FoundryTester.sol`

The original isolated comparison copy remains ignored as generated audit workspace state under `.audit/recon-fizz-coverage/project`.

Verified command:

```sh
forge test --offline --match-test test_recon_lockedCooldownTruncatesAccumulatedLargeShares -vvv
```

Result:

- PASS: `test_recon_lockedCooldownTruncatesAccumulatedLargeShares`

Full harness smoke:

```sh
forge test --offline --match-contract FoundryTester -vv
```

Result:

- 2 passed, 0 failed

Impact summary:

- A user can accumulate more than `type(uint128).max` locked-tranche shares by receiving transferred shares from another depositor.
- Calling `startCooldown(fullBalance)` emits/accepts the larger `uint256` amount, but persists only `uint128(_shares)`.
- The stored cooldown bucket then understates the intended cooled amount; `availableWithdrawLimit`, `getCooldownStatus`, and transfer-lock behavior all operate from the truncated value.
- This looks like a real large-balance correctness bug, probably low severity unless balances above `type(uint128).max` are plausible in production units.

## Cleanup

No Fizz cleanroom folder was present to delete. I left `.audit/human-pages-clean` untouched because it is unrelated to this Fizz/Recon run.
