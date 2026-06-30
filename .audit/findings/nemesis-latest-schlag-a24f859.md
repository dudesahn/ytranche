# Nemesis Auditor Report: `a24f859 build: factory`

Scope: latest commit by Schlagonia only, `a24f859da9d9b8ea344b65caed7daef0ed36a2e2`, diffed against `f331294c462cf84d8bd6192c302157c748b7e60e`.

Ignored: dirty/untracked artifacts from concurrent audit runs.

Method: Codex-adapted Nemesis pass with a Feynman read over changed behavior, then a state-inconsistency pass over changed authority, accounting, and keeper couplings.

## Findings

### M-01: Hook rotation authority becomes stale after governance handoff

`TrancheStrategy.setHook` changed from transferable Yearn `onlyManagement` authority to an immutable constructor address:

- `src/TrancheStrategy.sol:46-79` stores `GOVERNANCE` once and requires `msg.sender == GOVERNANCE`.
- `src/LockedTrancheStrategy.sol:86-94` forwards the same immutable governance into locked tranches.
- `src/periphery/Authorizer.sol:62-67` and `src/periphery/Authorizer.sol:93-127` implement a two-step governance role handoff, and `src/periphery/Authorizer.sol:146-158` exposes the current role holder.

After the Authorizer governance role is handed off, the new governance account is the runtime superuser for controller/hook permissions, but it cannot rotate a tranche hook. The old governance account, even after losing `GOVERNANCE_ROLE`, can still call `setHook` forever because the tranche checks its immutable address rather than current Authorizer state.

Impact: retired or compromised old governance can redirect a tranche to a malicious or stale hook, changing deposit/withdraw caps and post-flow metering. The actual current governance cannot recover by rotating the hook unless it still controls the old immutable address.

Recommendation: gate `setHook` through current shared authorization, e.g. `authorizer.isAuthorized(GOVERNANCE_ROLE, msg.sender)` or an equivalent current-governance lookup, instead of an immutable address. If the intent is strategy management, keep it tied to transferable Yearn management.

Verification: an isolated Foundry PoC passed showing Authorizer governance changes to a new address, the new governance reverts on `setHook`, and the old governance still succeeds.

### M-02: Factory-deployed strategies route default performance fees to the factory

`TrancheFactory` stores `performanceFeeRecipient`, but `_configureStrategy` never applies it:

- `src/TrancheFactory.sol:26-28` stores `performanceFeeRecipient`.
- `src/TrancheFactory.sol:40-45` initializes it from constructor input.
- `src/TrancheFactory.sol:97-100` only sets keeper, emergency admin, and pending management.

The inherited Yearn strategy constructor initializes strategy management, performance fee recipient, and keeper to `msg.sender`; for factory deployments, `msg.sender` is the factory. TokenizedStrategy also defaults `performanceFee` to `1_000` bps:

- `lib/tokenized-strategy/src/BaseStrategy.sol:123-133`
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:481-491`

So a factory-created tranche starts with a 10% performance fee and `performanceFeeRecipient == address(TrancheFactory)`, not the configured treasury. The factory has no method to transfer/redeem strategy shares minted to it as fees.

Impact: the first profitable reports before management fixes the recipient mint fee shares to the factory, potentially stranding fee value and diluting depositors/management accounting relative to intended treasury routing.

Recommendation: mirror the sibling periphery factories and call `_strategy.setPerformanceFeeRecipient(performanceFeeRecipient)` before `setPendingManagement`. If production tranches should be fee-free by default, also set `performanceFee` to `0` or make it an explicit factory parameter. Add test assertions for `performanceFeeRecipient()` and `performanceFee()`.

Verification: an isolated Foundry PoC passed showing a factory-deployed tranche has `factory.performanceFeeRecipient() == treasury`, but `strategy.performanceFeeRecipient() == address(factory)` and `strategy.performanceFee() == 1_000`.

### L-01: Batch keeper can revert on expected settlement reports under default health checks

The new batch keeper calls `settle()` and then `report()` for every registered tranche:

- `src/periphery/Keeper.sol:19-25`

Those reports run BaseHealthCheck by default:

- `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:31-47`
- `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:160-168`

Default loss tolerance is `0`, and the test helper for ordinary settlement reporting explicitly disables health checks before per-tranche reports:

- `src/test/utils/Setup.sol:256-270`

The new keeper helper cannot perform that management-only bypass. A loss settlement, or a large junior/equity profit realization outside configured limits, can make `report()` revert and roll back the whole batch. Direct `settle()` and manual report flows remain available, so this is primarily an operational liveness issue.

Recommendation: either document that management must preconfigure settlement-compatible health limits before using `Keeper`, or make the helper only settle and leave reports to an explicit management-approved process. Add a loss-settlement keeper test.

Verification: static only in this environment. Standard repo tests that inherit `Setup` are blocked here by a missing local `vyper` binary.

## Verification Notes

Commands run:

- `forge test --match-path src/test/TrancheFactory.t.sol --match-test test_trancheFactoryDeploysAndConfiguresStrategy -vv --out /tmp/ytranche-nemesis-out --cache-path /tmp/ytranche-nemesis-cache` failed in `setUp()` because `vyper` was not installed.
- A temporary isolated PoC under `src/test/NemesisLatestSchlagPoC.t.sol` passed with `2 passed; 0 failed`, then was removed.

