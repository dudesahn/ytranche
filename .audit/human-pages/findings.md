# Human Pages Findings

This is a Human Pages adapter evidence bundle, not a final deduped audit report. Four high-risk findings were validated by local PoCs. Two additional leads are kept at lower confidence.

## Validated Findings

### HP-H-01: Pending core role holders can redirect, retain, or brick governance/default-admin handoffs

Severity: High
Status: Validated

`Authorizer` makes pending core roles the admin of the corresponding live core roles. During a live-role claim, `_grantTwoStepRole` grants the live role to the caller-supplied `account`, revokes the pending role from `account`, and revokes the previous live holder. It does not require `account == msg.sender`. Inherited `revokeRole` also remains available to the pending-role admin.

Impact: a nominated pending governance/default-admin holder can install an arbitrary third party, retain latent pending authority, rotate the live role again, or revoke the sole live holder and brick the core role count.

Evidence:

- `src/periphery/Authorizer.sol:64-67` sets pending roles as live-role admins.
- `src/periphery/Authorizer.sol:93-100` routes core live-role grants to `_grantTwoStepRole`.
- `src/periphery/Authorizer.sol:114-127` lacks `account == msg.sender` and revokes pending from `account`.
- PoCs `HP01` and `HP02` pass in `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:8` and `:28`.

Suggested fix: require live core-role claims to use `account == msg.sender`, revoke pending from `msg.sender`, assert pending count clears, and override `revokeRole` for core roles so pending admins cannot remove the sole live holder.

### HP-H-02: Old immutable governance can rotate tranche hooks after Authorizer governance handoff

Severity: High
Status: Validated

Most runtime authority flows through `Authorizer`, but each tranche stores immutable `GOVERNANCE` and `setHook` checks only that address. After live `Authorizer` governance moves, the old constructor governance can still replace the hook, while new live governance cannot.

Impact: a retired or compromised old governance key can set a malicious or broken hook controlling deposit caps, withdraw caps, and post-flow metering. Current governance may be unable to repair it.

Evidence:

- `src/TrancheStrategy.sol:46-48` stores immutable `GOVERNANCE`.
- `src/TrancheStrategy.sol:77-82` gates `setHook` on `msg.sender == GOVERNANCE`.
- `src/TrancheFactory.sol:54-56` and `:72-76` pass factory `GOVERNANCE` into new tranches.
- PoC `HP03` passes in `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:45`.

Suggested fix: have tranches query the shared `Authorizer` or a live hook-admin role for hook rotation. Add regression tests proving old governance loses hook authority after handoff.

### HP-H-03: Deposits between settle and report capture already-assigned pending excess

Severity: High
Status: Validated

`settle()` assigns tranche profit to `pendingExcess`, but tranche `totalAssets()` reads `CONTROLLER.liveAssets`, which excludes pending excess until `report()` calls `realizeExcess`. A depositor can enter after settlement and before report at a stale PPS, then benefit when pending excess is realized.

Impact: existing holders are diluted because new shares participate in profit already assigned before the depositor joined.

Evidence:

- `src/TrancheController.sol:67-70` documents pending excess excluded from live NAV.
- `src/TrancheController.sol:447-457` realizes pending excess only when called by tranche report.
- `src/TrancheController.sol:482-518` records profit as pending excess.
- `src/TrancheController.sol:592-598` computes live assets from baseline/target accrual only.
- `src/TrancheStrategy.sol:97-106` prices strategy assets from controller live assets and realizes only during report.
- PoC `HP04` passes in `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:67`.

Suggested fix: make settlement and affected reports atomic, block deposits while `pendingExcess > 0`, include pending excess in pricing/cap views, or force report before deposits.

### HP-H-04: Lower-priority holders can exit before unsettled loss waterfall charges them

Severity: High
Status: Validated

The loss waterfall is applied only in `settle()`. Before settlement, tranche withdrawal capacity is based on hook rate limit and `CONTROLLER.vaultMaxWithdraw()`, not on priority-aware `trancheCoverage`. A lower-priority holder can exit while under-covered if the main vault can still deliver assets, leaving later settlement losses for remaining holders.

Impact: lower-priority holders have a run incentive after an external vault loss and before keeper settlement. Remaining senior/remnant holders can absorb loss that should have hit the exiting tranche first.

Evidence:

- `src/Hook.sol:183-190` sets tranche withdraw cap from rate limit and controller vault deliverability.
- `src/TrancheController.sol:360-380` has priority-aware coverage but withdrawal caps do not use it.
- `src/TrancheController.sol:413-436` debits the withdrawing tranche baseline and redeems from Yearn vault.
- `src/TrancheController.sol:519-559` applies reserve/junior-first losses later during settlement.
- PoC `HP05` passes in `.audit/human-pages/poc_tests/HumanPagesHighPoCs.t.sol:86`.

Suggested fix: force settlement before withdrawals when backing assets are below total claims, or cap exits by priority-aware `trancheCoverage`.

## Plausible Leads

### HP-M-01: Factory-created tranches retain inherited Yearn fee/unlock defaults unless repaired

Severity: Medium
Status: Plausible

The factory stores `performanceFeeRecipient`, but `_configureStrategy` only sets keeper, emergency admin, and pending management. The inherited TokenizedStrategy initialization sets `profitMaxUnlockTime = 10 days`, `performanceFee = 1000`, and `performanceFeeRecipient` from constructor inputs; with factory deployment, inherited management/fee recipient defaults can differ from direct script assumptions. The direct deploy script explicitly sets fee and unlock values to zero for each tranche.

Impact: if factory-created tranches are registered/opened without manual repair, profitable reports can mint fee shares to an unintended recipient and use unintended profit unlock timing.

Evidence: `src/TrancheFactory.sol:26-28`, `src/TrancheFactory.sol:97-100`, `script/Deploy.s.sol:59-72`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:483-491`.

Suggested fix: factory `_configureStrategy` should set fee recipient, fee bps, and profit unlock time explicitly, or emit and document that factory output is not production-configured until management repair.

### HP-M-02: Main-vault controller-receiver deposit exception lacks caller proof

Severity: Medium / needs validation
Status: Needs more evidence

`Hook.available_deposit_limit` skips the main-vault `open/allowed` gate whenever `_receiver == CONTROLLER`, and only the reserve path gets an explicit `reserveDepositInProgress` guard. The intended reason is tranche-routed controller deposits, but the hook view does not prove the caller or sender is the controller/tranche path.

Impact if reachable: an unallowed direct depositor could deposit into the main vault with receiver set to controller, bypassing main-vault receiver gating and potentially making value show up as controller profit/loss state.

Evidence: `src/Hook.sol:196-208`, `src/Hook.sol:227-244`.

Status reason: this lane did not prove exact Yearn V3 deposit-hook caller/receiver behavior and economic recoverability. Keep as a targeted follow-up test rather than a validated finding.

## Coverage Gaps

- Slither and Semgrep were unavailable.
- Chain-specific/L2 risks were not assessed because deployment chain is unspecified.
- Backend integrations were not in scope.
- Non-standard token behavior remains deployment-dependent because the asset is constructor-supplied.
