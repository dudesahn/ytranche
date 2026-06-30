# Access-Control Validation Output

Scan id: `a24f859da9d9_20260624T160843Z`
Target repo: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
Owned candidates: `YTRANCHE-002`, `YTRANCHE-003`, `YTRANCHE-004`

Validation method: static source/control/sink trace plus existing-test review. Runtime Foundry validation was not rerun for this subtask because the scan rubric records the local `forge test` blocker: the Yearn V3 test setup requires a missing `vyper` binary. No target repo files or shared ledgers were modified.

## Closure Table

| Candidate | Ledger rows | Instance key | Root control | Entrypoint/source | Sink/control | Disposition | Confidence | Counterevidence or proof gap | Survives |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `YTRANCHE-002` | `RW-006` | `access-control:src/periphery/Authorizer.sol:64` | `src/periphery/Authorizer.sol:64-67` | nominated or compromised pending governance/default-admin holder | inherited `AccessControl.revokeRole` at `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162` plus `AccessControlEnumerable._revokeRole` at `lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol:60-62` | reportable | high, 0.85 | Existing tests disable `renounceRole` and test happy-path handoffs, but no test or override blocks pending-holder `revokeRole`; dynamic regression not run due missing Vyper. | yes |
| `YTRANCHE-003` | `RW-006` | `access-control:src/periphery/Authorizer.sol:114` | `src/periphery/Authorizer.sol:114-123` | nominated pending governance/default-admin holder | `_grantTwoStepRole` grants arbitrary `account` and clears pending from `account`, not caller | reportable | high, 0.85 | Existing tests prove stray non-pending callers cannot claim and normal self-claim clears pending, but do not cover pending caller redirecting to a third party; dynamic regression not run due missing Vyper. | yes |
| `YTRANCHE-004` | `RW-004`, `RW-006` | `access-control:src/TrancheStrategy.sol:78` | `src/TrancheStrategy.sol:46-78` | former immutable governance address after `Authorizer` governance handoff, or compromised old key | `TrancheStrategy.setHook` rotates the strategy-local hook used by deposit/withdraw caps and metering | reportable | high, 0.80 | No proof that hook rotation alone can drain funds without user flows or main-vault permissions; however stale authority can bypass or DoS tranche-local caps. Dynamic regression not run due missing Vyper. | yes |

## `YTRANCHE-002`: Pending Core-Role Holder Can Revoke The Live Core Role

Disposition: reportable.
Confidence: high, 0.85.
Validation method: code understanding with direct dependency semantics and existing-test review.

Rubric checklist:

- [x] Source and preconditions: current governance/default admin nominates a pending holder, or the pending key is compromised during handoff.
- [x] Broken control: pending roles are full AccessControl admins of their live core roles, and `Authorizer` does not override inherited `revokeRole`.
- [x] Reachable sink: pending holder can call `revokeRole(GOVERNANCE_ROLE, oldGov)` or `revokeRole(DEFAULT_ADMIN_ROLE, oldAdmin)`.
- [x] Security impact: the single live core-role member set becomes empty, bricking governance or default-admin recovery through public APIs.
- [x] Counterevidence checked: disabled `renounceRole`, single-holder pending grants, happy-path tests, and locked `setRoleAdmin` do not defeat the inherited revoke path.

Source/preconditions:

- `Authorizer` initializes one governance and one default admin holder at `src/periphery/Authorizer.sol:58-60`.
- It then sets `PENDING_GOVERNANCE_ROLE` as the admin for `GOVERNANCE_ROLE` and `PENDING_DEFAULT_ADMIN_ROLE` as the admin for `DEFAULT_ADMIN_ROLE` at `src/periphery/Authorizer.sol:64-67`.
- A nominated pending holder is realistic under the documented two-step handoff model in `src/periphery/Authorizer.sol:39-46` and README `Authorizer` docs.

Broken control:

- `Authorizer.grantRole` special-cases core live-role grants at `src/periphery/Authorizer.sol:93-100`, and `Authorizer.renounceRole` is disabled at `src/periphery/Authorizer.sol:140-143`.
- There is no corresponding `revokeRole` override in `Authorizer`.
- OpenZeppelin `AccessControl.revokeRole` only requires `msg.sender` to hold `getRoleAdmin(role)` and then calls `_revokeRole` (`lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162`).
- `AccessControlEnumerable._revokeRole` removes the account from the enumerable member set (`lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol:60-62`), so the core-role count really becomes zero.

Reachable sink:

1. Live governance calls `grantRole(PENDING_GOVERNANCE_ROLE, pending)` or live default admin calls `grantRole(PENDING_DEFAULT_ADMIN_ROLE, pending)`.
2. `pending` calls inherited `revokeRole(GOVERNANCE_ROLE, oldGov)` or `revokeRole(DEFAULT_ADMIN_ROLE, oldAdmin)`.
3. The inherited access check passes because `pending` holds the role admin for the live core role.
4. The only live core-role member is removed.
5. Recovery through `grantRole(GOVERNANCE_ROLE, replacement)` or `grantRole(DEFAULT_ADMIN_ROLE, replacement)` enters `_grantTwoStepRole`, which requires `getRoleMemberCount(role) == 1` at `src/periphery/Authorizer.sol:116` and therefore reverts in the zero-holder state.

Impact:

- Zero `GOVERNANCE_ROLE` membership disables governance-as-superuser for all `isAuthorized` checks (`src/periphery/Authorizer.sol:75-78`) and blocks governance-gated controller operations such as tranche registration, tranche config, reserve-vault rotation, and reserve sweep (`src/TrancheController.sol:164-185`, `src/TrancheController.sol:220-245`, `src/TrancheController.sol:284`).
- Zero `DEFAULT_ADMIN_ROLE` membership blocks role grants/revokes/admin rewrites for non-core roles and breaks the default-admin recovery path.
- The state is not recoverable through `setRoleAdmin`: that function requires a live default admin and explicitly locks core role-admin rewrites (`src/periphery/Authorizer.sol:129-138`).

Counterevidence:

- `renounceRole` is disabled, but the reachable sink is inherited `revokeRole`, not renounce.
- Pending roles are single-holder on grant (`src/periphery/Authorizer.sol:103-106`), but one pending holder is enough to revoke the live role.
- Existing tests cover normal two-step governance/default-admin transfer (`src/test/Authorizer.t.sol:14-88`), self-pending no-op grant protection (`src/test/Authorizer.t.sol:90-122`), and disabled renounce/direct live-role grants (`src/test/Authorizer.t.sol:124-145`). They do not cover pending-holder revocation of the live core role.

Proof gaps:

- No dynamic Foundry regression was added or run in this environment. A one-test reproduction would be deterministic but currently blocked by the missing Vyper setup dependency.

Minimal next step:

- Add a focused `Authorizer.t.sol` regression that nominates a pending holder, has that holder call `revokeRole` on the live core holder, then asserts `getRoleMemberCount(role) == 0` and subsequent live-role grant reverts with `bad core role count`.

## `YTRANCHE-003`: Pending Core-Role Holder Can Redirect Handoff And Keep Pending Role

Disposition: reportable.
Confidence: high, 0.85.
Validation method: code understanding with direct dependency semantics and existing-test review.

Rubric checklist:

- [x] Source and preconditions: a nominated pending governance/default-admin holder exists during a handoff.
- [x] Broken control: `_grantTwoStepRole` does not require `account == msg.sender` or `hasRole(pendingRole, account)`.
- [x] Reachable sink: pending holder can call `grantRole(liveCoreRole, arbitraryAccount)`.
- [x] Security impact: arbitrary account becomes live governance/default admin, while the actual pending caller can retain pending authority.
- [x] Counterevidence checked: normal self-claim tests and single-holder assertions do not bind the grantee to the pending caller.

Source/preconditions:

- A current live holder nominates one pending holder through `grantRole(PENDING_GOVERNANCE_ROLE, pending)` or `grantRole(PENDING_DEFAULT_ADMIN_ROLE, pending)`.
- The pending holder is the only account expected to complete the handoff under the code comment at `src/periphery/Authorizer.sol:111-113`.

Broken control:

- `grantRole(GOVERNANCE_ROLE, account)` and `grantRole(DEFAULT_ADMIN_ROLE, account)` both accept arbitrary `account` and delegate to `_grantTwoStepRole` (`src/periphery/Authorizer.sol:93-100`).
- `_grantTwoStepRole` checks nonzero account, live count of one, and `previous != account`, but never requires `account == msg.sender` (`src/periphery/Authorizer.sol:114-120`).
- The call to `super.grantRole(role, account)` at `src/periphery/Authorizer.sol:121` uses OpenZeppelin's admin check on `msg.sender`, not on the grantee `account` (`lib/openzeppelin-contracts/contracts/access/AccessControl.sol:145-146`).
- `_grantTwoStepRole` then calls `_revokeRole(pendingRole, account)` at `src/periphery/Authorizer.sol:122`. If `account` is a third party rather than the pending caller, this does not clear the caller's pending role.

Reachable sink:

1. Live governance/default admin nominates `pending`.
2. `pending` calls `grantRole(GOVERNANCE_ROLE, thirdParty)` or `grantRole(DEFAULT_ADMIN_ROLE, thirdParty)`.
3. `super.grantRole` passes because `pending` holds the pending admin role.
4. `thirdParty` becomes the only live core-role holder after the previous holder is revoked at `src/periphery/Authorizer.sol:123`.
5. `_revokeRole(pendingRole, thirdParty)` is a no-op when `thirdParty` never held the pending role, so `pending` retains latent authority to repeat the replacement until a live holder revokes that pending role.

Impact:

- A pending holder can install an address that the current live holder did not nominate as governance/default admin.
- For governance, that third party becomes the runtime superuser for all `isAuthorized`-gated contracts (`src/periphery/Authorizer.sol:75-78`, `src/periphery/Authorized.sol:27-30`).
- For default admin, that third party controls role membership and non-core role-admin relationships via AccessControl and `setRoleAdmin`.
- If the pending caller keeps the pending role, they retain an additional latent replacement power over the live core role.

Counterevidence:

- Existing tests show that non-pending stray callers cannot claim (`src/test/Authorizer.t.sol:24-28`, `src/test/Authorizer.t.sol:71-73`), but this candidate's caller is pending.
- Existing tests show normal self-claim clears pending (`src/test/Authorizer.t.sol:29-35`, `src/test/Authorizer.t.sol:75-79`), but they do not exercise `pending` claiming to `thirdParty`.
- The postcondition asserts one live holder (`src/periphery/Authorizer.sol:125-126`), but it does not assert the live holder is the nominated pending account or that the pending role was cleared from the caller.

Proof gaps:

- No dynamic Foundry regression was added or run in this environment because the Vyper-dependent test setup is unavailable.

Minimal next step:

- Add a focused `Authorizer.t.sol` test where `carol` holds `PENDING_GOVERNANCE_ROLE`, calls `grantRole(GOVERNANCE_ROLE, bob)`, and the assertions show `governance() == bob`, `pendingGovernance() == carol`, and `carol` can still replace `bob` unless `bob` revokes the pending role.

## `YTRANCHE-004`: Old Immutable Governance Can Still Rotate Tranche Hooks

Disposition: reportable.
Confidence: high, 0.80.
Validation method: code understanding with deployment/test wiring review.

Rubric checklist:

- [x] Source and preconditions: `Authorizer` governance has been transferred away from the original immutable `GOVERNANCE` address, or the old key is compromised after handoff.
- [x] Broken control: `TrancheStrategy.setHook` checks immutable `GOVERNANCE` instead of querying `Authorizer` live governance.
- [x] Reachable sink: old address can call `setHook` on every tranche that stored that immutable address.
- [x] Security impact: stale authority can replace the strategy-local hook that gates tranche deposit/withdraw limits and post-flow metering.
- [x] Counterevidence checked: new Authorizer governance is correctly demoted/promoted for `Authorized` contracts, but `TrancheStrategy` is outside that authority path.

Source/preconditions:

- `Authorizer` supports live governance handoff and tests assert the old governance address is demoted after a successful handoff (`src/test/Authorizer.t.sol:29-35`).
- Deployed tranches store a separate immutable `GOVERNANCE` address at construction (`src/TrancheStrategy.sol:46-66`).
- Test setup and the deploy script pass the same initial `governance`/`gov` address into `Authorizer` and each tranche (`src/test/utils/Setup.sol:109-130`, `script/Deploy.s.sol:38-51`).
- `TrancheFactory` also stores an immutable factory `GOVERNANCE` and passes it into new base and locked tranche deployments (`src/TrancheFactory.sol:23-55`, `src/TrancheFactory.sol:64-84`).

Broken control:

- `TrancheStrategy.setHook` requires `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:77-80`).
- `TrancheStrategy` does not inherit `Authorized`, does not store the `Authorizer`, and does not call `Authorizer.isAuthorized(GOVERNANCE_ROLE, msg.sender)`.
- In contrast, controller and hook governance/management operations go through `Authorized.isAuthorized` and therefore follow live `Authorizer` governance (`src/periphery/Authorized.sol:27-30`, `src/TrancheController.sol:164-185`, `src/Hook.sol:118-164`).

Reachable sink:

1. Initial governance address deploys or is configured into tranches.
2. `Authorizer` governance is transferred to a new address through the two-step flow.
3. Existing `Authorized` contracts treat the old address as demoted, as tested in `src/test/Authorizer.t.sol:32-35`.
4. Existing tranches still require the old immutable address for `setHook`.
5. The old address can call `setHook(newHook)` and replace the strategy-local `hook` reference.

Impact:

- The hook is the central tranche policy gate. Base tranche deposits use `availableDepositLimit` to take the min of local health-check gating and `hook.depositCap(address(this))` (`src/TrancheStrategy.sol:136-138`), and TokenizedStrategy `deposit`/`mint` enforce `_maxDeposit`/`_maxMint` before minting (`lib/tokenized-strategy/src/TokenizedStrategy.sol:518-560`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1010-1028`).
- Base and locked tranche withdrawals use `hook.withdrawCap(address(this))` in `availableWithdrawLimit` (`src/TrancheStrategy.sol:148-157`, `src/LockedTrancheStrategy.sol:125-145`), and TokenizedStrategy `withdraw`/`redeem` enforce `_maxWithdraw`/`_maxRedeem` before burning shares (`lib/tokenized-strategy/src/TokenizedStrategy.sol:580-670`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1034-1076`).
- Tranche post-deposit and post-withdraw hooks call the strategy-local hook (`src/TrancheStrategy.sol:109-123`), and `BaseHooks` executes those post hooks after the delegated deposit/withdraw/redeem flow (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:18-77`).
- A stale old governance key can therefore install a hook that reverts to DoS deposits/withdrawals, returns zero caps to freeze flows, returns excessive caps and skips bucket consumption to bypass tranche-local rate/cap policy, or otherwise misreports the policy gates users rely on.
- The new Authorizer governance cannot rotate the hook unless it also controls the old immutable address.

Counterevidence:

- `TrancheFactory.t.sol` intentionally tests that only the immutable `governance` address can call `setHook` (`src/test/TrancheFactory.t.sol:19-40`); this confirms the local gate but does not address Authorizer handoff drift.
- The main Yearn vault's deposit/withdraw hooks are configured separately (`src/test/utils/Setup.sol:112-114`, `script/Deploy.s.sol:84-89`), so this finding does not prove old tranche governance can directly rotate the main vault hooks or drain vault assets.
- Controller asset routing remains restricted to registered tranches via `onlyTranche` (`src/TrancheController.sol:86-88`), so the stale hook authority is a policy/cap/availability control issue rather than direct controller registration bypass.

Proof gaps:

- No dynamic end-to-end regression was run to transfer Authorizer governance and then demonstrate old governance rotating the hook. The static path is direct, but a regression would quantify whether a malicious hook can bypass specific configured caps under the current Yearn hook setup.

Minimal next step:

- Add a focused test that completes `Authorizer` governance handoff from `governance` to `carol`, asserts `authorizer.isAuthorized(GOVERNANCE_ROLE, governance) == false`, then shows `governance` can still call `aTranche.setHook(newHook)` while `carol` cannot. A second test can install a hook returning zero or max caps to demonstrate deposit/withdraw availability impact.
