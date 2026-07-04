# Locked cooldown shares truncate above uint128

Status: verified in isolated Recon/Fizz comparison harness

## Summary

`LockedTrancheStrategy.startCooldown(uint256 _shares)` accepts a `uint256` share amount and only checks `_shares <= balanceOf(msg.sender)`. The cooldown record stores `shares` as `uint128`, so any successful cooldown above `type(uint128).max` silently truncates the recorded amount.

Relevant source:

- `src/LockedTrancheStrategy.sol:68-72`: `UserCooldown.shares` is `uint128`.
- `src/LockedTrancheStrategy.sol:156-169`: `startCooldown` checks the caller balance, then stores `uint128(_shares)`.
- `src/LockedTrancheStrategy.sol:130-145`: `availableWithdrawLimit` uses the stored truncated `cooldown.shares`.
- `src/LockedTrancheStrategy.sol:232-235`: `_preTransferHook` uses the stored truncated `cooldown.shares` to decide how many shares are transferable.

## Verified path

Repro in `test/fizz/FoundryTester.sol`:

1. Alice deposits `type(uint128).max` assets into `bTranche`.
2. Time advances one Hook rate-limit window.
3. Bob deposits `type(uint128).max` assets into `bTranche`.
4. Bob transfers all of his `bTranche` shares to Alice.
5. Alice calls `startCooldown(balanceOf(alice))`.
6. `getCooldownStatus(alice).shares` equals `uint128(balanceOf(alice))`, which is less than Alice's full share balance.

Command:

```sh
forge test --offline --match-test test_recon_lockedCooldownTruncatesAccumulatedLargeShares -vvv
```

Result:

```text
[PASS] test_recon_lockedCooldownTruncatesAccumulatedLargeShares()
```

## Impact

The event and function input imply the user's full requested amount has entered cooldown, but the persisted cooldown bucket is smaller. This can:

- understate the matured withdrawal bucket in `availableWithdrawLimit`;
- make `getCooldownStatus` report fewer cooled shares than requested;
- allow transfer of shares that the user attempted to place into cooldown, because `_preTransferHook` locks only the truncated stored amount.

This is not a demonstrated third-party theft path. It is a large-balance correctness and user-protection issue. Severity depends on whether balances above `type(uint128).max` are considered reachable in production units.

## Suggested fix

Either store cooldown shares as `uint256`, or explicitly reject oversized cooldown requests:

```solidity
require(_shares <= type(uint128).max, "cooldown shares too large");
```

If the `uint128` storage optimization is intentional, the explicit revert is safer than silent truncation.
