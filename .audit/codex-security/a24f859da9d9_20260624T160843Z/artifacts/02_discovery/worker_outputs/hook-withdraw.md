# File-Review Discovery Output: hook-withdraw

Scan id: `a24f859da9d9_20260624T160843Z`

Owned rows:

- `src/Hook.sol`
- `src/libraries/VaultV3WithdrawLimit.sol`

Threat-model rows covered:

- `RW-003` External Yearn V3 vault / vault withdraw-deposit boundary
- `RW-004` Hook policy / deposit-withdraw caps and rate buckets

## Full-File Receipts

- `src/Hook.sol`: read in full, lines 1-308.
- `src/libraries/VaultV3WithdrawLimit.sol`: read in full, lines 1-103.

Supporting context read:

- `src/TrancheStrategy.sol`: full file, lines 1-159, for tranche hook call sites and available limit overrides.
- `src/LockedTrancheStrategy.sol`: full file, lines 1-233, for locked-tranche min-with-hook withdrawal behavior.
- `src/interfaces/IHook.sol`: full file, lines 1-32, for hook ABI.
- `src/interfaces/ITrancheController.sol`: full file, lines 1-35, for controller ABI.
- `src/TrancheController.sol`: supporting sections covering `onlyTranche`, reserve flag, `vaultMaxWithdraw`, tranche deposit/withdraw routing, and reserve draw, lines 86-89, 117-118, 333-336, 391-437, 574-585.
- `lib/yearn-vaults-v3/contracts/VaultV3.vy`: supporting sections covering `_max_deposit`, `_max_withdraw`, direct withdraw hook checks, post-withdraw hook consumption, and external maxWithdraw/maxRedeem, lines 520-661, 760-931, 2087-2125.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol`: supporting sections covering strategy maxWithdraw/maxRedeem and withdrawal loss handling, lines 580-672, 1032-1081, 1133-1190.
- `src/test/Hook.t.sol`, `src/test/Tranche.t.sol`, `src/test/utils/Setup.sol`: supporting tests for direct main-vault opening, hook limit behavior, and Yearn withdraw-limit mirror expectations.
- `README.md` and `script/Deploy.s.sol`: supporting operational/deployment context for Hook and direct main-vault follow-ups.

## Candidates

### HOOK-001: Direct main-vault withdrawals can consume the bucket used to cap all tranche exits

Affected locations:

- `src/TrancheStrategy.sol:148-157` (`entrypoint/wrapper`): tranche `availableWithdrawLimit` delegates the whole tranche exit cap to `hook.withdrawCap(address(this))`.
- `src/Hook.sol:183-190` (`root_control`): `withdrawCap(_tranche)` min-bounds the tranche bucket with `CONTROLLER.vaultMaxWithdraw()`.
- `src/TrancheController.sol:333-336` (`root_control/wrapper`): `vaultMaxWithdraw()` calls hook-aware `VAULT.maxRedeem(address(this))` and converts it back to assets.
- `lib/yearn-vaults-v3/contracts/VaultV3.vy:586-596` and `2087-2125` (`supporting_control`): Yearn `maxWithdraw`/`maxRedeem` invokes the configured withdraw hook and min-bounds by the hook result.
- `src/Hook.sol:211-219` (`root_control`): `available_withdraw_limit` includes `_rateLimitAvailable(withdrawRateLimit[address(VAULT)])` for the main-vault owner passed by Yearn.
- `src/Hook.sol:249-258` (`sink`): `post_withdraw` consumes `withdrawRateLimit[msg.sender]`; when called by the Yearn vault, `msg.sender == address(VAULT)`.
- `lib/yearn-vaults-v3/contracts/VaultV3.vy:768-773` and `928-929` (`supporting_sink`): direct vault withdrawals check the hook limit and then call `post_withdraw`, consuming the `address(VAULT)` bucket.

Instance key: `rate-limit:src/Hook.sol:189`

Seed or coverage row id: `RW-004`

Attacker-controlled source or privileged boundary:

- An untrusted direct Yearn main-vault share holder, reachable when `Hook.open` is true, the attacker is `allowed`, or the attacker already owns main-vault shares from an earlier allowed/open period.
- The attack also requires management to configure a finite `withdrawRateLimit[address(VAULT)]`, which is an intended operational control surface.

Broken control or sink:

- The main-vault withdrawal rate bucket is shared across two independent flows: direct main-vault share-holder withdrawals and controller/tranche deliverability checks.
- A direct vault user can fill `withdrawRateLimit[address(VAULT)]` via `post_withdraw`; after that, tranche `withdrawCap` sees `CONTROLLER.vaultMaxWithdraw() == 0` because the controller asks the hook-aware Yearn vault for `maxRedeem(address(controller))`.
- The per-tranche bucket may still have capacity, but the shared `address(VAULT)` bucket zeroes the tranche cap first.

Impact:

- Temporary denial of service / delayed exits for every tranche using this controller until `rateLimitWindow` rolls over.
- The attacker can repeat the grief each window by withdrawing enough direct main-vault shares to consume the shared bucket.
- No direct asset theft is shown; impact is liveness and exit availability under a plausible direct-main-vault configuration.

Closest controls and why incomplete:

- `Hook.open` / `allowed` at `src/Hook.sol:196-208` limits who can acquire direct main-vault shares through normal deposits, but it does not protect tranche withdrawals once an untrusted user owns direct vault shares.
- `withdrawRateLimit[_tranche]` at `src/Hook.sol:189` isolates each tranche's own bucket, but the following `CONTROLLER.vaultMaxWithdraw()` call reintroduces the shared `address(VAULT)` bucket through Yearn's hook-aware `maxRedeem`.
- Management can set the main-vault withdrawal limit very high, but a finite configured limit is the scenario the hook explicitly supports; the code has no separation between "direct main-vault egress rate" and "controller deliverable liquidity".

Candidate-local validation evidence:

- Static call graph establishes the path:
  1. Direct vault withdrawal calls Hook as `msg.sender == address(VAULT)` and consumes `withdrawRateLimit[address(VAULT)]` (`VaultV3.vy:928-929`, `Hook.sol:258`).
  2. Tranche `maxWithdraw`/`availableWithdrawLimit` reaches `Hook.withdrawCap(address(tranche))` (`TrancheStrategy.sol:148-157`, `Hook.sol:183-190`).
  3. `withdrawCap` calls `CONTROLLER.vaultMaxWithdraw()` (`Hook.sol:189`).
  4. `vaultMaxWithdraw` calls `VAULT.maxRedeem(address(controller))` (`TrancheController.sol:333-336`).
  5. Because the Yearn vault has the same hook installed, `maxRedeem` re-enters `Hook.available_withdraw_limit(controller, MAX_BPS, resolvedQueue)` and is min-bounded by the depleted `withdrawRateLimit[address(VAULT)]` (`VaultV3.vy:586-596`, `Hook.sol:216-219`).
- Existing tests confirm direct main-vault deposits are allowed when opened (`src/Tranche.t.sol:112-123`, `src/test/utils/Setup.sol:150-153`) and confirm the hook mirror is intentionally used by Yearn maxWithdraw/maxRedeem (`src/test/Hook.t.sol:277-341`), but they do not cover a direct vault holder depleting the main-vault withdraw bucket before a tranche exit.

Exact proof gap:

- I did not execute a new Foundry test because this worker was instructed not to modify the repository and to write only this private output file. Validation should add a temporary harness that:
  1. sets `hook.setWithdrawRateLimit(address(mainVault), 10e18)` and keeps a tranche bucket nonzero,
  2. lets an untrusted user hold and withdraw `10e18` of direct main-vault shares,
  3. observes `hook.withdrawRateLimit(address(mainVault)).used == 10e18`,
  4. observes `ITrancheStrategy(address(aTranche)).maxWithdraw(alice) == 0` while `withdrawRateLimit[address(aTranche)]` still has headroom,
  5. skips past `rateLimitWindow` and observes the tranche cap reopen.

Attack-path facts:

- Preconditions: finite `withdrawRateLimit[address(VAULT)]`; attacker owns direct main-vault shares; main vault still uses this hook as withdraw hook.
- User action: attacker withdraws/redeems enough main-vault shares at the start of a rate window.
- Broken boundary: direct vault egress and controller/tranche deliverability share one mutable bucket.
- Security effect: all tranche exits that rely on `withdrawCap` are denied or reduced until the bucket window resets.
- Repetition: attacker can repeat per window with capital and gas; assets are not stolen.

Taxonomy:

- CWE-400: Uncontrolled Resource Consumption / denial of service through depletion of a shared rate-limit resource.

Validation recommended: yes.

## Coverage Dispositions

### RW-003: External Yearn V3 vault / withdraw-limit mirror

Disposition: no separate candidate from `VaultV3WithdrawLimit.sol`.

Evidence:

- `VaultV3WithdrawLimit.maxWithdraw` checks paused state, owner balance converted to assets, total idle, active strategies, current debt, strategy-specific `maxRedeem`/`convertToAssets` withdraw limits, unrealized loss, `maxLoss`, and queue exhaustion at `src/libraries/VaultV3WithdrawLimit.sol:22-70`.
- The mirrored Yearn implementation performs the same sequence in `lib/yearn-vaults-v3/contracts/VaultV3.vy:580-661`: paused guard, owner asset conversion, `total_idle`, hook-aware queue resolution before the hook call, active strategy assertion, `current_debt`, `to_withdraw`, `_assess_share_of_unrealised_losses`, strategy `maxRedeem`/`convertToAssets`, `max_loss` break, and final `max_assets = have`.
- The local unrealized-loss helper at `src/libraries/VaultV3WithdrawLimit.sol:83-97` mirrors Yearn's helper at `lib/yearn-vaults-v3/contracts/VaultV3.vy:702-718`, including the round-up guard.
- Existing tests compare the hook mirror to Yearn's own `maxWithdraw`/`maxRedeem` for strategy limits, resolved queue behavior, paused vault, and unrealized-loss states at `src/test/Hook.t.sol:277-341`.

Closure note:

- The candidate above depends on how `TrancheController.vaultMaxWithdraw()` calls the hook-aware vault `maxRedeem`, not on a mismatch in `VaultV3WithdrawLimit`'s local copy of Yearn queue math.

### RW-004: Hook policy / caps and buckets

Disposition: candidate emitted as `HOOK-001`.

Evidence:

- Deposit caps intentionally share the main-vault ingress limit across tranches (`src/Hook.sol:176-181`, tests `src/test/Hook.t.sol:144-175`), so I did not emit a deposit-rate candidate.
- Reserve settlement has an explicit bypass for controller reserve deposits (`src/Hook.sol:196-200`, `src/Hook.sol:235-241`) and the flag is scoped to `_drawReserveToMain` (`src/TrancheController.sol:574-585`); I did not find an untrusted route to set that flag in this owned file review.
- Withdrawal bucket coupling remains candidate-visible because the direct main-vault bucket is consumed by direct withdrawals and then re-used inside every tranche's `withdrawCap` through `CONTROLLER.vaultMaxWithdraw()`.
