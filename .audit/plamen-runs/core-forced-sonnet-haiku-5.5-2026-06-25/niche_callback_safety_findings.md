# Callback Receiver Safety Niche Review

Agent: Callback Receiver Safety (Phase 4b)  
Mode: core  
Network/MCP: unavailable; direct source analysis only  
Finding prefix: CBS

## Executive Result

No new live callback receiver safety finding was identified.

The protocol does not implement ERC721, ERC1155, ERC777, ERC1363, ERC3156, Aave flash-loan, `receive()`, or `fallback()` callback handlers in in-scope code. The relevant callback-like surfaces are the custom Yearn/tranche `Hook` methods:

- `Hook.available_deposit_limit(address)` at `src/Hook.sol:196`
- `Hook.available_withdraw_limit(address,uint256,address[])` at `src/Hook.sol:211`
- `Hook.post_deposit(address,address,uint256,uint256)` at `src/Hook.sol:227`
- `Hook.post_withdraw(address,address,address,uint256,uint256)` at `src/Hook.sol:249`

The already-inventoried issue where third parties can deposit main-vault shares to `receiver = controller` and affect accounting is covered by `INV-004` (`src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-346`). I did not duplicate it as a CBS finding.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|---------------------|---------|----------|-------------------|--------------------|
| None | N/A | No new callback receiver safety issue beyond existing inventory | SAFE | Informational | N/A | N/A |

## CHECK 1: Callback Handler Access Control

### Enumerated Callback Handlers

| # | Handler | Contract | Standard | Who Can Trigger | Permissionless? | State Modified |
|---|---------|----------|----------|-----------------|-----------------|----------------|
| 1 | `available_deposit_limit(address)` | `Hook` | Yearn V3 deposit hook limit | Anyone can call directly; Yearn vault calls during deposits | Direct call yes; state-changing path no | None, view only |
| 2 | `available_withdraw_limit(address,uint256,address[])` | `Hook` | Yearn V3 withdraw hook limit | Anyone can call directly; Yearn vault calls during withdrawals | Direct call yes; state-changing path no | None, view only |
| 3 | `post_deposit(address,address,uint256,uint256)` | `Hook` | Yearn V3 post-deposit hook and reused by tranche post-deposit hook | Anyone can call directly; Yearn vault and tranche strategies call in real flows | Yes | `depositRateLimit[msg.sender].windowStart`, `depositRateLimit[msg.sender].used` |
| 4 | `post_withdraw(address,address,address,uint256,uint256)` | `Hook` | Yearn V3 post-withdraw hook and reused by tranche post-withdraw hook | Anyone can call directly; Yearn vault and tranche strategies call in real flows | Yes | `withdrawRateLimit[msg.sender].windowStart`, `withdrawRateLimit[msg.sender].used` |
| 5 | `_postDepositHook(uint256,uint256,address)` | `TrancheStrategy` | Yearn TokenizedStrategy internal hook | Only through tranche `deposit`/`mint` wrapper | Public entry is permissionless subject to tranche health checks | No local storage write; calls `hook.post_deposit` |
| 6 | `_postWithdrawHook(uint256,uint256,address,address,uint256)` | `TrancheStrategy` | Yearn TokenizedStrategy internal hook | Only through tranche `withdraw`/`redeem` wrapper | Public entry is permissionless subject to owner/share rules | No local storage write; calls `hook.post_withdraw` |
| 7 | `_postWithdrawHook(uint256,uint256,address,address,uint256)` | `LockedTrancheStrategy` | Yearn TokenizedStrategy internal hook | Only through locked tranche `withdraw`/`redeem` wrapper | Public entry is permissionless subject to owner/share/cooldown rules | Deletes or decrements `cooldowns[owner].shares` |

### Processing

1. `Hook.available_deposit_limit` - DONE. View-only. It permits `receiver == CONTROLLER` to support controller-routed deposits and reserve deposits (`src/Hook.sol:196-208`). The receiver bypass is relevant to accounting, but it is already captured as `INV-004`. No callback handler state inflation occurs.
2. `Hook.available_withdraw_limit` - DONE. View-only. It calls `VaultV3WithdrawLimit.maxWithdraw`, which iterates the supplied strategy queue (`src/Hook.sol:211-219`, `src/libraries/VaultV3WithdrawLimit.sol:17-70`). This can be expensive for a large array in a direct view call, but it does not persist state and the library comments state the vault resolves the withdrawal queue before calling the hook (`src/libraries/VaultV3WithdrawLimit.sol:11-12`).
3. `Hook.post_deposit` - DONE. Permissionless direct callers can only consume `depositRateLimit[msg.sender]` (`src/Hook.sol:222-244`, `src/Hook.sol:276-285`). They cannot fill the main vault bucket unless `msg.sender == VAULT`, and cannot fill a tranche bucket unless the tranche contract itself calls. Crafted `_sender`, `_receiver`, `_assets`, or `_shares` data affects only the caller's own bucket, except for the reserve bypass branch, which additionally requires `msg.sender == VAULT`, `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and `CONTROLLER.reserveDepositInProgress()` (`src/Hook.sol:235-240`).
4. `Hook.post_withdraw` - DONE. Same self-keyed property as deposits. Permissionless direct callers consume only `withdrawRateLimit[msg.sender]` (`src/Hook.sol:246-259`). No third-party bucket or tranche/controller accounting state is reachable.
5. `TrancheStrategy._postDepositHook` - DONE. This runs after the BaseHooks deposit delegatecall (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19-27`) and forwards metering to the configured hook (`src/TrancheStrategy.sol:111-112`). A hook revert rolls back the entire deposit transaction, including the earlier mint/deploy path, so no selective persistent state remains.
6. `TrancheStrategy._postWithdrawHook` - DONE. This runs after the BaseHooks withdraw/redeem delegatecall (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41-55`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:63-77`) and forwards metering to the configured hook (`src/TrancheStrategy.sol:118-123`). A hook revert rolls back the burn/free-funds path.
7. `LockedTrancheStrategy._postWithdrawHook` - DONE. It first consumes the normal hook bucket, then deletes or decrements the owner's cooldown record (`src/LockedTrancheStrategy.sol:196-210`). The owner is supplied by the TokenizedStrategy withdrawal path and must have shares/allowance; the cooldown was created by that user via `startCooldown` after a balance check (`src/LockedTrancheStrategy.sol:156-169`). No permissionless third party can inflate another owner's cooldown collection.

### Modified-State Reader Trace

| Handler | State Variable | Reader Functions | Impact at 1 Call | Impact at 1000 Calls | Impact with Crafted Data |
|---------|----------------|------------------|------------------|----------------------|--------------------------|
| `Hook.post_deposit` | `depositRateLimit[msg.sender].used/windowStart` | `depositCap`, `available_deposit_limit`, `_vaultDepositLimit`, `_rateLimitAvailable` (`src/Hook.sol:176-208`, `src/Hook.sol:267-302`) | Direct caller reduces only own bucket headroom | Direct caller can at most keep own bucket exhausted; cannot affect vault/tranche buckets without being that contract | `_assets` can self-DoS caller's bucket until window reset; no cross-account write |
| `Hook.post_withdraw` | `withdrawRateLimit[msg.sender].used/windowStart` | `withdrawCap`, `available_withdraw_limit`, `_rateLimitAvailable` (`src/Hook.sol:183-219`, `src/Hook.sol:267-285`) | Direct caller reduces only own bucket headroom | Direct caller can at most keep own bucket exhausted | `_assets` can self-DoS caller's bucket until window reset; no cross-account write |
| `LockedTrancheStrategy._postWithdrawHook` | `cooldowns[owner]` | `availableWithdrawLimit`, `getCooldownStatus`, `_preTransferHook` (`src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:180-186`, `src/LockedTrancheStrategy.sol:214-231`) | Valid withdrawal consumes owner's own cooled shares | Repeated valid withdrawals monotonically consume the owner's record; no unbounded growth | Crafted receiver does not change owner-keyed cooldown; over-withdraw is constrained by TokenizedStrategy share/allowance and cooldown availability |

Coverage gate: 7 enumerated callback targets, 7 processed.

## CHECK 2: External Collection Inflation via Callbacks

### Enumerated Collections

| # | Collection | Type | Iterated By | Growth Mechanism | Bounded? | External Source? |
|---|------------|------|-------------|------------------|----------|------------------|
| 1 | `tranchesByPriority` | `address[]` | `totalClaims`, `trancheCoverage`, `settle`, `_totalExcessShareBpsExcluding`, `Keeper.settleAndReport` | Governance registration via `registerTranche` / `registerTrancheAt` | Governance bounded operationally; no removal | No permissionless source |
| 2 | `address[] _strategies` | calldata array | `Hook.available_withdraw_limit` -> `VaultV3WithdrawLimit.maxWithdraw` | Supplied by Yearn vault's resolved queue for hook flow; direct view callers can pass any array | No local cap | External calldata, view-only |
| 3 | `cooldowns` | mapping by user | Point lookup only | User `startCooldown` overwrites one record | One record per address | User-controlled own key |
| 4 | `depositRateLimit` / `withdrawRateLimit` | mapping by target/caller | Point lookup only | Management config or self-keyed hook consumption | No enumerable collection | Caller-keyed |

### Processing

1. `tranchesByPriority` - DONE. It is appended/inserted only by governance-gated functions (`src/TrancheController.sol:164-213`). There is no callback or token receiver path that can add entries. Iteration cost grows with registered tranche count in `settle` and views (`src/TrancheController.sol:352-357`, `src/TrancheController.sol:363-380`, `src/TrancheController.sol:482-562`) and in `Keeper.settleAndReport` (`src/periphery/Keeper.sol:19-28`), but the growth authority is trusted governance, not a permissionless callback.
2. `_strategies` calldata - DONE. `VaultV3WithdrawLimit.maxWithdraw` iterates this array and performs external strategy view calls (`src/libraries/VaultV3WithdrawLimit.sol:30-68`, `src/libraries/VaultV3WithdrawLimit.sol:73-97`). A malicious direct caller can choose a huge array only for their own eth_call/transaction to the view hook. In the intended hook path, the source is Yearn's withdrawal queue passed to the hook, and the same queue is the vault path used for withdrawal. No protocol collection is inflated through callbacks.
3. `cooldowns` - DONE. `startCooldown` overwrites `cooldowns[msg.sender]` after checking the user's share balance (`src/LockedTrancheStrategy.sol:156-169`). It is not enumerable, and callback withdrawal only decrements/deletes an existing owner record (`src/LockedTrancheStrategy.sol:202-210`).
4. Rate-limit mappings - DONE. Mappings are not iterated. Permissionless hook calls create or update only the caller's own mapping slot (`src/Hook.sol:243`, `src/Hook.sol:258`).

### Gas Impact

| Collection | Gas per Entry | Entries for Block Gas Limit | Attacker Cost per Entry | Total Attack Cost |
|------------|---------------|-----------------------------|-------------------------|-------------------|
| `tranchesByPriority` | Multiple storage reads/writes during `settle`; one external report per tranche in `Keeper` | Deployment-specific; not permissionlessly growable | Must obtain governance registration | Not an untrusted callback vector |
| `_strategies` calldata | Several external static/view calls per strategy in `VaultV3WithdrawLimit` | Large arrays can make direct view calls expensive | Caller supplies calldata and pays execution only for direct tx; eth_call can fail locally | No persistent DoS; intended hook queue comes from Yearn vault |
| `cooldowns` | Point lookup only | N/A | One transaction per user key | No protocol iteration |
| Rate-limit mappings | Point lookup only | N/A | One transaction per caller key | No protocol iteration |

Coverage gate: 4 enumerated collections, 4 processed.

## CHECK 3: Selective Revert Exploitation

### Enumerated Outbound Calls After Value Determination

| # | Function | External Call | Value Determined Before Call? | Value Type | Recipient Controlled? |
|---|----------|---------------|-------------------------------|------------|-----------------------|
| 1 | `TrancheStrategy._postDepositHook` | `hook.post_deposit(...)` | Shares have been minted by TokenizedStrategy delegatecall before post hook | Deposit shares/rate bucket | Hook address governance-controlled |
| 2 | `TrancheStrategy._postWithdrawHook` | `hook.post_withdraw(...)` | Shares/assets have been processed by TokenizedStrategy delegatecall before post hook | Withdrawal assets/shares/rate bucket | Hook address governance-controlled |
| 3 | `TrancheController.depositFromTranche` | `ASSET.safeTransferFrom`, `VAULT.deposit` | Tranche baseline is accrued and increased before calls | Principal/baseline credit | Asset/vault deployment-controlled; caller must be registered tranche |
| 4 | `TrancheController.withdrawFromTranche` | `VAULT.redeem`, `ASSET.safeTransfer(msg.sender, received)` | Baseline debit and shares-to-redeem are determined before calls | Withdrawal delivery | Recipient is registered tranche contract, not arbitrary receiver |
| 5 | `TrancheController.fundReserve` | `ASSET.safeTransferFrom`, `reserveVault.deposit` | Amount is provided by funder | Reserve funding | Reserve vault deployment/governance-controlled |
| 6 | `TrancheController.withdrawReserve` | `IERC20(reserveVault).safeTransfer` | Share amount and receiver set before call | Reserve-share sweep | Receiver governance-controlled |
| 7 | `TrancheController._drawReserveToMain` | `reserveVault.redeem`, `VAULT.deposit` | Loss/reserve draw amount determined during settlement | Reserve loss support | Reserve/main vault deployment-controlled |
| 8 | `Keeper.settleAndReport` | `ITrancheStrategy(tranches[i]).report()` | Settlement has already assigned pending excess/loss before reports | Realized excess/report outcome | Tranche list governance-controlled |

### Processing

1. `TrancheStrategy._postDepositHook` - DONE. The hook can revert after the TokenizedStrategy deposit delegatecall (`BaseHooks.sol:19-27`, `src/TrancheStrategy.sol:111-112`), but that reverts the full transaction. The depositor cannot choose hook behavior except by amount and receiver, and the hook is governance-controlled via `setHook` (`src/TrancheStrategy.sol:77-82`). No retryable random or variable-value outcome exists.
2. `TrancheStrategy._postWithdrawHook` - DONE. Same rollback property after withdraw/redeem delegatecall (`BaseHooks.sol:41-77`, `src/TrancheStrategy.sol:118-123`). The hook's deterministic rate-limit check is not a recipient-controlled selective rejection of favorable/unfavorable value.
3. `depositFromTranche` - DONE. Baseline is credited before token/vault calls (`src/TrancheController.sol:391-401`), but any asset/vault revert rolls back the baseline credit. Only registered tranches can call due to `onlyTranche` (`src/TrancheController.sol:86-88`).
4. `withdrawFromTranche` - DONE. Baseline is debited before vault redeem and asset transfer (`src/TrancheController.sol:413-436`). Reverts roll back the debit. `msg.sender` is a registered tranche contract, so an end-user receiver cannot selectively revert after observing a randomized outcome. The amount delivered is measured by balance delta after vault redemption, not by recipient callback.
5. `fundReserve` - DONE. Permissionless funding can revert due to asset/reserve behavior, but no value-bearing outcome is assigned to the funder before an external recipient callback. The reserve-vault deposit mints shares to the controller (`src/TrancheController.sol:270-277`).
6. `withdrawReserve` - DONE. Governance controls both `_shares` and `_receiver` (`src/TrancheController.sol:284-288`). A receiver/token revert rolls back the sweep; no permissionless favorable outcome retry exists.
7. `_drawReserveToMain` - DONE. Settlement computes a loss and reserve draw, then redeems reserve shares and deposits received assets into the main vault (`src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`). Reserve/main vault failure rolls back settlement. There is no attacker-controlled callback that can inspect a random award and revert selectively.
8. `Keeper.settleAndReport` - DONE. `settle()` runs before per-tranche `report()` (`src/periphery/Keeper.sol:19-25`). If a tranche report reverts, the whole helper transaction reverts including settlement. The callable tranche set is governance-registered, and delayed standalone settlement/report accounting issues are already captured in `INV-002`/`INV-007`, not a callback receiver selective-revert vector.

### Economic Rationality

No confirmed selective-revert vector was found. All reviewed paths either:

- use deterministic hook checks where a revert rolls back the full state transition,
- call trusted/governance-configured vaults, hooks, or tranches,
- send value to a registered tranche contract rather than an arbitrary receiver callback,
- or have the relevant accounting issue already inventoried outside this niche (`INV-002`, `INV-004`, `INV-007`).

Coverage gate: 8 enumerated outbound-call targets, 8 processed.

## SAFE Coverage Notes

### SAFE: No Standard Receiver Callbacks

Search coverage found no implemented `onERC721Received`, `onERC1155Received`, `onERC1155BatchReceived`, `tokensReceived`, `onTransferReceived`, `onFlashLoan`, `executeOperation`, `receive()`, or `fallback()` handler in in-scope protocol files. The callback surface is custom Yearn/tranche hook logic only.

### SAFE: Permissionless Hook Calls Are Self-Keyed

The two state-changing public hook functions are intentionally callable by both Yearn and tranche strategies. The storage writes are keyed by `msg.sender`, so arbitrary callers can only consume their own `depositRateLimit` or `withdrawRateLimit` bucket (`src/Hook.sol:243`, `src/Hook.sol:258`). Readers also use the target/caller bucket directly (`src/Hook.sol:176-219`, `src/Hook.sol:267-302`). This prevents permissionless calls from inflating or exhausting another tranche's limits unless the caller is that tranche or the Yearn vault itself.

### SAFE: Callback-Driven Collection Inflation Not Present

No implemented callback appends to an array or enumerable set. `tranchesByPriority` is the only core iterated protocol collection and is governance-controlled (`src/TrancheController.sol:164-213`). User cooldown records are mapping point lookups and overwrite per user (`src/LockedTrancheStrategy.sol:156-169`). The Yearn strategy array in `available_withdraw_limit` is calldata for a view computation, not a persistent protocol collection.

### SAFE: Post-Hook Reverts Roll Back Earlier Mint/Burn State

Yearn BaseHooks calls post-deposit and post-withdraw hooks after the delegatecall deposit/withdraw logic (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19-27`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41-77`). Because these are in the same transaction, a post-hook revert reverts the whole operation. This is not a selective-revert exploit because the hook is governance-controlled and the outcome is deterministic metering, not random or retry-variable value assignment.

### SAFE/DUPLICATE: Main-Vault Receiver Bypass

`available_deposit_limit` permits deposits with `receiver == CONTROLLER` even when the main vault is closed (`src/Hook.sol:196-208`). In a real Yearn deposit, `post_deposit` then consumes the main-vault deposit bucket unless it is the reserve-in-progress bypass (`src/Hook.sol:235-244`). Direct third-party deposits to the controller can alter controller-held main-vault balance accounting (`src/TrancheController.sol:328-346`). This is already recorded as `INV-004`, so no duplicate CBS ID is opened here.

## Coverage Assertion

| Check | Enumerated | Processed | Result |
|-------|------------|-----------|--------|
| CHECK 1: Callback handler access control | 7 | 7 | Complete |
| CHECK 2: External collection inflation via callbacks | 4 | 4 | Complete |
| CHECK 3: Selective revert exploitation | 8 | 8 | Complete |

DONE: 0 callback safety findings - 0 access control, 0 collection inflation, 0 selective revert
