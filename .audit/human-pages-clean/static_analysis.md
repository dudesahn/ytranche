# Human Pages Clean-Room Static Analysis

Scope discipline for this clean run:
- Prior outputs intentionally excluded from discovery input: `.audit/human-pages/`, `.audit/synthesis/`, `.audit/findings/`, `.scratchpad/`, `x-ray/`, and `AUDIT_REPORT-*`.
- Static/build facts below were collected from local tool commands and source/dependency metadata only.

## Tool Availability

| Tool | Result |
|---|---|
| Slither | Not installed: `which slither` returned no path. |
| Semgrep | Not installed: `which semgrep` returned no path. |
| Foundry build | Passed with `forge build --offline`. |

## Dependency Version Checks

| Dependency | Observed version / setting | Notes |
|---|---|---|
| OpenZeppelin Contracts | `4.9.5` from `lib/openzeppelin-contracts/package.json` | Above the skill's 4.9.3 warning threshold. |
| Solidity compiler | `0.8.23` from `foundry.toml` | Checked arithmetic by default; casts still require review. |
| Foundry FFI | `ffi = true` in `foundry.toml` | Tests deploy Yearn V3 Vyper contracts through `VyperDeployer`; PoC commands use the repo-local Vyper path already present in this workspace. |

## Foundry Build Command

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge build --offline
```

Result: compiler run successful.

Notable compiler/lint warnings:
- `LockedTrancheStrategy.sol` narrows cooldown timestamps and shares to `uint64`/`uint128`.
- `TrancheController.sol` has signed/unsigned casts around PnL settlement.
- `Hook.sol` casts rate-limit usage to `uint128` after a bounds check.
- Test files contain unchecked ERC20 transfer warnings and style notes.
- No Slither or Semgrep findings were available because those tools are not installed.
