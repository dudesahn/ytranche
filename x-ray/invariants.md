# Invariant Map

> ytranche | 34 guards | 13 inferred | 1 not enforced on-chain

---

## 1. Enforced Guards (Reference)

Per-call preconditions. Heading IDs below (`G-N`) are anchor targets from x-ray.md attack surfaces.

#### G-1
`require(_controller != address(0), "ZERO controller")` · `Hook.sol:108` · prevents the policy hook from binding to a null controller.

#### G-2
`require(_target != address(0), "ZERO target")` · `Hook.sol:119` · prevents management from setting a deposit ceiling for the zero address.

#### G-3
`require(_newRateLimitWindow > 0, "zero window")` · `Hook.sol:126` · keeps rolling rate-limit windows finite and advancing.

#### G-4
`require(_target != address(0), "ZERO target")` · `Hook.sol:135` · prevents management from setting a deposit rate bucket for the zero address.

#### G-5
`require(_target != address(0), "ZERO target")` · `Hook.sol:144` · prevents management from setting a withdraw rate bucket for the zero address.

#### G-6
`require(next <= _bucket.rateLimit, "rate limit")` · `Hook.sol:283` · enforces each configured rolling deposit or withdraw bucket.

#### G-7
`require(_asset != address(0), "ZERO asset")` · `TrancheController.sol:142` · prevents controller deployment without an underlying asset.

#### G-8
`require(_mainVault != address(0), "ZERO mainVault")` · `TrancheController.sol:143` · prevents controller deployment without a Yearn V3 vault.

#### G-9
`require(tranches[msg.sender].registered, "!tranche")` · `TrancheController.sol:87` · restricts tranche asset-routing hooks to registered strategies.

#### G-10
`require(_tranche != address(0), "ZERO tranche")` · `TrancheController.sol:189` · prevents registering a null tranche address.

#### G-11
`require(!tranches[_tranche].registered, "already registered")` · `TrancheController.sol:190` · makes each tranche registration one-shot.

#### G-12
`require(_index <= tranchesByPriority.length, "bad index")` · `TrancheController.sol:191` · bounds priority insertion to the current tranche list.

#### G-13
`require(_excessShareBps + _totalExcessShareBpsExcluding(_tranche) <= MAX_BPS, "excess > MAX_BPS")` · `TrancheController.sol:192` · caps total excess allocation at 100 percent during registration.

#### G-14
`require(IERC4626(_newReserveVault).asset() == address(ASSET), "asset mismatch")` · `TrancheController.sol:222` · ensures any reserve vault is same-asset.

#### G-15
`require(reserveVault.balanceOf(address(this)) == 0, "reserve not empty")` · `TrancheController.sol:225` · prevents reserve-vault rotation while old reserve shares remain.

#### G-16
`require(tranche.registered, "!tranche")` · `TrancheController.sol:236` · restricts target-rate updates to registered tranches.

#### G-17
`require(tranche.registered, "!tranche")` · `TrancheController.sol:247` · restricts excess-share updates to registered tranches.

#### G-18
`require(uint256(_newBps) + _totalExcessShareBpsExcluding(_tranche) <= MAX_BPS, "excess > MAX_BPS")` · `TrancheController.sol:248` · keeps updated excess-share totals at or below 100 percent.

#### G-19
`require(tranche.registered, "!tranche")` · `TrancheController.sol:258` · restricts unfreeze actions to registered tranches.

#### G-20
`require(_amount > 0, "zero")` · `TrancheController.sol:272` · avoids zero-amount reserve funding.

#### G-21
`require(_shares > 0 && _receiver != address(0), "bad arg")` · `TrancheController.sol:285` · prevents zero-share or null-recipient reserve sweeps.

#### G-22
`require(tranche.registered, "!tranche")` · `TrancheController.sol:318` · makes live NAV unavailable for unregistered tranches.

#### G-23
`require(tranches[_tranche].registered, "!tranche")` · `TrancheController.sol:364` · restricts coverage calculations to registered tranches.

#### G-24
`require(_controller != address(0) && _hook != address(0) && _governance != address(0), "ZERO")` · `TrancheStrategy.sol:63` · prevents strategy deployment without controller, hook, and governance.

#### G-25
`require(msg.sender == GOVERNANCE, "!governance")` · `TrancheStrategy.sol:78` · gates hook rotation to the immutable governance address.

#### G-26
`require(_newHook != address(0), "ZERO hook")` · `TrancheStrategy.sol:79` · prevents hook rotation to a null policy contract.

#### G-27
`require(_cooldownDuration <= MAX_COOLDOWN_DURATION, "cooldown too long")` · `LockedTrancheStrategy.sol:95` · bounds initial cooldown duration.

#### G-28
`require(_withdrawalWindow >= MIN_WITHDRAWAL_WINDOW, "window too short")` · `LockedTrancheStrategy.sol:96` · bounds initial withdrawal window.

#### G-29
`require(_newCooldownDuration <= MAX_COOLDOWN_DURATION, "cooldown too long")` · `LockedTrancheStrategy.sol:108` · bounds management-set cooldown duration.

#### G-30
`require(_newWithdrawalWindow >= MIN_WITHDRAWAL_WINDOW, "window too short")` · `LockedTrancheStrategy.sol:115` · bounds management-set withdrawal window.

#### G-31
`require(_shares > 0, "Invalid shares")` · `LockedTrancheStrategy.sol:157` · prevents empty cooldown records.

#### G-32
`require(cooldownDuration > 0, "no cooldown")` · `LockedTrancheStrategy.sol:158` · prevents cooldown setup when the lock mode is disabled.

#### G-33
`require(_shares <= bal, "Insufficient balance for cooldown")` · `LockedTrancheStrategy.sol:161` · limits cooldown shares to the caller's current balance.

#### G-34
`require(_amount <= nonCooldownShares, "Cannot transfer shares in cooldown")` · `LockedTrancheStrategy.sol:231` · prevents transfers of shares reserved for an active cooldown bucket.

---

## 2. Inferred Invariants (Single-Contract)

#### I-1

`Bound` · On-chain: **Yes**

> Total `excessShareBps` across registered tranches is capped at `MAX_BPS`.

**Derivation** — guard-lift: `TrancheController.sol:192` and `TrancheController.sol:248` both check `_totalExcessShareBpsExcluding(...) <= MAX_BPS` at every write site (`TrancheController.sol:198`, `TrancheController.sol:250`).

**If violated** — settlement profit allocation could exceed available excess.

---

#### I-2

`StateMachine` · On-chain: **Yes**

> A tranche address moves from unregistered to registered exactly once.

**Derivation** — edge: `!registered` guard at `TrancheController.sol:190` to `registered: true` assignment at `TrancheController.sol:196`, with no unregister write site.

**If violated** — priority and claim state could be overwritten for an existing strategy.

---

#### I-3

`Temporal` · On-chain: **Yes**

> A frozen tranche does not accrue target yield until `unfreeze` or a profitable `settle`.

**Derivation** — temporal/state edge: `_liveAssetsView` returns baseline when `frozen` at `TrancheController.sol:594`; loss sets `frozen = true` at `TrancheController.sol:555`; `unfreeze` resets `lastAccrual` at `TrancheController.sol:260-261`; profitable settle clears frozen at `TrancheController.sol:506-507`.

**If violated** — a loss-absorbing tranche could keep earning target accrual during a frozen period.

---

#### I-4

`Ratio` · On-chain: **Yes**

> Live tranche NAV equals baseline plus `baselineAssets * targetRatePerSecondWad * dt / WAD` unless frozen.

**Derivation** — ratio: `TrancheController.sol:594-597` defines `_liveAssetsView`; `_accrue` writes that value back at `TrancheController.sol:602-603`.

**If violated** — strategy `totalAssets` and settlement claims would diverge from controller accounting.

---

#### I-5

`Conservation` · On-chain: **Yes**

> Tranche deposits increase `baselineAssets` by the exact deposited amount routed into the main vault.

**Derivation** — Δ-pair: `_accrue` then `baselineAssets += _amount` at `TrancheController.sol:396-397`, paired with `ASSET.safeTransferFrom` and `VAULT.deposit(_amount, address(this))` at `TrancheController.sol:400-401`.

**If violated** — a tranche deposit could be misclassified as PnL or fail to fund the main vault.

---

#### I-6

`Conservation` · On-chain: **Yes**

> Tranche withdrawals debit baseline by the requested claim amount, then return whatever the main vault actually delivered.

**Derivation** — Δ-pair: `_amount` is capped to `baselineAssets` at `TrancheController.sol:421-423`, `baselineAssets -= _amount` at `TrancheController.sol:426`, and received assets are measured and transferred at `TrancheController.sol:432-436`.

**If violated** — a redemption path could leave claim accounting out of sync with Yearn vault losses.

---

#### I-7

`Conservation` · On-chain: **Yes**

> Realized excess moves from `pendingExcess` into `baselineAssets` for the calling tranche.

**Derivation** — Δ-pair: `pendingExcess = 0` and `baselineAssets += realized` at `TrancheController.sol:451-455`.

**If violated** — settlement profit could be realized twice or never enter strategy report accounting.

---

#### I-8

`Conservation` · On-chain: **Yes**

> Settlement loss absorbs reserve first, then pending excess and baseline in reverse priority.

**Derivation** — state walk: reserve draw at `TrancheController.sol:523-528`; reverse priority loop at `TrancheController.sol:534-538`; pending debit at `TrancheController.sol:540-543`; baseline debit at `TrancheController.sol:546-549`.

**If violated** — the intended junior-first loss waterfall would not match controller state.

---

#### I-9

`Temporal` · On-chain: **Yes**

> A cooldown redemption is available only after `cooldownEnd` and before `windowEnd`.

**Derivation** — temporal: `availableWithdrawLimit` checks `block.timestamp < cooldownEnd` and `block.timestamp > windowEnd` at `LockedTrancheStrategy.sol:140-142`, then converts the cooled shares at `LockedTrancheStrategy.sol:144`.

**If violated** — locked tranche withdrawals could bypass or overrun their configured window.

---

#### I-10

`Conservation` · On-chain: **Yes**

> Burned shares reduce the owner's cooldown bucket, or delete it when fully consumed.

**Derivation** — Δ-pair: `_postWithdrawHook` compares burned `_shares` to `cooldown.shares` at `LockedTrancheStrategy.sol:206` and either deletes the bucket at `LockedTrancheStrategy.sol:207` or subtracts at `LockedTrancheStrategy.sol:209`.

**If violated** — users could retain stale cooldown withdrawal capacity after redeeming.

---

#### I-11

`Bound` · On-chain: **Yes**

> Cooldown shares cannot exceed the caller's current strategy share balance when recorded.

**Derivation** — guard-lift: `TokenizedStrategy.balanceOf(msg.sender)` at `LockedTrancheStrategy.sol:160` and `require(_shares <= bal, ...)` at `LockedTrancheStrategy.sol:161`; the transfer hook then protects recorded cooled shares at `LockedTrancheStrategy.sol:228-231`.

**If violated** — a cooldown record could represent shares the user no longer controls.

---

#### I-12

`Bound` · On-chain: **Yes**

> Rolling rate-limit buckets cannot exceed their configured `rateLimit` within a window.

**Derivation** — guard-lift: `_consume` resets expired windows at `Hook.sol:278-280`, computes `next` at `Hook.sol:282`, requires `next <= rateLimit` at `Hook.sol:283`, and writes `used = next` at `Hook.sol:284`.

**If violated** — tranche or main-vault flows could exceed configured throughput caps.

---

#### I-13

`Bound` · On-chain: **No**

> Factory-deployed strategies are not constrained to the canonical controller and hook.

**Derivation** — guard-lift gap: `newTrancheStrategy` and `newLockedTrancheStrategy` accept `_controller` and `_hook` at `TrancheFactory.sol:50-55` and `TrancheFactory.sol:64-78`; constructor guards only check nonzero at `TrancheStrategy.sol:63`, and the factory then marks the deployed address in `isDeployedTranche` / `isDeployedLockedTranche` at `TrancheFactory.sol:58` and `TrancheFactory.sol:81`.

**If violated** — any downstream integration that treats factory deployment status as canonical membership must separately verify controller/hook binding.

---

## 3. Inferred Invariants (Cross-Contract)

#### X-1

On-chain: **Yes**

> Tranche strategies assume the controller will accept deposits and withdrawals only from registered tranche addresses.

**Caller side** — `TrancheStrategy.sol:89-95` routes `_deployFunds` and `_freeFunds` into `TrancheController`.

**Callee side** — `TrancheController.sol:87` gates `depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` via `onlyTranche`.

**If violated** — unregistered strategies could affect baseline accounting or pull vault liquidity.

---

#### X-2

On-chain: **Yes**

> Tranche deposit capacity assumes the Hook's cap includes both tranche-local and main-vault ingress constraints.

**Caller side** — `TrancheStrategy.sol:136-138` mins BaseHealthCheck's result with `hook.depositCap(address(this))`.

**Callee side** — `Hook.sol:176-180` returns the min of tranche target capacity and `address(VAULT)` capacity.

**If violated** — tranche deposits could bypass the shared main-vault ingress ceiling.

---

#### X-3

On-chain: **Yes**

> Withdraw limits assume the Hook's tranche cap is bounded by main-vault deliverable assets.

**Caller side** — `TrancheStrategy.sol:148-158` and `LockedTrancheStrategy.sol:130-145` use `hook.withdrawCap(address(this))`.

**Callee side** — `Hook.sol:183-190` mins the tranche withdraw bucket with `CONTROLLER.vaultMaxWithdraw()`.

**If violated** — strategy withdrawals could quote capacity unavailable from the main vault.

---

#### X-4

On-chain: **Yes**

> Main-vault withdraw hook assumes the vault passes the resolved strategy queue used by VaultV3.

**Caller side** — `Hook.sol:211-219` forwards `_owner`, `_maxLoss`, and `_strategies` to `VaultV3WithdrawLimit.maxWithdraw`.

**Callee side** — `VaultV3WithdrawLimit.sol:17-70` replays idle, strategy debt, strategy maxRedeem, and unrealized-loss logic over the supplied queue.

**If violated** — the hook's withdraw limit could differ from the vault's actual queue semantics.

---

#### X-5

On-chain: **Yes**

> Reserve settlement assumes reserve deposits into the main vault bypass the Hook's normal main-vault deposit limit.

**Caller side** — `_drawReserveToMain` sets `reserveDepositInProgress = true` before `VAULT.deposit` at `TrancheController.sol:581-584`.

**Callee side** — `Hook.sol:196-200` returns `type(uint256).max` for controller self-deposits during reserve deposit in progress.

**If violated** — reserve support could fail during a loss settlement when main-vault ingress caps are intentionally low.

---

## 4. Economic Invariants

#### E-1

On-chain: **Yes**

> Settlement PnL is measured as main-vault NAV minus the sum of tranche baselines and pending excess.

**Follows from** — `I-4` + `I-7` + `I-8`

**If violated** — profits or losses could be assigned against the wrong claim base.

---

#### E-2

On-chain: **Yes**

> User-facing tranche exits are bounded by both tranche policy and main-vault deliverability.

**Follows from** — `I-9` + `I-10` + `X-3` + `X-4`

**If violated** — withdrawals could quote more assets than the controller or Yearn vault can deliver under the selected queue and max loss.
