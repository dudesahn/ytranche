# Human Pages Clean-Room Contract Brief

## Clean-room method

This bundle was assembled only from the allowed clean-run inputs under `.audit/human-pages-clean/` plus source, tests, deployment, and dependency files under `src/`, `script/`, `lib/`, `README.md`, and `foundry.toml`. No prior audit artifacts, `.scratchpad/`, `x-ray/`, `.audit/human-pages/`, `.audit/synthesis/`, `.audit/findings/`, `.audit/plamen*`, or `AUDIT_REPORT*` files were read.

## Scope

`ytranche` is a tranche layer around a shared Yearn V3 main vault. User-facing tranche vaults (`TrancheStrategy` and `LockedTrancheStrategy`) route deposits and withdrawals through `TrancheController`, which owns the waterfall accounting for priority, target accrual, pending excess, reserve absorption, and loss settlement. `Hook` meters deposit and withdrawal policy, `Authorizer` centralizes roles, `EmergencyAdmin` exposes privileged halt flows, `Keeper` batches settle-plus-report, and `TrancheFactory` deploys new tranche instances.

Key source anchors:

- system overview: `README.md:3`, `README.md:16`, `README.md:72`
- controller accounting and settlement: `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`, `src/TrancheController.sol:482`
- tranche strategy NAV and hook authority: `src/TrancheStrategy.sol:44`, `src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:77`, `src/TrancheStrategy.sol:101`
- lock/cooldown behavior: `src/LockedTrancheStrategy.sol:130`, `src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:214`
- role model: `src/periphery/Authorizer.sol:52`, `src/periphery/Authorizer.sol:64`, `src/periphery/Authorized.sol:27`
- deployment normalization intent: `script/Deploy.s.sol:59`, `script/Deploy.s.sol:60`, `script/Deploy.s.sol:64`, `script/Deploy.s.sol:65`, `script/Deploy.s.sol:69`, `script/Deploy.s.sol:70`

## Components

### TrancheController

The controller is the economic source of truth. It:

- credits tranche baseline principal on deposit and routes assets into the Yearn main vault: `src/TrancheController.sol:391-401`
- debits only the caller tranche's baseline on withdrawal and passes through whatever the main vault actually returns: `src/TrancheController.sol:413-436`
- records tranche profit as `pendingExcess` during `settle()`, then relies on each tranche `report()` to realize it into baseline: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-514`
- applies reserve-first and junior-first loss settlement: `src/TrancheController.sol:519-559`

### TrancheStrategy / LockedTrancheStrategy

The tranche strategies are the user-facing ERC-4626 surfaces.

- `TrancheStrategy` keeps an immutable `GOVERNANCE` address that alone may rotate the hook: `src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:77-82`
- NAV is controller-derived through `liveAssets()`: `src/TrancheStrategy.sol:97-106`
- `LockedTrancheStrategy` adds per-user cooldown state before withdrawal, but cooled shares stay economically active: `src/LockedTrancheStrategy.sol:130-152`, `src/LockedTrancheStrategy.sol:214-231`

### Hook

`Hook` enforces rate limits and deposit/withdraw caps, but it does not gate exits on tranche solvency. `withdrawCap()` is based on rate-limit headroom and main-vault deliverable liquidity only: `src/Hook.sol:183-190`.

### Authorizer

`Authorizer` defines two-step handoffs for governance and default admin roles. The live core roles are administered by pending roles:

- `GOVERNANCE_ROLE` admin is `PENDING_GOVERNANCE_ROLE`
- `DEFAULT_ADMIN_ROLE` admin is `PENDING_DEFAULT_ADMIN_ROLE`

See `src/periphery/Authorizer.sol:64-67`.

### TrancheFactory

`TrancheFactory` stores `management`, `performanceFeeRecipient`, and `keeper`, but `_configureStrategy()` only applies keeper, emergency admin, and pending management to new strategies: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:97-100`.

## Deployment and runtime assumptions

- deployment script creates A/B/E tranches and explicitly zeroes performance fee and profit unlock time after deployment: `script/Deploy.s.sol:59-70`
- the reserve vault is optional, must be same-asset, and is only checked structurally by `setReserveVault()`: `src/TrancheController.sol:220-227`
- the clean-run static build passed with `forge build --offline`; Slither and Semgrep were unavailable per `.audit/human-pages-clean/static_analysis.md`

## Security posture summary

The high-value attack surface sits at three seams:

1. timing gaps between Yearn main-vault PnL recognition and controller settlement/reporting
2. authority drift between `Authorizer` governance and the immutable tranche-strategy governance slot
3. deployment/configuration mismatches where factories or reserve adapters silently preserve unsafe defaults or unsupported behavior
