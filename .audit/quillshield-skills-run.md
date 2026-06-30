# QuillShield Skills Run

Date: 2026-06-25
Repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Method: parent-agent review using QuillShield skill rubrics from `/Users/dudesahn/Documents/GitHub/codex/skill-research/quillshield_skills`

This was not a full Codex Security scan. I briefly opened the Codex Security `security-scan` skill while orienting, then corrected course and used the QuillShield skills as the review framework.

## Skills Reviewed

All QuillShield skill files were reviewed:

- `behavioral-state-analysis`
- `semantic-guard-analysis`
- `state-invariant-detection`
- `reentrancy-pattern-analysis`
- `input-arithmetic-safety`
- `external-call-safety`
- `dos-griefing-analysis`
- `oracle-flashloan-analysis`
- `proxy-upgrade-safety`
- `signature-replay-analysis`
- `defender`

The Defender skill's mandatory references were also reviewed:

- `finding-catalog.md`
- `severity-model.md`
- `evidence-query-playbook.md`

## Repo Shape Pass

The repo is a Foundry Solidity project centered on Yearn-style tranche strategies:

- production contracts live under `src/`
- deployment logic is in `script/Deploy.s.sol`
- CI and release surfaces are in `.github/workflows/`
- existing orientation artifacts are in `x-ray/`
- dependencies under `lib/` were treated as context rather than primary authored scope

Existing x-ray notes already identify entrypoints, invariants, trust assumptions, and test surface. The QuillShield run used those as orientation, then validated candidate issues directly against source.

## Skill Applicability

Deep lanes:

- `behavioral-state-analysis`
- `state-invariant-detection`
- `semantic-guard-analysis`
- `input-arithmetic-safety`
- `external-call-safety`
- `reentrancy-pattern-analysis`
- `dos-griefing-analysis`
- `defender`

Quick negative lanes:

- `oracle-flashloan-analysis`
- `signature-replay-analysis`
- `proxy-upgrade-safety`

Not applicable as primary exploit lanes:

- Oracle and flashloan logic: no authored price-feed or oracle dependency found in production contracts.
- Signature replay: no authored signature verification path found in production contracts.
- Proxy upgrade safety: no authored proxy or upgradeability pattern found; relevant mutable surfaces are role and config based.

## Confirmed Finding

### Unbounded withdrawal window and unchecked share downcast can corrupt cooldown records

Severity: Low/Medium, depending deployment assumptions.

`LockedTrancheStrategy` compresses cooldown records into:

- `uint64 cooldownEnd`
- `uint64 windowEnd`
- `uint128 shares`

However, `withdrawalWindow` is only bounded below, not above, and `_shares` is cast to `uint128` without a max check. A bad management setting or extreme share amount can truncate cooldown data, producing invalid or stale cooldown records and potentially preventing users from redeeming the intended cooled amount.

Evidence:

- `src/LockedTrancheStrategy.sol:46-50`: defines `MAX_COOLDOWN_DURATION = 30 days` and `MIN_WITHDRAWAL_WINDOW = 1 days`
- `src/LockedTrancheStrategy.sol:69-72`: stores cooldown data as `uint64`, `uint64`, `uint128`
- `src/LockedTrancheStrategy.sol:95-98`: constructor bounds cooldown duration max and withdrawal window min only
- `src/LockedTrancheStrategy.sol:107-116`: setter bounds cooldown duration max and withdrawal window min only
- `src/LockedTrancheStrategy.sol:163-167`: computes `cooldownEnd`, `windowEnd`, then casts to `uint64`; casts `_shares` to `uint128`

Suggested remediation:

- cap `withdrawalWindow` so `block.timestamp + cooldownDuration + withdrawalWindow <= type(uint64).max`
- add `_shares <= type(uint128).max`
- or use OpenZeppelin `SafeCast` for the narrowing conversions

## Watchlist Items

### Factory deployment provenance can be mistaken for canonical membership

`TrancheFactory` exposes permissionless deploy functions that accept arbitrary `_controller` and `_hook`, then mark deployments in `isDeployedTranche` or `isDeployedLockedTranche`.

Evidence:

- `src/TrancheFactory.sol:50-58`: `newTrancheStrategy` accepts `_controller` and `_hook`, then records `isDeployedTranche`
- `src/TrancheFactory.sol:64-81`: `newLockedTrancheStrategy` accepts `_controller`, `_hook`, `_cooldownDuration`, and `_withdrawalWindow`, then records `isDeployedLockedTranche`
- `x-ray/invariants.md:261-269`: invariant I-13 notes factory-deployed strategies are not constrained to canonical controller and hook

This is not a vulnerability if the mappings are only informational deployment provenance. It becomes risky if downstream integrations, UIs, keepers, or allowlists treat the mappings as canonical protocol membership.

Suggested response:

- enforce canonical controller and hook in the factory, or
- document clearly that these mappings mean factory provenance only, not controller membership or safety approval

### Settlement and keeper loops need an operational tranche-count ceiling

`TrancheController.settle()` and `Keeper.settleAndReport()` loop over all registered tranches.

Evidence:

- `src/TrancheController.sol:482-563`: `settle()` loops over `tranchesByPriority` in accrual, profit, and loss paths
- `src/periphery/Keeper.sol:19-28`: `settleAndReport()` gets all tranches and reports each strategy

Because tranche registration is governance-gated, this is not an external DoS finding. It is an operational gas and liveness caveat. Deployments should define and test a maximum tranche count, especially for keeper automation and recurring reports.

## Defender / Release-Gate Findings

These are release hygiene concerns rather than direct contract exploits.

### Deployment script relies on env wiring and console follow-up

`script/Deploy.s.sol` reads critical addresses from environment variables and starts broadcasting without chain or deployer assertions. Important setup is emitted as console follow-up rather than asserted on-chain in the script.

Evidence:

- `script/Deploy.s.sol:24-33`: reads `ASSET`, `MAIN_VAULT`, `RESERVE_VAULT`, `GOV`, `MANAGEMENT`, and `KEEPER`
- `script/Deploy.s.sol:84-91`: prints follow-up steps such as adding risky strategies, setting debt and queues, setting hooks, granting keeper roles, and assigning emergency roles

Suggested response:

- add chain ID and deployer assertions
- validate env addresses before broadcast
- encode or verify critical post-deploy setup in script or a checklist artifact

### CI and local execution surfaces are broad

Evidence:

- `foundry.toml:9-10`: `ffi = true`, `fs_permissions = [{ access = "read", path = "./"}]`
- `.github/workflows/test.yml:18-25`: `actions/checkout@v3`, `foundry-rs/foundry-toolchain@v1`, Foundry nightly
- `.github/workflows/test.yml:35`: tests use secret `ETH_RPC_URL`
- `.github/workflows/lint.yaml:16-22`: `actions/checkout@v3`, `actions/setup-node@v1`
- `.github/workflows/lint.yaml:27`: deprecated `set-output`
- `.github/workflows/slither.yml:21-22`: `crytic/slither-action@v0.4.0`
- `.github/workflows/coverage.yml:22-29`: `actions/checkout@v4`, `foundry-rs/foundry-toolchain@v1`, Foundry nightly
- `.github/workflows/coverage.yml:49-54`: PR comment uses `GH_TOKEN`

Suggested response:

- pin toolchain versions where feasible
- limit FFI/file permission usage to workflows that require it
- modernize deprecated workflow commands
- treat fork-test secrets as privileged CI inputs

## Non-Findings

### Reentrancy and external-call safety

No reportable CEI or reentrancy issue was identified in authored production code.

Relevant observations:

- inherited TokenizedStrategy deposit and withdraw entrypoints are expected to provide `nonReentrant` protection
- controller asset-routing functions are generally `onlyTranche`
- state updates generally precede external vault interactions
- token movement uses `SafeERC20`

Caveat: this conclusion assumes standard synchronous Yearn V3 and same-asset ERC4626 reserve behavior.

### Oracle / flashloan

No authored oracle, price-feed, or flashloan-sensitive pricing path was found in production contracts.

### Signature replay

No authored signature verification or custom permit path was found in production contracts. Inherited TokenizedStrategy or ERC20 permit behavior is dependency context rather than an authored ytranche surface.

### Proxy upgrade

No authored proxy, implementation slot, initializer, or upgrade authorization pattern was found. Mutable control surfaces are ordinary governance/configuration surfaces such as:

- `TrancheStrategy.setHook`
- `TrancheController.setReserveVault`
- `Authorizer` role grants and revokes

## Verification

Command run:

```sh
forge test -vv
```

Result:

- compilation succeeded
- test execution was blocked during setup because FFI attempted to invoke `vyper` for `lib/yearn-vaults-v3/contracts/VaultV3.vy`
- error shape: missing `vyper` executable, `No such file or directory (os error 2)`
- `SparkReserveSanityTest` was skipped

This means source-level validation was completed, but full test confirmation was blocked by local toolchain setup.

## Repeatable Prompt

```text
Apply the QuillShield skills from /Users/dudesahn/Documents/GitHub/codex/skill-research/quillshield_skills to this repo.

Workflow:
1. Read every QuillShield SKILL.md first, plus any references that a selected skill says are mandatory.
2. Do a quick repo shape pass: production contracts, entrypoints, trust boundaries, value flows, external dependencies, tests, deploy scripts, and CI.
3. Rank the skills for this repo. Err on running more skills rather than fewer, but split them into:
   - deep lanes,
   - quick negative lanes,
   - not applicable lanes.
4. Run the relevant lanes using the skill rubrics. For each candidate, validate against source and tests before calling it a finding.
5. Synthesize conservatively:
   - confirmed findings,
   - watchlist/caveats,
   - non-findings for lanes that were checked,
   - verification performed and verification blocked.
6. Do not claim an exhaustive Codex Security scan unless you actually follow that full workflow. If using subagents, make the lanes independent and reconcile them before final output.
7. End with the exact prompt you would recommend for rerunning this workflow on a future repo.
```
