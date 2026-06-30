# Private Validation: Hook Bucket Coupling and Cooldown State

Scan id: `a24f859da9d9_20260624T160843Z`
Target repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Candidates covered: `YTRANCHE-005`, `YTRANCHE-006`

Runtime note: a bounded `forge test --match-contract CooldownTest --match-test test_cooldown_staleAfterWindow -vv` attempt failed in `setUp()` because the local environment cannot execute `vyper lib/yearn-vaults-v3/contracts/VaultV3.vy`. Validation therefore uses static code tracing plus nearby tests/docs, consistent with the scan rubric.

No target repo files or shared ledgers were intentionally edited for this validation. This file is the only validation output.

## YTRANCHE-005: Direct main-vault withdrawals can consume the shared bucket used to cap all tranche exits

- Candidate id: `YTRANCHE-005`
- Instance key: `rate-limit:src/Hook.sol:189`
- Ledger row id: `RW-004`
- Root-control line: `src/Hook.sol:189`
- Affected locations checked: `src/TrancheStrategy.sol:148`, `src/Hook.sol:183`, `src/Hook.sol:211`, `src/Hook.sol:249`, `src/TrancheController.sol:333`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:586`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:928`
- Disposition: `reportable`
- Survives validation: yes
- Confidence: medium-high static confidence
- Validation method: static code trace plus docs/tests. Dynamic proof is blocked by missing `vyper`.

### Rubric

- [x] Source and preconditions are realistic: `Hook` supports direct main-vault deposits via `open` / `allowed`, tests explicitly open the main vault, and a finite `withdrawRateLimit[address(VAULT)]` is a supported management configuration.
- [x] Broken or mis-scoped control is present: the main-vault withdraw bucket is keyed by `msg.sender`, so every Yearn vault withdrawal consumes `withdrawRateLimit[address(VAULT)]`; tranche exit caps then reuse the same bucket indirectly through `VAULT.maxRedeem(controller)`.
- [x] Reachable sink is present: direct Yearn vault withdrawal reaches `Hook.post_withdraw`, fills the main-vault bucket, and subsequent tranche `maxWithdraw` / `maxRedeem` sees zero controller deliverability.
- [x] Security impact is present: a non-tranche direct main-vault share holder can temporarily deny all tranche exits until the rate-limit window rolls.
- [x] Counterevidence does not defeat the exact instance: the code permits treating `address(VAULT)` as a main-vault withdraw limit, but the repo docs/tests do not state that direct vault holders are intended to consume the same exit capacity used to keep tranche users live.

### Evidence Observed

`Hook.withdrawCap(_tranche)` returns `min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw())` at `src/Hook.sol:183-190`. This means every tranche's user-facing withdraw cap is bounded by the controller's current `VAULT.maxRedeem(address(controller))`, not only by the tranche-specific bucket.

`TrancheController.vaultMaxWithdraw()` returns `VAULT.convertToAssets(VAULT.maxRedeem(address(this)))` at `src/TrancheController.sol:333-336`. In Yearn V3, `maxRedeem(owner)` calls `_max_withdraw(owner, ...)`, and `_max_withdraw` calls the configured withdraw hook's `available_withdraw_limit(owner, max_loss, strategies)` before returning the owner's redeemable amount (`lib/yearn-vaults-v3/contracts/VaultV3.vy:560-596`, `:2106-2125`).

The ytranche `Hook.available_withdraw_limit` always includes `_rateLimitAvailable(withdrawRateLimit[address(VAULT)])` (`src/Hook.sol:211-219`). Separately, `Hook.post_withdraw` consumes `withdrawRateLimit[msg.sender]` (`src/Hook.sol:249-259`). When Yearn V3 calls the withdraw hook after a vault redemption, `msg.sender` is the vault itself (`lib/yearn-vaults-v3/contracts/VaultV3.vy:928-929`), so a direct main-vault holder's successful withdrawal increments `withdrawRateLimit[address(VAULT)].used`.

The supported configuration surface makes a direct holder realistic. `Hook` has `setOpen` / `setAllowed` for direct main-vault deposits (`src/Hook.sol:154-167`), `Setup` opens the main vault for direct deposits in tests (`src/test/utils/Setup.sol:150-153`), and `HookTest.test_mainVault_gateBlocksDirectDeposit` demonstrates that allowed direct deposits succeed while tranche-routed deposits remain permitted (`src/test/Hook.t.sol:220-244`). The README describes `Hook` as wired into the main vault and each tranche, controlling rolling rate limits, main-vault direct-deposit gating, and withdrawal caps based on main-vault deliverability (`README.md:87-104`).

### Assessment

This is an exit-liveness DoS under the candidate's stated preconditions, not merely dead code or a defeated policy concern. The coupling is exact: a direct main-vault withdrawal consumes the same `address(VAULT)` bucket that later makes `VAULT.maxRedeem(controller)` return less, potentially zero, and that controller result is part of every tranche's withdraw cap.

There is policy ambiguity because `setWithdrawRateLimit(address(VAULT), ...)` can be read as an intentional global main-vault egress cap. If operators intentionally want direct vault users and tranche users to share one global exit bucket, this becomes expected policy. The repository evidence, however, documents explicit shared main-vault ingress limits for deposits but does not clearly document direct holders consuming tranche exit liveness. The threat model also calls cross-flow rate bucket blocking a meaningful medium-severity example. On that basis the exact instance should survive as reportable.

### Tested

- Static trace across `Hook`, `TrancheStrategy`, `TrancheController`, and Yearn V3 `VaultV3.vy`.
- Reviewed nearby tests for direct main-vault deposits, main-vault deposit bucket sharing, tranche withdrawal deliverability, and normal hook rate-limit setup.
- Runtime validation not completed because the repo test setup fails before executing tests without `vyper`.

### Remaining Uncertainty

The only material uncertainty is product policy: whether a finite `withdrawRateLimit[address(VAULT)]` is intentionally a global egress budget shared by direct vault users and all tranche exits. The code path and DoS effect under the candidate preconditions are otherwise direct.

### Minimal Next Step

When `vyper` is available, add a focused test where a direct main-vault holder withdraws enough assets to fill `withdrawRateLimit[address(mainVault)]`, then assert `aTranche.maxWithdraw(alice) == 0` until `rateLimitWindow` rolls. If that behavior is accepted policy, document it prominently and consider keeping direct deposits closed when finite main-vault withdraw buckets are used.

## YTRANCHE-006: Stale cooldown record can be reused after cooldown is temporarily disabled and shares are transferred away

- Candidate id: `YTRANCHE-006`
- Instance key: `cooldown-state-machine:src/LockedTrancheStrategy.sol:219`
- Ledger row id: `RW-005`
- Root-control line: `src/LockedTrancheStrategy.sol:219`
- Affected locations checked: `src/LockedTrancheStrategy.sol:107`, `:130`, `:156`, `:196`, `:214`, `:219`, `:223`
- Disposition: `reportable`
- Survives validation: yes
- Confidence: high static confidence
- Validation method: static state-machine trace plus nearby cooldown tests. Dynamic proof is blocked by missing `vyper`.

### Rubric

- [x] Source and preconditions are realistic: an untrusted holder can start a cooldown, transfer shares while management has set `cooldownDuration == 0`, and later reacquire shares before the old cooldown window expires.
- [x] Broken control is present: disabling cooldown makes `_preTransferHook` return early without deleting or decrementing `cooldowns[from]`, and `setCooldownDuration` does not clear records when toggling to or from zero.
- [x] Reachable sink is present: after re-enable, `availableWithdrawLimit(owner)` trusts the old `cooldowns[owner].shares`, `cooldownEnd`, and `windowEnd` values.
- [x] Security impact is present: the holder can apply an old cooldown record to currently held or reacquired shares and avoid a fresh withdrawal delay.
- [x] Counterevidence scopes but does not defeat the finding: TokenizedStrategy caps withdrawal by current balance, so the attacker must hold or reacquire shares; ordinary withdrawals decrement cooldowns, but transfers during the disabled period do not.

### Evidence Observed

`setCooldownDuration` only validates the max and assigns `cooldownDuration` (`src/LockedTrancheStrategy.sol:107-111`). It does not clear all existing cooldown records when cooldown is disabled or re-enabled.

`startCooldown` records a per-user bucket with `cooldownEnd`, `windowEnd`, and `shares`, and only requires the caller to hold enough shares at that moment (`src/LockedTrancheStrategy.sol:156-169`). There is no later binding between that cooldown record and the specific shares that remain in the account.

`_preTransferHook` normally blocks transfers of cooled shares by comparing the transfer amount to `balanceOf(from) - cooldown.shares`, but it returns immediately when `cooldownDuration == 0` or the strategy is shutdown (`src/LockedTrancheStrategy.sol:214-231`). Because this hook is `view`, it also cannot clean up stale cooldown state during the transfer.

BaseHooks calls `_preTransferHook(from, to, amount)` before delegating `transfer` / `transferFrom` to TokenizedStrategy (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:79-90`). There is no ytranche post-transfer hook that decrements the sender's cooldown record after the transfer.

After cooldown is re-enabled, `availableWithdrawLimit(owner)` returns `baseLimit` only while disabled or shutdown; otherwise it reads `cooldowns[owner]`, checks `cooldownEnd` and `windowEnd`, converts `cooldown.shares` to assets, and returns that value capped by the hook base limit (`src/LockedTrancheStrategy.sol:130-145`). The inherited TokenizedStrategy max-withdraw / max-redeem paths then cap the result by the owner's current share balance (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1032-1080`), so stale capacity cannot withdraw more than the owner currently holds, but it can authorize newly reacquired shares without a fresh cooldown.

Nearby tests confirm the intended normal behavior but do not cover the management toggle transition. `test_cooledShares_cannotTransfer` shows cooled shares cannot transfer while cooldown is enabled (`src/test/Cooldown.t.sol:18-27`), `test_cooldown_staleAfterWindow` shows expired records no longer authorize redemption (`src/test/Cooldown.t.sol:76-85`), and `test_inv_cooledShares_remainEconomicallyActive` repeats the enabled-transfer block invariant (`src/test/Invariants.t.sol:103-112`). No test found covers `setCooldownDuration(0)` followed by transfer and re-enable.

### Assessment

This is a real stale-cooldown bypass under the management-toggle precondition. Trusted management must temporarily disable cooldowns, but once it does, the untrusted user's transfer can preserve an old cooldown record while moving the original shares away. If management re-enables before that old record's window expires, the user can apply the old record to current or reacquired shares and redeem without starting a new cooldown for those shares.

The impact is conditional and time-bounded: it applies only during the old record's valid withdrawal window, remains capped by current share balance and the hook base limit, and does not create extra shares or direct value theft. It does bypass the locked tranche's withdrawal-delay policy after re-enable, so the instance should survive as reportable rather than being suppressed as trusted-management behavior.

### Tested

- Static state-machine trace through `startCooldown`, `setCooldownDuration`, `_preTransferHook`, `_postWithdrawHook`, and `availableWithdrawLimit`.
- Reviewed nearby cooldown tests and inherited BaseHooks / TokenizedStrategy paths.
- Runtime validation not completed because the repo test setup fails before executing tests without `vyper`.

### Remaining Uncertainty

The main product-policy question is whether management intentionally wants old cooldown windows to remain honored after re-enabling cooldowns. Even if old same-holder windows are intended, the transfer-away / reacquire variant is not represented in comments or tests and is the security-relevant stale-state case.

### Minimal Next Step

When `vyper` is available, add a focused test: deposit B, `startCooldown(full balance)`, management `setCooldownDuration(0)`, transfer all shares away, management re-enables cooldown before `windowEnd`, transfer shares back or acquire fresh B shares, advance into the original window, and assert `maxRedeem(attacker) > 0` without a new `startCooldown`. A fix would clear or invalidate user cooldown records on disabled transfers, or clear all records when toggling cooldown duration to zero.

## Validation Closure Table

| ledger row id | instance key | root-control file:line | entrypoint/source | sink/control | disposition | counterevidence or proof gap | survives |
|---|---|---|---|---|---|---|---|
| RW-004 | `rate-limit:src/Hook.sol:189` | `src/Hook.sol:189` | Direct main-vault share holder withdraws through Yearn V3 when direct deposits are open/allowed and `withdrawRateLimit[address(VAULT)]` is finite | `Hook.post_withdraw` consumes `withdrawRateLimit[address(VAULT)]`; tranche `withdrawCap` uses `CONTROLLER.vaultMaxWithdraw()` which reuses the same bucket through `VAULT.maxRedeem(controller)` | `reportable` | Policy ambiguity if operators intentionally configure one global main-vault egress bucket, but repo evidence does not document direct holders blocking tranche exits as intended | yes |
| RW-005 | `cooldown-state-machine:src/LockedTrancheStrategy.sol:219` | `src/LockedTrancheStrategy.sol:219` | Holder with active cooldown during management `cooldownDuration == 0` period transfers shares, then holds/reacquires shares after re-enable before old `windowEnd` | `_preTransferHook` skips enforcement/cleanup while disabled; `availableWithdrawLimit` later trusts stale `cooldowns[owner]` | `reportable` | Requires trusted management toggle and current balance; bounded by old window and base hook cap, but those are preconditions/scope limits, not counterevidence | yes |
