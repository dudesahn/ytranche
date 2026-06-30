# Access Control Analysis

Local-only review. Network/MCP unavailable.

## Candidate findings

### [AC-1] Strategy-local management can silently sever protocol emergency control over an individual tranche

- Affected paths:
  - `src/TrancheFactory.sol:97-101` only sets the initial `keeper`, `emergencyAdmin`, and `pendingManagement` during deployment.
  - `lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843` lets the nominated `pendingManagement` accept permanent strategy management.
  - `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869` lets that strategy `management` replace `emergencyAdmin` unilaterally.
  - `src/periphery/EmergencyAdmin.sol:34-58` assumes the shared `EmergencyAdmin` remains authorized on each strategy.
- Abuse path:
  1. Factory deploys a tranche and points it at the shared `EmergencyAdmin`.
  2. The nominated strategy manager accepts management.
  3. That manager can later call `setEmergencyAdmin()` on the tranche and swap the emergency authority to an arbitrary address or `address(0)`.
  4. After that, holders of ytranche's shared `EMERGENCY_ROLE` can still call `EmergencyAdmin`, but the downstream Yearn strategy will reject the action because the tranche no longer recognizes that contract as its emergency admin.
- Why this matters:
  - The shared `Authorizer` makes governance look like the protocol superuser for controller/hook/emergency surfaces, but live tranche emergency powers are actually escapable into a separate Yearn-local management domain.
  - A stale or compromised tranche manager can remove centralized breaker access exactly when the protocol most needs it, reducing incident response to whatever powers that manager chooses to retain.
- Impact: Medium. This does not directly steal funds, but it can block pause/emergency-withdraw response on a live tranche.
- Likelihood: Medium. It requires tranche management cooperation or compromise, but that role is explicitly semi-trusted and is separate from governance after bootstrap.

### [AC-2] A tranche manager can break `Keeper.settleAndReport()` for the whole system by rotating one tranche's local keeper

- Affected paths:
  - `src/periphery/Keeper.sol:19-28` performs `controller.settle()` and then blindly calls `report()` on every tranche.
  - `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406` gates `report()` with `onlyKeepers`.
  - `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855` lets tranche `management` change the strategy-local `keeper`.
  - `src/TrancheFactory.sol:97-101` only configures the initial keeper once.
- Abuse path:
  1. A tranche manager changes that tranche's local keeper away from the batch `Keeper` contract.
  2. `Keeper.settleAndReport()` still succeeds through `CONTROLLER.settle()`, but reverts once it reaches the tranche whose `report()` no longer authorizes the batch keeper.
  3. Because everything is in one transaction, the revert rolls back settlement too, disabling the intended one-shot maintenance flow for all tranches.
- Why this matters:
  - The protocol exposes a shared `KEEPER_ROLE`, but batch reporting also depends on a second, per-strategy keeper list that governance does not enforce.
  - One semi-trusted tranche manager can therefore create protocol-wide operational DoS for the normal settle/report path without touching `Authorizer` roles.
- Impact: Medium-Low. Operators can still fall back to direct `settle()` and per-tranche `report()` from authorized addresses, but the canonical automation path becomes brittle and easy to disrupt.
- Likelihood: Medium. The required permission is ordinary tranche management.

## Notes / no issue found

- `src/periphery/Authorizer.sol:52-137` looks directionally sound for the shared role graph: governance/default-admin handoffs are two-step, pending core roles are single-holder, and `setRoleAdmin()` cannot rewrite the core governance/default-admin handoff roles.
- `src/periphery/Authorized.sol:27-36` intentionally gives governance superuser access for `isAuthorized(...)` checks while keeping `hasRole(...)` strict. I did not find an unintended bypass inside the shared authorizer itself.
- I did not find proxy/upgrade authority in scoped production code. The meaningful migration surfaces are reserve-vault replacement (`TrancheController.setReserveVault`) and hook rotation (`TrancheStrategy.setHook`), both governance-gated.
- `src/TrancheFactory.sol:89-95` is a separate boundary worth watching: future-deployment bootstrap addresses are controlled only by the factory's current `management`, not by the shared `Authorizer` governance/default-admin roles. That is more of a governance-operability asymmetry than a direct exploit from current live tranches.
