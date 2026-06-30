# Smart Contract Security Assessment Report

## Executive Summary

Protocol assessed: ytranche, a Yearn V3-backed tranche system where multiple TokenizedStrategy ERC4626-style tranche vaults share one main Yearn vault through `TrancheController`.

Scope: production Solidity contracts in `src/`, excluding tests, mocks, vendored dependencies, and `.context/`.

Overall risk level: High.

Findings:
- 2 High
- 0 Medium
- 0 Low

Validation:
- Baseline suite passed: `104 passed, 0 failed, 1 skipped`.
- Coverage completed with strong production coverage: `87.69%` total line coverage, with `TrancheController` at `92.89%`, `Hook` at `100%`, `TrancheStrategy` at `100%`, `Authorizer` at `100%`.
- Two PoCs were written under `.context/outputs/1/` and verified by temporarily mirroring them into `src/test/`.

## Multi-Expert Analysis

### Expert 1 - Systematic Contract Review

Primary focus: core accounting, state transitions, and access control.

Expert 1 identified two high-confidence issues:
- Pending excess is excluded from live tranche NAV until report, so a depositor can join after `settle()` but before `report()` and capture already-assigned profit.
- `TrancheStrategy.setHook()` uses immutable constructor governance, leaving stale hook authority after `Authorizer` governance handoff.

--- END OF EXPERT 1 ANALYSIS ---

### Expert 2 - Economic and Integration Review

Primary focus: economic timing windows, Yearn integration, keeper sequencing, and operational assumptions.

Expert 2 independently reached the same pending-excess concern from the settle/report sequencing boundary. The `Keeper` helper can settle and report atomically, but `TrancheController.settle()` remains callable on its own by any keeper. If operational tooling ever calls direct `settle()`, the tranche share price remains stale until reports complete.

Expert 2 also confirmed the hook-authority issue from the integration angle: controller, hook, and emergency surfaces use `Authorizer`, while tranche hook rotation does not. A governance handoff therefore creates split brain authority.

Oversight: No additional unprivileged drain was found in hook bucket attribution, reserve funding, direct main-vault deposits, or Yearn withdraw-limit mirroring.

--- END OF EXPERT 2 ANALYSIS ---

### Triager Validation

Triager challenged both issues for practical exploitability.

The pending-excess issue survived because the PoC demonstrates a depositor with no special privilege can profit once a keeper-created settle/report gap exists. This is not only a display bug: the attacker exits with more assets than deposited.

The hook-authority issue survived because the PoC demonstrates the old governance address retains a live privileged action after `Authorizer.governance()` has moved, and the new governance cannot repair the bricked hook.

Dismissed or downgraded hypotheses:
- Arbitrary callers of `Hook.post_deposit` and `post_withdraw` can only consume buckets keyed by their own `msg.sender`.
- Clearing the reserve vault to zero makes `fundReserve` revert, but does not strand transferred assets because the transaction reverts.
- `LockedTrancheStrategy` `uint128` share storage is an extreme supply edge, not practical at current asset scales.
- `EmergencyAdmin` arbitrary target selection is role-gated and documented as halt-only.

## Findings

### H-01 Existing tranche holders lose settled profit to deposits made before report

**Severity:** High

**Probability:** Medium

**Confidence:** High

#### User Impact Analysis

Innocent user story:

```mermaid
graph LR
    A[Existing tranche holder] --> B[Profit is settled to pending excess]
    B --> C[Holder expects report to realize assigned profit]
```

Attack flow:

```mermaid
graph LR
    A[Keeper] --> B[Calls settle only]
    B --> C[Pending excess exists outside live NAV]
    C --> D[Attacker deposits at stale PPS]
    D --> E[Report realizes old profit]
    E --> F[Attacker exits with part of old holder profit]
```

#### Technical Details

Locations:
- `src/TrancheController.sol:482-514`
- `src/TrancheController.sol:447-457`
- `src/TrancheController.sol:592-598`
- `src/TrancheStrategy.sol:97-106`
- `.context/outputs/1/PendingExcessDilution.t.sol:8-40`

`settle()` records excess into `pendingExcess` for each tranche, but that amount is intentionally excluded from `liveAssets()` until the tranche later calls `realizeExcess()` during `report()`. Deposits in the gap are priced from `TrancheStrategy.totalAssets()`, which resolves to `CONTROLLER.liveAssets(address(this))` and therefore excludes the already-settled pending excess.

The result is a share-price timing bug. A new depositor can buy shares at the pre-report PPS and then participate in profit that was already assigned before they joined.

The verified PoC uses the zero-target E tranche to isolate the effect. Existing E holder Eve owns `1e18` shares. A keeper settles `0.945e18` of E pending excess. Before report, Carol deposits `1e18` and receives `1e18` shares because E `totalAssets()` still reports only `1e18`. After report realizes the old pending excess, Carol's shares are worth more than `1.47e18`, and she exits with profit from the already-settled excess.

#### Business Impact

Any tranche with positive `pendingExcess` is vulnerable during a direct `settle()` to `report()` gap. Existing holders are diluted by new capital that did not bear the earlier risk period. The impact scales with pending excess and can be material for high-TVL tranches after profitable periods.

The keeper helper `settleAndReport()` reduces likelihood if it is the only operational path, but it is not enforced. `TrancheController.settle()` is a standalone external keeper entry point, and one direct settle transaction creates a public window for this attack.

#### Verification & Testing

PoC artifact:
- `.context/outputs/1/PendingExcessDilution.t.sol`

Verified command during audit:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --match-path src/test/PendingExcessDilutionPoC.t.sol -vv
```

Result:
- `1 passed, 0 failed`
- Assertion proved Carol deposits `1e18` and later exits with more than `1.47e18`.

#### Remediation

Prefer enforcing atomic settlement and reporting:
- Make direct `settle()` internal or restrict production operations to a single settle-and-report function.
- Or block deposits into a tranche while `pendingExcess(tranche) > 0`.
- Or include `pendingExcess` in the tranche share-pricing view used by deposits, while preserving intended report/profit-lock behavior.

After fixing, add a regression test based on `.context/outputs/1/PendingExcessDilution.t.sol` and assert that a deposit between settlement and report either reverts or mints shares at a PPS that includes pending excess.

#### Triager Note

VALID - The finding is PoC-verified and economically profitable. The main limiting factor is the need for a keeper-created settle/report gap, so the likelihood is Medium rather than High.

### H-02 Old governance keeps tranche hook authority after Authorizer handoff

**Severity:** High

**Probability:** Medium

**Confidence:** High

#### User Impact Analysis

Innocent user story:

```mermaid
graph LR
    A[Governance] --> B[Transfers Authorizer governance]
    B --> C[New governance expects full control]
```

Attack flow:

```mermaid
graph LR
    A[Old governance address] --> B[Calls setHook on tranche]
    B --> C[Hook set to bad address]
    C --> D[Deposits and withdrawals revert]
    D --> E[New governance cannot restore hook]
```

#### Technical Details

Locations:
- `src/periphery/Authorizer.sol:93-127`
- `src/TrancheStrategy.sol:46-80`
- `src/TrancheFactory.sol:23-24`
- `src/TrancheFactory.sol:50-86`
- `.context/outputs/1/GovernanceHookAuthority.t.sol:8-42`

`Authorizer` implements two-step governance transfer and revokes the prior `GOVERNANCE_ROLE` holder. Most privileged production surfaces use `Authorized.isAuthorized(...)`, so they follow the new governance role.

`TrancheStrategy.setHook()` does not use `Authorizer`. It checks `msg.sender == GOVERNANCE`, where `GOVERNANCE` is an immutable constructor address. After `Authorizer` governance moves, the new governance cannot rotate tranche hooks, while the old governance address still can.

The PoC transfers `Authorizer` governance to Carol, proves Carol cannot call `aTranche.setHook(...)`, then proves the old governance address can set the hook to an EOA. Once the hook is an EOA, user deposits revert. Carol, the live Authorizer governance, cannot restore the previous hook.

#### Business Impact

This breaks the security expectation of governance handoff. A retired governance key remains able to control a core policy pointer on every tranche deployed with it. If that old key is compromised, intentionally malicious, or operationally lost, it can:
- brick tranche deposits and withdrawals by setting a non-contract or reverting hook,
- bypass or corrupt future hook policy upgrades,
- prevent the new governance from restoring expected hook behavior.

The issue also affects factory-deployed future tranches because `TrancheFactory` stores immutable `GOVERNANCE` and passes it to every new tranche.

#### Verification & Testing

PoC artifact:
- `.context/outputs/1/GovernanceHookAuthority.t.sol`

Verified command during audit:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test --match-path src/test/GovernanceHookAuthorityPoC.t.sol -vv
```

Result:
- `1 passed, 0 failed`
- Assertion proved old governance retains hook authority after `Authorizer.governance()` transfers and new governance cannot restore the hook.

#### Remediation

Make tranche hook rotation follow the same authority source as the rest of the protocol:
- Replace immutable `GOVERNANCE` checks in `TrancheStrategy.setHook()` with `Authorized.isAuthorized(GOVERNANCE_ROLE)` or equivalent Authorizer-based gating.
- For factory deployments, avoid embedding stale governance in new tranches; pass the shared Authorizer or deploy tranches with an updatable governance authority.
- Add a regression test that transfers `Authorizer` governance and asserts only the new governance can rotate hooks.

#### Triager Note

VALID - The finding is PoC-verified. It requires a governance handoff and old-key action, but the protocol explicitly implements handoff semantics, so retaining old hook authority is a real privilege-retention bug with core flow DoS impact.

## Test Posture

Baseline command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge test -vv
```

Result:
- `104 tests passed`
- `0 failed`
- `1 skipped`

Coverage command:

```bash
env PATH=/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen-py312-venv/bin:$PATH forge coverage
```

Result:
- Total line coverage: `87.69%`
- Production line coverage: `Hook 100%`, `TrancheStrategy 100%`, `Authorizer 100%`, `TrancheController 92.89%`, `VaultV3WithdrawLimit 95.12%`, `LockedTrancheStrategy 84.21%`

Notes:
- Foundry tests require Vyper for Yearn V3 FFI. The working binary was `.audit/plamen-py312-venv/bin/vyper`.
- Sandboxed Forge runs panicked inside macOS system configuration; verification commands were run with escalation.
