# Invariants

## Deposit Flow

INV-D1: A registered tranche deposit must increase that tranche baseline by the exact asset amount routed to the main vault.
- Relied on by: `TrancheController.depositFromTranche`, tranche share pricing, settlement PnL.
- Violated if: fee-on-transfer/rebasing token behavior causes received assets to differ from `_amount`, or `VAULT.deposit` accepts a different amount than recorded.

INV-D2: User deposits must be priced from a NAV that includes value already assigned to the tranche.
- Relied on by: inherited ERC4626 deposit/mint, `TrancheStrategy._strategyTotalAssets`.
- Violated if: deposits occur while `pendingExcess` exists but before `report()` realizes it. This was PoC validated.

INV-D3: Hook deposit caps must bound the same value that product policy intends to cap.
- Relied on by: `Hook.depositCap`, `Hook._vaultDepositLimit`.
- Violated if: cap policy means full claim including pending excess but the hook sees tranche `totalAssets()` excluding pending excess.

## Withdrawal Flow

INV-W1: A withdrawal from a tranche should not let a lower-priority holder escape a known but unsettled junior-first loss.
- Relied on by: waterfall economics and priority ordering.
- Violated if: `withdrawCap` only checks main-vault deliverability while `backingAssets() < totalClaims()`. This was PoC validated.

INV-W2: The tranche withdrawal cap must match the callable withdrawal semantics users/integrators rely on.
- Relied on by: ERC4626 `maxWithdraw/maxRedeem`, frontend routing, inherited loss handling.
- Violated if: hook capacity is positive but actual no-loss withdraw path reverts or delivers less than expected.

INV-W3: Reserve support is settlement-time only and must not be consumed by user withdrawals.
- Relied on by: reserve accounting and loss waterfall.
- Verified by tests around reserve untouched by redemption.

## Settlement Flow

INV-S1: Settlement loss order must be reserve, then junior-to-senior pending excess, then junior-to-senior baseline.
- Relied on by: senior/junior risk model.
- Violated if: users can transact against stale claims before settlement or if reserve draw fails after partially mutating state.

INV-S2: Profit assigned as `pendingExcess` must be realized exactly once into tranche baseline.
- Relied on by: `settle`, `realizeExcess`, tranche report accounting.
- Violated if: the same unallocated surplus can be redistributed repeatedly or if deposits can buy into pending excess before realization.

INV-S3: Frozen tranches must not accrue target yield until an explicit management unfreeze or strictly profitable settlement.
- Relied on by: post-loss accounting.
- Existing tests cover this; observability remains a separate low-risk concern if profitable settlement clears `frozen` without an event.

## Role / Authority Flow

INV-R1: Core role handoffs must be two-step to the nominated account only.
- Relied on by: governance/default-admin safety.
- Violated because pending holder can call `grantRole(liveRole, arbitraryAccount)`. This was PoC validated.

INV-R2: Pending core-role authority must be consumed after a successful claim.
- Relied on by: no latent old nominee.
- Violated because `_grantTwoStepRole` revokes pending from `account`, not from `msg.sender`. This was PoC validated.

INV-R3: Core live roles must never have zero members through a reachable admin path.
- Relied on by: governance recovery and default admin recovery.
- Violated because inherited `revokeRole` lets the pending-role admin revoke the sole live holder. This was PoC validated.

INV-R4: Tranche hook rotation authority should track live governance.
- Relied on by: ability to repair or replace policy hooks after governance transfer.
- Violated because `TrancheStrategy` stores immutable `GOVERNANCE`. This was PoC validated.

## Cooldown Flow

INV-C1: Shares in cooldown must remain economically active but non-transferable.
- Relied on by: locked tranche exit policy.
- Existing tests cover active cooldown transfer restriction and unchanged controller NAV.

INV-C2: Cooldown availability must be bounded by both matured shares and the hook withdrawal cap.
- Relied on by: locked exit liquidity control.
- Implemented in `LockedTrancheStrategy.availableWithdrawLimit`.

INV-C3: Stored cooldown shares must equal the user-requested share amount.
- Relied on by: transfer blocking and post-withdraw cooldown consumption.
- Forge lint flags unsafe downcasts to `uint128`; practical exploitability requires an extreme share supply above `type(uint128).max`.
