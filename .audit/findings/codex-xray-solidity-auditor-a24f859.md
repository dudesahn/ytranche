# Codex X-Ray + Solidity-Auditor Synthesis: a24f859

Target: `a24f859da9d9b8ea344b65caed7daef0ed36a2e2` on branch `review`.

Scope: production contracts under `src/`:

- `Hook.sol`
- `LockedTrancheStrategy.sol`
- `TrancheController.sol`
- `TrancheFactory.sol`
- `TrancheStrategy.sol`
- `libraries/VaultV3WithdrawLimit.sol`
- `periphery/Authorized.sol`
- `periphery/Authorizer.sol`
- `periphery/EmergencyAdmin.sol`
- `periphery/Keeper.sol`
- `periphery/Roles.sol`

Method:

- Ran pashov `x-ray` first for orientation only.
- Wrote x-ray artifacts to `x-ray/x-ray.md`, `x-ray/entry-points.md`, `x-ray/invariants.md`, and `x-ray/architecture.svg`.
- Ran all 12 `solidity-auditor` specialty lanes in two waves because the local concurrency cap is 6.
- Promoted only source-backed or locally validated candidates; kept ambiguous items as leads.

## Confirmed Findings

### H-01: Broken two-step core role handoff

Contracts: `src/periphery/Authorizer.sol`

`PENDING_GOVERNANCE_ROLE` and `PENDING_DEFAULT_ADMIN_ROLE` administer their corresponding live core roles. `_grantTwoStepRole` grants the live role to caller-supplied `account`, but clears the pending role from `account`, not from `msg.sender`, and never requires `account == msg.sender`.

Impact:

- A pending governance/default-admin nominee can grant the live role to a third party while retaining the pending role.
- The stale pending holder can rotate the live core role again later.
- Because `revokeRole` is inherited and not overridden for live core roles, the pending holder can revoke the sole live holder and leave the role count at zero, bricking future handoffs.

Validation: temporary Foundry PoCs passed for both redirect-and-retain and direct-revoke bricking paths.

Fix direction: require core-role claim `account == msg.sender`, clear the pending role from the actual pending holder, assert pending count is zero after claim, and override/restrict core-role `revokeRole`.

### H-02: Tranche hook rotation authority becomes stale after governance handoff

Contracts: `src/TrancheStrategy.sol`, `src/TrancheFactory.sol`, `src/periphery/Authorizer.sol`

`TrancheStrategy` stores immutable `GOVERNANCE` and `setHook` checks `msg.sender == GOVERNANCE`. Authorizer governance can later move to a new address, but existing tranches still trust the old constructor address for hook rotation.

Impact:

- Former governance keeps the ability to replace tranche hooks after losing `GOVERNANCE_ROLE`.
- Current governance cannot rotate hooks unless it still controls the old immutable address.
- A stale hook authority can freeze deposits/withdrawals or alter cap/metering behavior.

Fix direction: gate `setHook` through current shared authorization, such as `Authorizer.isAuthorized(GOVERNANCE_ROLE, msg.sender)`, or another dynamically transferable governance source.

### H-03: Junior exits can bypass unsettled loss waterfall

Contracts: `src/Hook.sol`, `src/LockedTrancheStrategy.sol`, `src/TrancheStrategy.sol`, `src/TrancheController.sol`

Tranche withdrawals are capped by rate limit plus aggregate main-vault `vaultMaxWithdraw`, not by current tranche coverage. `withdrawFromTranche` debits only the withdrawing tranche baseline using stale pre-settlement accounting, then later `settle()` assigns remaining loss to whoever stayed.

Example:

- Senior claim = 1000, junior claim = 1000.
- Main vault falls to 1500 before keeper settlement.
- Junior withdraws 1000 because the shared vault can still deliver it.
- Later settlement sees senior claim 1000 backed by only 500 and charges senior, instead of charging the junior tranche first.

Fix direction: force settlement before withdrawals when backing is below claims, or cap each tranche exit by priority-aware `trancheCoverage`.

### M-01: Repeated settlement reallocates retained profit when total excess share is below 100%

Contracts: `src/TrancheController.sol`

`settle()` computes PnL as `vaultAssets() - totalClaim`, where `totalClaim` includes baseline plus pending excess. If `sum(excessShareBps) < MAX_BPS`, unallocated surplus remains in the vault but is not recorded as an accounted claim/reserve, so a later `settle()` treats the same remainder as fresh profit.

Example:

- One tranche, baseline 100, vault assets 110, excess share 5000 bps.
- First settle records 5 pending excess.
- Second settle, without new profit, sees claim 105 and vault assets 110, then records another 2.5.
- Repeated calls converge toward allocating the full 10 surplus despite a configured 50% share.

Validation: temporary Foundry PoC passed for repeated settlement increasing pending excess from 5 to 7.5 with unchanged vault assets.

Fix direction: track unallocated surplus as accounted state, require total excess shares to equal `MAX_BPS`, or settle only deltas since the prior settlement.

## Leads

### L-01: Direct main-vault deposit with `receiver == controller` may bypass main-vault gate

`Hook.available_deposit_limit` skips the main-vault `open/allowed` check when `_receiver == CONTROLLER`, but the hook path does not prove the sender is the controller. If Yearn V3 allows arbitrary deposits to `receiver=controller`, an unallowed user can mint main-vault shares to the controller and have the value later treated as profit by `settle()`.

Needs validation against exact deployed Yearn vault hook behavior and economic recoverability through tranche ownership.

### L-02: Factory-created strategies may default performance fees to the factory

`TrancheFactory` stores `performanceFeeRecipient` but `_configureStrategy` only sets keeper, emergency admin, and pending management. `BaseStrategy` initializes management, performance fee recipient, and keeper to `msg.sender`, which is the factory during factory deployments.

Impact depends on deployment sequence and whether management fixes fee recipient/fee settings before profitable reports.

### L-03: Deposit cap may exclude pending excess

`Hook.depositCap` uses target `totalAssets()` for the tranche cap, while tranche live NAV excludes `pendingExcess` until report. If the intended cap is on full tranche claim, users may be able to deposit up to headroom that ignores already-settled pending excess.

Needs a product decision on whether the cap is meant to bound live NAV only or full claim including pending excess.

## Verification Notes

- `forge coverage` compiled but failed in test setup because the local environment lacks the `vyper` binary needed by `ffi` for `lib/yearn-vaults-v3/contracts/VaultV3.vy`.
- Focused temporary PoCs passed with `forge test --match-path src/test/CodexPendingRolePoC.t.sol -vv`, then the test file was removed.
- The stock x-ray enumeration path hit macOS `grep -P` limitations; portable supplemental counts were used for source/test metrics.
- SVG artifact generation succeeded, but visual render QA was not available because `rsvg-convert`, ImageMagick `convert`, and Python `cairosvg` were absent.
