# Solskill Solidity Standards Review

Date: 2026-06-26

Repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`

Framework: `/Users/dudesahn/Documents/GitHub/codex/skill-research/solskill/skills/solidity/SKILL.md`

Scope:

- First-party Solidity contracts under `src/`
- Deployment script in `script/Deploy.s.sol`
- Foundry and CI configuration
- Scanner output from Forge, Slither, and Aderyn

Out of scope:

- BattleChain and other non-Solidity Solskill material
- Plamen methodology
- Dependency contracts under `lib/`, except where needed for integration assumptions

## Executive Summary

The Solskill Solidity standards pass did not identify a new critical issue by itself, but it does point to two contract changes that are worth making before deployment:

- `TrancheStrategy.setHook()` should not be controlled by an immutable constructor `GOVERNANCE` address if governance can later move through `Authorizer`.
- `TrancheFactory` should validate all privileged addresses it stores and emits/updates, especially `keeper` and `EMERGENCY_ADMIN`.

The pass also supports several lower-priority cleanups:

- add explicit safe-cast bounds around `LockedTrancheStrategy` cooldown storage packing
- add `@custom:security-contact` natspec to production contracts
- decide whether to stay pinned to Solidity `0.8.23` or update the compiler policy to match Solskill's current `0.8.34+` recommendation
- remove the unused `Math` import from `LockedTrancheStrategy`
- replace common `require(..., "string")` checks with custom errors over time

Aderyn did write a report, but then crashed inside its post-run version-check path in the Codex macOS sandbox. I reproduced that on a one-file fixture and confirmed the same command exits cleanly outside the sandbox, so this is an Aderyn/environment issue rather than a ytranche source issue.

## Methodology

Read and applied only the Solidity Solskill:

```text
/Users/dudesahn/Documents/GitHub/codex/skill-research/solskill/skills/solidity/SKILL.md
```

The review focused on Solskill's secure-development checklist:

- production-grade code quality and defensive posture
- explicit access-control and deployment assumptions
- compiler, optimizer, and EVM-version configuration
- static analysis and test evidence
- safe casts, reentrancy posture, and external-call handling
- natspec/security-contact and release hygiene

## Evidence Commands

### Forge Build Sizes

```sh
forge build --sizes
```

Result:

- passed
- largest production runtime: `TrancheFactory` at 20,809 bytes
- margin to EIP-170 limit: 3,767 bytes
- notable configuration: `foundry.toml:6-9` pins `solc = "0.8.23"`, enables optimizer, sets `optimizer_runs = 200`, and enables FFI

### Slither

```sh
slither . --config-file slither.config.json
```

Result:

- completed with scanner findings
- 38 results after configured exclusions
- most findings were style, loop, timestamp, or expected ERC4626 integration warnings
- the higher-signal outputs are covered in the findings below

### Aderyn

```sh
aderyn . -x lib,src/test -o /tmp/ytranche-aderyn.md
```

Result:

- wrote `/tmp/ytranche-aderyn.md`
- then exited with an internal crash after writing the report
- the crash was reproduced on a one-file fixture inside the Codex sandbox
- the same one-file fixture ran successfully outside the sandbox

Crash shape:

```text
system-configuration-0.6.1/src/dynamic_store.rs:154
Attempted to create a NULL object
reqwest-0.12.28/src/blocking/client.rs:1523
event loop thread panicked
```

Diagnosis:

Aderyn `0.6.8` performs a post-run latest-version check through `reqwest::blocking::Client` against GitHub releases. In the Codex managed macOS sandbox, that path can panic in the macOS SystemConfiguration stack after the analysis has completed and the report has already been written. This should not be treated as a ytranche contract failure. In this environment, treat the Aderyn report as usable when the output file exists, and prefer sandboxed execution over unsandboxing private repo analysis.

### Forge Tests

Plain `forge test -vv` initially failed because the local environment could not find `vyper`, which is needed by the vendored Yearn V3 FFI setup.

Using the repo-local Vyper environment and disabling Foundry's external-label lookup avoided the same macOS SystemConfiguration crash class:

```sh
PATH="$PWD/.audit/plamen-py312-venv/bin:$PATH" forge test --offline
```

Result:

- 104 passed
- 0 failed
- 1 skipped

## Recommended Contract Changes

### SLS-01: Hook authority should follow current governance

Severity: Medium

Status: Change recommended

Evidence:

- `src/TrancheStrategy.sol:46-47` stores `GOVERNANCE` as an immutable address.
- `src/TrancheStrategy.sol:60-66` sets that immutable in the constructor.
- `src/TrancheStrategy.sol:77-82` allows only `msg.sender == GOVERNANCE` to rotate the hook.
- `src/periphery/Authorizer.sol` implements two-step governance and admin role handoffs, so live governance can change independently of the immutable stored by each strategy.

Why it matters:

If protocol governance moves through `Authorizer`, old constructor governance can retain `setHook()` authority on existing tranche strategies. That makes hook rotation authority diverge from the current governance model.

Recommendation:

Replace the immutable direct governance check with an authority source that tracks current protocol governance. Good options:

- route `setHook()` through `Authorizer` and the live governance/default-admin role
- let the controller or factory expose a current governance authority and check that
- if immutable governance is intentional, document that strategy hook authority is permanently pinned and add tests proving the handoff model expects that behavior

Add tests for governance handoff followed by `setHook()`:

- old governance cannot rotate the hook after handoff
- new governance can rotate the hook after handoff

### SLS-02: Factory should validate all privileged addresses and emit config changes

Severity: Low / Medium

Status: Change recommended

Evidence:

- `src/TrancheFactory.sol:33-48` validates `_management`, `_performanceFeeRecipient`, and `_governance`, but stores `_keeper` and `_emergencyAdmin` without zero checks.
- `src/TrancheFactory.sol:89-95` lets `management` update `_keeper` without a zero check and emits no event.
- `src/TrancheFactory.sol:97-100` pushes `keeper`, `EMERGENCY_ADMIN`, and `management` into each newly deployed strategy.

Why it matters:

The factory is a deployment authority and address source for multiple privileged strategy roles. Accidental zero values can silently deploy strategies without expected keeper or emergency-admin wiring, and the lack of an event makes operational monitoring harder.

Recommendation:

- Add zero checks for `_emergencyAdmin`.
- Decide whether zero `keeper` is ever intentional. If not, require nonzero in the constructor and `setAddresses`.
- Emit an event from `setAddresses`, including old and new values where useful.
- Consider validating `_asset`, `_controller`, and `_hook` in factory deploy functions before passing them into strategy constructors, even though strategy constructors already catch some zeros.

### SLS-03: Cooldown packing should use explicit safe-cast bounds

Severity: Low

Status: Defensive cleanup recommended

Evidence:

- `src/LockedTrancheStrategy.sol:69-72` packs `cooldownEnd`, `windowEnd`, and `shares` into `uint64`, `uint64`, and `uint128`.
- `src/LockedTrancheStrategy.sol:95-98` and `src/LockedTrancheStrategy.sol:107-118` bound cooldown duration and the minimum withdrawal window, but not the maximum withdrawal window.
- `src/LockedTrancheStrategy.sol:156-169` casts computed timestamps and `_shares` into the packed record.
- `src/LockedTrancheStrategy.sol:206-210` later casts burned shares to `uint128` when decrementing the record.

Why it matters:

The timestamp casts are practically safe under normal time horizons, but the code does not state the invariant. The share cast depends on supply assumptions. Solskill prefers explicit bounds or `SafeCast` for narrowing conversions in production contracts.

Recommendation:

- Use OpenZeppelin `SafeCast` or explicit `require` checks before storing packed values.
- Add `_shares <= type(uint128).max` before writing or decrementing `cooldown.shares`.
- Add a maximum `withdrawalWindow` or a combined bound proving `block.timestamp + cooldownDuration + withdrawalWindow <= type(uint64).max`.

### SLS-04: Settlement external-call ordering should be documented or locked

Severity: Informational / conditional Low

Status: Conditional hardening

Evidence:

- `src/TrancheController.sol:527` calls `_drawReserveToMain(fromReserve)` during the loss path.
- `src/TrancheController.sol:574-585` redeems from `reserveVault`, observes the received asset delta, and deposits into `VAULT`.
- `src/TrancheController.sol:540-557` updates tranche loss state after reserve drawdown.

Why it matters:

Slither correctly flags state writes after external calls in the loss settlement path. This does not become a practical reentrancy finding under the intended same-asset Yearn/ERC4626 trusted-vault deployment model, but it is a real assumption.

Recommendation:

- If only trusted same-asset reserve vaults and main vaults are supported, document that as an explicit deployment invariant.
- If arbitrary ERC4626 reserve vaults are in scope, add a settlement reentrancy lock and tests covering malicious reserve-vault callbacks.

## Standards Cleanup

### Security Contact

No `@custom:security-contact` tag was found under `src/`.

Recommendation:

- Add `@custom:security-contact` to production contracts or a top-level contract natspec block, using the project's preferred security intake.

### Compiler Policy

Evidence:

- `foundry.toml:6` pins `solc = "0.8.23"`.
- production files use `pragma solidity ^0.8.18`.

Solskill currently recommends strict production pragmas and Solidity `0.8.34+`, mainly to avoid known compiler bugs in later `0.8.28` through `0.8.33` ranges and to allow transient-storage guard patterns.

Recommendation:

- If staying on `0.8.23` for Yearn/toolchain compatibility, document that as a deliberate compiler policy.
- If upgrading, use exact production pragmas and retest with the pinned compiler.
- If adopting `0.8.34+`, consider whether `ReentrancyGuardTransient` is useful for new non-Yearn entrypoints.

### Custom Errors

The repo commonly uses `require(..., "string")`.

Recommendation:

- Convert repeated production error strings to custom errors over time.
- This is a standards/gas cleanup, not a security fix by itself.

### Imports and Minor Style

`src/LockedTrancheStrategy.sol` imports `Math` but does not use it.

Recommendation:

- Remove the unused import.

## Scanner Triage

### Aderyn: ETH transferred without address checks

Status: False positive

Aderyn classified some controller paths as ETH-transfer issues. The reviewed ytranche paths are ERC20/ERC4626 asset movements, not raw native-ETH transfers.

### Aderyn: Storage array edited with memory

Status: False positive

Evidence:

- `src/Hook.sol:267-274` uses `Bucket memory` in `_rateLimitAvailable` as an intentional read-only snapshot helper.
- `src/Hook.sol:277-285` uses `Bucket storage` in `_consume` for stateful rate-limit updates.

The memory helper does not attempt to mutate storage.

### ERC4626 unchecked return values

Status: No contract change required by this pass

Several ERC4626 `deposit`/`redeem` return values are ignored. In the reviewed paths, the returned shares/assets are either not needed or the code measures actual received assets through a balance delta. If desired, assign returns to named ignored variables or add short comments to quiet future scanner noise.

### Loops over tranches

Status: Operational assumption

`TrancheController.settle()` and `Keeper.settleAndReport()` loop over registered tranches. Because tranche registration is governance-controlled, this is not an external DoS finding. Deployments should still define a practical maximum tranche count and keep keeper gas budgets tested.

### PUSH0 / EVM version

Status: Deployment-chain policy

If ytranche will deploy only on Shanghai-compatible chains, no change is needed. If older chains are in scope, pin `evm_version` accordingly in `foundry.toml`.

## CI and Deployment Notes

Evidence:

- `.github/workflows/test.yml`, `.github/workflows/slither.yml`, `.github/workflows/lint.yaml`, and `.github/workflows/coverage.yml` exist.
- `foundry.toml:9-10` enables FFI and grants read access to the repo.
- `script/Deploy.s.sol:24-33` reads deployment addresses from environment variables and starts broadcasting.
- No plaintext private keys or `vm.envUint("PRIVATE_KEY")` usage were found in `script/` or `src/`.

Recommendations:

- Keep FFI limited to the workflows that need Yearn V3 Vyper setup.
- Prefer exact tool versions in CI where practical.
- Add chain ID, deployer, and nonzero address assertions to deployment scripts before broadcast.
- Keep using environment-driven broadcast rather than storing private keys in repo files.

## Future Invocation

Clean request text:

```text
Run only the Solidity Solskill from /Users/dudesahn/Documents/GitHub/codex/skill-research/solskill/skills/solidity/SKILL.md on /Users/dudesahn/Documents/GitHub/codex/review/ytranche.

Do not use BattleChain, Plamen, or other audit frameworks. Produce a repo-local .audit report with:
- contract changes recommended
- scanner evidence and false-positive triage
- exact commands run
- any environment/tooling caveats
```

Useful command set:

```sh
forge build --sizes
slither . --config-file slither.config.json
aderyn . -x lib,src/test -o /tmp/ytranche-aderyn.md
PATH="$PWD/.audit/plamen-py312-venv/bin:$PATH" forge test --offline
```

In the Codex macOS sandbox, Aderyn may exit nonzero after writing its report because of the post-run version check. If the report file exists, use the report and record the crash as an environment/tooling caveat.
