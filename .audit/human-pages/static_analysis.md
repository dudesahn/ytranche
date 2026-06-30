# Static Analysis And Build Notes

## Tool Availability

| Tool | Status |
|---|---|
| Slither | Not installed: `which slither` returned no path. |
| Semgrep | Not installed: `which semgrep` returned no path. |
| OpenZeppelin | `lib/openzeppelin-contracts/package.json` reports version `4.9.5`. |
| Foundry build | `forge build` succeeded; no files changed, compilation skipped. |

## Foundry Notes

Initial `forge test --contracts .audit/human-pages/poc_tests --match-contract HumanPagesHighPoCs -vv` compiled but crashed in Foundry's external trace identifier on macOS system proxy discovery. Running with `--offline` avoided that trace/network path.

The repo has no `.venv`, but it does have `.audit/plamen-py312-venv/bin/vyper`. That Vyper binary was placed on `PATH` read-only for verification. No files in the Plamen venv were modified.

Commands that mattered:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --offline --contracts .audit/human-pages/poc_tests --match-contract HumanPagesHighPoCs
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --offline
```

Results:

- Human Pages PoCs: `5 passed, 0 failed, 0 skipped`.
- Full offline suite: `104 tests passed, 0 failed, 1 skipped (105 total)`.

## Forge Lint / Compiler Warnings Observed

Important warnings:

- `LockedTrancheStrategy.sol:167` and `:209` unsafe typecasts for `uint64`/`uint128` cooldown fields.
- `Hook.sol:284` unsafe cast from `uint256 next` to `uint128`, but guarded by `next <= _bucket.rateLimit` where `rateLimit` is `uint128`.
- `TrancheController.sol:495`, `:499`, `:521` unsafe casts around `int256 pnl`; practical overflow requires assets/claims above int256 bounds.
- `LockedTrancheStrategy.sol:4` unused `Math` import.

No Slither or Semgrep output was available because those tools were absent.
