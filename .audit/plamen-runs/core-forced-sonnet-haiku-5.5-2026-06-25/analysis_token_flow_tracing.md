# Token Flow Tracing Analysis

## Scope and Method

Focus area: token flow tracing for in-scope production EVM contracts only. Reviewed `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, `Hook`, `VaultV3WithdrawLimit`, interfaces, README/x-ray docs, and prior non-analysis scratchpad artifacts. Excluded `lib/`, `out/`, `cache/`, and `src/test/` except for recon context.

Core assets / share tokens:

| Token Type | Normal Entry | Normal Exit | Accounting Variable / Query | `balanceOf(this)` Used? | Unsolicited Possible? |
|---|---|---|---|---|---|
| Underlying `ASSET` | Strategy deposit -> controller `depositFromTranche`; `fundReserve`; reserve redeem | Controller transfers to strategy on withdraw; reserve/main vault deposits | `baselineAssets`, `pendingExcess`, controller balance deltas | Yes, balance deltas in `withdrawFromTranche` and `_drawReserveToMain` | Yes, direct ERC20 transfer to controller/tranches |
| Yearn main vault shares | `VAULT.deposit(..., controller)` from controller | `VAULT.redeem` in tranche withdrawals | `VAULT.balanceOf(controller)` -> `vaultAssets()` | Yes | Yes, direct share transfer or external vault deposit with receiver = controller |
| Reserve ERC4626 shares | `fundReserve` -> `reserveVault.deposit` | `_drawReserveToMain`; governance `withdrawReserve` | `reserveVault.balanceOf(controller)` -> `reserveAssets()` | Yes | Yes, direct reserve-share transfer |
| Tranche strategy shares | Inherited TokenizedStrategy deposit/mint | Inherited withdraw/redeem/burn; transfer | TokenizedStrategy share balances, cooldown records | Yes in locked cooldown checks | Yes, normal ERC20 transfer except active cooled shares |

## Findings

### [TF-1] Main-vault deposits to the controller can bypass direct-deposit gating and enter tranche accounting as untracked profit

**Severity**: Medium

**Step Execution**: Sections 1,2,3,4,5,5b,6,7,8,9,9d completed.

**Location**:
- `src/Hook.sol:196-208`
- `src/Hook.sol:227-244`
- `src/TrancheController.sol:328-346`
- `src/TrancheController.sol:482-518`

**Token flow**:

1. The main vault hook admits controller-receiver deposits without checking the actual sender:
   - `available_deposit_limit(address _receiver)` skips the closed/allow-list gate whenever `_receiver == address(CONTROLLER)`.
   - This is needed for tranche-routed controller deposits, but it also admits an arbitrary external Yearn main-vault call such as `VAULT.deposit(assets, address(CONTROLLER))`.
2. `post_deposit` only exempts reserve draws when `msg.sender == VAULT`, `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and `reserveDepositInProgress()` is true. A third-party deposit to the controller is not exempt, so it consumes the main-vault deposit bucket but still lands vault shares at the controller.
3. The controller has no tracked "principal from tranche deposit" amount for main-vault shares. `vaultAssets()` uses `VAULT.convertToAssets(VAULT.balanceOf(address(this)))`, so unsolicited main-vault shares immediately increase backing.
4. On `settle()`, the increased `vaultAssets()` is compared against tranche claims. Any positive delta is treated as protocol profit, unfreezes frozen tranches, and is allocated into `pendingExcess` by `excessShareBps`.

**Impact**:

An untrusted user can inject main-vault shares into the controller without going through a tranche deposit. This has three accounting effects:

- It bypasses the intended direct main-vault deposit gate when `open == false` and the sender is not allow-listed, because the gate checks receiver only.
- It consumes the shared main-vault deposit rate bucket, which can temporarily block legitimate tranche-routed deposits until the window resets.
- It converts an unsolicited donation into tranche waterfall profit. Even dust profit can trigger the profit branch and clear `frozen` on all frozen tranches, changing future accrual state without a governance/management action.

This is not a direct theft path because the attacker must provide real assets or transferable vault shares. It is still a token-flow accounting issue: the protocol cannot distinguish intended controller-owned vault shares from unsolicited shares, and the settlement path attaches economic meaning to the combined balance.

**Suggested fix**:

In the main-vault hook, distinguish controller-routed deposits by both sender and receiver. For normal tranche/reserve controller deposits, require `_sender == address(CONTROLLER)` as well as `_receiver == address(CONTROLLER)` before bypassing the closed/allow-list gate. For any other deposit targeting the controller, return `0` or require explicit allow-listing. If direct donations are intentionally supported, track them separately and do not let them auto-unfreeze tranches or consume the same route semantics as tranche principal.

## Mandatory Methodology Sections

### 1. Token Entry Points

- `ASSET` enters tranche strategies via inherited Yearn TokenizedStrategy deposit/mint, then controller via `depositFromTranche`.
- `ASSET` enters reserve via `fundReserve`.
- `ASSET` can arrive at controller as the return asset from `VAULT.redeem` and `reserveVault.redeem`.
- Yearn main-vault shares enter the controller through intended `VAULT.deposit` calls from the controller and through unsolicited transfers/direct deposits to controller.
- Reserve shares enter the controller through `reserveVault.deposit` and possible unsolicited reserve-share transfers.
- No native ETH `receive()` or `fallback()` handlers were found in scoped production contracts.

### 2. Token State Tracking

- Tranche principal and realized value are tracked in `baselineAssets`; settlement-only profit is tracked in `pendingExcess`.
- Main-vault backing is not separately tracked by deposits; it is queried from `VAULT.balanceOf(controller)` and `VAULT.convertToAssets`.
- Reserve backing is not separately tracked by deposits; it is queried from `reserveVault.balanceOf(controller)` and `reserveVault.convertToAssets`.
- Withdrawal and reserve draw paths use controller `ASSET.balanceOf` deltas to measure actual received assets from external vault redemptions.

### 3. Token Exit Points

- Tranche exits call controller `withdrawFromTranche`, debit `baselineAssets`, redeem Yearn vault shares, and transfer received `ASSET` to the tranche strategy.
- Reserve exits occur through `_drawReserveToMain` during loss settlement and governance `withdrawReserve` share sweep.
- Tranche shares exit user balances through inherited withdraw/redeem burns; locked strategy reduces cooldown shares after burns.
- No self-transfer accounting issue was identified in scoped local code; inherited TokenizedStrategy transfer semantics were not reimplemented here.

### 4. Token Type Separation

The controller separates underlying `ASSET`, Yearn main-vault shares, reserve shares, and tranche shares by interface. The main weak point is not type confusion, but untracked share ownership: Yearn and reserve share balances held by the controller are treated as protocol backing regardless of how they arrived.

### 5. Unsolicited Transfer Analysis

Unsolicited transfers are possible for all ERC20-like tokens if the token allows transfer. Direct `ASSET` transfers to the controller do not directly change `vaultAssets()` or `reserveAssets()`, but can affect balance-delta measurements if present around redeem flows. Direct Yearn vault share transfers or direct deposits with receiver = controller increase `vaultAssets()` and settlement PnL. Direct reserve-share transfers increase `reserveAssets()` and first-loss capacity.

### 5b. Unsolicited Transfer Matrix

| Token Type | Can Transfer To Protocol? | Changes Protocol Accounting? | Blocks Operations? | Triggers Side Effects? |
|---|---|---|---|---|
| `ASSET` underlying | Yes | Not in NAV directly; can affect balance-delta assumptions | Possible under non-standard/FOT behavior | Unknown token behavior |
| Yearn main-vault shares | Yes | Yes, increases `vaultAssets()` and settlement PnL | Can consume main-vault deposit bucket via direct deposit to controller | Yearn hook/report behavior unknown |
| Reserve vault shares | Yes | Yes, increases `reserveAssets()` and loss backstop | Can require governance sweep before reserve rotation | ERC4626 behavior unknown |
| Tranche shares | Yes, except active cooled shares from sender | Affects holder balances and cooldown availability | Active cooled shares block transfer amount | Inherited strategy behavior unknown |

### 6. Token Flow Checklist

| Token | Entry Points | Exit Points | Tracking Var | `balanceOf(this)` Used? | Unsolicited Possible? |
|---|---|---|---|---|---|
| `ASSET` | tranche deposit, reserve fund, vault/reserve redeem | strategy withdraw, vault/reserve deposit | `baselineAssets`, balance deltas | Yes | Yes |
| Yearn vault shares | `VAULT.deposit`, direct transfer/deposit | `VAULT.redeem` | `vaultAssets()` query | Yes | Yes |
| Reserve shares | `reserveVault.deposit`, direct transfer | `_drawReserveToMain`, `withdrawReserve` | `reserveAssets()` query | Yes | Yes |
| Tranche shares | inherited deposit/mint/transfer | inherited withdraw/redeem/transfer | TokenizedStrategy balances, cooldowns | Yes | Yes |

### 7. Cross-Token Interactions

Tranche deposits convert user `ASSET` into controller-held Yearn vault shares while increasing tranche `baselineAssets`. Settlement compares Yearn vault share value against tranche claims. Reserve shares convert into `ASSET`, then into Yearn vault shares during loss settlement. Locked cooldowns operate in tranche shares but cap withdrawals by converted asset value.

### 8. External Call Return Type Verification

| External Call | Expected Return | Verified Production Return | Match? |
|---|---|---|---|
| `VAULT.deposit(_amount, controller)` | Yearn main-vault shares credited to controller | UNVERIFIED locally; interface implies shares | ? |
| `VAULT.redeem(shares, controller, controller)` | Underlying `ASSET` credited to controller | UNVERIFIED locally; measured by `ASSET.balanceOf` delta | ? |
| `reserveVault.deposit(_amount, controller)` | Reserve ERC4626 shares credited to controller | UNVERIFIED locally; asset guard only checks same asset | ? |
| `reserveVault.redeem(shares, controller, controller)` | Underlying `ASSET` credited to controller | UNVERIFIED locally; measured by `ASSET.balanceOf` delta | ? |
| `TokenizedStrategy.convertToAssets(cooldown.shares)` | Strategy asset value | UNVERIFIED inherited dependency | ? |

Because production Yearn, reserve, and TokenizedStrategy implementations were not inspected, external return behavior remains an integration precondition rather than refuted risk.

### 9. Transfer Side Effects

| Token | On-Transfer / Call Side Effect | Impact on Protocol |
|---|---|---|
| `ASSET` | Unknown; fee-on-transfer/rebase/hook behavior not normalized | Can revert deposits or distort balance-delta based received amounts |
| Yearn main-vault shares | Unknown ERC20/share behavior; direct deposits invoke hook | Can inflate `vaultAssets()` and consume buckets |
| Reserve shares | Unknown ERC4626/share behavior | Can inflate `reserveAssets()` and affect reserve migration/loss draw |
| Tranche shares | Inherited transfer hooks plus locked cooldown restriction | Active cooled share transfers are blocked; inherited side effects unverified |

Assumed adversarial where behavior is unverified: external tokens or vaults could charge fees, pause, cap, rebase, round unfavorably, or execute hook-like side effects. Impact if true: controller accounting can diverge from actual token delivery, especially on paths that credit/debit by requested `_amount` while relying on external vault conversion or balance deltas.

### 9d. Side Effect Token Type Analysis

| External Call / Event | Side Effect | Token Type Produced | Protocol Handles This Type? | Mismatch? |
|---|---|---|---|---|
| `VAULT.deposit` | Credits vault shares | Yearn main-vault share | Yes, via `VAULT.balanceOf(controller)` | No type mismatch; entry path untracked |
| `VAULT.redeem` | Credits underlying | `ASSET` | Yes | No, assuming standard Yearn behavior |
| `reserveVault.deposit` | Credits reserve shares | Reserve ERC4626 share | Yes | No, assuming same-asset ERC4626 behavior |
| `reserveVault.redeem` | Credits underlying | `ASSET` | Yes | No, assuming standard ERC4626 behavior |
| TokenizedStrategy deposit/mint | Credits tranche shares | Tranche strategy share | Yes | No, inherited behavior unverified |

## Residual Risk Notes

- Fee-on-transfer or rebasing underlying tokens are not normalized by deposit amount deltas. The code appears to assume a standard ERC20-compatible Yearn asset.
- Generic ERC4626 reserve behavior remains an external precondition despite the local interface comment requiring same-asset, low-risk, synchronously redeemable reserves.
- `previewWithdraw`, `maxRedeem`, and `convertToAssets` behavior for Yearn and reserve vaults was not production-verified due the no-network constraint.
