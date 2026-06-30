# yTranche Contract Interactions

Generated: 2026-06-30  
Source ref checked: `ee49dd8`  
Scope: production contracts under [`src/`](../../src/)

This note maps the important contract-to-contract interactions in yTranche.
It is meant as a manual-review companion: start from the core call paths, then
use the interaction tables and checklist to make sure the same state transition
is understood from every caller and callee side.

## Visual Map

The richer interaction diagram lives next to this file:

- [PNG diagram](./ytranche-flowchart.png)
- [SVG source](./ytranche-flowchart.svg)

![yTranche detailed contract interaction map](./ytranche-flowchart.png)

## System Shape

yTranche layers multiple Yearn TokenizedStrategy-style ERC4626 tranche
strategies over one shared Yearn V3 vault. The user-facing tranche strategies
hold shares for depositors, but the economic source of truth is
[`TrancheController`](../../src/TrancheController.sol), which owns the shared
position in the Yearn V3 main vault and tracks each tranche's claim.

At a high level:

```text
Users
  -> TrancheStrategy / LockedTrancheStrategy
  -> TrancheController
  -> Yearn V3 main vault

Optional reserve:
  Users / funders -> TrancheController -> Reserve ERC4626
  Reserve ERC4626 -> TrancheController -> Yearn V3 main vault during loss settlement

Policy and operations:
  TrancheStrategy / LockedTrancheStrategy -> Hook
  Yearn V3 main vault -> Hook -> VaultV3WithdrawLimit
  Authorizer -> TrancheController / Hook / Keeper / EmergencyAdmin / TrancheStrategy
```

## Contract Groups

| Group | Contracts | Primary responsibility |
| --- | --- | --- |
| User-facing tranche vaults | [`TrancheStrategy`](../../src/TrancheStrategy.sol), [`LockedTrancheStrategy`](../../src/LockedTrancheStrategy.sol) | ERC4626-like user entry points through Yearn TokenizedStrategy hooks; forward assets and accounting requests to the controller. |
| Core accounting | [`TrancheController`](../../src/TrancheController.sol) | Registers tranches, tracks baselines, accrues targets, assigns pending excess, handles losses, draws reserve, routes assets to/from the main vault. |
| Policy and limits | [`Hook`](../../src/Hook.sol), [`VaultV3WithdrawLimit`](../../src/libraries/VaultV3WithdrawLimit.sol) | Applies deposit caps, rolling rate limits, direct main-vault gate, and Yearn V3 withdraw-queue mirror. |
| Access control | [`Authorizer`](../../src/periphery/Authorizer.sol), [`Authorized`](../../src/periphery/Authorized.sol), [`Roles`](../../src/periphery/Roles.sol) | Shared role checks; governance is a superuser for `isAuthorized(...)`. |
| Operations | [`Keeper`](../../src/periphery/Keeper.sol), [`EmergencyAdmin`](../../src/periphery/EmergencyAdmin.sol) | Batch settlement/reporting and emergency halt actions. |
| Deployment | [`TrancheFactory`](../../src/TrancheFactory.sol) | Permissionless tranche implementation deployment plus initial Yearn strategy config. Controller registration is separate. |

## Key State Ownership

| State / authority | Owner | Read or modified by |
| --- | --- | --- |
| Tranche priority order | `TrancheController.tranchesByPriority` | Governance registers or inserts tranches; keeper settlement walks this order. |
| Tranche claim state | `TrancheController.tranches[tranche]` | Deposits, withdrawals, settlement, target/excess updates, `realizeExcess`, `resumeAccrual`. |
| Main vault position | Yearn V3 vault shares held by `TrancheController` | Controller deposits and redeems; Hook limits direct and tranche-routed flows. |
| Optional reserve | ERC4626 reserve shares held by `TrancheController` | Anyone may fund; governance may sweep reserve shares; settlement may draw. |
| User shares | Yearn TokenizedStrategy storage in each tranche strategy | Users deposit/withdraw; locked tranche cooldown logic restricts share mobility. |
| Rate-limit buckets | `Hook.depositRateLimit`, `Hook.withdrawRateLimit` | Tranche strategy post hooks and main vault hooks consume buckets keyed by `msg.sender`. |
| Roles | `Authorizer` | All `Authorized` contracts delegate role checks here. |

## Deployment And Registration

```text
Authorizer.constructor(governance, management)
  -> grants DEFAULT_ADMIN_ROLE and GOVERNANCE_ROLE to governance
  -> grants MANAGEMENT_ROLE to management
  -> sets keeper/emergency admin roles to MANAGEMENT_ROLE

TrancheController.constructor(asset, mainVault, authorizer)
  -> verifies mainVault.asset() == asset
  -> approves main vault for asset deposits

Hook.constructor(authorizer, controller)
  -> reads controller.VAULT()
  -> becomes Yearn main-vault hook in deployment/config

TrancheFactory.constructor(management, keeper, emergencyAdmin, authorizer)
  -> stores config used for future tranche deployments
```

The factory can deploy tranche strategies permissionlessly:

```text
TrancheFactory.newTrancheStrategy(...)
  -> new TrancheStrategy(asset, name, symbol, controller, hook, AUTHORIZER)
  -> setKeeper(keeper)
  -> setEmergencyAdmin(emergencyAdmin)
  -> setPendingManagement(management)
  -> isDeployedTranche[tranche] = true

TrancheFactory.newLockedTrancheStrategy(...)
  -> new LockedTrancheStrategy(...)
  -> same configure path
  -> isDeployedLockedTranche[tranche] = true
```

Important distinction: factory deployment is not economic registration. A
strategy becomes a live tranche only after governance calls
`TrancheController.registerTranche(...)` or `registerTrancheAt(...)`.

Review notes:

- Do not treat `isDeployedTranche` or `isDeployedLockedTranche` as canonical
  membership in the waterfall.
- The factory accepts `_asset`, `_controller`, and `_hook` as deployment
  parameters, so downstream integrations must verify bindings.
- The controller caps total `excessShareBps` at `MAX_BPS` and requires
  `_targetBps < MAX_BPS`.

## User Deposit Flow

Base and locked tranches share the same deposit mechanics.

```text
User
  -> inherited TokenizedStrategy.deposit() / mint()
     -> TrancheStrategy.availableDepositLimit(receiver)
        -> BaseHealthCheck.availableDepositLimit(receiver)
        -> Hook.depositCap(address(this))
           -> min(_vaultDepositLimit(tranche), _vaultDepositLimit(mainVault))
     -> TrancheStrategy._deployFunds(amount)
        -> TrancheController.depositFromTranche(amount)
           -> _accrue(tranche)
           -> tranche.baselineAssets += amount
           -> ASSET.safeTransferFrom(tranche, controller, amount)
           -> VAULT.deposit(amount, controller)
     -> TrancheStrategy._postDepositHook(...)
        -> Hook.post_deposit(...)
           -> _consume(depositRateLimit[msg.sender], assets)
```

Important details:

- The tranche strategy pre-approves the controller for the underlying asset.
- The controller mutates tranche baseline before the external token/vault calls.
- Hook deposit caps include both the tranche-local deposit limit and the shared
  main-vault ingress limit.
- Main-vault direct deposit gating is separate from tranche-level user gating.

## User Withdrawal Flow

Base tranche withdrawals:

```text
User
  -> inherited TokenizedStrategy.withdraw() / redeem()
     -> TrancheStrategy.availableWithdrawLimit(owner)
        -> Hook.withdrawCap(address(this))
           -> min(withdrawRateLimit[tranche], controller.vaultMaxWithdraw())
     -> TrancheStrategy._freeFunds(amount)
        -> TrancheController.withdrawFromTranche(amount)
           -> _accrue(tranche)
           -> cap amount to tranche.baselineAssets
           -> tranche.baselineAssets -= amount
           -> sharesToRedeem = min(VAULT.maxRedeem(controller), VAULT.previewWithdraw(amount))
           -> VAULT.redeem(sharesToRedeem, controller, controller)
           -> transfer received assets back to tranche
     -> TrancheStrategy._postWithdrawHook(...)
        -> Hook.post_withdraw(...)
           -> _consume(withdrawRateLimit[msg.sender], assets)
```

Locked tranche withdrawals add a cooldown layer:

```text
User
  -> LockedTrancheStrategy.startCooldown(shares)
     -> require shares > 0
     -> require cooldownDuration > 0
     -> require shares <= current balance
     -> cooldowns[user] = (cooldownEnd, windowEnd, shares)

Later:
  -> withdraw() / redeem()
     -> LockedTrancheStrategy.availableWithdrawLimit(owner)
        -> min(Hook.withdrawCap(tranche), matured cooldown shares in asset units)
     -> _postWithdrawHook(...)
        -> consume or delete cooldown shares
```

Locked share transfer restriction:

- `_preTransferHook` blocks transfer of shares in an active cooldown bucket.
- Transfers are allowed when minting/burning, when cooldown is disabled, when
  the strategy is shut down, or when the cooldown window has expired.

## Settlement And Reporting

The keeper-facing maintenance path is the highest-leverage interaction in the
system.

```text
Keeper.settleAndReport()
  -> TrancheController.settle()
     -> accrue every registered tranche
     -> totalClaim = sum(baselineAssets + pendingExcess)
     -> pnl = vaultAssets() - totalClaim
     -> if profit:
          -> resume accrual for any paused tranche
          -> pendingExcess += profit * excessShareBps / MAX_BPS
          -> unallocated remainder stays in main vault
     -> if loss:
          -> draw reserve first
          -> walk tranches junior-to-senior
          -> reduce pendingExcess first
          -> reduce baselineAssets second
          -> pause accrual for any tranche that absorbs loss
  -> for every tranche in priority order:
     -> tranche.report()
        -> TrancheStrategy._harvestAndReport()
           -> TrancheController.realizeExcess()
              -> _accrue(tranche)
              -> move pendingExcess into baselineAssets
           -> return controller.liveAssets(tranche)
```

Important details:

- `pendingExcess` is part of `totalClaims()` but is not part of live tranche NAV
  until `report()` realizes it.
- Losses consume `pendingExcess` before `baselineAssets`.
- Accrual pauses after a tranche absorbs loss. Management can call
  `resumeAccrual(...)`, and profitable settlement also resumes paused tranches.
- `resumeAccrual(...)` resets `lastAccrual` to the current timestamp, which is
  important when reasoning about paused-time target accrual.

## Reserve Flow

Funding:

```text
Anyone
  -> TrancheController.fundReserve(amount)
     -> ASSET.safeTransferFrom(funder, controller, amount)
     -> approve reserveVault for amount
     -> reserveVault.deposit(amount, controller)
```

Configuration and migration:

```text
Governance
  -> setReserveVault(newReserveVault)
     -> if nonzero, require IERC4626(newReserveVault).asset() == ASSET
     -> if old reserve exists, require old reserve balance == 0

Governance
  -> withdrawReserve(shares, receiver)
     -> transfer reserve-vault shares to receiver
```

Loss settlement draw:

```text
TrancheController.settle()
  -> if pnl < 0:
     -> fromReserve = min(loss, reserveAssets())
     -> _drawReserveToMain(fromReserve)
        -> sharesToRedeem = min(reserveVault.maxRedeem(controller), reserveVault.previewWithdraw(amount))
        -> reserveVault.redeem(sharesToRedeem, controller, controller)
        -> reserveDepositInProgress = true
        -> VAULT.deposit(received, controller)
        -> reserveDepositInProgress = false
```

Hook interaction:

- `Hook.available_deposit_limit(controller)` returns `type(uint256).max` while
  `reserveDepositInProgress` is true, so reserve support can enter the main
  vault even when normal deposit caps are restrictive.
- `Hook.post_deposit(...)` also skips rate-limit consumption for that reserve
  self-deposit path.

## Hook, Main Vault, And Withdraw-Limit Mirror

The same `Hook` is used by tranche strategies and the Yearn V3 main vault.

Tranche-facing views:

```text
TrancheStrategy.availableDepositLimit()
  -> Hook.depositCap(tranche)
     -> min(tranche deposit headroom, main-vault deposit headroom)

TrancheStrategy.availableWithdrawLimit()
  -> Hook.withdrawCap(tranche)
     -> min(tranche withdraw bucket, controller.vaultMaxWithdraw())
```

Main-vault hook views:

```text
Yearn V3 main vault
  -> Hook.available_deposit_limit(receiver)
     -> if reserveDepositInProgress and receiver == controller: unlimited
     -> if direct depositor is not allowed and vault is not open: 0
     -> otherwise main-vault deposit headroom

Yearn V3 main vault
  -> Hook.available_withdraw_limit(owner, maxLoss, strategies)
     -> min(withdrawRateLimit[mainVault], VaultV3WithdrawLimit.maxWithdraw(...))
```

Stateful hook callbacks:

```text
TrancheStrategy._postDepositHook(...)
  -> Hook.post_deposit(...)
     -> consume depositRateLimit[msg.sender]

TrancheStrategy._postWithdrawHook(...)
  -> Hook.post_withdraw(...)
     -> consume withdrawRateLimit[msg.sender]

Yearn V3 main vault
  -> Hook.post_deposit(...) / post_withdraw(...)
     -> consume bucket keyed by msg.sender == mainVault
```

`VaultV3WithdrawLimit.maxWithdraw(...)` mirrors the Yearn V3 queue path by
combining:

- vault pause state,
- owner vault-share value,
- vault idle assets,
- strategy `current_debt`,
- strategy `maxRedeem(vault)`,
- unrealized loss share,
- caller-provided `_maxLoss`,
- the vault-provided withdrawal queue.

Review notes:

- Bucket keying by `msg.sender` is central: tranche calls and main-vault calls
  intentionally consume different buckets.
- `available_withdraw_limit(...)` assumes the `_strategies` array is exactly
  the queue the Yearn vault will use for that withdrawal.
- Solvency/coverage is controller state; Hook does not block simply because
  `trancheCoverage(...)` reports partial coverage.

## Authorization Interactions

`Authorized` contracts call into `Authorizer`:

```text
modifier isAuthorized(role)
  -> AUTHORIZER.isAuthorized(role, msg.sender)
     -> hasRole(role, msg.sender) || hasRole(GOVERNANCE_ROLE, msg.sender)

modifier hasRole(role)
  -> AUTHORIZER.hasRole(role, msg.sender)
```

Role model:

| Role | Main effects |
| --- | --- |
| `GOVERNANCE_ROLE` | Superuser for `isAuthorized`; registers tranches, sets reserve, target rates, excess shares, sweeps reserve/dust, rotates tranche Hook. |
| `DEFAULT_ADMIN_ROLE` | Role membership and non-core role-admin plumbing. |
| `MANAGEMENT_ROLE` | Hook config, keeper/emergency membership admin, cooldown config, accrual resume, shutdown actions. |
| `KEEPER_ROLE` | Controller settlement and batch `settleAndReport()`. |
| `EMERGENCY_ROLE` | Pause, emergency withdraw, and max-debt-zero actions through `EmergencyAdmin`. |

Core handoffs:

- Governance and default admin are single-holder roles.
- Each has a pending role used for two-step handoff.
- The pending holder must claim for themselves.
- Direct revocation of live governance/default admin is disabled.
- Role renouncing is disabled.

## Emergency Interactions

`EmergencyAdmin` is a pass-through contract. It does not keep local target
registries; authorized callers provide the target address.

```text
EmergencyAdmin.pauseVault(target)
  -> IVault(target).setPaused(true)

EmergencyAdmin.shutdownVault(vault)
  -> IVault(vault).shutdown_vault()

EmergencyAdmin.shutdownStrategy(strategy)
  -> IStrategy(strategy).shutdownStrategy()

EmergencyAdmin.emergencyWithdraw(strategy, amount)
  -> IStrategy(strategy).emergencyWithdraw(amount)

EmergencyAdmin.zeroMaxDebtForStrategy(vault, strategy)
  -> IVault(vault).update_max_debt_for_strategy(strategy, 0)
```

For these calls to land, `EmergencyAdmin` must also hold the relevant external
Yearn vault/strategy permissions.

## Interaction Matrix

| From | To | Function / surface | Purpose | Gate |
| --- | --- | --- | --- | --- |
| User | `TrancheStrategy` | inherited `deposit`, `mint`, `withdraw`, `redeem` | User-facing ERC4626-like flows | Yearn TokenizedStrategy + strategy limits |
| User | `LockedTrancheStrategy` | `startCooldown`, `cancelCooldown` | Prepare or cancel locked exit | Share balance and cooldown checks |
| `TrancheStrategy` | `Hook` | `depositCap`, `withdrawCap` | Quote available limits | View |
| `TrancheStrategy` | `Hook` | `post_deposit`, `post_withdraw` | Consume rate-limit buckets | External, bucket keyed by caller |
| `TrancheStrategy` | `TrancheController` | `depositFromTranche`, `withdrawFromTranche`, `liveAssets`, `realizeExcess` | Asset routing and NAV/report accounting | `onlyTranche` for mutating callbacks |
| `TrancheController` | Yearn V3 vault | `deposit`, `redeem`, `convertToAssets`, `maxRedeem`, `previewWithdraw` | Main position accounting and asset movement | External vault semantics |
| `TrancheController` | Reserve ERC4626 | `deposit`, `redeem`, `convertToAssets`, `maxRedeem`, `previewWithdraw` | Optional loss backstop | Reserve configured by governance |
| Yearn V3 vault | `Hook` | `available_deposit_limit`, `available_withdraw_limit`, post hooks | Main-vault direct flow gating and queue-aware limits | Hook installed in vault |
| `Hook` | `TrancheController` | `VAULT`, `vaultMaxWithdraw`, `reserveDepositInProgress`, `isTranche` | Policy views depend on controller state | View |
| `Hook` | `VaultV3WithdrawLimit` | `maxWithdraw` | Mirror Yearn V3 withdrawal queue | View library |
| `Keeper` | `TrancheController` | `settle` | Move waterfall accounting | `KEEPER_ROLE` |
| `Keeper` | Tranche strategies | `report` | Realize pending excess and update strategy report | `KEEPER_ROLE` on helper; strategy report permissions inherited |
| `Authorizer` | all `Authorized` contracts | `isAuthorized`, `hasRole` | Shared access control | Role membership |
| `EmergencyAdmin` | Yearn vault / strategies | pause, shutdown, emergency withdraw, max debt zero | Halt or isolate external positions | yTranche role plus external permissions |
| `TrancheFactory` | tranche strategies | constructors and initial Yearn strategy config | Deploy strategy implementations | Permissionless deploy, management-only config update |
| Governance | `TrancheController` | register, reserve, target/excess, sweep | Economic configuration | `GOVERNANCE_ROLE` |
| Management | `Hook`, `LockedTrancheStrategy`, `TrancheController` | limit config, cooldown config, `resumeAccrual` | Operational configuration | `MANAGEMENT_ROLE` |

## Manual Review Checklist

Use this as a practical order of operations.

1. Controller accounting
   - Confirm every path that mutates `baselineAssets`, `pendingExcess`,
     `lastAccrual`, or `accrualPaused`.
   - Trace profit and loss settlement with several priority orders.
   - Check paused-accrual behavior after loss and after `resumeAccrual`.

2. Settle/report timing
   - Compare `pendingExcess` treatment in `settle()`, `totalClaims()`,
     `liveAssets()`, and `realizeExcess()`.
   - Think about deposits, withdrawals, and transfers between settlement and
     per-tranche reports.

3. Asset movement
   - Trace every external token/vault call after controller state mutation.
   - Confirm max-loss assumptions across strategy, controller, and Yearn vault.
   - Confirm how partial redeem delivery is reflected in tranche strategy state.

4. Hook policy
   - Check both quote functions and stateful post hooks.
   - Confirm each caller consumes the intended bucket.
   - Verify main-vault direct deposit gating is separate from tranche user gating.

5. Yearn V3 dependency
   - Compare `VaultV3WithdrawLimit` with the exact Yearn V3 vault behavior in use.
   - Review assumptions around queue ordering, inactive strategies, `maxRedeem`,
     `previewWithdraw`, loss rounding, and vault pause state.

6. Reserve behavior
   - Test zero reserve, paused reserve, partial redeem, rounding, and reserve
     rotation.
   - Confirm `reserveDepositInProgress` cannot remain stuck across a revert.

7. Locked tranche lifecycle
   - Check overwrite/cancel behavior for cooldowns.
   - Check expired cooldown windows and share transfers.
   - Check shutdown behavior, where cooldown gating is bypassed.

8. Authority and deployment
   - Confirm current governance controls `TrancheStrategy.setHook`.
   - Treat factory deployment as a weaker signal than controller registration.
   - Verify `EmergencyAdmin` target freedom is acceptable for the intended ops
     model.

## Highest-Leverage Seams

These are the interactions most worth keeping open while reading code:

- `settle()` -> `pendingExcess` -> `report()` -> `realizeExcess()`
- `withdraw()` -> `Hook.withdrawCap()` -> `controller.vaultMaxWithdraw()` ->
  Yearn V3 `redeem()`
- `LockedTrancheStrategy.startCooldown()` -> share transfer restrictions ->
  `_postWithdrawHook()`
- reserve draw -> `reserveDepositInProgress` -> main-vault deposit hook bypass
- `Authorizer.isAuthorized()` governance superuser behavior across controller,
  hook, keeper, emergency, and strategy hook rotation
- `TrancheFactory` deployment registry vs `TrancheController` economic
  registration
