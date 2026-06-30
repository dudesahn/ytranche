# Blind Spot Scanner A - Tokens and Parameters

Mode: core
Network/MCP: unavailable; no network or MCP attempted. Analysis used required scratchpad artifacts and direct local source review.
Scope exclusions honored for source review: `lib/`, `out/`, `cache/`, and `src/test/` were excluded except where existing coverage was not needed for this blind-spot pass.

## Executive Result

No new independent live token-or-parameter finding was identified beyond the existing inventory cards. The requested surfaces are either already represented by inventory findings or are safe under the reviewed local code assumptions. Because this assignment is a blind-spot scanner, the bulk of this artifact records substantial SAFE coverage with concrete file:line evidence.

Existing relevant inventory coverage:

- INV-001 covers unsettled loss withdrawals before waterfall settlement: `.scratchpad/findings_inventory.md:19-27`.
- INV-002 covers pending excess excluded from share pricing before report: `.scratchpad/findings_inventory.md:29-37`.
- INV-003 covers reserve-share dust blocking reserve migration: `.scratchpad/findings_inventory.md:39-47`.
- INV-004 covers direct main-vault deposits to the controller becoming accounting profit: `.scratchpad/findings_inventory.md:49-57`.
- INV-006 covers partial excess-share recycling: `.scratchpad/findings_inventory.md:69-77`.
- INV-007 covers pending excess excluded from deposit caps until report: `.scratchpad/findings_inventory.md:79-87`.
- INV-008 and INV-010 cover parameter-staleness surfaces for Hook buckets and cooldown records: `.scratchpad/findings_inventory.md:89-117`.
- INV-015 captures residual external precondition risk around reserve and Yearn semantics: `.scratchpad/findings_inventory.md:159-167`.

## Chain Summary

| Chain ID | Surface | Source -> Sink | Verdict | Severity | Evidence |
|---|---|---|---|---|---|
| A-01 | Underlying `ASSET` deposits | Tranche strategy deploys funds -> controller pulls exact `_amount` -> Yearn vault deposit | SAFE: exact amount is credited before transfer, but revert atomicity prevents persistent overcredit on failed transfer/deposit; fee/rebase token compatibility remains an external precondition already covered by INV-015 | Informational | `src/TrancheStrategy.sol:89-95`, `src/TrancheController.sol:391-402`, `.scratchpad/findings_inventory.md:159-167` |
| A-02 | Underlying `ASSET` withdrawals | Controller debits baseline -> redeems Yearn shares -> transfers received delta | EXISTING: local debit-before-settle supports INV-001; SAFE against overpay because transfer amount is measured by balance delta | High existing / SAFE delta | `src/TrancheController.sol:413-437`, `.scratchpad/findings_inventory.md:19-27` |
| A-03 | Yearn V3 share donations | Third party deposits main vault with receiver = controller -> controller `vaultAssets()` increases -> `settle()` classifies as PnL | EXISTING: direct controller receiver bypass and balance-based NAV are INV-004 | Medium existing | `src/Hook.sol:196-208`, `src/Hook.sol:227-244`, `src/TrancheController.sol:328-330`, `src/TrancheController.sol:482-515`, `.scratchpad/findings_inventory.md:49-57` |
| A-04 | Reserve ERC4626 shares | Reserve share balance -> `convertToAssets` -> reserve draw during loss -> Yearn deposit | SAFE locally for partial/short draw because only received assets reduce loss; migration dust grief remains existing INV-003 | Medium existing / SAFE draw | `src/TrancheController.sol:220-227`, `src/TrancheController.sol:338-346`, `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585` |
| A-05 | Tranche strategy shares | TokenizedStrategy share balance/cooldown -> withdraw limit -> post-withdraw cooldown decrement | SAFE locally: cooled shares are transfer-locked while active and burned shares decrement/delete the bucket; event/policy staleness are existing lows | Low existing / SAFE lifecycle | `src/LockedTrancheStrategy.sol:130-145`, `src/LockedTrancheStrategy.sol:156-169`, `src/LockedTrancheStrategy.sol:196-210`, `src/LockedTrancheStrategy.sol:213-232` |
| A-06 | Target rates | Governance setter accrues old rate before setting new target | SAFE: no parameter regression below accumulated state via target-rate setter | Informational | `src/TrancheController.sol:232-241`, `src/TrancheController.sol:592-603` |
| A-07 | Excess share BPS | Governance register/set -> total excess share bound -> profit allocation | EXISTING/Safe split: BPS cannot exceed 100%; partial sums intentionally recycle unallocated profit and are already INV-006 | Medium existing / SAFE bound | `src/TrancheController.sol:188-193`, `src/TrancheController.sol:244-252`, `src/TrancheController.sol:501-518` |
| A-08 | Deposit caps/rate limits | Hook target config -> `depositCap`/main hook -> caller-keyed bucket consumption | EXISTING/Safe split: pending-excess cap gap and window reinterpretation are existing; exact bucket keying matches strategy and main-vault caller model in local code | Medium/Low existing / SAFE keying | `src/Hook.sol:118-147`, `src/Hook.sol:176-189`, `src/Hook.sol:196-244`, `src/TrancheStrategy.sol:109-123` |
| A-09 | Withdraw limits | Tranche `availableWithdrawLimit` -> Hook `withdrawCap` -> controller `vaultMaxWithdraw` | SAFE locally for reserve exclusion by design; Yearn mirror parity remains external precondition | Informational | `src/TrancheStrategy.sol:141-158`, `src/Hook.sol:183-189`, `src/TrancheController.sol:333-336`, `src/libraries/VaultV3WithdrawLimit.sol:17-70` |
| A-10 | Authority parameters | `Authorized.isAuthorized` -> governance superuser; immutable tranche `GOVERNANCE` rotates Hook | SAFE under stated trust model; no untrusted parameter setter found | Informational | `src/periphery/Authorized.sol:27-36`, `src/periphery/Authorizer.sol:75-78`, `src/TrancheStrategy.sol:76-83`, `.scratchpad/design_context.md:35-57` |

## SAFE Coverage Reviews

### SAFE: underlying `ASSET` received-delta paths do not overpay local withdrawals

The withdrawal path reduces the tranche baseline before external redemption, but the amount paid back to the tranche is the actual underlying delta received by the controller. Specifically, `withdrawFromTranche()` caps `_amount` to `baselineAssets`, subtracts that amount, computes `sharesToRedeem`, snapshots `ASSET.balanceOf(address(this))`, calls `VAULT.redeem`, then transfers `received = after - before` to the tranche (`src/TrancheController.sol:413-437`). This means a Yearn shortfall, max-redeem cap, or loss cannot cause the controller to transfer more underlying than it actually received in that call.

This does not refute INV-001 because the debit-before-settlement ordering still removes junior claim before the later loss waterfall (`.scratchpad/findings_inventory.md:19-27`). It only closes the narrower token-surface blind spot that a redeem shortfall might produce a local overpayment.

### SAFE: target-rate setter cannot regress below accumulated baseline

`setTrancheTargetBps()` loads the registered tranche, calls `_accrue(tranche)`, then writes the new per-second rate (`src/TrancheController.sol:232-241`). `_accrue()` replaces `baselineAssets` with `_liveAssetsView()` and checkpoints `lastAccrual` to the current timestamp (`src/TrancheController.sol:600-603`). `_liveAssetsView()` returns the existing baseline for frozen tranches, zero elapsed time, or baseline plus elapsed target accrual otherwise (`src/TrancheController.sol:592-597`).

Therefore, lowering a target rate does not retroactively remove already accumulated target accrual. The principal parameter-regression risk for targets is not "setter lowers below accumulated state"; it is the already-inventoried authority/economic risk of trusted parameter changes and settlement timing (`.scratchpad/design_context.md:35-57`).

### SAFE: excess-share BPS cannot exceed 100% of positive settlement PnL

Tranche registration requires `_excessShareBps + _totalExcessShareBpsExcluding(_tranche) <= MAX_BPS` (`src/TrancheController.sol:188-193`). The excess-share setter applies the same aggregate bound before writing the new value (`src/TrancheController.sol:244-252`). During profit settlement, each tranche receives `excess * tranche.excessShareBps / MAX_BPS` into pending excess (`src/TrancheController.sol:497-514`).

This bounds configured profit allocation at or below 100% for any single settlement. The separate behavior where sums below 100% leave a remainder in the main vault that can be reclassified in later settlements is already INV-006 (`.scratchpad/findings_inventory.md:69-77`) and is not a new blind spot.

### SAFE: reserve draw under-delivery remains in the loss waterfall

Reserve accounting is balance-based: `reserveAssets()` returns `reserveVault.convertToAssets(reserveVault.balanceOf(address(this)))` (`src/TrancheController.sol:338-342`), and `backingAssets()` adds reserve value to main-vault value for coverage views (`src/TrancheController.sol:344-346`). During negative settlement, the controller computes `fromReserve = min(loss, reserveAssets())`, calls `_drawReserveToMain(fromReserve)`, and subtracts only `min(loss, drawn)` from the outstanding loss (`src/TrancheController.sol:519-529`).

The internal draw path redeems `min(maxRedeem, previewWithdraw(_amount))`, measures the actual underlying delta, and deposits only `received` into Yearn (`src/TrancheController.sol:574-585`). If the reserve vault under-delivers because of rounding, caps, losses, or external behavior, residual loss is not silently erased; it remains for the reverse-priority tranche loss loop at `src/TrancheController.sol:531-558`. This is locally safe as loss accounting, while same-asset synchronous reserve behavior remains an external deployment precondition per `src/interfaces/IReserveVault.sol:4-13` and INV-015 (`.scratchpad/findings_inventory.md:159-167`).

### SAFE: reserve deposit bypass flag is transaction-local and only around received reserve assets

Hook `available_deposit_limit()` bypasses main-vault deposit limits only when the receiver is the controller and `CONTROLLER.reserveDepositInProgress()` is true (`src/Hook.sol:196-200`). `post_deposit()` similarly avoids consuming the main-vault bucket only when `msg.sender == address(VAULT)`, sender and receiver are both the controller, and the reserve flag is true (`src/Hook.sol:235-240`).

The controller sets `reserveDepositInProgress = true` immediately before `VAULT.deposit(received, address(this))` and resets it immediately after (`src/TrancheController.sol:581-584`). If the external deposit reverts, the whole transaction reverts, so the flag cannot remain stuck true. If `received == 0`, the flag is never set (`src/TrancheController.sol:579-585`). No additional persistent bypass was found beyond INV-004's separate receiver-only direct-deposit issue (`.scratchpad/findings_inventory.md:49-57`).

### SAFE: Hook bucket keying matches local caller paths

Hook buckets are keyed by `msg.sender` during consumption: `post_deposit()` calls `_consume(depositRateLimit[msg.sender], _assets)` and `post_withdraw()` calls `_consume(withdrawRateLimit[msg.sender], _assets)` (`src/Hook.sol:222-259`). For tranche strategy flows, the strategy itself calls `hook.post_deposit(...)` and `hook.post_withdraw(...)`, so `msg.sender` is the tranche address whose cap is queried by `depositCap(address(this))` and `withdrawCap(address(this))` (`src/TrancheStrategy.sol:109-123`, `src/Hook.sol:176-189`). For Yearn main-vault hooks, the intended caller key is `address(VAULT)`, which is the target used by `available_deposit_limit()` and `available_withdraw_limit()` (`src/Hook.sol:196-219`).

Within local source, no alternate wrapper or proxy path was found that would consume a different bucket from the one exposed by cap reads. Remaining risks are the already-inventoried global-window reinterpretation and event observability issues, not a new caller-key bypass (`.scratchpad/findings_inventory.md:89-97`, `.scratchpad/findings_inventory.md:129-137`).

### SAFE: withdrawal caps intentionally exclude reserve and cannot promise reserve-backed redemptions

Base tranche withdraw availability returns `hook.withdrawCap(address(this))` (`src/TrancheStrategy.sol:148-158`). The Hook tranche withdrawal cap is the minimum of the tranche bucket headroom and `CONTROLLER.vaultMaxWithdraw()` (`src/Hook.sol:183-189`). `vaultMaxWithdraw()` is derived solely from Yearn main-vault redeemable shares through `VAULT.convertToAssets(VAULT.maxRedeem(address(this)))` (`src/TrancheController.sol:333-336`).

This means user withdrawals are not advertised as reserve-backed. The reserve is a settlement-time buffer only, consistent with the controller's withdrawal comment at `src/TrancheController.sol:404-411` and the design context stating reserve cannot fund user withdrawals directly (`.scratchpad/design_context.md:27-33`). No blind-spot issue was found where reserve assets inflate local withdrawal availability.

### SAFE: locked cooldown shares remain locally bounded to user balance while active

`startCooldown()` requires a positive share amount and checks `_shares <= TokenizedStrategy.balanceOf(msg.sender)` before writing a single cooldown record (`src/LockedTrancheStrategy.sol:156-169`). Before maturity, after expiry, or with no cooled shares, `availableWithdrawLimit()` returns zero; during the valid window it caps withdrawals by `TokenizedStrategy.convertToAssets(cooldown.shares)` and the Hook base cap (`src/LockedTrancheStrategy.sol:130-145`). `_preTransferHook()` computes non-cooled shares as `balance - cooldown.shares` and blocks transfers above that amount while cooldown is enabled and the strategy is not shutdown (`src/LockedTrancheStrategy.sol:213-232`).

When a withdrawal burns shares, `_postWithdrawHook()` first meters the Hook withdrawal, then deletes the cooldown if burned shares cover the cooled bucket or decrements it otherwise (`src/LockedTrancheStrategy.sol:193-210`). This closes the requested lifecycle blind spot for active cooled shares. Existing lows remain limited to missing lifecycle events and stale policy for existing records (`.scratchpad/findings_inventory.md:99-117`).

### SAFE: deposit-limit target reads are ERC4626-compatible for intended in-scope targets

`_vaultDepositLimit()` reads `IVault(_target).totalAssets()` and combines aggregate limit headroom with the target's rate bucket (`src/Hook.sol:294-302`). In intended use, `_target` is either `address(VAULT)` for the Yearn main vault or a tranche strategy address (`src/Hook.sol:173-181`, `src/Hook.sol:294-297`). Tranche strategies expose total assets through Yearn TokenizedStrategy behavior backed by `_strategyTotalAssets()`, which returns `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-106`), and the main vault is stored as an `IVault` (`src/Hook.sol:63-67`).

No local code path configures arbitrary non-ERC4626 targets automatically. Management can still misconfigure targets through `setDepositLimit()` and rate setters, but those are trusted management parameters under the documented trust model (`src/Hook.sol:118-147`, `.scratchpad/design_context.md:35-57`).

### SAFE: authority boundaries expose no untrusted parameter mutation path

Controller governance functions are gated with `isAuthorized(GOVERNANCE_ROLE)` for tranche registration, reserve vault rotation, target-rate changes, excess-share changes, and reserve sweeping (`src/TrancheController.sol:164-185`, `src/TrancheController.sol:220-252`, `src/TrancheController.sol:284-288`). Manual unfreeze is management-gated (`src/TrancheController.sol:255-263`). Hook setters for deposit limits, rate limits, window length, open state, and allowlist are management-gated (`src/Hook.sol:118-167`). The authorization modifier delegates to `AUTHORIZER.isAuthorized`, and governance satisfies any role checked this way (`src/periphery/Authorized.sol:27-36`, `src/periphery/Authorizer.sol:75-78`).

The tranche Hook pointer is a separate immutable-governance authority: `setHook()` requires `msg.sender == GOVERNANCE` and rejects the zero address (`src/TrancheStrategy.sol:76-83`). That boundary is already called out in semantic invariants as authority drift if governance handoff expectations differ (`.scratchpad/semantic_invariants.md:31-36`, `.scratchpad/semantic_invariants.md:103-111`). No untrusted parameter mutation path was found.

## Non-New Existing Issues Rechecked

### Finding [INV-001]: Junior tranches can withdraw before settlement and bypass the loss waterfall

**Severity**: High
**Status in this pass**: Existing confirmed, not duplicated as a new issue.

Withdrawal debits the caller tranche's baseline before the future settlement loop (`src/TrancheController.sol:413-437`). Later `settle()` computes PnL from current main-vault assets minus current total claim and applies losses in reverse priority only to remaining `pendingExcess` and `baselineAssets` (`src/TrancheController.sol:482-558`). This exactly matches the existing inventory root cause and impact (`.scratchpad/findings_inventory.md:19-27`).

### Finding [INV-002]: Pending excess excluded from share pricing lets late or first deposits capture settled profit

**Severity**: High
**Status in this pass**: Existing confirmed, not duplicated as a new issue.

Profit settlement writes `pendingExcess` (`src/TrancheController.sol:497-514`), while strategy live NAV returns controller `liveAssets()` and realizes pending only during report (`src/TrancheStrategy.sol:97-106`). The keeper helper closes the gap only when `settleAndReport()` is used atomically (`src/periphery/Keeper.sol:19-26`); standalone `settle()` remains callable by keeper-role holders (`src/TrancheController.sol:482`). This is already inventoried (`.scratchpad/findings_inventory.md:29-37`).

### Finding [INV-007]: Pending excess is excluded from tranche aggregate deposit caps until report

**Severity**: Medium
**Status in this pass**: Existing confirmed, not duplicated as a new issue.

Hook deposit cap reads `_target.totalAssets()` through `_vaultDepositLimit()` (`src/Hook.sol:298-302`). For a tranche strategy, total assets map to `CONTROLLER.liveAssets(address(this))` through `_strategyTotalAssets()` (`src/TrancheStrategy.sol:97-106`), and pending excess is explicitly excluded from live NAV until `realizeExcess()` (`src/TrancheController.sol:30-33`, `src/TrancheController.sol:447-457`). This is already inventoried (`.scratchpad/findings_inventory.md:79-87`).

## Final Scanner Conclusion

Blind Spot Scanner A found no additional independent token or parameter vulnerability. The highest-risk token/parameter behaviors are already captured in the current inventory: unsettled-loss withdrawal ordering, settle/report pending-excess timing, direct main-vault share donations, reserve migration dust, partial excess-share recycling, cap headroom excluding pending excess, mutable time windows, and external Yearn/reserve preconditions.
