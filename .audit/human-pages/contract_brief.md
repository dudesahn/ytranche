# Human Pages Contract Brief

Target: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`

Scope: production Solidity under `src/`, plus `script/Deploy.s.sol` for deployment assumptions and `src/test/` for verification context. Dependencies under `lib/` were read only where inherited Yearn TokenizedStrategy behavior mattered.

Method note: the requested Human Pages skill is an adapter lane. Subagents were not used in this Codex turn; the same specialist playbooks were applied locally and written under `agent_outputs/`.

## System Summary

ytranche is a tranche layer over one Yearn V3 main vault. Users deposit into ERC4626-like tranche strategies. The strategies route assets to `TrancheController`, which owns the shared Yearn vault position and tracks per-tranche claims. `Hook` enforces deposit and withdrawal policy. `Authorizer`, `Keeper`, `EmergencyAdmin`, and `TrancheFactory` provide shared operations and deployment plumbing.

Implementation size from `wc -l`: 1,844 lines across implementation/library/periphery contracts, plus 115 interface lines. Tests are broad unit-style Foundry tests; the current offline suite passed `104 passed, 0 failed, 1 skipped`.

## Contracts

| Contract | Role |
|---|---|
| `src/TrancheController.sol` | Source of truth for tranche registration, target accrual, pending excess, reserve support, settlement, and asset routing. |
| `src/TrancheStrategy.sol` | Base ERC4626-like Yearn strategy wrapper for atomic deposit/withdraw tranches. |
| `src/LockedTrancheStrategy.sol` | Adds cooldown and transfer restrictions for locked tranche exits. |
| `src/Hook.sol` | Deposit/withdraw cap, rate-limit, and Yearn V3 hook policy layer. |
| `src/libraries/VaultV3WithdrawLimit.sol` | Mirrors Yearn V3 withdrawal queue/loss limit math for hook views. |
| `src/periphery/Authorizer.sol` | Shared AccessControl authority with governance/default-admin handoffs. |
| `src/periphery/EmergencyAdmin.sol` | Halt-only wrapper for Yearn vault/strategy emergency operations. |
| `src/periphery/Keeper.sol` | Batch `settle()` plus tranche `report()` helper. |
| `src/TrancheFactory.sol` | Permissionless deployment helper for base and locked tranches. |

## Token, Chain, Deployment

The system is same-asset EVM. The underlying asset is constructor-supplied and arbitrary ERC20. Test setup uses a mock ERC20; production deployment script reads `ASSET`, `MAIN_VAULT`, `RESERVE_VAULT`, `GOV`, `MANAGEMENT`, and `KEEPER` from environment. The reserve must be a same-asset ERC4626 vault. Deployment chain is not fixed in repo docs.

Deployment script direct tranches explicitly set performance fee to zero, profit unlock to zero, keeper, and emergency admin. The factory has a different path and became a finding lead.

## State Machine

```text
Deploy
  -> Authorizer(gov, management)
  -> Controller(asset, mainVault, authorizer)
  -> Hook(authorizer, controller)
  -> Tranches(controller, hook, immutable governance)
  -> Governance registers tranches by priority

User deposit
  -> TrancheStrategy.deposit/mint
  -> Controller.depositFromTranche
  -> Yearn V3 main vault deposit to controller

User withdrawal
  -> optional cooldown for locked tranches
  -> TrancheStrategy.redeem/withdraw
  -> Hook withdraw cap
  -> Controller.withdrawFromTranche
  -> Yearn V3 main vault redeem to controller
  -> assets returned to tranche/user

Settlement
  -> Keeper/controller.settle
  -> accrue all tranche baselines
  -> profit: assign pending excess by excessShareBps
  -> loss: reserve first, then junior-to-senior pending/baseline
  -> tranche report realizes pending excess into tranche baseline
```

## Roles

| Role | Power |
|---|---|
| `GOVERNANCE_ROLE` | Runtime superuser for `isAuthorized`; register tranches, set reserve, set rates/excess shares, sweep reserve shares. |
| `DEFAULT_ADMIN_ROLE` | Role membership/admin root. |
| `MANAGEMENT_ROLE` | Hook caps/gates, cooldown parameters, unfreeze, and management emergency actions. |
| `KEEPER_ROLE` | `settle()` and `settleAndReport()`. |
| `EMERGENCY_ROLE` | Pause, emergency withdraw, and zero max debt wrapper calls. |
| Immutable tranche `GOVERNANCE` | Rotates each tranche hook through `setHook`; this does not follow live `Authorizer` governance. |

## External Calls

| Site | External call |
|---|---|
| `TrancheController.constructor:150` | `ASSET.forceApprove(mainVault, max)` |
| `TrancheController.fundReserve:273-275` | `safeTransferFrom`, `forceApprove(reserveVault)`, `reserveVault.deposit` |
| `TrancheController.withdrawReserve:286` | Transfer reserve-vault shares |
| `TrancheController.depositFromTranche:400-401` | `safeTransferFrom` from tranche, `VAULT.deposit` |
| `TrancheController.withdrawFromTranche:430-436` | `VAULT.previewWithdraw`, `VAULT.redeem`, transfer received assets |
| `TrancheController._drawReserveToMain:575-583` | `reserveVault.redeem`, `VAULT.deposit` under `reserveDepositInProgress` |
| `TrancheStrategy` hooks | Calls `hook.post_deposit`, `hook.post_withdraw`, and controller deposit/withdraw/realize functions |
| `Hook.available_withdraw_limit:216-219` | Calls `VaultV3WithdrawLimit.maxWithdraw` across Yearn queue strategies |
| `EmergencyAdmin` | Calls Yearn vault/strategy pause, shutdown, emergency withdraw, and max-debt functions |
| `Keeper.settleAndReport:20-25` | Calls controller and every registered tranche report |

## Selected Playbooks

Selected agents: SWC Registry, Reentrancy/External Calls, State Machine and Access Control, ERC20 Edge Cases, Economic/Game Theory, Flash Loan/Composability, DoS/Griefing.

Skipped: signatures (no signature/EIP712 surface), backend (not requested), L2-specific (chain unspecified), privacy (no sensitive-data handling beyond normal on-chain strategy state).

## Accepted Or Existing Context

Prior `.audit/` material already identified several of the same classes. This run revalidated four high-risk leads with a local PoC file rather than treating prior reports as final truth.
