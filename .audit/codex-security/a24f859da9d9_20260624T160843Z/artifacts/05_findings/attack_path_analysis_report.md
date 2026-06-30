# Attack Path Analysis Summary

- `YTRANCHE-002`: report, `medium` severity. `grantRole(PENDING_*_ROLE, pending)` -> inherited `revokeRole(liveRole, oldHolder)` -> enumerable role removal -> zero live governance or default-admin members.
- `YTRANCHE-003`: report, `medium` severity. Pending role nomination -> pending caller invokes live-role `grantRole` with third-party grantee -> inherited grant succeeds -> old live holder is revoked while pending remains on the caller.
- `YTRANCHE-004`: report, `medium` severity. Initial governance deploys tranche -> `Authorizer` governance moves to a new address -> old address calls `TrancheStrategy.setHook(newHook)` -> tranche deposit/withdraw policy uses the replaced hook.
- `YTRANCHE-005`: report, `medium` severity. Direct main-vault holder withdraws -> `Hook.post_withdraw` consumes `withdrawRateLimit[address(VAULT)]` -> `VAULT.maxRedeem(controller)` falls -> `Hook.withdrawCap(tranche)` returns zero or less for all tranches.
- `YTRANCHE-006`: report, `medium` severity. User starts cooldown -> management disables cooldown -> user transfers shares away without cleanup -> management re-enables -> user holds or reacquires shares -> old cooldown authorizes withdrawal.
- `YTRANCHE-007`: report, `medium` severity. Anyone deploys factory tranche -> factory config omits fee settings -> governance/management registers and opens tranche -> report accrues profit -> TokenizedStrategy mints default fee shares to the factory.
- `YTRANCHE-001`: `ignore`. The arithmetic exists, but source comments explicitly state that unallocated excess remains in the main vault and resurfaces on the next settlement.
- `YTRANCHE-008`: `defer`. The code path is concrete if a configured reserve has positive `convertToAssets` but low `maxRedeem`, but repository docs require synchronously redeemable reserves and no intended deployment with that state was proven.
