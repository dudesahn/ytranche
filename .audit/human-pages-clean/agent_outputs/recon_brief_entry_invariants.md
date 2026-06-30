# Clean-Room Source Brief, Entry Points, and Invariants

Scope discipline: source-only pass over production Solidity under `src/`, deployment script, selected test/deployment context, and directly imported dependency surfaces needed to understand inherited entry points. Prior audit outputs, `.scratchpad/`, `x-ray/`, and report artifacts were not used.

## Contract Brief

`ytranche` is a generic tranche layer for a Yearn V3 vault: users enter user-facing ERC-4626 tranche strategies, those strategies route funds through `TrancheController`, and the controller deposits into a shared Yearn V3 main vault; an optional same-asset ERC-4626 reserve can absorb settlement losses before tranches do (`README.md:3`, `README.md:5`, `README.md:16`, `README.md:23`). The A/B/E labels are only the current test/deploy configuration; the controller keys tranches by registered strategy address plus priority, target rate, and excess-share BPS rather than hard-coding senior/junior/equity contracts (`README.md:10`, `src/TrancheController.sol:72`, `src/TrancheController.sol:125`, `src/TrancheController.sol:128`).

Production scope is roughly 1,973 Solidity lines under `src/`, including contracts, interfaces, and one library. Foundry compiles with `solc = "0.8.23"` while sources use `pragma ^0.8.18`, and remappings bind OpenZeppelin, Yearn Vault V3, tokenized-strategy, and tokenized-strategy-periphery (`foundry.toml:6`, `foundry.toml:12`, `src/TrancheController.sol:2`, `src/TrancheStrategy.sol:8`). OpenZeppelin package metadata pins `4.9.5` (`lib/openzeppelin-contracts/package.json:4`).

Core production contracts:

- `TrancheController`: economic source of truth. It stores per-tranche `registered`, `frozen`, `excessShareBps`, `targetRatePerSecondWad`, `baselineAssets`, `lastAccrual`, and `pendingExcess`; it registers tranches, routes deposits/withdrawals, settles PnL, and realizes pending excess during strategy reports (`src/TrancheController.sol:35`, `src/TrancheController.sol:72`, `src/TrancheController.sol:164`, `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`, `src/TrancheController.sol:482`).
- `TrancheStrategy`: user-facing atomic tranche vault. It inherits Yearn/tokenized-strategy ERC-4626, gets NAV from `CONTROLLER.liveAssets(address(this))`, deploys/free funds through controller hooks, and lets immutable `GOVERNANCE` rotate its `Hook` reference (`src/TrancheStrategy.sol:30`, `src/TrancheStrategy.sol:60`, `src/TrancheStrategy.sol:77`, `src/TrancheStrategy.sol:89`, `src/TrancheStrategy.sol:93`, `src/TrancheStrategy.sol:97`).
- `LockedTrancheStrategy`: `TrancheStrategy` plus per-user cooldown state. `startCooldown` records one bucket and overwrites prior records, `cancelCooldown` clears it, withdraw availability is min(hook cap, matured in-window cooled shares), and transfers are blocked for shares in active cooldown (`src/LockedTrancheStrategy.sol:32`, `src/LockedTrancheStrategy.sol:69`, `src/LockedTrancheStrategy.sol:130`, `src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:173`, `src/LockedTrancheStrategy.sol:214`).
- `Hook`: policy/rate-limit contract wired into the main Yearn vault and called by tranche strategies. It owns aggregate deposit limits, rolling deposit/withdraw buckets, main-vault direct-deposit gating, and withdrawal caps; it does not own tranche economics (`src/Hook.sol:15`, `src/Hook.sol:30`, `src/Hook.sol:77`, `src/Hook.sol:89`, `src/Hook.sol:93`, `src/Hook.sol:96`, `README.md:87`).
- `Authorizer`/`Authorized`/`Roles`: shared role authority. `isAuthorized(role, account)` passes if the account has `role` or governance; `hasRole` is strict. Governance and default admin are single-holder two-step roles; management administers keeper and emergency (`src/periphery/Authorizer.sol:48`, `src/periphery/Authorizer.sol:52`, `src/periphery/Authorizer.sol:64`, `src/periphery/Authorizer.sol:71`, `src/periphery/Authorizer.sol:76`, `src/periphery/Authorized.sol:27`).
- `EmergencyAdmin`: pass-through halt/admin helper for vault and strategy pause/shutdown/emergency-withdraw/max-debt-zero actions, gated by shared roles but also dependent on Yearn vault/strategy permissions held by this contract (`src/periphery/EmergencyAdmin.sol:12`, `src/periphery/EmergencyAdmin.sol:21`, `src/periphery/EmergencyAdmin.sol:34`, `src/periphery/EmergencyAdmin.sol:57`).
- `Keeper`: batch helper that calls controller `settle()` then calls `report()` on every registered tranche (`src/periphery/Keeper.sol:8`, `src/periphery/Keeper.sol:19`, `src/periphery/Keeper.sol:22`).
- `TrancheFactory`: permissionless factory for tranche strategy instances. It configures new strategies with stored keeper/emergency admin/pending management and lets current `management` update those stored addresses (`src/TrancheFactory.sol:8`, `src/TrancheFactory.sol:50`, `src/TrancheFactory.sol:64`, `src/TrancheFactory.sol:89`, `src/TrancheFactory.sol:97`).

State-machine sketch:

- Controller accounting state per tranche is `active` or `frozen`; deposits/withdrawals accrue first, loss settlement can freeze, profitable settlement unfreezes, and management can unfreeze manually (`src/TrancheController.sol:256`, `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:505`, `src/TrancheController.sol:552`).
- Strategy lifecycle comes from Yearn tokenized-strategy: normal, paused, or shutdown. `deposit`/`mint` require not paused and max-deposit not shutdown; `withdraw`/`redeem` require not paused; `shutdownStrategy` is one-way and blocks future deposits but not withdrawals (`lib/tokenized-strategy/src/TokenizedStrategy.sol:518`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:552`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:598`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:650`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1605`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1620`).
- Locked tranche cooldown state is none -> cooling -> withdrawal window -> stale, with cancellation or overwrite available to the user (`src/LockedTrancheStrategy.sol:20`, `src/LockedTrancheStrategy.sol:130`, `src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:173`).

## Access/Roles

Role identifiers are `GOVERNANCE_ROLE`, `MANAGEMENT_ROLE`, `KEEPER_ROLE`, and `EMERGENCY_ROLE` (`src/periphery/Roles.sol:14`, `src/periphery/Roles.sol:15`, `src/periphery/Roles.sol:16`, `src/periphery/Roles.sol:17`). `Authorized.isAuthorized(role)` uses the Authorizer superuser check, so governance satisfies any `isAuthorized` gate even without holding the specific role; `Authorized.hasRole(role)` is strict (`src/periphery/Authorized.sol:27`, `src/periphery/Authorized.sol:33`, `src/periphery/Authorizer.sol:75`).

Initial `Authorizer` roles: governance receives `DEFAULT_ADMIN_ROLE` and `GOVERNANCE_ROLE`; management receives `MANAGEMENT_ROLE`; pending governance/default-admin roles form the two-step handoff admins; management administers keeper and emergency (`src/periphery/Authorizer.sol:52`, `src/periphery/Authorizer.sol:58`, `src/periphery/Authorizer.sol:60`, `src/periphery/Authorizer.sol:64`, `src/periphery/Authorizer.sol:67`, `src/periphery/Authorizer.sol:71`). Core live roles are single-holder after claim, pending roles are single-holder, core role-admin plumbing is locked, and renounce is disabled (`src/periphery/Authorizer.sol:93`, `src/periphery/Authorizer.sol:103`, `src/periphery/Authorizer.sol:114`, `src/periphery/Authorizer.sol:125`, `src/periphery/Authorizer.sol:130`, `src/periphery/Authorizer.sol:142`).

Controller governance controls tranche registration, reserve-vault selection/sweep, tranche target/excess settings; management can unfreeze; keeper settles; registered tranche contracts alone can call deposit/withdraw/realize hooks (`src/TrancheController.sol:164`, `src/TrancheController.sol:220`, `src/TrancheController.sol:234`, `src/TrancheController.sol:245`, `src/TrancheController.sol:256`, `src/TrancheController.sol:284`, `src/TrancheController.sol:86`, `src/TrancheController.sol:482`).

Hook management configures caps, rate window, rate limits, main-vault open switch, and allowlist; governance also passes those checks through `isAuthorized` (`src/Hook.sol:118`, `src/Hook.sol:125`, `src/Hook.sol:134`, `src/Hook.sol:143`, `src/Hook.sol:156`, `src/Hook.sol:163`, `src/periphery/Authorizer.sol:76`). Hook post hooks are public and ungated, but bucket consumption is keyed to `msg.sender`, so a direct caller consumes only its own bucket (`src/Hook.sol:222`, `src/Hook.sol:227`, `src/Hook.sol:243`, `src/Hook.sol:249`, `src/Hook.sol:258`).

Tranche strategies have two access domains: the local immutable `GOVERNANCE` address can rotate the hook, while inherited Yearn tokenized-strategy management controls keeper, emergency admin, fees, health-check/open-list settings, and strategy pause/shutdown paths (`src/TrancheStrategy.sol:47`, `src/TrancheStrategy.sol:77`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1826`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1881`, `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:74`, `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:121`).

## External Calls

- Controller constructor grants unlimited allowance from the controller to the main vault (`src/TrancheController.sol:141`, `src/TrancheController.sol:150`).
- `fundReserve` pulls underlying from any funder, approves the reserve vault, and deposits into it (`src/TrancheController.sol:271`, `src/TrancheController.sol:273`, `src/TrancheController.sol:274`, `src/TrancheController.sol:275`).
- `withdrawReserve` transfers reserve-vault shares to a governance-chosen receiver rather than redeeming underlying (`src/TrancheController.sol:284`, `src/TrancheController.sol:286`).
- `depositFromTranche` pulls underlying from the registered tranche and calls main-vault `deposit` (`src/TrancheController.sol:391`, `src/TrancheController.sol:400`, `src/TrancheController.sol:401`).
- `withdrawFromTranche` calls main-vault `redeem`, computes received underlying by balance delta, and transfers received underlying to the calling tranche (`src/TrancheController.sol:413`, `src/TrancheController.sol:430`, `src/TrancheController.sol:433`, `src/TrancheController.sol:436`).
- Loss settlement may call reserve-vault `redeem` and main-vault `deposit` through `_drawReserveToMain`; `reserveDepositInProgress` is set only around that main-vault reserve deposit (`src/TrancheController.sol:525`, `src/TrancheController.sol:574`, `src/TrancheController.sol:575`, `src/TrancheController.sol:578`, `src/TrancheController.sol:582`, `src/TrancheController.sol:583`).
- Tranche strategies approve the controller in their constructor, call controller deposit/withdraw/liveAssets/realizeExcess, and call Hook post-deposit/post-withdraw hooks (`src/TrancheStrategy.sol:68`, `src/TrancheStrategy.sol:89`, `src/TrancheStrategy.sol:93`, `src/TrancheStrategy.sol:97`, `src/TrancheStrategy.sol:101`, `src/TrancheStrategy.sol:111`, `src/TrancheStrategy.sol:118`).
- Hook reads main vault/controller state for caps and delegates Yearn withdrawal-limit math to `VaultV3WithdrawLimit`, which in turn queries vault pause, balances, idle, strategy params, and strategy max redeem/conversion views (`src/Hook.sol:183`, `src/Hook.sol:196`, `src/Hook.sol:211`, `src/Hook.sol:216`, `src/libraries/VaultV3WithdrawLimit.sol:17`, `src/libraries/VaultV3WithdrawLimit.sol:22`, `src/libraries/VaultV3WithdrawLimit.sol:35`, `src/libraries/VaultV3WithdrawLimit.sol:73`).
- EmergencyAdmin calls arbitrary caller-supplied vault/strategy targets using Yearn interfaces (`src/periphery/EmergencyAdmin.sol:34`, `src/periphery/EmergencyAdmin.sol:40`, `src/periphery/EmergencyAdmin.sol:45`, `src/periphery/EmergencyAdmin.sol:51`, `src/periphery/EmergencyAdmin.sol:57`).
- Keeper calls controller `settle()` and each registered tranche's `report()` (`src/periphery/Keeper.sol:19`, `src/periphery/Keeper.sol:22`, `src/periphery/Keeper.sol:25`).
- BaseStrategy delegates unknown strategy calls to the fixed `tokenizedStrategyAddress`; TokenizedStrategy deposit/withdraw paths transfer the underlying asset and callback into strategy hooks (`lib/tokenized-strategy/src/BaseStrategy.sol:108`, `lib/tokenized-strategy/src/BaseStrategy.sol:475`, `lib/tokenized-strategy/src/BaseStrategy.sol:507`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1107`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1111`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1157`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1188`).
- Inherited permit uses `ecrecover` with domain separator including chain id and verifying contract (`lib/tokenized-strategy/src/TokenizedStrategy.sol:2293`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2307`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2331`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2346`).

## Deployment/Test Context

The deployment script reads `ASSET`, `MAIN_VAULT`, `RESERVE_VAULT`, `GOV`, `MANAGEMENT`, and `KEEPER`, then deploys `Authorizer`, `TrancheController`, `Hook`, `EmergencyAdmin`, and three tranche strategies (`script/Deploy.s.sol:24`, `script/Deploy.s.sol:38`, `script/Deploy.s.sol:39`, `script/Deploy.s.sol:40`, `script/Deploy.s.sol:41`, `script/Deploy.s.sol:47`). It registers A/B/E as A target 4.25%, 0% excess; B target 4.25%, 40% excess; E target 0%, 60% excess; B and E are locked with 14 day cooldown and 7 day window (`script/Deploy.s.sol:47`, `script/Deploy.s.sol:49`, `script/Deploy.s.sol:51`, `script/Deploy.s.sol:55`, `script/Deploy.s.sol:56`, `script/Deploy.s.sol:57`).

Deployment assumes the broadcaster is authorized for governance-gated controller calls: `setReserveVault` and `registerTranche` are called directly after deploying `Authorizer(gov, management)`, while the follow-up logs separately remind operators to set main-vault hooks, grant keeper, and give `EmergencyAdmin` Yearn emergency/max-debt roles (`script/Deploy.s.sol:38`, `script/Deploy.s.sol:45`, `script/Deploy.s.sol:55`, `script/Deploy.s.sol:84`, `script/Deploy.s.sol:88`, `script/Deploy.s.sol:90`, `script/Deploy.s.sol:91`).

The test setup deploys a mock asset, Yearn VaultV3 via `VyperDeployer`, a mock risky strategy, a mock reserve vault, and the ytranche contracts; it wires the main vault deposit/withdraw hooks to `Hook`, grants Yearn roles to `EmergencyAdmin`, sets the reserve vault from governance, and grants keeper from management (`src/test/utils/Setup.sol:70`, `src/test/utils/Setup.sol:79`, `src/test/utils/Setup.sol:88`, `src/test/utils/Setup.sol:93`, `src/test/utils/Setup.sol:107`, `src/test/utils/Setup.sol:109`, `src/test/utils/Setup.sol:113`, `src/test/utils/Setup.sol:119`, `src/test/utils/Setup.sol:123`, `src/test/utils/Setup.sol:125`).

Tests lift hook limits to max and open the main vault/tranches so core economics are not throttled by defaults (`src/test/utils/Setup.sol:143`, `src/test/utils/Setup.sol:153`, `src/test/utils/Setup.sol:181`, `src/test/utils/Setup.sol:195`). They cover deposit/redeem, redemption loss pass-through, reserve migration, controller routing, cooldown semantics, access-control handoffs/scoping, registry insertion/deprecation, and loss/profit invariants (`src/test/Tranche.t.sol:10`, `src/test/Tranche.t.sol:27`, `src/test/Tranche.t.sol:135`, `src/test/Tranche.t.sol:176`, `src/test/Cooldown.t.sol:8`, `src/test/Authorizer.t.sol:7`, `src/test/Invariants.t.sol:8`).

## Entry Point Table

State-changing external/public entry points defined in `src/` plus inherited entry points exposed by tranche strategies:

| Contract | Function | File:Line | Access | Classification |
| --- | --- | --- | --- | --- |
| TrancheController | `registerTranche(address,uint16,uint16)` | `src/TrancheController.sol:164` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `registerTrancheAt(address,uint16,uint16,uint256)` | `src/TrancheController.sol:181` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `setReserveVault(address)` | `src/TrancheController.sol:220` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `setTrancheTargetBps(address,uint16)` | `src/TrancheController.sol:234` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `setTrancheExcessShareBps(address,uint16)` | `src/TrancheController.sol:245` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `unfreeze(address)` | `src/TrancheController.sol:256` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| TrancheController | `fundReserve(uint256)` | `src/TrancheController.sol:271` | Anyone with asset allowance; requires reserve vault to be usable | Public (Unrestricted) |
| TrancheController | `withdrawReserve(uint256,address)` | `src/TrancheController.sol:284` | `isAuthorized(GOVERNANCE_ROLE)` | Role-Restricted |
| TrancheController | `depositFromTranche(uint256)` | `src/TrancheController.sol:391` | `onlyTranche` registered `msg.sender` | Contract-Only |
| TrancheController | `withdrawFromTranche(uint256)` | `src/TrancheController.sol:413` | `onlyTranche` registered `msg.sender` | Contract-Only |
| TrancheController | `realizeExcess()` | `src/TrancheController.sol:447` | `onlyTranche` registered `msg.sender` | Contract-Only |
| TrancheController | `settle()` | `src/TrancheController.sol:482` | `isAuthorized(KEEPER_ROLE)` | Role-Restricted |
| TrancheStrategy | `setHook(address)` | `src/TrancheStrategy.sol:77` | `msg.sender == GOVERNANCE` | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `deposit(uint256,address)` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:518` | Public, capped by health-check/open-list and Hook deposit caps | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `mint(uint256,address)` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:30`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:552` | Public, capped by health-check/open-list and Hook deposit caps | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `withdraw(uint256,address,address[,uint256])` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:37`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:598` | Share owner or allowance; capped by Hook and `maxLoss` | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `redeem(uint256,address,address[,uint256])` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:58`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:63`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:650` | Share owner or allowance; capped by Hook, cooldown for locked variant, and `maxLoss` | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `transfer(address,uint256)` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:87`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2017` | Share holder; locked variant blocks active cooled shares | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `transferFrom(address,address,uint256)` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:80`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:2105` | Allowance; locked variant blocks active cooled shares | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `approve(address,uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2072` | Share holder | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `permit(address,address,uint256,uint256,uint8,bytes32,bytes32)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:2293` | Valid EIP-2612 signature | Public (Unrestricted) |
| TrancheStrategy / LockedTrancheStrategy | `report()` | `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:93`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402` | Keeper or strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `tend()` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1582` | Keeper or strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `shutdownStrategy()` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1605` | Strategy management or emergency admin | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setPaused(bool)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1620` | Pause: management or emergency admin; unpause: management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `emergencyWithdraw(uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1649` | Strategy management or emergency admin, only paused/shutdown | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setPendingManagement(address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1826` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `acceptManagement()` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1837` | Pending management only | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setKeeper(address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setEmergencyAdmin(address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setPerformanceFee(uint16)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1881` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setPerformanceFeeRecipient(address)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1897` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setProfitMaxUnlockTime(uint256)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1921` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setName(string)` | `lib/tokenized-strategy/src/TokenizedStrategy.sol:1949` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setProfitLimitRatio(uint256)` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:74` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setLossLimitRatio(uint256)` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:94` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setDoHealthCheck(bool)` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:113` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setOpen(bool)` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:121` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `setAllowed(address,bool)` | `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:129` | Strategy management | Role-Restricted |
| TrancheStrategy / LockedTrancheStrategy | `initialize(...)` via fallback | `lib/tokenized-strategy/src/TokenizedStrategy.sol:462` | Public but constructor-initialized storage makes it revert after deployment | Review Required |
| TrancheStrategy / LockedTrancheStrategy | Tokenized callbacks `deployFunds/freeFunds/harvestAndReport/tendThis/shutdownWithdraw` | `lib/tokenized-strategy/src/BaseStrategy.sol:389`, `lib/tokenized-strategy/src/BaseStrategy.sol:411`, `lib/tokenized-strategy/src/BaseStrategy.sol:427`, `lib/tokenized-strategy/src/BaseStrategy.sol:444`, `lib/tokenized-strategy/src/BaseStrategy.sol:460` | `onlySelf` | Contract-Only |
| LockedTrancheStrategy | `setCooldownDuration(uint256)` | `src/LockedTrancheStrategy.sol:107` | Strategy management | Role-Restricted |
| LockedTrancheStrategy | `setWithdrawalWindow(uint256)` | `src/LockedTrancheStrategy.sol:114` | Strategy management | Role-Restricted |
| LockedTrancheStrategy | `startCooldown(uint256)` | `src/LockedTrancheStrategy.sol:156` | Any holder with enough shares; cooldown enabled | Public (Unrestricted) |
| LockedTrancheStrategy | `cancelCooldown()` | `src/LockedTrancheStrategy.sol:173` | Caller with active cooldown | Public (Unrestricted) |
| Hook | `setDepositLimit(address,uint256)` | `src/Hook.sol:118` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `setRateLimitWindow(uint256)` | `src/Hook.sol:125` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `setDepositRateLimit(address,uint128)` | `src/Hook.sol:134` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `setWithdrawRateLimit(address,uint128)` | `src/Hook.sol:143` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `setOpen(bool)` | `src/Hook.sol:156` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `setAllowed(address,bool)` | `src/Hook.sol:163` | `isAuthorized(MANAGEMENT_ROLE)` | Role-Restricted |
| Hook | `post_deposit(address,address,uint256,uint256)` | `src/Hook.sol:227` | Public; consumes `depositRateLimit[msg.sender]` | Public (Unrestricted) |
| Hook | `post_withdraw(address,address,address,uint256,uint256)` | `src/Hook.sol:249` | Public; consumes `withdrawRateLimit[msg.sender]` | Public (Unrestricted) |
| Authorizer | `grantRole(bytes32,address)` | `src/periphery/Authorizer.sol:93`, `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:145` | Role admin; custom two-step core-role logic | Role-Restricted |
| Authorizer | `revokeRole(bytes32,address)` | `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160` | Role admin | Role-Restricted |
| Authorizer | `setRoleAdmin(bytes32,bytes32)` | `src/periphery/Authorizer.sol:130` | Strict `DEFAULT_ADMIN_ROLE` | Role-Restricted |
| EmergencyAdmin | `pauseVault(address)` | `src/periphery/EmergencyAdmin.sol:34` | `isAuthorized(EMERGENCY_ROLE)` plus target Yearn permission | Role-Restricted |
| EmergencyAdmin | `shutdownVault(address)` | `src/periphery/EmergencyAdmin.sol:40` | `isAuthorized(MANAGEMENT_ROLE)` plus target Yearn permission | Role-Restricted |
| EmergencyAdmin | `shutdownStrategy(address)` | `src/periphery/EmergencyAdmin.sol:45` | `isAuthorized(MANAGEMENT_ROLE)` plus target strategy permission | Role-Restricted |
| EmergencyAdmin | `emergencyWithdraw(address,uint256)` | `src/periphery/EmergencyAdmin.sol:51` | `isAuthorized(EMERGENCY_ROLE)` plus target strategy permission | Role-Restricted |
| EmergencyAdmin | `zeroMaxDebtForStrategy(address,address)` | `src/periphery/EmergencyAdmin.sol:57` | `isAuthorized(EMERGENCY_ROLE)` plus target Yearn permission | Role-Restricted |
| Keeper | `settleAndReport()` | `src/periphery/Keeper.sol:19` | `isAuthorized(KEEPER_ROLE)` | Role-Restricted |
| TrancheFactory | `newTrancheStrategy(address,string,address,address)` | `src/TrancheFactory.sol:50` | None | Public (Unrestricted) |
| TrancheFactory | `newLockedTrancheStrategy(address,string,address,address,uint256,uint256)` | `src/TrancheFactory.sol:64` | None | Public (Unrestricted) |
| TrancheFactory | `setAddresses(address,address,address)` | `src/TrancheFactory.sol:89` | `msg.sender == management` | Role-Restricted |

Interfaces and `VaultV3WithdrawLimit` do not add deployed state-changing entry points; the library is internal/view-only in this repo (`src/libraries/VaultV3WithdrawLimit.sol:17`).

## Core Invariants

INV-1: Only registered tranche strategy addresses can mutate per-tranche accounting via controller asset-routing/report hooks.
- Relied on by: `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`.
- Evidence: `onlyTranche` checks `tranches[msg.sender].registered`; registration rejects zero/duplicate tranche addresses (`src/TrancheController.sol:86`, `src/TrancheController.sol:188`, `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`).
- Violated if: unregistered contracts can call routing hooks, or a malicious registered tranche can be configured with a mismatched asset/controller/hook and then manipulate controller accounting.

INV-2: `tranchesByPriority` is the canonical senior-to-junior order and must stay aligned with `tranches[addr].registered`.
- Relied on by: `settle`, `totalClaims`, `trancheCoverage`, `getTranchesByPriority`, `Keeper.settleAndReport`.
- Evidence: registration inserts into `tranchesByPriority`; settlement walks forward for claims/profits and reverse for losses (`src/TrancheController.sol:205`, `src/TrancheController.sol:353`, `src/TrancheController.sol:367`, `src/TrancheController.sol:488`, `src/TrancheController.sol:534`, `src/periphery/Keeper.sol:22`).
- Violated if: duplicate/missing addresses appear in priority order, insertion misorders priorities, or future removal leaves stale registered state.

INV-3: Aggregate `excessShareBps` across all registered tranches must never exceed `10_000`.
- Relied on by: profit settlement pending-excess distribution and no-overallocation of profits.
- Evidence: registration and updates enforce `_newBps + _totalExcessShareBpsExcluding(...) <= MAX_BPS`; settlement calculates each share as `excess * excessShareBps / MAX_BPS` (`src/TrancheController.sol:192`, `src/TrancheController.sol:248`, `src/TrancheController.sol:511`, `src/TrancheController.sol:608`).
- Violated if: registration/update bypasses this check, causing profit claims to exceed realized excess.

INV-4: A nonzero reserve vault must be same-asset, and the previous reserve vault must be emptied before replacement.
- Relied on by: `reserveAssets`, `_drawReserveToMain`, settlement reserve absorption.
- Evidence: `setReserveVault` checks `IERC4626(_newReserveVault).asset() == ASSET` and requires old `balanceOf(controller) == 0`; reserve migration tests assert the old vault must be swept first (`src/TrancheController.sol:220`, `src/TrancheController.sol:222`, `src/TrancheController.sol:224`, `src/test/Tranche.t.sol:135`, `src/test/Tranche.t.sol:143`).
- Violated if: a mismatched or asynchronous reserve vault is accepted, or old reserve shares become stranded.

INV-5: Deposit principal is accrued into the tranche baseline before new principal is added, and the same amount is routed to the main vault.
- Relied on by: tranche NAV, settlement PnL, deposit/mint share accounting.
- Evidence: `depositFromTranche` accrues, increments `baselineAssets` by `_amount`, pulls `_amount`, then deposits `_amount` into the main vault; tests assert A/B deposits flow through the main vault (`src/TrancheController.sol:391`, `src/TrancheController.sol:396`, `src/TrancheController.sol:397`, `src/TrancheController.sol:400`, `src/TrancheController.sol:401`, `src/test/Tranche.t.sol:176`, `src/test/Tranche.t.sol:183`).
- Violated if: baseline and actual vault assets diverge because transfer, allowance, fee-on-transfer, or vault deposit behavior does not match `_amount`.

INV-6: Pending excess is excluded from live NAV until `report()` realizes it.
- Relied on by: profit unlocking through Yearn tokenized-strategy, deposit/withdraw previews, no instant PPS jump.
- Evidence: `liveAssets` uses `_liveAssetsView`, while `totalClaims` and `trancheCoverage` add `pendingExcess`; `realizeExcess` moves all pending to baseline and clears it; tests assert pending stays out of live NAV until reports (`src/TrancheController.sol:316`, `src/TrancheController.sol:352`, `src/TrancheController.sol:447`, `src/TrancheController.sol:451`, `src/TrancheController.sol:454`, `src/TrancheController.sol:455`, `src/test/Invariants.t.sol:164`, `src/test/Invariants.t.sol:178`).
- Violated if: pending excess affects share pricing before report, is realized more than once, or is omitted from settlement loss claims.

INV-7: Withdrawals debit the tranche baseline by the requested claim amount capped to baseline, but transfer only what the main vault actually returns; reserve is not a redemption source.
- Relied on by: redeemer-borne loss behavior and reserve-as-settlement-backstop semantics.
- Evidence: `withdrawFromTranche` caps `_amount` to `baselineAssets`, subtracts it, redeems from main vault, and transfers received balance delta; comments state the reserve is settlement-only; tests assert redemption loss passes to the user and reserve is untouched (`src/TrancheController.sol:413`, `src/TrancheController.sol:421`, `src/TrancheController.sol:426`, `src/TrancheController.sol:430`, `src/TrancheController.sol:433`, `src/TrancheController.sol:436`, `src/test/Tranche.t.sol:24`, `src/test/Tranche.t.sol:47`).
- Violated if: redemption can draw reserve, under-debits baseline, or transfers more than received.

INV-8: Settlement PnL compares main-vault NAV against total claims after accruing all tranches; reserve is separate from main-vault NAV except during loss draw.
- Relied on by: profit/loss waterfall and reserve accounting.
- Evidence: settlement accrues and totals `baselineAssets + pendingExcess`, then computes `pnl = vaultAssets() - totalClaim`; reserve separate invariant test asserts reserve and risky vault accounting do not mix (`src/TrancheController.sol:482`, `src/TrancheController.sol:488`, `src/TrancheController.sol:491`, `src/TrancheController.sol:495`, `src/test/Invariants.t.sol:21`).
- Violated if: deposits/withdrawals are misclassified as PnL, reserve assets are counted as vault profit, or direct main-vault deposits to non-controller receivers affect controller NAV.

INV-9: Profit settlement adds excess to `pendingExcess` by each tranche's `excessShareBps`; any unallocated remainder stays in the main vault and can surface in later settlements.
- Relied on by: excess promote economics and no instant NAV change.
- Evidence: profit path loops all tranches, unfreezes frozen ones, and adds `(excess * tranche.excessShareBps) / MAX_BPS` to pending; comments state remainder stays in main vault; tests assert E captures configured promote and double-settle does not double count (`src/TrancheController.sol:497`, `src/TrancheController.sol:505`, `src/TrancheController.sol:511`, `src/TrancheController.sol:513`, `src/TrancheController.sol:517`, `src/test/Invariants.t.sol:149`, `src/test/Invariants.t.sol:184`).
- Violated if: pending is distributed from total backing instead of surplus, double-counted across settlements, or unallocated excess becomes withdrawable by the wrong party.

INV-10: Loss settlement draws reserve first, then absorbs losses junior-to-senior, and within each tranche consumes pending excess before baseline.
- Relied on by: waterfall seniority and reserve backstop.
- Evidence: loss path computes `fromReserve`, draws reserve to main, then reverse-loops tranches; per tranche it subtracts pending then baseline; tests cover reserve-before-tranche, senior-first coverage, and pending-before-baseline (`src/TrancheController.sol:519`, `src/TrancheController.sol:525`, `src/TrancheController.sol:527`, `src/TrancheController.sol:534`, `src/TrancheController.sol:540`, `src/TrancheController.sol:546`, `src/test/Invariants.t.sol:86`, `src/test/Invariants.t.sol:199`, `src/test/Invariants.t.sol:226`).
- Violated if: losses skip reserve, hit senior tranches early, hit baseline before pending, or leave unaccounted residual loss in a way later claims ignore.

INV-11: Any tranche that absorbs loss is frozen; only management `unfreeze` or strictly profitable settlement should resume accrual.
- Relied on by: post-loss target accrual behavior and loss recovery.
- Evidence: loss absorption sets `frozen = true`; `_liveAssetsView` returns baseline without accrual when frozen; profit path clears frozen flags; `unfreeze` clears flag and resets checkpoint; tests assert loss freezes and profitable settle unfreezes (`src/TrancheController.sol:552`, `src/TrancheController.sol:555`, `src/TrancheController.sol:593`, `src/TrancheController.sol:594`, `src/TrancheController.sol:505`, `src/TrancheController.sol:256`, `src/test/Invariants.t.sol:271`).
- Violated if: frozen tranches accrue target during deficit, unfreeze on break-even settlement, or remain frozen after intended profitable recovery.

INV-12: Hook deposit availability is the min of aggregate ceiling and rate-limit headroom for both the tranche and the main vault.
- Relied on by: `TrancheStrategy.availableDepositLimit`, main-vault `available_deposit_limit`, and rate-limit enforcement.
- Evidence: tranche `depositCap` returns min(tranche deposit limit, main-vault deposit limit); `_vaultDepositLimit` is min(rate-limit headroom, aggregate deposit-limit headroom); strategy min's inherited health-check gate with `hook.depositCap` (`src/Hook.sol:176`, `src/Hook.sol:180`, `src/Hook.sol:298`, `src/Hook.sol:300`, `src/Hook.sol:301`, `src/TrancheStrategy.sol:136`, `src/TrancheStrategy.sol:138`).
- Violated if: tranche deposits can exceed main-vault capacity, aggregate limits count stale assets, or post-deposit consumption does not match pre-deposit availability.

INV-13: Hook withdrawal availability is not allowlist-gated, but must be bounded by rate-limit headroom and main-vault deliverable liquidity.
- Relied on by: tranche redemptions, main-vault direct withdrawals, and no redemption from reserve.
- Evidence: tranche `withdrawCap` returns min(tranche withdraw bucket, controller vault max withdraw); main-vault hook returns min(main-vault bucket, VaultV3 queue-aware max); README states withdrawals are not blocked just because a tranche is undercovered (`src/Hook.sol:183`, `src/Hook.sol:189`, `src/Hook.sol:211`, `src/Hook.sol:216`, `README.md:102`).
- Violated if: allowlist gates exits, caps exceed vault liquidity, or loss-free deliverable math diverges from Yearn Vault V3 queue behavior.

INV-14: Reserve-draw deposits into the main vault must bypass main-vault deposit gating/rate limits only during the controller's reserve deposit window.
- Relied on by: loss settlement when main-vault deposit caps would otherwise block reserve support.
- Evidence: `_drawReserveToMain` sets `reserveDepositInProgress = true` only around `VAULT.deposit`; Hook `available_deposit_limit` returns max only for `_receiver == controller` while that flag is true; `post_deposit` skips consumption only for vault-caller/controller-sender/controller-receiver while flag is true (`src/TrancheController.sol:582`, `src/TrancheController.sol:583`, `src/TrancheController.sol:584`, `src/Hook.sol:196`, `src/Hook.sol:198`, `src/Hook.sol:235`, `src/Hook.sol:237`).
- Violated if: normal deposits can spoof reserve bypass, or reserve settlement is blocked by configured caps.

INV-15: Locked tranche withdrawals require an active cooldown, maturity, and non-expired window unless cooldown is disabled or the strategy is shutdown.
- Relied on by: locked tranche liquidity timing and holder transfer rules.
- Evidence: `availableWithdrawLimit` returns base limit if cooldown disabled or shutdown; otherwise requires shares > 0, `block.timestamp >= cooldownEnd`, and `block.timestamp <= windowEnd`; tests cover pre-cooldown block, stale window block, and partial cooled redeem (`src/LockedTrancheStrategy.sol:130`, `src/LockedTrancheStrategy.sol:133`, `src/LockedTrancheStrategy.sol:137`, `src/LockedTrancheStrategy.sol:140`, `src/LockedTrancheStrategy.sol:142`, `src/test/Tranche.t.sol:79`, `src/test/Cooldown.t.sol:29`, `src/test/Cooldown.t.sol:76`).
- Violated if: users can redeem uncooldowned shares, expired records remain valid, or shutdown semantics unexpectedly retain cooldown gates.

INV-16: A user's cooled shares remain economically active but non-transferable beyond the non-cooled share balance; withdrawal burns reduce or clear the cooled bucket.
- Relied on by: cooldown fairness and no transfer-then-redeem bypass.
- Evidence: cooldown does not change controller live assets; `_preTransferHook` computes non-cooldown shares and reverts transfers above that amount; `_postWithdrawHook` deletes or decrements cooldown shares by burned shares; tests cover economic activity, transfer block, and cancellation (`src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:206`, `src/LockedTrancheStrategy.sol:209`, `src/LockedTrancheStrategy.sol:214`, `src/LockedTrancheStrategy.sol:228`, `src/LockedTrancheStrategy.sol:231`, `src/test/Invariants.t.sol:103`, `src/test/Cooldown.t.sol:18`, `src/test/Cooldown.t.sol:44`).
- Violated if: cooled shares can be transferred and redeemed by a recipient, or withdrawal leaves stale cooled shares that block/enable future exits incorrectly.

INV-17: TokenizedStrategy public user flows are protected by reentrancy guard, pause/shutdown checks, max deposit/withdraw limits, and share/asset rounding nonzero checks.
- Relied on by: all inherited ERC-4626 flows in `TrancheStrategy` and `LockedTrancheStrategy`.
- Evidence: deposit/mint/withdraw/redeem use `whenNotPaused nonReentrant`, check max limits, and require nonzero shares/assets; internal deposit transfers before minting and callbacks to `deployFunds`; internal withdraw spends allowance, calls `freeFunds`, handles loss, burns, then transfers assets (`lib/tokenized-strategy/src/TokenizedStrategy.sol:518`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:531`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:537`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:598`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:608`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:660`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1107`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1133`).
- Violated if: hooks or callbacks create cross-function reentrancy, max-limit views disagree with state-changing checks, or fee-on-transfer tokens make transferred assets differ from requested assets.

INV-18: Governance/default-admin handoffs remain single-holder and cannot be bypassed by direct grants or renounces.
- Relied on by: global access-control safety and role recovery.
- Evidence: core role grants route through `_grantTwoStepRole`, pending/live core roles are single-holder, core admin updates are locked, renounce always reverts, and tests cover handoffs and no direct grant/renounce (`src/periphery/Authorizer.sol:93`, `src/periphery/Authorizer.sol:114`, `src/periphery/Authorizer.sol:125`, `src/periphery/Authorizer.sol:130`, `src/periphery/Authorizer.sol:142`, `src/test/Authorizer.t.sol:14`, `src/test/Authorizer.t.sol:124`, `src/test/Authorizer.t.sol:136`).
- Violated if: role-admin updates rewrite core handoff roles, pending-role overwrite bricks claim, or governance/default-admin becomes zero/multi-holder.

## Agent Selection Recommendation

Recommended specialist lanes for the next clean-room pass:

1. SWC Registry: always run baseline checks, including delegatecall fallback, public hooks, and Solidity 0.8 assumptions.
2. State Machine & Access Control: highest priority because controller settlement/freeze states, Authorizer core handoffs, Yearn strategy lifecycle, and EmergencyAdmin pass-throughs interact across contracts.
3. Reentrancy & External Calls: controller calls ERC20, ERC4626 reserve, Yearn vault, hook callbacks, and strategy fallback delegatecalls; ERC777/fee-on-transfer/cross-function cases need tracing.
4. ERC20 / ERC4626 Edge Cases: the asset/reserve/main vault are external and the code assumes same-asset ERC4626 behavior, SafeERC20 semantics, and asset amount equality through deposits.
5. Economic / Game Theory: settlement allocation, target accrual, pending excess, reserve absorption, and loss pass-through have multi-party incentives.
6. Flash Loan / DeFi Composability: user-facing ERC4626 deposit/redeem, direct main-vault deposits, Yearn vault accounting, and settlement timing are composable.
7. DoS / Griefing: rate limits default zero, public Hook post hooks consume caller buckets, EmergencyAdmin can halt targets, reserve migration can be blocked by non-empty old reserve, and liquidity caps can lock exits.
8. Signatures: focused lane for inherited EIP-2612 `permit`, domain separator, nonce, and signature malleability assumptions.

Conditional/skip: L2-specific only after a target chain is known; Backend only with an explicit backend path; Privacy appears lower priority unless deployment/ops requirements treat tranche positions or role identities as sensitive.
