# Medium Findings

### [M-01] Verification

**Severity**: Medium
**Location**: `src/TrancheStrategy.sol:97-106`; `src/TrancheController.sol:318-357`; `src/TrancheController.sol:482-563`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows a temporal accounting window where tranche share pricing can rely on controller live assets before externally earned Yearn profit has been settled into tranche accounting. The tranche strategy reports total assets through the controller live-assets view, while the controller measures the actual Yearn vault position separately and allocates positive excess only during settlement. A deposit made after external profit exists but before settlement can therefore mint against a NAV that excludes that profit. This section is report-blocked for insufficient evidence, so the claim should be treated conservatively as a structural stale-NAV risk rather than a demonstrated executable exploit.

**Impact**:
Incumbent tranche holders may be diluted if new deposits are priced before pre-existing profit is allocated, because the new shares can participate in later realized excess that was economically earned before the deposit. The postcondition is a redistribution of unsettled profit between older and newer tranche holders.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the harm depends on asynchronous external profit recognition and settlement ordering rather than a local single-transaction assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Update tranche asset accounting so deposit pricing cannot exclude already-earned controller vault profit. Practical options include forcing settlement before deposits, including unsettled vault excess in the tranche total-assets view, or blocking deposits while controller vault assets exceed settled tranche claims by an unallocated amount.

### [M-02] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:447-457`; `src/TrancheController.sol:497-518`; `src/TrancheStrategy.sol:97-106`; `src/Hook.sol:176-180`; `src/Hook.sol:298-302`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verification trace identifies a window after profitable settlement where assigned profit is held as pending excess but has not yet been realized into the tranche baseline by a tranche report. In that interval, the strategy total-assets path still reads controller live assets, and the live-assets view excludes pending excess. The same stale tranche NAV can feed hook deposit-limit calculations when the tranche is the target vault. This section is report-blocked for insufficient evidence, so the body limits the claim to the directly traced ordering issue between settlement, report, share pricing, and cap headroom.

**Impact**:
Deposits and deposit-cap checks can operate on a value that omits profit already assigned to a tranche but not yet realized by report. The postcondition is a temporary mismatch in share pricing and cap consumption until the tranche report path moves pending excess into baseline accounting.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the relevant behavior is a code-traceable state window rather than a standalone local harm assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Ensure assigned excess is reflected before any action uses tranche NAV or deposit-limit headroom. This can be done by having deposit and cap paths realize pending excess first, by including pending excess in the total-assets view, or by making settlement and tranche reports atomic for affected tranches.

### [M-03] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:413-437`; `src/Hook.sol:183-190`; `src/TrancheStrategy.sol:148-158`; `src/TrancheController.sol:482-563`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The code trace supports a stale-loss window before controller settlement applies the reverse-priority waterfall. A tranche withdrawal limit is derived from hook capacity and controller vault withdrawal capacity, not from current tranche coverage or pending waterfall loss. The withdrawal path accrues and debits the caller tranche baseline, redeems from the main vault, and transfers the assets received, while loss allocation to reserve and junior tranches happens only during settlement. This section is report-blocked for insufficient evidence, so it should be read as a conservative run-incentive and ordering concern, not as proof that a redeemer avoids all Yearn redemption loss.

**Impact**:
Junior holders may be able to exit before the controller imposes the intended first-loss haircut, leaving remaining holders exposed to a later waterfall allocation. The postcondition is a timing-dependent redistribution of loss among tranche holders who withdraw before versus after settlement.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the harm depends on an inter-transaction external loss-recognition window and subsequent settlement ordering.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Constrain withdrawals when the controller vault position indicates unsettled loss, or force settlement before tranche withdrawals and withdraw-limit reporting. Withdrawal limits should account for current tranche coverage and the pending waterfall effect, especially for lower-priority tranches.

### [M-04] Verification

**Severity**: Medium
**Location**: `src/periphery/Keeper.sol:19-28`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855`; `src/TrancheFactory.sol:97-101`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the shared keeper batch calls controller settlement and then reports every tranche in a single transaction. Each tranche report is gated by the strategy-local keeper or management authorization inherited from the Yearn strategy implementation. The factory installs an initial keeper at deployment, but strategy-local management can later rotate that keeper independently. This section is report-blocked for insufficient evidence, so the issue is framed as brittle automation coupling: one tranche with divergent local keeper configuration can revert its report call and roll back the shared batch path.

**Impact**:
The one-shot settle-and-report automation path can be denied service by a single tranche authorization mismatch, delaying coordinated settlement and reporting even if direct fallback operations remain possible. The postcondition is operational liveness degradation for the canonical batch route.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the behavior follows directly from the batch loop and inherited report authorization checks.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Keep batch automation authority synchronized with every tranche, or change the batch path to tolerate per-tranche report failures without reverting already valid work. Governance and deployment tooling should enforce that the shared keeper remains authorized wherever the shared batch route is expected to operate.

### [M-05] Verification

**Severity**: Medium
**Location**: `src/TrancheFactory.sol:26-28`; `src/TrancheFactory.sol:89-101`; `src/periphery/Authorizer.sol:52-72`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The trace shows a split between protocol role administration and factory-local deployment defaults. The factory stores its own management, fee recipient, and keeper values, and its address setter is gated by the factory-local management address. Newly deployed tranches are configured from those local factory slots. The separate authorizer manages protocol roles, but the verified factory path does not read authorizer roles or synchronize defaults after a role migration. This section is report-blocked for insufficient evidence, so the claim is limited to stale future deployment configuration after partial authority migration.

**Impact**:
Future tranches can be seeded with outdated manager or keeper values even after operational authority has been migrated elsewhere in the role system. The postcondition is an authority-boundary mismatch that can require manual remediation and may leave new deployments under stale operational defaults.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the issue is established by state ownership and authorization tracing rather than a runtime exploit assertion.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Unify the source of truth for deployment authority and strategy defaults. Either make the factory consult the authorizer for current roles during deployment, or add a migration procedure that updates factory-local defaults atomically with role changes and prevents stale managers from retaining exclusive update power.

### [M-06] Verification

**Severity**: Medium
**Location**: `src/TrancheFactory.sol:97-101`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869`; `src/periphery/EmergencyAdmin.sol:34-58`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the factory installs a shared emergency admin at tranche deployment, but the accepted strategy-local management address can later replace the downstream Yearn emergency admin. The shared emergency admin contract authorizes its own callers through the protocol authorizer and then forwards emergency actions to a target strategy. If the target no longer recognizes the shared contract as its local emergency admin, those forwarded calls can fail at the strategy boundary. This section is report-blocked for insufficient evidence, so it is stated as an incident-response authority gap rather than a direct custody loss.

**Impact**:
A tranche can become disconnected from the shared emergency response path after local management rewires emergency authority. The postcondition is loss of expected shared pause or emergency-withdraw capability for that tranche during an incident, increasing response time and coordination risk.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the relevant behavior is an authorization-boundary trace across deployment, local management acceptance, and emergency forwarding.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Prevent strategy-local management from silently removing the shared emergency admin, or make shared emergency tooling detect and reject unsupported targets before relying on them. Emergency authority changes should be governed, emitted, and synchronized with the protocol-level authorizer assumptions.

### [M-07] Verification

**Severity**: Medium
**Location**: `src/Hook.sol:183-190`; `src/TrancheController.sol:333-336`; `src/TrancheController.sol:428-436`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The code trace identifies a mismatch between the withdraw-cap view exposed through the tranche path and the inherited standard withdraw overload's no-loss semantics. The hook cap can use controller capacity derived from the Yearn vault's redeem capacity converted to assets, which is not the same as a guarantee that a standard asset-denominated withdrawal will complete without loss. The inherited three-argument withdraw overload uses a zero max-loss default, while the ytranche controller withdrawal path may receive fewer assets than requested from the main Yearn vault and transfer only what was received. This section is report-blocked for insufficient evidence, so the issue is framed as an integration mismatch rather than a proven user-funds loss.

**Impact**:
Routers, frontends, or integrators can observe positive withdraw capacity and then call the standard withdraw path only to hit a loss-tolerance revert when the underlying exit can deliver less than the requested assets. The postcondition is failed withdrawals and misleading ERC4626 capacity signaling under loss conditions.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the mismatch follows from inherited Yearn loss handling and local withdraw-cap code paths.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Align reported withdraw capacity with the semantics of the callable withdraw overload. Either expose capacity only when the no-loss standard withdraw can succeed, route users toward redeem or loss-tolerant withdrawal flows, or override the relevant ERC4626 view and withdrawal behavior so `maxWithdraw()` does not overstate executable no-loss withdrawals.

### [M-08] Verification

**Severity**: Medium
**Location**: `src/TrancheController.sol:280-288`; `src/TrancheController.sol:338-345`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The verified trace shows that the reserve sweep event emits the raw share amount transferred from the reserve ERC4626 vault, while nearby reserve accounting views are denominated in underlying assets. The event name and field do not indicate that the emitted amount is shares rather than assets. Reserve assets and backing assets convert reserve-vault shares to assets, so off-chain consumers may reasonably compare the sweep event to asset-denominated reserve views. This section is report-blocked for insufficient evidence, so the claim is limited to observability and accounting ambiguity, not direct custody impact.

**Impact**:
Reserve migrations, accounting dashboards, and solvency monitoring can misstate the value moved if event consumers treat the emitted amount as underlying assets when the reserve share price is not 1:1. The postcondition is off-chain reserve reporting error caused by ambiguous units.

**PoC Result**:
Verification was structural only. A local test could assert the emitted raw value, but no executable PoC was attempted because the harm is off-chain interpretation ambiguity.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Rename the event field or emit both reserve shares and corresponding asset value. Documentation and indexer schemas should clearly distinguish ERC4626 reserve shares from underlying assets wherever reserve movements are reported.

### [M-09] Verification

**Severity**: Medium
**Location**: `src/LockedTrancheStrategy.sol:156-176`; `src/LockedTrancheStrategy.sol:196-210`; `src/TrancheStrategy.sol:118-124`
**Confidence**: MEDIUM (code-trace confirmation, Static Analysis: Y, PoC: SKIPPED)

**Description**:
The trace shows that locked cooldown state changes are observable when a cooldown starts or is canceled, but not when withdrawal burns consume cooldown shares. The withdrawal hook mutates or deletes the owner's cooldown bucket after the parent post-withdraw hook, yet emits no event for partial or full consumption. The inherited tranche hook does not emit a locked-cooldown consumption signal either. This section is report-blocked for insufficient evidence, so it is framed as an event-replay and monitoring gap rather than a direct withdrawal bypass.

**Impact**:
Event-only observers cannot reconstruct the historical lifecycle of locked cooldown shares after withdrawals. The postcondition is that indexers and monitoring systems may lose whether, when, and how many cooldown shares were consumed unless they also perform storage reads at the right times.

**PoC Result**:
Verification was structural only. No executable PoC was attempted because the issue is established by the event and hook paths rather than a local state-transition exploit.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Emit a cooldown-consumption event from the withdrawal hook whenever cooldown shares are reduced or deleted. Include the owner, shares consumed, remaining shares, and relevant timestamps so event replay can reconstruct the lifecycle without relying on storage polling.
