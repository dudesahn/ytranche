# Attack Surface

Scope: local source only. Network, chain, MCP, curl/wget, and production contract inspection were unavailable, so every external protocol/token behavior below is marked production behavior UNVERIFIED where it depends on deployed code or live configuration.

## External Dependencies

### Underlying ASSET
- Identity: `IERC20 public immutable ASSET`, the shared system underlying asset used by controller, tranches, Yearn vault, and reserve vault; token type is ERC20-like via OpenZeppelin `IERC20`/`SafeERC20` (`src/TrancheController.sol:4-6`, `src/TrancheController.sol:103-115`, `src/TrancheStrategy.sol:4-5`).
- Interaction points: controller approves main Yearn vault once (`src/TrancheController.sol:148-150`); `fundReserve` pulls underlying from arbitrary funder and deposits into reserve vault (`src/TrancheController.sol:270-277`); tranche deposits transfer underlying from tranche to controller and then into Yearn vault (`src/TrancheController.sol:391-402`); withdrawals measure underlying received after Yearn `redeem` and transfer it back to tranche (`src/TrancheController.sol:413-437`); reserve draw measures underlying received after reserve `redeem` and deposits into Yearn vault (`src/TrancheController.sol:574-584`); tranche constructor gives controller max allowance (`src/TrancheStrategy.sol:68-69`).
- Token nature: ERC20, transferable to protocol contracts unsolicited if token permits normal direct transfers.
- Return-value tokens: none from ERC20 transfer functions used here; balances are observed via `balanceOf`.
- Side effects: fee-on-transfer, rebasing, callback-like ERC777 behavior, non-standard return behavior, or malicious balance semantics would affect measured `received` and accounting; production behavior UNVERIFIED.
- State coupling: `ASSET.balanceOf(address(this))` delta determines received assets after vault/reserve redeems (`src/TrancheController.sol:432-436`, `src/TrancheController.sol:577-584`); unsolicited underlying in controller can inflate measured `received` if present before/around external redeem paths. [ELEVATE:BRANCH_ASYMMETRY] Withdrawal and reserve-draw branches debit state before measuring external-token/vault returned assets (`src/TrancheController.sol:426-436`, `src/TrancheController.sol:525-529`, `src/TrancheController.sol:574-584`).

### Yearn V3 Main Vault
- Identity: `IVault public immutable VAULT`, a Yearn V3 multi-strategy vault imported from `@yearn-vaults/interfaces/IVault.sol` (`src/TrancheController.sol:8`, `src/TrancheController.sol:106-107`, `src/Hook.sol:4`, `src/Hook.sol:63-67`). [ELEVATE:FORK_ANCESTRY:Yearn] Protocol relies on Yearn V3 vault and tokenized-strategy surfaces.
- Interaction points: controller deposits tranche assets into Yearn (`src/TrancheController.sol:391-402`), computes NAV from `convertToAssets(balanceOf(controller))` (`src/TrancheController.sol:328-336`), redeems vault shares during tranche withdrawals (`src/TrancheController.sol:430-434`), and deposits reserve draws into Yearn (`src/TrancheController.sol:581-584`). Hook mirrors vault deposit/withdraw limits (`src/Hook.sol:176-189`, `src/Hook.sol:196-219`) and reads `IVault(_target).totalAssets()` in deposit-limit accounting (`src/Hook.sol:298-302`). EmergencyAdmin can pause/shutdown/update max debt on vaults (`src/periphery/EmergencyAdmin.sol:34-59`).
- Token nature: Yearn vault share token, ERC4626-like/share-bearing, transferable to controller unsolicited if vault shares are ERC20 transferable.
- Return-value tokens: `VAULT.deposit` returns vault shares to controller (`src/TrancheController.sol:401`, `src/TrancheController.sol:583`); `VAULT.redeem` returns underlying assets to controller (`src/TrancheController.sol:433`).
- Side effects: Yearn reports, strategy queue, pause state, strategy `maxRedeem`, unrealized loss, and hooks can change `maxRedeem`, `convertToAssets`, `totalIdle`, and available withdrawal. Production behavior UNVERIFIED.
- State coupling: `vaultAssets()` drives settlement PnL (`src/TrancheController.sol:494-495`), `backingAssets()` and `trancheCoverage()` (`src/TrancheController.sol:344-380`), hook withdrawal caps (`src/Hook.sol:183-189`), and direct main-vault ingress limits (`src/Hook.sol:196-219`). Unsolicited Yearn shares sent to controller directly increase `VAULT.balanceOf(address(this))`, changing `vaultAssets`, PnL, coverage, and settlement.

### Yearn V3 Strategy Queue / Tokenized Strategies
- Identity: Yearn strategies implementing `IStrategy` from `@tokenized-strategy/interfaces/IStrategy.sol`, used through `VaultV3WithdrawLimit` and emergency admin (`src/libraries/VaultV3WithdrawLimit.sol:4-5`, `src/periphery/EmergencyAdmin.sol:4-6`). [ELEVATE:FORK_ANCESTRY:Yearn] Withdraw-limit mirroring depends on Yearn internal queue math.
- Interaction points: `VaultV3WithdrawLimit.maxWithdraw` reads vault pause, owner shares, total idle, strategy params, strategy `maxRedeem`, `convertToAssets`, and `balanceOf(vault)` (`src/libraries/VaultV3WithdrawLimit.sol:17-75`, `src/libraries/VaultV3WithdrawLimit.sol:77-98`). Hook exposes this mirror via `available_withdraw_limit` (`src/Hook.sol:211-219`). EmergencyAdmin calls `shutdownStrategy` and `emergencyWithdraw` (`src/periphery/EmergencyAdmin.sol:45-53`).
- Token nature: strategy shares/receipt tokens held by Yearn vault, not directly by this protocol in normal flow.
- Return-value tokens: no direct token receipt by this protocol through mirror reads; emergency withdraw effects occur on the external strategy/vault.
- Side effects: mirror function is view, but production behavior depends on external Yearn strategy accounting, withdrawal limits, unrealized losses, and queue resolution; UNVERIFIED.
- State coupling: hook withdrawal cap and tranche redemptions are gated by this mirrored limit; mismatch against actual Yearn withdraw path can block valid exits or allow over-advertised liquidity.

### Reserve ERC4626 Vault
- Identity: optional `IERC4626 public reserveVault`; interface may be any same-asset ERC4626 reserve such as sUSDS/yvUSDC per comments (`src/TrancheController.sol:6`, `src/TrancheController.sol:113-115`, `src/TrancheController.sol:216-229`).
- Interaction points: governance sets/clears vault and checks `asset()` plus old `balanceOf(controller) == 0` (`src/TrancheController.sol:220-229`); anyone funds reserve with underlying then `deposit`s into reserve vault (`src/TrancheController.sol:270-277`); governance transfers reserve shares to a receiver with `withdrawReserve` (`src/TrancheController.sol:280-288`); controller reads `convertToAssets(balanceOf(controller))` (`src/TrancheController.sol:338-342`); settlement draws via `maxRedeem`, `previewWithdraw`, `redeem`, then deposits received assets into Yearn (`src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-584`).
- Token nature: ERC4626 share token plus underlying asset. Share token can likely be transferred unsolicited to controller if ERC20 transfer is enabled; production behavior UNVERIFIED.
- Return-value tokens: `deposit` returns reserve shares to controller; `redeem` returns underlying to controller; `withdrawReserve` transfers reserve shares to receiver.
- Side effects: reserve PPS/yield/loss, withdrawal fees, caps, pauses, async behavior, or nonstandard ERC4626 behavior affect `reserveAssets`, loss absorption, and reserve migration. Production behavior UNVERIFIED. The local interface comment says same-asset, low-risk, synchronously redeemable reserve only (`src/interfaces/IReserveVault.sol:4-13`), but controller types it as generic `IERC4626`.
- State coupling: `reserveAssets()` feeds `backingAssets`, `trancheCoverage`, and loss absorption before tranches (`src/TrancheController.sol:338-347`, `src/TrancheController.sol:523-529`). [ELEVATE] Generic ERC4626 reserve behavior is a critical external precondition because reserve shares and direct donations change first-loss capacity and settlement outcomes.

### Hook Contract
- Identity: protocol hook implementing `IHook`, also wired as Yearn V3 main vault deposit/withdraw hook (`src/Hook.sol:15-18`, `src/interfaces/IHook.sol:4-31`).
- Interaction points: tranche strategy calls `hook.post_deposit` and `hook.post_withdraw` after Yearn TokenizedStrategy flows (`src/TrancheStrategy.sol:109-124`); strategies query `depositCap`/`withdrawCap` for available limits (`src/TrancheStrategy.sol:136-158`, `src/LockedTrancheStrategy.sol:130-145`); Yearn main vault calls `available_deposit_limit`, `available_withdraw_limit`, `post_deposit`, `post_withdraw` (`src/Hook.sol:196-259`).
- Token nature: no token custody; policy state only.
- Return-value tokens: none.
- Side effects: `_consume` mutates rolling buckets keyed by `msg.sender` (`src/Hook.sol:222-244`, `src/Hook.sol:246-259`, `src/Hook.sol:276-285`). [ELEVATE] Hook bucket keying is caller-sensitive; malicious or miswired callers only consume their own bucket, but configured limits for `address(VAULT)` vs tranche addresses must match Yearn/tranche call paths.
- State coupling: rate-limit buckets, aggregate deposit limits, open/allow-list, and Yearn mirrored withdraw limits directly gate deposits and redemptions.

### Yearn TokenizedStrategy / BaseHealthCheck Surface
- Identity: inherited Yearn/tokenized strategy framework via `BaseHooks`, `BaseHealthCheck`, and `TokenizedStrategyLib` (`src/TrancheStrategy.sol:8`, `src/LockedTrancheStrategy.sol:5`).
- Interaction points: strategy hooks `_deployFunds`, `_freeFunds`, `_harvestAndReport`, `_postDepositHook`, `_postWithdrawHook`, `availableDepositLimit`, and `availableWithdrawLimit` integrate controller/hook behavior (`src/TrancheStrategy.sol:89-158`). Locked strategy reads `TokenizedStrategy.balanceOf`, `convertToAssets`, and `isShutdown` (`src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-169`, `src/LockedTrancheStrategy.sol:213-232`).
- Token nature: tranche strategy shares, ERC20-like shares for A/B/E tranches; transferable except locked cooldown shares are blocked by `_preTransferHook`.
- Return-value tokens: deposits/mints return tranche shares through inherited Yearn TokenizedStrategy; direct return paths are inherited external functions not shown in local source.
- Side effects: report locks profit, fees, shutdown/pause, management setters, BaseHealthCheck open/allowed state, and inherited events exist in dependencies; production/inherited behavior UNVERIFIED.
- State coupling: tranche `totalAssets` is controller `liveAssets`, report realizes pending excess, cooldown availability uses tranche share balances. [ELEVATE:SINGLE_ENTRY] `cooldowns[address]` stores one overwriteable record per user (`src/LockedTrancheStrategy.sol:65-75`, `src/LockedTrancheStrategy.sol:152-169`).

### Authorizer / OpenZeppelin AccessControl
- Identity: shared `Authorizer` built on OpenZeppelin `AccessControlEnumerable` (`src/periphery/Authorizer.sol:4-9`, `src/periphery/Authorizer.sol:48-73`) and consumed by `Authorized` (`src/periphery/Authorized.sol:18-37`).
- Interaction points: protocol config gates use `isAuthorized`/`hasRole`; governance is superuser for `isAuthorized` (`src/periphery/Authorized.sol:27-36`, `src/periphery/Authorizer.sol:75-89`). Role grants/revokes/admin changes use OZ AccessControl event semantics (`src/periphery/Authorizer.sol:91-138`).
- Token nature: none.
- Return-value tokens: none.
- Side effects: role admin changes can alter all future permission boundaries; governance satisfies any `isAuthorized` role. Production deploy role membership UNVERIFIED.
- State coupling: controls controller governance setters, hook management setters, emergency admin halt powers, keeper settlement, and factory management updates.

### Emergency Admin Targets
- Identity: external Yearn vaults/strategies addressed dynamically by emergency functions (`src/periphery/EmergencyAdmin.sol:31-59`).
- Interaction points: `pauseVault`, `shutdownVault`, `shutdownStrategy`, `emergencyWithdraw`, and `zeroMaxDebtForStrategy` call arbitrary supplied targets if caller is authorized.
- Token nature: external vault/strategy shares/assets may move due to target-specific emergency behavior.
- Return-value tokens: none directly.
- Side effects: pauses/shutdowns/debt updates/emergency withdrawals on Yearn vaults and strategies. Production permissions and target conformance UNVERIFIED.
- State coupling: affects availability of deposits/withdrawals, Yearn vault max withdraw, and strategy liquidity feeding tranche redemptions.

## Token Flow Matrix

| Token | Type | Entry Functions | State Tracking | Accounting Queries Affected? | Unsolicited Transfer? | Side-Effect? | Return-Value? |
|---|---|---|---|---|---|---|---|
| ASSET underlying | ERC20 underlying | `fundReserve`, `depositFromTranche`, `withdrawFromTranche`, `_drawReserveToMain`, inherited tranche deposit/withdraw paths | Controller/tranche allowances; balance deltas in controller; tranche baseline assets; reserve deposits | `withdrawFromTranche` received delta, `_drawReserveToMain` received delta, reserve funding, Yearn/reserve deposits; indirectly `vaultAssets`, `reserveAssets`, `backingAssets`, `totalClaims`, `trancheCoverage`, `liveAssets` | YES, direct ERC20 transfer to controller/tranches/vaults if token allows | UNKNOWN, token behavior production UNVERIFIED | NO for transfer calls; YES as asset returned by vault/reserve redemptions |
| Yearn main vault shares | ERC20/ERC4626-like Yearn V3 vault shares | `VAULT.deposit`, `VAULT.redeem`, direct main-vault user deposits via Yearn, emergency admin calls | `VAULT.balanceOf(controller)`, `VAULT.convertToAssets`, `VAULT.maxRedeem`, `VAULT.totalAssets`, `totalIdle`, strategy queue | `vaultAssets`, `vaultMaxWithdraw`, `backingAssets`, `totalClaims` PnL via `settle`, `trancheCoverage`, Hook `depositCap`, Hook `withdrawCap`, Hook `available_withdraw_limit` | YES, if Yearn vault shares are transferable to controller | YES/UNKNOWN, Yearn reports/hooks/queue/pause/fees production UNVERIFIED | YES, `deposit` returns shares; `redeem` returns ASSET |
| Reserve vault shares | ERC4626 share token | `fundReserve`, `withdrawReserve`, `_drawReserveToMain`, direct share transfers | `reserveVault.balanceOf(controller)`, `convertToAssets`, `maxRedeem`, `previewWithdraw` | `reserveAssets`, `backingAssets`, `trancheCoverage`, loss waterfall in `settle`, reserve migration precondition | YES, if reserve shares are transferable to controller | YES/UNKNOWN, ERC4626 PPS/caps/fees/pauses production UNVERIFIED | YES, `deposit` returns reserve shares; `redeem` returns ASSET |
| Tranche A/B/E shares | Yearn TokenizedStrategy ERC20 shares | Inherited deposit/mint/withdraw/redeem/transfer; `startCooldown`; `cancelCooldown`; `_preTransferHook` | TokenizedStrategy share balances, cooldowns, controller tranche mapping, pendingExcess/baseline | `availableWithdrawLimit`, `liveAssets`, inherited `totalAssets`, `convertToAssets`, cooldown status, `report` PnL locking | YES, normal share transfers to users/contracts unless cooldown blocks sender's locked shares | YES/UNKNOWN, inherited Yearn strategy behavior production UNVERIFIED | YES, deposits/mints return shares; withdrawals/redeems return ASSET |
| Yearn strategy shares held by main vault | Strategy receipt/share token | Yearn vault strategy queue, `VaultV3WithdrawLimit.maxWithdraw`, emergency admin target calls | External Yearn vault `strategies`, strategy `balanceOf(vault)`, `convertToAssets`, `maxRedeem` | Hook `available_withdraw_limit`, Hook `withdrawCap` through controller `vaultMaxWithdraw`, tranche redemption availability | UNKNOWN, depends on strategy share token behavior | YES/UNKNOWN, strategy accounting/limits production UNVERIFIED | NO direct return to this protocol in local code |

## Elevated Follow-Up Signals

- [ELEVATE:FORK_ANCESTRY:Yearn] Main vault, strategy framework, strategy queue, and withdraw-limit mirror rely on Yearn V3 behavior and must be checked against known Yearn classes.
- [ELEVATE:SINGLE_ENTRY] `LockedTrancheStrategy.cooldowns` stores exactly one record per user and `startCooldown` overwrites any prior record (`src/LockedTrancheStrategy.sol:65-75`, `src/LockedTrancheStrategy.sol:152-169`).
- [ELEVATE:BRANCH_ASYMMETRY] Settlement profit and loss paths have materially different state updates and event coverage; profit can unfreeze silently without `TrancheFrozenSet(false)` inside `settle`, while loss emits freeze/loss events (`src/TrancheController.sol:497-562`).
- [ELEVATE] Hook bucket keying by `msg.sender` is central to rate-limit correctness and must be validated for Yearn main-vault hooks versus tranche strategy post-hooks (`src/Hook.sol:222-259`).
- [ELEVATE] Generic ERC4626 reserve behavior is an external precondition despite comments requiring same-asset, synchronous, low-risk reserves (`src/interfaces/IReserveVault.sol:4-13`, `src/TrancheController.sol:220-229`).
