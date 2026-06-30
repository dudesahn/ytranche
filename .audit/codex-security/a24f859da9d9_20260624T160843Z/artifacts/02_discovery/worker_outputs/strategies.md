# File-Review Worker Output: Strategies

Scan id: `a24f859da9d9_20260624T160843Z`
Worker output: `strategies.md`
Owned rows/files: `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`

## Full-File Receipts

- `src/TrancheStrategy.sol`: read in full, lines 1-159, sha256 `52570af04d2c363b08186018921e2500a036a5f51f47a4f04f7c4f2134a78ac0`.
- `src/LockedTrancheStrategy.sol`: read in full, lines 1-233, sha256 `0fd3c6299c49a07abdd2bab57d3022b5242fed327b6d07db9e7288aa0a174acf`.

Minimal supporting files read for source/control/sink reasoning:

- `src/TrancheController.sol`: controller `onlyTranche`, deposit/withdraw/realize sinks, settlement context, sha256 `eb2d2f4c2cf8a7ee975d30d2cd03bfbb52c816b88b6816cde16a74dea6b7ac25`.
- `src/Hook.sol`: hook cap and rate bucket controls, sha256 `6c4fb2fdc53b8c70d791013575982e84fe9d64471b0b27e720679022ac43835f`.
- `src/interfaces/ITrancheController.sol`, `src/interfaces/IHook.sol`, `src/interfaces/ITrancheStrategy.sol`: first-party call surfaces.
- `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol`: delegatecall wrapper order for deposit/withdraw/redeem/transfer hooks, sha256 `ca89b9a4d6f21c626949587ae7095870dc6c9b429f0eeb57af8fb2dbaf8ff13e`.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol`: `maxWithdraw`/`maxRedeem` enforcement and burn/transfer accounting, sha256 `89aabd34b0ca5de07a20018dbb89530c9cb0049985097c9ef97596c01f45d024`.
- `src/test/Cooldown.t.sol`, `src/test/Tranche.t.sol`, `src/test/Hook.t.sol`, `src/test/utils/Setup.sol`: intent and existing negative/positive coverage for cooldown, hook limits, and controller routing.

## Candidate STRAT-001

Title: Stale cooldown record can be reused after cooldown is temporarily disabled and shares are transferred away

Instance key: `cooldown-state-machine:src/LockedTrancheStrategy.sol:219`

Coverage rows: RW-005

Affected locations:

- `src/LockedTrancheStrategy.sol:107-110` (`privileged_boundary`): management can set `cooldownDuration` to any value up to `MAX_COOLDOWN_DURATION`, including `0`.
- `src/LockedTrancheStrategy.sol:130-145` (`sink`): withdrawal eligibility trusts `cooldowns[_owner].shares` when cooldowns are enabled, matured, and still in-window; it does not prove that the currently held shares are the same shares that were cooled.
- `src/LockedTrancheStrategy.sol:156-167` (`root_state`): `startCooldown` records a per-user share bucket and overwrites any prior bucket.
- `src/LockedTrancheStrategy.sol:196-210` (`partial_cleanup`): actual withdrawals decrement or delete the owner's cooldown shares.
- `src/LockedTrancheStrategy.sol:214-220` (`broken_control`): transfer protection returns early when `cooldownDuration == 0` or the strategy is shutdown, so active cooled shares can be transferred without updating `cooldowns[_from]`.
- `src/LockedTrancheStrategy.sol:223-231` (`closest_control`): when enabled, the hook blocks transfers above `balance - cooldown.shares`; this control is bypassed by the early return and does not clear stale records.
- Supporting reachability: `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:80-90` calls `_preTransferHook` before delegated transfers; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1041-1079` enforces `availableWithdrawLimit(owner)` in `maxWithdraw`/`maxRedeem`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:660-672` and `1133-1192` burn owner shares and transfer assets after that limit check.

Attacker source or privileged boundary:

- Privileged boundary: management temporarily disables cooldowns by calling `setCooldownDuration(0)`, then later re-enables a positive cooldown. Management is trusted, but this is a realistic policy/lifecycle action exposed by the contract.
- Attacker-controlled leg after that state exists: a shareholder with an existing cooldown transfers cooled shares away while duration is `0`, later receives or buys shares again, and calls `withdraw`/`redeem` during the old cooldown window using the stale `cooldowns[attacker].shares` record.

Broken control or sink:

- The cooldown accounting is share-count based but not transfer-aware while cooldowns are disabled. Disabling cooldowns bypasses transfer locking without deleting or rebasing the cooldown record. When cooldowns are re-enabled, `availableWithdrawLimit` treats the stale record as current withdrawal eligibility.

Impact:

- Conditional withdrawal-delay bypass for locked tranches. A user can turn an old cooldown record into a reusable withdrawal voucher for fresh or reacquired shares, allowing immediate exit during the old window instead of starting a fresh cooldown after re-enable.
- Severity is likely Medium/Low-to-Medium depending on operational assumptions because it requires a management cooldown-toggle window, but it affects the explicit RW-005 invariant that cooldown buckets stay aligned through transfers and redemptions.

Closest controls and why incomplete:

- `startCooldown` requires `_shares <= balanceOf(msg.sender)` at creation time (`src/LockedTrancheStrategy.sol:160-162`), but there is no later binding between the record and the user's post-transfer shares.
- Normal withdrawals clear/decrement records (`src/LockedTrancheStrategy.sol:202-210`), but transfers only call `_preTransferHook`; no post-transfer cleanup exists.
- Normal transfers are blocked for cooled shares (`src/LockedTrancheStrategy.sol:223-231`), but the early return at lines 219-220 disables that control entirely when `cooldownDuration == 0`.
- `maxWithdraw`/`maxRedeem` still cap by the owner's current balance in TokenizedStrategy (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1054-1079`), so this is not a free withdrawal or asset inflation bug; it is a delay bypass for currently held/reacquired shares.

Candidate-local validation evidence:

1. User starts with shares and calls `startCooldown(shares)`, which stores `(cooldownEnd, windowEnd, shares)` in `cooldowns[user]` (`src/LockedTrancheStrategy.sol:156-167`).
2. Management sets `cooldownDuration` to `0` (`src/LockedTrancheStrategy.sol:107-110`).
3. User transfers the cooled shares out. `BaseHooks.transfer` calls `_preTransferHook` first (`BaseHooks.sol:87-90`), but `_preTransferHook` returns before checking `cooldowns[_from]` because `cooldownDuration == 0` (`src/LockedTrancheStrategy.sol:214-220`). The cooldown record is unchanged because there is no post-transfer decrement.
4. Management sets `cooldownDuration` back to a positive value before the old `windowEnd`, and the user reacquires shares.
5. Once the old `cooldownEnd` has passed, `availableWithdrawLimit(user)` uses the old `cooldown.shares` record to produce an asset limit (`src/LockedTrancheStrategy.sol:137-145`). TokenizedStrategy uses that value to allow `withdraw`/`redeem` up to the user's current balance (`TokenizedStrategy.sol:1041-1079`).

Exact proof gap:

- No bespoke Foundry PoC was added because this worker was instructed not to modify target repository files. Existing tests cover normal transfer blocking, partial cooldown redemption, cancellation, overwrite, and stale-after-window behavior (`src/test/Cooldown.t.sol:18-93`), but there is no test covering `setCooldownDuration(0) -> transfer -> re-enable -> reacquire -> redeem`.

Attack-path facts:

- Requires prior nonzero cooldown record and a management toggle to zero.
- Requires old record to be within its original withdrawal window when the attacker redeems; if the window has expired, `availableWithdrawLimit` returns 0 (`src/LockedTrancheStrategy.sol:140-142`).
- Does not bypass hook withdrawal caps; final limit remains `min(hook.withdrawCap(address(this)), cooldownAssets)` (`src/LockedTrancheStrategy.sol:131-145`).
- Does not let a user redeem more shares than currently owned; TokenizedStrategy clamps by `_balanceOf(S, owner)` in `maxWithdraw`/`maxRedeem` (`TokenizedStrategy.sol:1054-1079`).

CWE: CWE-367 (state validation / time-of-check to time-of-use style stale authorization), CWE-284 (improper access-control semantics) as an approximate classification.

Validation recommended: yes. Add a focused Foundry test for the sequence above and decide whether the intended fix is to clear cooldown records when disabling, keep transfer locking active for existing records even when new cooldowns are disabled, or make re-enable reset/ignore records created before the last disable epoch.

## No-Candidate / Coverage Dispositions For Owned Rows

### RW-001: Registered tranche to controller

Disposition from these files: no candidate.

Evidence:

- `src/TrancheStrategy.sol:89-95` is the only assigned-file asset-routing write path into the controller: `_deployFunds` calls `CONTROLLER.depositFromTranche(_amount)` and `_freeFunds` calls `CONTROLLER.withdrawFromTranche(_amount)`.
- `src/TrancheStrategy.sol:101-106` is the assigned-file report path into `CONTROLLER.realizeExcess()`.
- The controller gates all three sinks with `onlyTranche`: `src/TrancheController.sol:86-89` requires `tranches[msg.sender].registered`; the sinks are `depositFromTranche` at `src/TrancheController.sol:391-402`, `withdrawFromTranche` at `src/TrancheController.sol:413-437`, and `realizeExcess` at `src/TrancheController.sol:447-458`.
- Tranche registration is governance-gated and one-shot in the supporting controller: `src/TrancheController.sol:164-190`.
- The assigned strategy constructor fixes `CONTROLLER` immutable and approves only that controller to pull underlying (`src/TrancheStrategy.sol:60-69`). A malicious unregistered caller cannot reach the controller accounting sinks through these strategy files.

Residual note: governance can register an arbitrary address as a tranche, but governance is trusted in the scan threat model; this is not promoted from these files.

### RW-004: Hook policy, deposit/withdraw caps and rate buckets

Disposition from these files: no candidate.

Evidence:

- `src/TrancheStrategy.sol:136-139` combines the inherited BaseHealthCheck deposit gate with `hook.depositCap(address(this))`, so tranche deposits are subject to both per-tranche open/allowlist state and hook caps.
- `src/TrancheStrategy.sol:111-123` meters actual post-deposit and post-withdraw amounts through `hook.post_deposit` and `hook.post_withdraw`; `BaseHooks.sol:19-33` and `41-76` show these post hooks run after the delegated TokenizedStrategy operation and revert the full transaction on hook failure.
- `src/LockedTrancheStrategy.sol:130-145` further mins locked withdrawals by cooled-share availability, while the base cap comes from `hook.withdrawCap(address(this))`.
- `src/Hook.sol:176-190` returns the actual deposit/withdraw caps used by the strategies: deposits are min(per-tranche headroom, main-vault headroom), and withdrawals are min(rate-limit headroom, controller vault deliverable).
- `src/Hook.sol:227-259` consumes rate buckets keyed by `msg.sender`; for tranche strategy calls to the hook, `msg.sender` is the tranche address. `src/Hook.sol:277-285` reverts if a bucket would exceed its rate limit.
- Existing tests cover key cap behavior: tranche and main-vault deposit aggregate/rate caps in `src/test/Hook.t.sol:46-176`, reserve bypasses in `src/test/Hook.t.sol:118-202`, and withdrawal deliverable caps in `src/test/Hook.t.sol:344-370`.

Residual note: hook rotation is governance-only in `src/TrancheStrategy.sol:77-83`; governance can install a bad hook, but governance is trusted in the scan threat model.

### RW-005: Locked tranche cooldown state machine

Disposition from these files: candidate STRAT-001 for the cooldown-disable transfer/re-enable stale-record path. No additional independent candidate survived.

Additional negative evidence:

- Normal pre-maturity withdrawals are blocked because `availableWithdrawLimit` returns 0 before `cooldownEnd` (`src/LockedTrancheStrategy.sol:137-142`) and TokenizedStrategy enforces that limit before withdraw/redeem (`TokenizedStrategy.sol:608-619`, `660-672`, `1041-1079`).
- Expired cooldown windows return 0 (`src/LockedTrancheStrategy.sol:142`); existing test `src/test/Cooldown.t.sol:76-85` covers stale-after-window reverts.
- Normal partial/full redemptions decrement or delete the cooled share bucket (`src/LockedTrancheStrategy.sol:202-210`); existing test `src/test/Cooldown.t.sol:29-42` covers partial cooled redemption.
- Normal transfers while cooldowns are enabled cannot move cooled shares (`src/LockedTrancheStrategy.sol:223-231`); existing test `src/test/Cooldown.t.sol:18-27` covers this.
- Users can explicitly clear stale records with `cancelCooldown` (`src/LockedTrancheStrategy.sol:172-176`); existing test `src/test/Cooldown.t.sol:44-53` covers cancellation freeing transfers.

