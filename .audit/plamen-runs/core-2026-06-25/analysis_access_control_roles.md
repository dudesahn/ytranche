# Breadth Phase B1: access_control_roles

## [AC-1] High - `Authorizer` governance handoff does not transfer tranche hook-rotation power, so the old governor keeps permanent control over live tranche policy

- A protocol-wide governance transfer is implemented only inside `Authorizer`: `grantRole(GOVERNANCE_ROLE, ...)` revokes the prior governor and makes the new holder the runtime superuser for all `isAuthorized(...)` checks ([src/periphery/Authorizer.sol:16-18](src/periphery/Authorizer.sol), [src/periphery/Authorizer.sol:91-127](src/periphery/Authorizer.sol)).
- However, each tranche stores a separate immutable `GOVERNANCE` address at construction and gates `setHook()` only with `require(msg.sender == GOVERNANCE)` ([src/TrancheStrategy.sol:46-47](src/TrancheStrategy.sol), [src/TrancheStrategy.sol:60-80](src/TrancheStrategy.sol)).
- The factory injects its own immutable `GOVERNANCE` into every newly deployed tranche ([src/TrancheFactory.sol:23-25](src/TrancheFactory.sol), [src/TrancheFactory.sol:50-60](src/TrancheFactory.sol), [src/TrancheFactory.sol:64-85](src/TrancheFactory.sol)). There is no path to update that stored address later.

Why this matters:

- `Hook` is not cosmetic. It is the policy contract that each tranche uses for `depositCap()` / `withdrawCap()` and also the common post-deposit/post-withdraw metering surface ([src/TrancheStrategy.sol:109-113](src/TrancheStrategy.sol), [src/Hook.sol:160-179](src/Hook.sol), [src/Hook.sol:214-247](src/Hook.sol)).
- After an `Authorizer` governance handoff, the *new* governor becomes superuser for controller/hook/emergency functions checked through `isAuthorized(...)`, but the *old* governor still remains the only address that can rotate each live tranche’s hook.
- That means a supposedly retired governor can still repoint a tranche to an arbitrary `IHook` implementation and thereby change deposit/withdraw availability, rate-limit behavior, and operational policy for users of that tranche, even though the rest of the protocol believes governance was transferred.

Impact:

- Governance transfer is incomplete: the prior governor retains a critical control plane indefinitely.
- A stale or compromised former governor can grief or selectively control live tranche operations after handoff.
- Operational observability is also split: reviewing `Authorizer.governance()` is insufficient to determine who can still mutate tranche policy.

Recommendation:

- Remove the separate immutable governance plane from tranche contracts and route hook rotation through `Authorizer` (`isAuthorized(GOVERNANCE_ROLE)` or a dedicated strict role).
- If tranche-local governance must remain distinct, add an explicit two-step update path for the tranche governance address and document/emit it as part of governance handoff procedures.

## [AC-2] High - Tranche-local Yearn `management` is outside `Authorizer`, letting a stale manager keep unilateral control over tranche gating, cooldowns, emergency wiring, and fee routing

- The protocol documentation frames `Authorizer` as the shared access-control authority for governance/management/keeper/emergency ([README.md](README.md), “Authorizer” section), but the tranche strategies inherit Yearn `BaseStrategy` / `BaseHealthCheck`, whose privileged mutators are gated by Yearn’s own `onlyManagement` modifier rather than `Authorizer` ([lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:138-149](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol), [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol)).
- That Yearn management can:
  - transfer management via `setPendingManagement()` / `acceptManagement()` ([lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1519](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol));
  - change tranche keeper, emergency admin, performance fee, and fee recipient ([lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1528-1579](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol));
  - change tranche-local deposit gating (`setOpen`, `setAllowed`) and report health-check behavior (`setProfitLimitRatio`, `setLossLimitRatio`, `setDoHealthCheck`) ([lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:74-131](lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol));
  - for locked tranches, alter user exit semantics by changing `cooldownDuration` and `withdrawalWindow` ([src/LockedTrancheStrategy.sol:107-118](src/LockedTrancheStrategy.sol)).
- None of these calls consult `Authorizer`, so `GOVERNANCE_ROLE` does not help once tranche-local management has diverged. `Authorizer` governance is only a superuser for contracts using `Authorized` / `isAuthorized(...)` ([src/periphery/Authorizer.sol:75-78](src/periphery/Authorizer.sol)); it has no override against Yearn `onlyManagement`.

Why this matters:

- This creates a second, semi-trusted admin plane that can drift independently from protocol governance.
- A manager who accepted control of one tranche can later move management elsewhere, disable health checks for that tranche, rewrite its deposit allowlist, rotate keeper/emergency recipients, or relax/tighten cooldown behavior, and protocol governance cannot claw that back through `Authorizer`.
- The result is especially dangerous during role rotation or incident response: the team can believe governance/management has moved at the protocol layer while one or more live tranches still remain under a stale local operator.

Impact:

- Global governance does not actually control several tranche-critical invariants.
- A compromised or offboarded tranche manager can continue to change operational and economic behavior without any `Authorizer` guardrails.
- Auditing privileges requires inspecting every tranche’s local Yearn management state, not just the central role registry.

Recommendation:

- Unify tranche-local privileged mutators behind `Authorizer`, or ensure the Yearn `management` address is a dedicated protocol-owned manager contract whose own authority is centrally governed.
- At minimum, surface this as an explicit trust assumption and add monitoring for each tranche’s `management`, `pendingManagement`, `keeper`, `emergencyAdmin`, `open`, `allowed`, and health-check configuration.

## [AC-3] Medium - Factory `performanceFeeRecipient` configuration is dead, so new tranches initialize with the factory contract itself as fee recipient

- `TrancheFactory` stores a `performanceFeeRecipient` and even exposes `setAddresses(...)` to update it ([src/TrancheFactory.sol:26-28](src/TrancheFactory.sol), [src/TrancheFactory.sol:89-95](src/TrancheFactory.sol)).
- But `_configureStrategy()` only sets keeper, emergency admin, and pending management; it never sets the strategy’s performance fee recipient ([src/TrancheFactory.sol:97-100](src/TrancheFactory.sol)).
- Yearn `BaseStrategy` initializes a freshly deployed strategy with `msg.sender` as management, keeper, and performance fee recipient ([lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:133-149](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol), [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:453-470](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol)).
- Because the deployer here is the factory, every freshly deployed tranche starts with:
  - `management = factory`,
  - `keeper = factory`,
  - `performanceFeeRecipient = factory`,
  until `_configureStrategy()` partially rewires keeper and pending management. The fee recipient remains the factory until the eventual tranche manager explicitly calls `setPerformanceFeeRecipient(...)` ([lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1572-1579](lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol)).

Why this matters:

- The factory’s `performanceFeeRecipient` variable gives a false impression that fee routing is centrally configured and inherited by deployments; in reality it is ignored.
- Fresh tranches therefore boot with a live privileged economic setting pointing at the factory contract itself, not the intended treasury/recipient.
- Since the factory is not the shared `Authorizer` authority and has no dedicated recovery flow for fee recipient drift, fee routing depends on an additional manual tranche-local management step.

Impact:

- Fee-recipient authority is misconfigured at deployment time and is not represented by the factory’s visible config.
- If management never accepts or forgets to update the recipient, fee shares accrue to the factory contract instead of the intended recipient.
- This is a factory-local management/observability failure: on-chain factory state does not describe the effective strategy fee destination.

Recommendation:

- After deployment, have the factory set the strategy fee recipient explicitly before giving up control, or pass the intended recipient through a deployment path that reaches strategy initialization.
- Add tests asserting `performanceFeeRecipient()` on new tranches equals the configured treasury, not the factory address.
