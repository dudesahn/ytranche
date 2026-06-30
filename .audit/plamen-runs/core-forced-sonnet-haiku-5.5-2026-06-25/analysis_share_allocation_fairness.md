# Share Allocation Fairness Analysis

## Scope and Methodology

Reviewed only in-scope production contracts and dependency semantics needed for share accounting:

- `src/TrancheController.sol`
- `src/TrancheStrategy.sol`
- `src/LockedTrancheStrategy.sol`
- `src/Hook.sol`
- `src/periphery/Keeper.sol`
- Yearn TokenizedStrategy/BaseHooks deposit, withdraw, report, and conversion ordering from `lib/` as dependency semantics.

Did not read other `analysis_*.md` files.

## Mechanism Classification

The protocol uses an epoch-like keeper settlement model layered over ERC4626 tranche shares:

- Intra-tranche user shares are ERC4626/Yearn TokenizedStrategy shares priced from `TrancheStrategy._strategyTotalAssets()`, which returns `CONTROLLER.liveAssets(address(this))`.
- Tranche-level target accrual is time-based in `TrancheController._liveAssetsView()`.
- Waterfall profit/loss allocation is keeper-triggered in `TrancheController.settle()`.
- Excess profit is recorded to `pendingExcess` during settlement, but intentionally excluded from `liveAssets()` until the tranche reports and calls `realizeExcess()`.
- Locked tranches add a per-user cooldown bucket, but cooled shares remain economically active and use the same ERC4626 share supply.

## Findings

### [SAF-1] Late deposits between `settle()` and `report()` dilute already-settled pending excess

**Severity:** High

**Allocation mechanism type:** Epoch/settlement-based profit allocation with ERC4626 pro-rata shares.

**Time weighting:** Missing for `pendingExcess` ownership. A holder's right to a settled excess distribution is represented only at tranche level, not per share or per holder at settlement time.

**Affected code:**

- `TrancheController.settle()` records profit into tranche-level `pendingExcess` based on `excessShareBps`.
- `TrancheController.liveAssets()` and `_liveAssetsView()` exclude `pendingExcess`.
- `TrancheStrategy._strategyTotalAssets()` returns only `CONTROLLER.liveAssets(address(this))`.
- `TrancheStrategy._harvestAndReport()` realizes `pendingExcess` only during `report()`.
- `Keeper.settleAndReport()` batches the safe path, but `TrancheController.settle()` is independently callable by any keeper.

**Issue:**

After a profitable `settle()`, a tranche's already-allocated excess sits in `pendingExcess`. That amount is included in system claims for later settlement, but it is not included in the tranche strategy's live NAV used by ERC4626 share pricing. Deposits are still allowed after `settle()` and before the tranche's next `report()`. A late depositor can therefore mint shares at a price that ignores profit already assigned to the tranche, then receive a pro-rata share of that historical profit when `report()` realizes it into `baselineAssets`.

This is not only a UI/display lag. It changes ownership of already-settled profit.

**Concrete sequence:**

1. B tranche has 100 shares outstanding and `liveAssets(B) = 100`.
2. Yearn main vault earns profit. Keeper calls `TrancheController.settle()`.
3. Settlement assigns 20 assets of excess to B: `pendingExcess(B) = 20`.
4. Before B's `report()`, attacker deposits 100 assets into B.
5. Because `TrancheStrategy._strategyTotalAssets()` returns `liveAssets(B)` and excludes `pendingExcess`, ERC4626 pricing sees 100 assets backing 100 shares. The attacker receives about 100 new shares.
6. B now has 200 shares and `pendingExcess(B) = 20`.
7. Keeper reports B. `realizeExcess()` moves the 20 into `baselineAssets`; the 20 is now spread over all 200 shares.
8. The attacker captures 10 assets of excess that accrued and was settled before they joined. Original holders lose the same 10 assets of settled upside.

The empty-tranche variant is worse:

1. A tranche has zero supply but a nonzero `excessShareBps`.
2. `settle()` assigns `pendingExcess` to that tranche.
3. The first depositor enters before `report()` at a 1:1 zero-supply price.
4. The next `report()` realizes all pending excess to that depositor's shares.

**Who benefits:** A depositor who enters a tranche after profitable settlement but before that tranche reports.

**Who is harmed:** Holders who owned the tranche at settlement time and should have received the settled excess.

**Why existing batching is insufficient:**

`Keeper.settleAndReport()` performs `settle()` and then reports every tranche in one transaction, which avoids public interleaving for that specific path. However, `TrancheController.settle()` is exposed independently to `KEEPER_ROLE`, and individual tranche `report()` calls are also separate keeper operations. Any operational use of standalone `settle()`, failed/partial report execution, keeper misconfiguration, or delayed reporting creates the exploitable window.

**Recommended fix:**

Close the pricing gap by making settled excess non-dilutable before new shares can enter. Viable approaches:

- Include `pendingExcess` in the tranche's ERC4626 pricing surface, with care to preserve intended Yearn profit-locking behavior.
- Force realization/checkpoint before deposits and mints when `pendingExcess > 0`.
- Restrict deposits into a tranche while it has nonzero `pendingExcess`.
- Remove or tightly gate standalone `settle()` so settlement and all reports are atomic and cannot leave publicly depositable pending excess.

The strongest accounting fix is to represent pending excess in share price or per-share checkpoints, because it remains correct even if a report is delayed.

## Required Checklist

| Step | Completed | Notes |
|------|-----------|-------|
| Classify allocation mechanism | Yes | Epoch/keeper settlement plus ERC4626 pro-rata shares; cooldown is a withdrawal lifecycle overlay. |
| Late entry attack model | Yes | Finding [SAF-1]. Late deposits can capture `pendingExcess` settled before entry. |
| Cross-address deposit model | Yes | Inherited ERC4626 deposits can mint to a receiver, but the exploit does not require `receiver != msg.sender`; default receiver state is normal zero balance. |
| Pre-setter timing model | Yes | Target-rate setter accrues old rate first. Excess-share setter affects future settlements only. Governance can still materially alter future allocation, but no untrusted timing issue found there. |
| Pre-configuration state analysis | Yes | Unregistered strategies cannot route assets through controller because `depositFromTranche` requires `onlyTranche`; default hook limits are opt-in zero. |
| Queue position and batch processing | N/A | No user deposit queue/batch allocator; keeper batch reporting exists. The issue is the gap between settlement and report, not queue order. |
| Share redemption symmetry | Yes | Mint/redeem use TokenizedStrategy conversions against `liveAssets`; baseline debit and vault redemption are symmetric for realized live NAV, but pending excess is excluded and creates [SAF-1]. |
| Aggregate constraint coherence | Yes | Total `excessShareBps` is checked on registration and setter with `<= 10_000`. |

## No-Finding Notes and Residual Risk

- Baseline target accrual is priced into ERC4626 conversions because TokenizedStrategy write flows call `_accrue()` before deposits, mints, withdrawals, and redeems, and `strategyTotalAssets()` reads controller `liveAssets()`.
- `withdrawFromTranche()` accrues and debits only the caller tranche's baseline; vault redemption shortfall is passed to the redeemer through actual assets received. This avoids a straightforward stale-loss withdrawal subsidy inside a tranche.
- Locked cooldown shares remain economically active and cannot be transferred while reserved in an active cooldown. The cooldown layer does not itself reassign settled profit, but it inherits [SAF-1] if deposits occur while pending excess exists.
- Reserve draws happen only during settlement and are not a direct redemption source. This avoids first/last withdrawers draining reserve support outside the waterfall.
- If aggregate excess shares are configured below 100%, repeated settlements can continue surfacing the unallocated remainder as future profit, as the controller comments describe. This is a governance/parameter design risk rather than a separate untrusted-user finding in this pass.
