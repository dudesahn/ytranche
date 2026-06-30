# Inheritance Tree (SC Flat Artifact)

> Deterministically materialized from recon artifacts. Verify against source before treating as ground truth.

## Source: `contract_inventory.md`

# Contract Inventory

Method: local `src/**/*.sol` inventory with `src/test/**` excluded per worker instructions. Scope was taken directly from `.audit/plamen/scope.txt`.

## Scope Inventory

| Scope | Lines | File |
|---|---:|---|
| IN_SCOPE | 308 | `src/Hook.sol` |
| IN_SCOPE | 233 | `src/LockedTrancheStrategy.sol` |
| IN_SCOPE | 625 | `src/TrancheController.sol` |
| IN_SCOPE | 102 | `src/TrancheFactory.sol` |
| IN_SCOPE | 159 | `src/TrancheStrategy.sol` |
| IN_SCOPE | 32 | `src/interfaces/IHook.sol` |
| IN_SCOPE | 14 | `src/interfaces/IReserveVault.sol` |
| IN_SCOPE | 36 | `src/interfaces/ITrancheController.sol` |
| IN_SCOPE | 33 | `src/interfaces/ITrancheStrategy.sol` |
| IN_SCOPE | 103 | `src/libraries/VaultV3WithdrawLimit.sol` |
| IN_SCOPE | 38 | `src/periphery/Authorized.sol` |
| IN_SCOPE | 168 | `src/periphery/Authorizer.sol` |
| IN_SCOPE | 60 | `src/periphery/EmergencyAdmin.sol` |
| IN_SCOPE | 30 | `src/periphery/Keeper.sol` |
| IN_SCOPE | 18 | `src/periphery/Roles.sol` |
| OUT_OF_SCOPE | 14 | `src/periphery/interfaces/IAuthorizer.sol` |

In-scope Solidity file count: 15  
In-scope line count: 1,959  
Non-test `src/` total line count: 1,973

## Inheritance Chains

- `TrancheController` (`src/TrancheController.sol`) -> `Authorized` -> `Roles`
- `Hook` (`src/Hook.sol`) -> `IHook`, `Authorized` -> `Roles`
- `TrancheStrategy` (`src/TrancheStrategy.sol`) -> `BaseHooks` -> `BaseHealthCheck` -> `BaseStrategy`
- `LockedTrancheStrategy` (`src/LockedTrancheStrategy.sol`) -> `TrancheStrategy` -> `BaseHooks` -> `BaseHealthCheck` -> `BaseStrategy`
- `Keeper` (`src/periphery/Keeper.sol`) -> `Authorized` -> `Roles`
- `EmergencyAdmin` (`src/periphery/EmergencyAdmin.sol`) -> `Authorized` -> `Roles`
- `Authorizer` (`src/periphery/Authorizer.sol`) -> `Roles`, `IAuthorizer`, `AccessControlEnumerable` -> `AccessControl`
- `TrancheFactory` has no inheritance
- `VaultV3WithdrawLimit` is a standalone library
- `IHook`, `IReserveVault`, `ITrancheController`, `ITrancheStrategy`, `IAuthorizer` are interfaces

## Out-of-Scope Parents That Need Standalone Attention

- `BaseStrategy` (`lib/tokenized-strategy/src/BaseStrategy.sol`)
  Why it matters: `TrancheStrategy` depends on its virtual Yearn strategy surface for `_deployFunds`, `_freeFunds`, `_strategyTotalAssets`, `_harvestAndReport`, and limit views. It also establishes the tokenized-strategy delegatecall model and implementation-slot initialization path.
- `BaseHealthCheck` (`lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol`)
  Why it matters: `TrancheStrategy` inherits the parent open/allow-list gating and health-check clamp/report logic, then overrides the deposit-limit view on top of that behavior.
- `BaseHooks` (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol`)
  Why it matters: all user-facing deposit/mint/withdraw/redeem/transfer/report entrypoints flow through this parent, which conditionally sequences pre/post hooks around delegatecalls into Yearn strategy internals.
- `AccessControl` (`lib/openzeppelin-contracts/contracts/access/AccessControl.sol`)
  Why it matters: `Authorizer` overrides `hasRole`, `grantRole`, and `renounceRole` semantics against OZ’s role-admin machinery; the superuser bypass and two-step handoff model sit on top of this parent behavior.

## `PARENT_CONDITIONAL_OVERRIDE` Parents

| Parent Contract | Path | In Scope? | Overridden By | Conditional Logic? | Flag |
|---|---|---|---|---|---|
| `BaseStrategy` | `lib/tokenized-strategy/src/BaseStrategy.sol` | No | `TrancheStrategy` (`_deployFunds`, `_freeFunds`, `_strategyTotalAssets`, `_harvestAndReport`, limit views through chain) | Yes: permission modifiers, delegatecall init path, strategy lifecycle branches | `PARENT_CONDITIONAL_OVERRIDE` |
| `BaseHealthCheck` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol` | No | `TrancheStrategy` (`availableDepositLimit`, `_strategyTotalAssets`, `_harvestAndReport` via inherited report path) | Yes: `open/allowed` gating, `doHealthCheck` toggle, clamp and report bounds | `PARENT_CONDITIONAL_OVERRIDE` |
| `BaseHooks` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol` | No | `TrancheStrategy` (`_postDepositHook`, `_postWithdrawHook`), `LockedTrancheStrategy` (`_postWithdrawHook`, `_preTransferHook` through chain) | Yes: conditional handling around `deposit/mint/withdraw/redeem/transfer/report` and hook sequencing | `PARENT_CONDITIONAL_OVERRIDE` |
| `AccessControl` | `lib/openzeppelin-contracts/contracts/access/AccessControl.sol` | No | `Authorizer` (`hasRole`, `grantRole`, `renounceRole`) | Yes: admin-role checks, single-step grant/revoke expectations, self-renounce branch | `PARENT_CONDITIONAL_OVERRIDE` |

## Inventory Notes Relevant To This Audit Focus

- The accounting core is concentrated in `TrancheController`, with `tranchesByPriority` ordering and per-tranche state in `mapping(address => Tranche)`.
- Flow gating is split across contracts:
  - `Hook` owns shared ingress/egress rate limits and main-vault allow-listing.
  - `TrancheStrategy` and `LockedTrancheStrategy` consume Hook caps and add tranche-local behavior.
  - `LockedTrancheStrategy` adds a separate `mapping(address => UserCooldown)` lifecycle for cooled shares.
- Settle/report ordering is intentionally cross-contract:
  - `Keeper.settleAndReport()` settles at the controller first, then iterates tranches and calls `report()` on each strategy.
  - `TrancheStrategy._harvestAndReport()` immediately calls `CONTROLLER.realizeExcess()` before returning `liveAssets`.
- Yearn V3 withdraw-limit mirroring is isolated in `VaultV3WithdrawLimit`, but the result is fed back into `Hook.available_withdraw_limit()` and `Hook.withdrawCap()`.
- Authority is centralized through `Authorized`/`Authorizer`; governance bypasses normal role checks via `isAuthorized`, while management directly controls most mutable limit surfaces.
