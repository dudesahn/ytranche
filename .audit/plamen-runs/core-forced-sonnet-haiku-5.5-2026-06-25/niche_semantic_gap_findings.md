| # | Flag Type | Variable | Location | Disposition | If BENIGN: Defense (file:line) | If EXPLOITABLE: Finding ID |
|---|-----------|----------|----------|-------------|-------------------------------|---------------------------|
| 1 | ACCUMULATION_EXPOSURE | `tranches[_].baselineAssets` | `semantic_invariants.md:8`, `semantic_invariants.md:53` | BENIGN | Prospective accrual uses current `baselineAssets` and `dt`; deposit/withdraw/settle/report callers checkpoint before principal or realization changes (`src/TrancheController.sol:391`, `src/TrancheController.sol:419`, `src/TrancheController.sol:449`, `src/TrancheController.sol:490`, `src/TrancheController.sol:601`) | |
| 2 | LIFECYCLE_GAP / CLUSTER_GAP | `tranches[_].lastAccrual` / `tranches[_].frozen` | `semantic_invariants.md:9`, `semantic_invariants.md:43`, `semantic_invariants.md:106`, `semantic_invariants.md:119`, `semantic_invariants.md:130-133` | SAFE | `settle()` calls `_accrue()` for every tranche before profit-path auto-unfreeze, and `_accrue()` resets `lastAccrual` even while `_liveAssetsView()` returns frozen baseline (`src/TrancheController.sol:488`, `src/TrancheController.sol:490`, `src/TrancheController.sol:505`, `src/TrancheController.sol:507`, `src/TrancheController.sol:593`, `src/TrancheController.sol:601`) | |
| 3 | CONDITIONAL | `tranches[_].baselineAssets` | `semantic_invariants.md:8` (`548 -= fromBaseline` CONDITIONAL(`pnl < 0 && fromBaseline > 0`)) | SAFE | Loss absorption debits baseline only when positive; zero baseline means there is no baseline claim to debit, and `absorbed` still freezes on any pending loss (`src/TrancheController.sol:540`, `src/TrancheController.sol:546`, `src/TrancheController.sol:552`) | |
| 4 | CONDITIONAL | `tranches[_].pendingExcess` | `semantic_invariants.md:10` (`513 += share` CONDITIONAL(`pnl > 0 && share > 0`)) | SAFE | Zero share means the tranche has no configured slice or the excess is below integer granularity; unallocated excess remains in the main vault and is remeasured by later settlement (`src/TrancheController.sol:497`, `src/TrancheController.sol:511`, `src/TrancheController.sol:517`) | |
| 5 | CONDITIONAL | `tranches[_].pendingExcess` | `semantic_invariants.md:10` (`542 -= fromPending` CONDITIONAL(`pnl < 0 && fromPending > 0`)) | SAFE | Pending excess is reduced before baseline only when positive; if zero, there is no pending claim to stale-read, and loss proceeds to baseline absorption (`src/TrancheController.sol:540`, `src/TrancheController.sol:546`) | |
| 6 | CONDITIONAL | `tranches[_].frozen` | `semantic_invariants.md:11` (`507 false` CONDITIONAL(`pnl > 0 && tranche.frozen`)) | SAFE | Clearing only an already-frozen tranche is idempotent; non-frozen tranches already accrue normally (`src/TrancheController.sol:505`, `src/TrancheController.sol:507`, `src/TrancheController.sol:593`) | |
| 7 | CONDITIONAL | `tranches[_].frozen` | `semantic_invariants.md:11` (`555 true` CONDITIONAL(`pnl < 0 && absorbed > 0`)) | SAFE | Freeze is tied to actual loss absorption; if `absorbed == 0`, that tranche took no claim loss and should not pause accrual (`src/TrancheController.sol:552`, `src/TrancheController.sol:555`) | |
| 8 | CONDITIONAL | `reserveDepositInProgress` | `semantic_invariants.md:17` (`582 = true`, `584 = false` CONDITIONAL(`received > 0`)) | SAFE | The flag is set and cleared around the single `VAULT.deposit()` call and only when assets were received; revert rolls back both writes (`src/TrancheController.sol:574`, `src/TrancheController.sol:581`, `src/TrancheController.sol:584`; `src/Hook.sol:196`, `src/Hook.sol:235`) | |
| 9 | SYNC_GAP | `reserveVault` / reserve value | `semantic_invariants.md:16`, `semantic_invariants.md:48` | BENIGN | Address configuration and external share value are intentionally separate; migration requires the old reserve share balance to be zero and loss draw uses current `convertToAssets(balanceOf(controller))` plus share-exact redemption (`src/TrancheController.sol:220`, `src/TrancheController.sol:225`, `src/TrancheController.sol:339`, `src/TrancheController.sol:574`) | |
| 10 | SYNC_GAP | `Hook.depositRateLimit[target]` / `msg.sender` | `semantic_invariants.md:19`, `semantic_invariants.md:44` | SAFE | Configured target equals the runtime caller: tranche wrappers call `hook.post_deposit` from the tranche address, and the Yearn main vault calls the hook as `address(VAULT)` (`src/TrancheStrategy.sol:111`, `src/Hook.sol:227`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:687`) | |
| 11 | SYNC_GAP | `Hook.withdrawRateLimit[target]` / `msg.sender` | `semantic_invariants.md:20`, `semantic_invariants.md:45` | SAFE | Same keying as deposits: tranche `withdrawCap(address(this))` and post-withdraw metering use the tranche address; direct main-vault withdraw hook is invoked by the vault itself (`src/TrancheStrategy.sol:118`, `src/Hook.sol:183`, `src/Hook.sol:249`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:928`) | |
| 12 | CONDITIONAL | `Bucket.used` | `semantic_invariants.md:21` (`280 = 0` CONDITIONAL(`block.timestamp >= windowStart + rateLimitWindow`)) | SAFE | View availability treats expired windows as `used = 0`; the next consumption writes the same reset before applying new usage (`src/Hook.sol:267`, `src/Hook.sol:278`) | |
| 13 | CONDITIONAL | `Bucket.windowStart` | `semantic_invariants.md:22` (`279 = uint64(block.timestamp)` CONDITIONAL(`block.timestamp >= windowStart + rateLimitWindow`)) | SAFE | `windowStart` changes only when a new window begins; active-window skips preserve the correct original window boundary (`src/Hook.sol:267`, `src/Hook.sol:278`) | |
| 14 | SYNC_GAP | `cooldowns[user].shares` / `TokenizedStrategy.balanceOf(user)` | `semantic_invariants.md:30`, `semantic_invariants.md:46` | SAFE | `startCooldown` bounds shares by current balance; transfer hooks block moving active cooled shares; post-withdraw hooks delete or decrement by burned shares; shutdown/cooldown-disabled bypasses are explicit policy branches (`src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:214`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:80`) | |
| 15 | SYNC_GAP | `VaultV3WithdrawLimit.maxWithdraw()` / Yearn V3 `_max_withdraw` | `semantic_invariants.md:34`, `semantic_invariants.md:47`, `semantic_invariants.md:55`, `semantic_invariants.md:125`, `semantic_invariants.md:147` | BENIGN | Local library mirrors the pinned Vyper queue simulation: paused check, owner max assets, idle, strategy activation, current debt, unrealized loss share, strategy `maxRedeem` cap, and max-loss break all line up with `VaultV3.vy` (`src/libraries/VaultV3WithdrawLimit.sol:17`, `src/libraries/VaultV3WithdrawLimit.sol:40`, `src/libraries/VaultV3WithdrawLimit.sol:58`, `src/libraries/VaultV3WithdrawLimit.sol:73`; `lib/yearn-vaults-v3/contracts/VaultV3.vy:560`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:599`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:605`) | |
| 16 | SYNC_GAP | `tranches[_].baselineAssets` / `tranches[_].pendingExcess` | `semantic_invariants.md:42` | SAFE | Pending excess is intentionally included in claims but excluded from live NAV until report; repeated settlement includes pending in `totalClaim`, preventing repeated allocation of the same profit (`src/TrancheController.sol:30`, `src/TrancheController.sol:352`, `src/TrancheController.sol:447`, `src/periphery/Keeper.sol:19`) | |

## Investigation Targets

1. SYNC_GAP: `reserveVault` address vs external ERC4626 reserve value. DONE.
2. SYNC_GAP: `Hook.depositRateLimit[target]` vs `msg.sender` consumption key. DONE.
3. SYNC_GAP: `Hook.withdrawRateLimit[target]` vs `msg.sender` consumption key. DONE.
4. SYNC_GAP: `cooldowns[user].shares` vs `TokenizedStrategy.balanceOf(user)`. DONE.
5. SYNC_GAP: `VaultV3WithdrawLimit.maxWithdraw()` vs Yearn V3 `_max_withdraw`. DONE.
6. SYNC_GAP: `baselineAssets` vs `pendingExcess`. DONE.
7. ACCUMULATION_EXPOSURE: `baselineAssets` via `_liveAssetsView`. DONE.
8. CONDITIONAL: `baselineAssets -= fromBaseline`. DONE.
9. CONDITIONAL: `pendingExcess += share`. DONE.
10. CONDITIONAL: `pendingExcess -= fromPending`. DONE.
11. CONDITIONAL: `frozen = false`. DONE.
12. CONDITIONAL: `frozen = true`. DONE.
13. CONDITIONAL: `reserveDepositInProgress = true/false`. DONE.
14. CONDITIONAL: `Bucket.used = 0`. DONE.
15. CONDITIONAL: `Bucket.windowStart = block.timestamp`. DONE.
16. CLUSTER/LIFECYCLE_GAP: `lastAccrual/frozen` auto-unfreeze checkpointing. DONE.

Coverage gate: 16 enumerated, 16 processed, 0 pending.

## Findings

No exploitable semantic gap findings were confirmed.

### Explicit SAFE / BENIGN Conclusions

**[SGI-SAFE-1] `lastAccrual/frozen` lifecycle gap is self-correcting before auto-unfreeze**

- Gap Type: CLUSTER_GAP / SYNC_GAP
- Source Annotation: `SYNC_GAP: profit-path auto-unfreeze clears frozen without resetting lastAccrual`; `LIFECYCLE_GAP candidate: profit-path settle clears frozen without resetting lastAccrual`
- Investigation Result: SAFE.
- Trace: a loss settlement first accrues the tranche, then if the tranche absorbs loss it sets `frozen = true` (`src/TrancheController.sol:488`, `src/TrancheController.sol:548`, `src/TrancheController.sol:555`). During a later profitable settlement, the function again calls `_accrue()` for every tranche before reaching the profit branch (`src/TrancheController.sol:488`, `src/TrancheController.sol:490`). Because `_liveAssetsView()` returns baseline unchanged when `frozen` is true (`src/TrancheController.sol:593`), no frozen-period target accrues; then `_accrue()` still writes `lastAccrual = block.timestamp` (`src/TrancheController.sol:601`). Only after that checkpoint does the profit branch clear `frozen` (`src/TrancheController.sol:505`). The next accrual starts from the positive-settle timestamp, not the original loss timestamp.
- Concrete Values: baseline 1,000, target 10% APR, loss freezes at day 0. At day 30, profitable `settle()` calls `_accrue()`: live view is still 1,000 because frozen, and `lastAccrual = day 30`. Clearing `frozen` then allows later accrual only from day 30. The incorrect extra 8.2 assets for days 0-30 is not created.

**[SGI-SAFE-2] `baselineAssets` accumulation cannot be manipulated retroactively**

- Gap Type: ACCUMULATION_EXPOSURE
- Source Annotation: `ACCUMULATION_EXPOSURE: high value and long dt can grow claims`
- Investigation Result: BENIGN.
- Trace: every principal-changing or settlement/report path checkpoints before changing the tracked amount: deposits accrue before adding `_amount` (`src/TrancheController.sol:391`), withdrawals accrue before debiting (`src/TrancheController.sol:419`), `realizeExcess()` accrues before moving pending into baseline (`src/TrancheController.sol:449`), and `settle()` accrues before computing total claim (`src/TrancheController.sol:488`). The controllable input is therefore the depositor's own forward-looking principal, not a retroactive multiplier over elapsed time.
- Concrete Values: if baseline is 1,000 and 30 days have elapsed, a 9,000 deposit first checkpoints the 1,000 baseline, then adds 9,000. The new 9,000 principal does not receive the 30-day accrual. If no operation occurs for 365 days after deposit at 10% APR, the 1,000 excess claim is the tranche's intended target return and is measured against actual vault assets during settlement.

**[SGI-SAFE-3] Pending excess and baseline split prevents double allocation**

- Gap Type: SYNC_GAP
- Source Annotation: `SYNC_GAP candidate if report()/realizeExcess ordering lets pending be included in claims multiple times or omitted from user NAV longer than intended`
- Investigation Result: SAFE.
- Trace: `totalClaims()` includes `_liveAssetsView(tranche) + tranche.pendingExcess` (`src/TrancheController.sol:352`), and `settle()` computes `pnl` against `baselineAssets + pendingExcess` (`src/TrancheController.sol:487`). Repeated profitable `settle()` before a tranche report does not ignore already-pending profit, so the same surplus is not allocated again. `realizeExcess()` clears pending before adding it to baseline (`src/TrancheController.sol:451`).
- Concrete Values: vault assets 1,100, baseline 1,000, pending 0. First settle records 100 pending. Without report, second settle uses claim 1,100, so `pnl = 0`; it does not add another 100 pending.

**[SGI-SAFE-4] Hook rate-limit keying matches runtime callers**

- Gap Type: SYNC_GAP
- Source Annotation: `SYNC_GAP if Yearn vault or tranche calls through a different sender than management configured`
- Investigation Result: SAFE.
- Trace: tranche deposits and withdrawals call the hook from the tranche contract (`src/TrancheStrategy.sol:111`, `src/TrancheStrategy.sol:118`) after the `BaseHooks` wrapper finishes the tokenized-strategy delegatecall (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41`). Direct main-vault hooks are called by the Yearn vault itself (`lib/yearn-vaults-v3/contracts/VaultV3.vy:687`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:928`). Thus `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` consume the same keys management configures: tranche address or `address(VAULT)`.

**[SGI-SAFE-5] Cooldown share records remain bounded by hooks or explicit bypass policy**

- Gap Type: SYNC_GAP
- Source Annotation: `SYNC_GAP is bounded by _preTransferHook, but shutdown/cooldownDuration zero bypasses transfer lock while stale records may remain`
- Investigation Result: SAFE.
- Trace: `startCooldown()` requires `_shares <= balanceOf(msg.sender)` (`src/LockedTrancheStrategy.sol:160`). Active transfers compute non-cooled shares from current balance and reject moving cooled shares (`src/LockedTrancheStrategy.sol:223`). Withdraw/redeem paths call `_postWithdrawHook()` through `BaseHooks`, deleting or decrementing the record by burned shares (`src/LockedTrancheStrategy.sol:196`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:41`). Shutdown and `cooldownDuration == 0` intentionally bypass both withdrawal limit and transfer lock (`src/LockedTrancheStrategy.sol:133`, `src/LockedTrancheStrategy.sol:219`), so stale records in those modes do not drive an unsafe consumer.

**[SGI-SAFE-6] Reserve value/address split is an intentional external-value model**

- Gap Type: SYNC_GAP
- Source Annotation: `SYNC_GAP: reserve value can move without controller writes`
- Investigation Result: BENIGN.
- Trace: the stored `reserveVault` address is configuration, while reserve assets are always read live via `convertToAssets(balanceOf(controller))` (`src/TrancheController.sol:339`). Migration cannot orphan assets in the old vault because `setReserveVault()` requires the previous vault's controller share balance to be zero (`src/TrancheController.sol:224`). Loss draws use `previewWithdraw()`/`maxRedeem()` and share-exact `redeem()` to bound ERC4626 rounding (`src/TrancheController.sol:574`).

**[SGI-SAFE-7] Yearn withdraw mirror matches the pinned local vault source**

- Gap Type: SYNC_GAP
- Source Annotation: `SYNC_GAP: exactness depends on upstream Yearn implementation and resolved _strategies array`
- Investigation Result: BENIGN.
- Trace: the project's remapping resolves `@yearn-vaults/` to `lib/yearn-vaults-v3/contracts/`. The library follows the pinned `VaultV3.vy` `_max_withdraw` model: paused returns zero, owner balance defines max assets, idle funds are counted first, each queue strategy checks activation and current debt, unrealized loss is assessed and capped by strategy withdraw limit, max-loss breaks the queue, and the hook receives the resolved queue (`src/libraries/VaultV3WithdrawLimit.sol:17`; `lib/yearn-vaults-v3/contracts/VaultV3.vy:560`). Upstream changes remain a maintenance risk, not an exploitable in-repo semantic gap.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| None | N/A | No exploitable semantic gap confirmed | N/A | N/A | N/A | N/A |

Return: DONE: 6 sync gaps, 1 accumulation exposures, 8 conditional writes, 1 cluster gaps - 16 total flags dispositioned, 0 exploitable
