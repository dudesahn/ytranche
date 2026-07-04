# Shortcut handler proposals for Fizz reachability

Scope inspected: `test/fizz/**/*.sol`, `src/TrancheController.sol`, `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`, `src/Hook.sol`, `src/periphery/Keeper.sol`, and representative `context_output/src/**` contract/function summaries.

The current Fizz harness exposes the raw user operations plus broad management setters, but it mostly relies on random interleavings to assemble deeper preconditions. The most valuable additions are legitimate sequence helpers that bundle existing user/admin/keeper operations already used in the deterministic tests.

## 1. Generic deposit-to-tranche sequence helper

Add a public handler such as:

```solidity
function shortcut_depositToTranche(uint8 trancheSeed, uint256 amountSeed, address receiverSeed) public
```

Suggested behavior:

- Map `trancheSeed` to A/B/E.
- Clamp assets to `[1, MAX_ACTION_AMOUNT]`.
- Map receiver to a known actor.
- Mint assets to `actor`, approve the selected tranche, call `deposit`.
- Track the appropriate ghost counter, including E deposits. Current ghosts only distinguish base/locked and current handlers only expose A/B direct deposits, leaving E underused even though E is registered and carries 60% excess share.

Why it helps:

- Builds non-zero supply in all three priority buckets.
- Lets fuzzing reach E pending-excess, junior-first loss, zero/non-zero supply split, and keeper report paths.
- Keeps operations legitimate: normal ERC20 minting in harness, actor approval, public `deposit`.

## 2. Seeded A/B/E capital stack helper

Add a higher-level setup helper:

```solidity
function shortcut_seedCapitalStack(uint256 aSeed, uint256 bSeed, uint256 eSeed, uint256 reserveSeed) public
```

Suggested behavior:

- Deposit bounded non-zero amounts into A, B, and E for distinct actors.
- Optionally fund reserve with bounded non-zero assets.
- Use deterministic actors, e.g. A/alice, B/bob, E/eve, or derive from seeds.
- Do not write controller internals.

Why it helps:

- Many controller branches need a complete capital stack before they are meaningful: reserve-first loss, E/B/A reverse-priority loss, B/E excess split, and `trancheCoverage`.
- Current random calls can end up with only A/B deposits or no E supply, which misses ordinary waterfall states.

## 3. Legitimate risky PnL handler

Expose the same mock-compatible PnL operation used by `Setup`:

```solidity
function shortcut_simulateProcessedPnL(int256 deltaSeed) public
function shortcut_simulateUnprocessedPnL(int256 deltaSeed) public
function shortcut_processVaultReport() public
```

Suggested behavior:

- Bound profit/loss to available strategy assets for negative deltas.
- For profit: mint underlying to `riskyStrategy`.
- For loss: burn underlying from `riskyStrategy`, bounded by its asset balance.
- Call `riskyStrategy.report()` as keeper.
- For processed PnL, call `mainVault.process_report(address(riskyStrategy))`.
- For unprocessed PnL, stop before `process_report`.

Why it helps:

- `controller.settle()` is mostly a no-op unless main-vault NAV differs from claims.
- Processed PnL reaches profit/loss settlement branches.
- Unprocessed PnL reaches Hook/main-vault withdraw-limit paths where strategy NAV is marked down but vault accounting has not processed it.
- This is legitimate for this harness because `MockStrategy`, `MockMainVault`, and test `Setup` already model PnL this way.

## 4. Settle/report cadence shortcuts

Add separate and combined cadence helpers:

```solidity
function shortcut_settleTwice() public
function shortcut_settleThenReport() public
function shortcut_profitSettleThenKeeperReport(uint256 profitSeed) public
function shortcut_lossSettleThenProfitSettle(uint256 lossSeed, uint256 profitSeed) public
```

Suggested behavior:

- `settleTwice`: prank keeper and call `controller.settle()` twice.
- `settleThenReport`: call `controller.settle()`, disable tranche health checks as existing `_fizzReportTranches()` does, then report A/B/E.
- `profitSettleThenKeeperReport`: ensure non-zero B/E supply, simulate processed profit, call `keeperContract.settleAndReport()`.
- `lossSettleThenProfitSettle`: seed stack, simulate processed loss, settle, then simulate processed profit and settle.

Why it helps:

- Reaches pending-excess creation, no-double-distribution, pending-excess realization in `_harvestAndReport`, and automatic accrual resume after profitable settlement.
- Current `keeper_settleAndReport` is useful but often called before profit/loss preconditions exist.

## 5. Cooldown lifecycle helper for locked tranches

Current locked handlers mature cooldowns for the current actor on B only. Add a reusable helper for B/E:

```solidity
function shortcut_lockedDepositCooldownWithdraw(
    uint8 lockedSeed,
    uint256 depositSeed,
    uint256 cooldownSharesSeed,
    uint256 withdrawSeed,
    address receiverSeed
) public
```

Suggested behavior:

- Map `lockedSeed` to B or E.
- Deposit to the selected locked tranche if the actor has no balance.
- Start cooldown for bounded shares.
- Warp to `cooldownEnd + 1`.
- Withdraw/redeem a bounded amount within the available cooled limit.
- Optionally call a sibling helper that warps to `windowEnd + 1` and then attempts transfer/cancel/start-new-cooldown.

Why it helps:

- Reaches mature cooldown and post-withdraw cooled-share decrement/delete branches.
- Reaches stale-window behavior and expired-cooldown transfer behavior.
- Exercises E locked-tranche cooldown paths, which the current B-only helper does not cover.
- All operations are real user calls: deposit, startCooldown, time advance, withdraw/redeem/transfer.

## 6. Cooldown overwrite and transfer-lock helper

Add:

```solidity
function shortcut_cooldownOverwriteAndTransfer(uint8 lockedSeed, uint256 firstSeed, uint256 secondSeed, address toSeed) public
```

Suggested behavior:

- Ensure selected B/E actor has shares.
- Start cooldown for a first bounded amount.
- Optionally transfer only non-cooled shares to another actor.
- Start cooldown again with a second bounded amount.
- Attempt transfer of a bounded amount after the overwrite.

Why it helps:

- Reaches `startCooldown` overwrite semantics and `_preTransferHook` branches for cooled/non-cooled shares.
- Validates active cooldowns block only cooled shares, not the full balance.

## 7. Reserve funding, reserve loss, and reserve sweep helpers

Add:

```solidity
function shortcut_fundReserveAndSettleLoss(uint256 reserveSeed, uint256 lossSeed) public
function shortcut_markReserveDownAndSettle(uint256 reserveSeed, uint256 burnSeed, uint256 lossSeed) public
function shortcut_withdrawReserveShares(uint256 sharesSeed, address receiverSeed) public
```

Suggested behavior:

- Fund reserve through `controller.fundReserve` with actor-minted assets.
- For reserve markdown, burn bounded assets from `reserveVault` to reduce reserve NAV.
- Simulate processed risky loss and settle.
- For withdraw reserve, clamp to `reserveVault.balanceOf(address(controller))`, prank governance, call `controller.withdrawReserve`.

Why it helps:

- Reaches reserve-first loss absorption, full reserve drain, residual loss to tranches, and governance reserve sweep.
- Tests reserve accounting separately from user withdrawals, matching the production rule that redemptions do not touch reserve directly.

## 8. Hook binding-limit sequence helpers

Current `hook_secondary` can set limits, but random values rarely create the used-then-blocked-then-rollover shape. Add targeted sequences:

```solidity
function shortcut_depositRateLimitRollover(uint8 targetSeed, uint256 limitSeed) public
function shortcut_withdrawRateLimitRollover(uint8 trancheSeed, uint256 limitSeed) public
function shortcut_lowerRateBelowUsed(uint8 targetSeed, uint256 firstUseSeed, uint256 lowerLimitSeed) public
function shortcut_sharedMainVaultDepositCap(uint256 capSeed, uint256 firstDepositSeed) public
```

Suggested behavior:

- Set `rateLimitWindow` to a small bounded window, e.g. 1 hour.
- Set a finite deposit or withdraw rate limit on a tranche or main vault.
- Consume part/all of the bucket with real deposit/withdraw.
- Lower the rate below used amount or attempt another operation in-window.
- Warp past the window and try a small operation again.

Why it helps:

- Reaches `_consume` success/revert, `_rateLimitAvailable` rollover, used-greater-than-rateLimit floor-to-zero, per-target bucket isolation, and main-vault shared cap behavior.
- Keeps the operations legitimate: management config followed by user deposits/withdrawals.

## 9. Hook aggregate deposit-limit helper

Add:

```solidity
function shortcut_depositLimitNearCap(uint8 targetSeed, uint256 capSeed, uint256 firstSeed, uint256 secondSeed) public
```

Suggested behavior:

- Set finite `depositLimit` for A/B/E or main vault.
- Deposit an amount near the limit.
- Try a second deposit that is clamped around the remaining headroom.
- For B/E, optionally run profit settle/report between deposits so `totalAssets()` changes under the cap.

Why it helps:

- Reaches `_depositLimitAvailable` edge cases and the difference between pending excess before report and realized NAV after report.
- Particularly useful for B/E where pending excess is excluded until report.

## 10. Main-vault direct ingress helper

Add:

```solidity
function shortcut_directMainVaultDeposit(uint256 assetsSeed, address receiverSeed, bool allowOrOpen) public
```

Suggested behavior:

- Optionally set `hook.open(true)` or allow-list the mapped receiver.
- Mint/approve asset to `mainVault`.
- Call `mainVault.deposit`.

Why it helps:

- Exercises Hook `available_deposit_limit` and `post_deposit` when `msg.sender == address(VAULT)`, rather than only tranche-routed deposits where receiver is the controller.
- Reaches open/allowed gate behavior and the main-vault deposit bucket keyed by `address(VAULT)`.

## 11. Vault withdraw-limit helper with risky-strategy liquidity cap

Add:

```solidity
function shortcut_withdrawWithStrategyLimit(uint256 depositSeed, uint256 strategyLimitSeed, uint256 withdrawSeed) public
```

Suggested behavior:

- Deposit to A.
- Set `riskyStrategy.setWithdrawLimit(bound(...))` if available from the mock.
- Attempt withdraw/redeem up to `aTranche.maxWithdraw(actor)`.
- Optionally test a second in-window withdrawal after setting Hook main-vault withdraw rate limit.

Why it helps:

- Reaches `Hook.withdrawCap -> controller.vaultMaxWithdraw -> mainVault.maxRedeem/maxWithdraw` interaction.
- Distinguishes Hook rate caps from underlying strategy liquidity caps.

## 12. Keeper role/caller helper

Add:

```solidity
function shortcut_keeperCaller(uint8 callerSeed, bool grantRoleFirst) public
```

Suggested behavior:

- Map caller to keeper, governance, or a normal actor.
- Optionally grant `KEEPER_ROLE` to the mapped caller via management.
- Prank caller and call `keeperContract.settleAndReport()`.

Why it helps:

- Reaches both authorized and unauthorized Keeper paths, plus governance-superuser behavior.
- Current handler always pranks the configured `keeper`, so it cannot explore caller authorization branches.

## 13. Preferred implementation shape

Keep these as public Fizz handlers, not production changes. They should:

- Use existing helpers: `_mintAndApprove`, `toActor`, `toRegisteredTranche`, `_boundActionAmount`, `skipTime`, `_fizzReportTranches`.
- Prank only legitimate roles already present in `Setup`: `management`, `governance`, `keeper`, or the selected actor.
- Clamp all values to avoid overflow and excessive no-op/revert density.
- Prefer returning silently on missing preconditions only when the helper cannot cheaply create the precondition itself.
- Include E wherever the source contract is symmetric across registered locked tranches; the current handler surface gives E far less reachability than A/B.

Highest-impact shortlist:

1. `shortcut_seedCapitalStack`
2. `shortcut_simulateProcessedPnL`
3. `shortcut_settleThenReport` / `shortcut_profitSettleThenKeeperReport`
4. `shortcut_lockedDepositCooldownWithdraw` for B/E
5. Hook rate-limit rollover/lower-below-used helpers
6. Reserve fund/loss/sweep helpers
