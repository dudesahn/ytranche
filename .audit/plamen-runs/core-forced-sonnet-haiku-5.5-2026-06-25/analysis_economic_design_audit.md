# Economic Design Audit

Scope: in-scope production contracts only, focused on `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, `Hook`, and `VaultV3WithdrawLimit`. Tests were consulted only as documentation of intended defaults where needed. No network, MCP, curl, or wget used.

## Methodology Summary

### Monetary Parameter Boundary Analysis

| Parameter | Setter | Min Value | Max Value | Enforced? | Impact at Min | Impact at Max |
|---|---|---:|---:|---|---|---|
| `_targetBps` | `registerTranche`, `registerTrancheAt`, `setTrancheTargetBps` | 0 | 65,535 (`uint16`) | Type-only; no economic cap | Target accrual is zero; tranche only receives excess share if configured | `_bpsToPerSecondWad` annualizes to 655.35%/yr simple per-second accrual; high rates can rapidly outpace Yearn yield and force losses/freeze at settlement |
| `_excessShareBps` | `registerTranche`, `registerTrancheAt`, `setTrancheExcessShareBps` | 0 | 10,000 aggregate | Aggregate `<= MAX_BPS` only | Tranche receives no excess; if all are zero, excess remains unallocated in main vault | Full positive PnL can be allocated to one or more tranches |
| `reserveVault` | `setReserveVault`, `withdrawReserve`, `fundReserve` | zero address / zero shares | unbounded funded reserve | Asset check only for new vault; old vault must be empty | No settlement reserve support | Larger first-loss buffer, but only settlement-time, not withdrawal-time support |
| `depositLimits[target]` | `Hook.setDepositLimit` | 0 | `uint256.max` | Target nonzero only | Deposits disabled by aggregate cap | Aggregate cap effectively disabled unless rate limit binds |
| `depositRateLimit[target]`, `withdrawRateLimit[target]` | `Hook.setDepositRateLimit`, `Hook.setWithdrawRateLimit` | 0 | `uint128.max` | Target nonzero only | Flow disabled for that bucket | Per-window flow effectively unbounded for normal asset scales |
| `rateLimitWindow` | `Hook.setRateLimitWindow` | 1 second | `uint256.max` | Must be nonzero | Rate buckets roll almost continuously | Bucket rollover may be practically unreachable |
| `cooldownDuration` | `LockedTrancheStrategy.setCooldownDuration` | 0 | 30 days | Yes | Locked tranche exits become base strategy exits | Users must wait up to 30 days before exit window |
| `withdrawalWindow` | `LockedTrancheStrategy.setWithdrawalWindow` | 1 day | `uint256.max` | Min only | Matured cooldown expires quickly | Matured cooldown can remain valid indefinitely in practice |

Tags:

- `[BOUNDARY:targetBps=65535 -> outcome=baseline can accrue 655.35%/yr before settlement loss/freeze]`
- `[BOUNDARY:excessShareTotal=1 -> outcome=partial unallocated excess is slowly recycled to configured recipients]`
- `[BOUNDARY:withdrawRateLimit=uint128.max -> outcome=Hook does not economically enforce priority; only vault liquidity binds]`

### Economic Invariants

| Invariant | Parameters Involved | Can Admin Break It? | Functions That Assume It |
|---|---|---|---|
| Senior tranches should be protected from junior/equity exits during reflected loss states | Priority order, withdraw caps, settlement timing | Partially; keeper timing and hook caps can affect exposure, but users can withdraw before settlement if limits allow | `withdrawFromTranche`, `settle`, `withdrawCap`, `availableWithdrawLimit` |
| Profit in excess of target should be allocated exactly according to configured `excessShareBps`, with unassigned share staying unassigned or explicitly reserved | `excessShareBps` totals, `pendingExcess` | Yes; configuring total below 10,000 triggers recycling behavior | `settle`, `totalClaims`, `realizeExcess` |
| Reserve is first-loss protection only at settlement and should not be assumed to fund withdrawals | `reserveVault`, `withdrawReserve`, keeper timing | Yes; reserve can be zero/swept, and withdrawals do not use it | `withdrawFromTranche`, `settle`, `trancheCoverage` |
| Hook withdraw capacity should not advertise economically unsafe exits | Withdraw rate limits, Yearn vault liquidity mirror | Yes; large limits allow first-come exits regardless of tranche seniority | `Hook.withdrawCap`, `TrancheStrategy.availableWithdrawLimit`, `LockedTrancheStrategy.availableWithdrawLimit` |

### Rate/Supply Interaction Matrix

| Parameter A | Parameter B | Interaction | Can A*B Produce Extreme Output? |
|---|---|---|---|
| High target rate | Slow keeper settlement | Baselines compound linearly by elapsed seconds until settlement | Yes. Claims can grow far beyond backing, then freeze/loss socialization occurs only when keeper settles |
| Partial aggregate excess share | Repeated `settle()` before report or new PnL | Unallocated remainder remains in `vaultAssets()` and is measured as new PnL after pending claims increase | Yes. Any nonzero aggregate share eventually captures nearly all unassigned excess |
| High withdraw limits | Reflected but unsettled Yearn loss | Withdrawals debit caller baseline and redeem main-vault assets without tranche-priority coverage checks | Yes. Junior can remove liquid backing before waterfall settlement |

Fee formula analysis: no local fee-rate setter or explicit local fee deduction was found in the scoped production contracts. Inherited Yearn TokenizedStrategy fee behavior exists outside this local code and was not expanded here.

Emission/inflation analysis: no emission, rebase, or inflation minting mechanism was found in the scoped production contracts beyond inherited strategy share mint/burn mechanics.

## Findings

### [EDA-1] Junior tranches can withdraw before settlement and bypass the loss waterfall

Severity: High

Affected code:

- `src/TrancheController.sol:413-437` (`withdrawFromTranche`)
- `src/TrancheController.sol:482-562` (`settle`)
- `src/Hook.sol:183-189` (`withdrawCap`)
- `src/LockedTrancheStrategy.sol:130-145` (`availableWithdrawLimit`)

The tranche waterfall is enforced only inside `settle()`. User withdrawals do not check `trancheCoverage`, priority, senior claims, unsettled PnL, or whether the calling tranche is junior to other outstanding claims. `withdrawFromTranche()` accrues and debits only the caller's own `baselineAssets`, then redeems from the shared Yearn vault and transfers whatever underlying is received to that tranche.

`Hook.withdrawCap()` bounds the flow by per-tranche rate limit and `CONTROLLER.vaultMaxWithdraw()`, but that is a liquidity check, not a tranche-priority solvency check. `LockedTrancheStrategy.availableWithdrawLimit()` further caps by matured cooldown shares, but once a junior user's cooldown is mature, the same issue applies.

Concrete trace:

1. Senior A has claim 100 and junior/equity E has claim 100; controller has 200 assets in the Yearn main vault.
2. Yearn vault value falls to 150 before keeper settlement. This loss is reflected in `vaultAssets()` / redeemable vault value, but controller tranche baselines still sum to 200.
3. E withdraws 100 before `settle()`. `withdrawFromTranche()` debits E baseline from 100 to 0 and redeems 100 of main-vault assets if `vaultMaxWithdraw()` and Hook limits allow it.
4. The system now has 50 main-vault assets backing A's 100 claim.
5. Keeper later calls `settle()`. The loss waterfall starts with junior E, but E has no remaining baseline/pending claim. The remaining 50 loss is pushed to senior A.

Impact:

Junior/equity holders can rationally monitor Yearn losses or adverse `vaultAssets()` changes and exit before settlement, externalizing losses to senior tranches without violating access control. This breaks the core economic invariant that losses are absorbed junior-to-senior after reserve support. The reserve does not mitigate this path because `withdrawFromTranche()` explicitly does not source withdrawals from reserve, and reserve protection is only applied in `settle()`.

Why this is not just keeper trust:

Even with honest keepers, losses can become reflected between settlements. Any time window where `vaultAssets() < totalClaims()` and junior withdrawals are still permitted creates a race. Larger Hook withdraw limits and short/disabled cooldowns increase exploitability; mature cooldown buckets on locked junior tranches are enough for the exit path.

Recommendation:

Gate withdrawals by priority-aware coverage, or force a settlement/checkpoint before withdrawals when `vaultAssets() < totalClaims()` or when coverage of the withdrawing tranche is below its claim. A conservative design is:

- compute current coverage senior-first using `vaultAssets() + reserveAssets()`;
- allow a tranche to withdraw only up to its covered claim after all senior claims are satisfied;
- for junior/equity tranches, require keeper settlement or apply an inline loss haircut before redeeming from the shared vault.

If the intended design is first-come withdrawal liquidity rather than strict tranche priority, document that seniority applies only at keeper settlement and not to withdrawal races; that is a material product/economic assumption.

### [EDA-2] Partial excess-share configurations recycle unallocated profit into configured recipients over repeated settlements

Severity: Medium

Affected code:

- `src/TrancheController.sol:245-252` (`setTrancheExcessShareBps`)
- `src/TrancheController.sol:482-518` (`settle` profit path)
- `src/TrancheController.sol:352-357` (`totalClaims`)
- `src/TrancheController.sol:447-457` (`realizeExcess`)

The controller allows aggregate `excessShareBps` to be less than `MAX_BPS`. The profit-path comment says any remainder stays in the main vault. However, the remainder is not tracked as protocol-owned surplus or reserve. It remains in `vaultAssets()`, while only allocated shares are added to `pendingExcess`; because `pendingExcess` is included in future settlement claims, the next `settle()` measures the old unallocated remainder as fresh positive PnL and allocates a fraction of it again.

Concrete computation:

Assume `vaultAssets() - totalClaims() = 100` and aggregate `excessShareBps = 5,000`.

| Settle | Positive PnL measured | Allocated to `pendingExcess` | Unallocated remainder still in vault |
|---:|---:|---:|---:|
| 1 | 100.00 | 50.00 | 50.00 |
| 2 | 50.00 | 25.00 | 25.00 |
| 3 | 25.00 | 12.50 | 12.50 |
| n | geometric | approaches 100.00 total allocated | approaches 0 |

`[BOUNDARY:excessShareTotal=5000 -> effective_allocated_after_repeated_settle≈10000]`

With any nonzero aggregate excess share below 10,000, repeated settlements can asymptotically allocate nearly all unassigned profit to the configured excess recipients. The lower the configured total share, the slower the leak, but the direction is the same. This is visible even without reports because pending excess is included in `totalClaim`; reports only move pending excess into baseline.

Impact:

Configurations that intentionally reserve some excess for the system, a treasury, future losses, or unassigned holders do not preserve that economic intent. Keepers control settlement timing, so a keeper or a tranche holder aligned with the keeper can accelerate allocation of unassigned surplus by calling settlement repeatedly when no new PnL occurred.

Recommendation:

Track unallocated excess explicitly. Options:

- require aggregate `excessShareBps == MAX_BPS` whenever profit allocation is active;
- add an `unallocatedExcess` / protocol surplus liability included in `totalClaims()` so it is not repeatedly reclassified as new PnL;
- route the remainder to reserve or a configured recipient during the same settlement and include that destination in accounting.

## VAULT_ACCOUNTING Breadth Checks

| Check | Result |
|---|---|
| Share price under deposit/withdraw | Tranche share price is inherited from TokenizedStrategy while assets come from `CONTROLLER.liveAssets()`. Deposits/withdrawals mutate controller baseline through `_deployFunds`/`_freeFunds`. No first-depositor local override was found. |
| Share price after profit report | Positive settlement goes to `pendingExcess`, excluded from `liveAssets()` until `report()` calls `realizeExcess()`. This intentionally uses Yearn profit locking, but makes settlement/report ordering economically sensitive. |
| Share price after loss report | Loss settlement reduces pending then baseline and freezes affected tranches. Pre-settlement withdrawals can bypass that loss allocation; see [EDA-1]. |
| Time-decay state consistency | Local cooldown windows are time gates, not value decay. Inherited Yearn profit unlock/fee behavior is external to scoped source. |
| First depositor / re-entry | No local virtual-share/dead-share logic was found; inherited TokenizedStrategy semantics control first-depositor behavior. Direct donation to controller via vault shares can affect `vaultAssets()` and settlement PnL, but this is a donation-to-holders vector unless combined with other timing assumptions. |
| Fee source analysis | No local fee accumulator/claim path in scoped contracts. Factory stores `performanceFeeRecipient` for future deployed strategies, but fee math is inherited/external. |
| Withdrawal fairness under stress | Fails for tranche priority: liquidity is first-come through Hook/vault caps, while loss priority is delayed until `settle()`; see [EDA-1]. |

## No-Finding / Residual Risk Notes

- Default test/documented setup uses A excess 0, B excess 4000, E excess 6000, totaling 10,000 bps, so [EDA-2] does not trigger under that default. The code and README allow lower totals, and the implementation comment explicitly contemplates `sum < MAX_BPS`.
- Reserve ERC4626 accounting is heavily dependent on same-asset, synchronous, redeemable behavior. The controller checks `asset()` on set and uses balance deltas on redeem, but it does not enforce low-risk, non-fee, non-paused, non-async semantics.
- Hook rate limits are caller-keyed and asset-denominated. This is coherent for the documented call paths but does not enforce economic seniority.
- High target rates are type-bounded only. That is governance-trust risk rather than an untrusted exploit path, but target rates directly determine when settlement produces losses/freeze.

Findings written: 2.
