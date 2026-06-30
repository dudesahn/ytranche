# Security Review: dudesahn/ytranche

## Scope

The scan reviewed first-party Solidity runtime code under `src/**/*.sol` excluding tests, plus `script/Deploy.s.sol`. Vendored dependencies were used as supporting evidence only where first-party code relies on their exact semantics.

- Scan mode: repository
- Target kind: git_revision
- Target ID: ytranche-a24f859da9d9
- Revision: a24f859da9d9b8ea344b65caed7daef0ed36a2e2
- Inventory strategy: custom
- Included paths: src/\*\*/\*.sol, script/Deploy.s.sol
- Excluded paths: src/test/\*\*, lib/\*\*, out/\*\*, cache/\*\*, x-ray/\*\*
- Runtime or test status: `forge test` was attempted but failed during setup because `vyper` is missing for the Yearn V3 vault FFI deployment.
- Artifacts reviewed: artifacts/01_context/threat_model.md, artifacts/02_discovery/finding_discovery_report.md, artifacts/03_coverage/repository_coverage_ledger.md, artifacts/05_findings/validation_summary.md, artifacts/05_findings/attack_path_analysis_report.md
- Scan context: The threat model was generated during scan phase 1 and persisted under the scan artifacts.

Limitations and exclusions:
- The bundled rank-input helper did not include `.sol` as source-like input, so the first-party Solidity worklist was generated deterministically by the scan coordinator.
- One reserve-vault settlement candidate is deferred because reportability depends on the concrete production reserve vault's redeemability behavior.
- Excluded src/test/\*\*: Tests were supporting evidence rather than deployed runtime.
- Excluded lib/\*\*: Vendored dependencies were reviewed only where first-party code relies on their exact runtime semantics.
- Excluded out/\*\*, cache/\*\*: Generated build/cache artifacts are not source surfaces.

### Scan Summary

| Field | Value |
| --- | --- |
| Reportable findings | 6 |
| Severity mix | medium: 6 |
| Confidence mix | high: 4, medium: 2 |
| Coverage | partial |
| Validation mode | Static source/control/sink tracing with existing tests and docs; runtime proof blocked by missing `vyper`. |

Canonical artifacts: `scan-manifest.json`, `findings.json`, and `coverage.json`. This report is a deterministic projection of those files.

## Threat Model

ytranche is a Solidity protocol that layers multiple Yearn TokenizedStrategy-style tranche strategies over one shared Yearn V3 vault. Security depends on controller tranche accounting, hook-based flow limits, locked-tranche cooldowns, reserve-vault behavior, and `Authorizer` governance/default-admin handoffs.

### Assets

- Underlying ERC20 assets held through the shared Yearn V3 vault.
- Tranche holder strategy shares and tranche NAV accounting in `TrancheController`.
- Reserve vault shares held by the controller.
- Governance, default-admin, management, keeper, and emergency roles in `Authorizer`.

### Trust Boundaries

- Registered tranche strategies to `TrancheController.onlyTranche` asset-routing and accounting calls.
- Tranche strategy flow controls to the settable hook and main Yearn vault hook semantics.
- Live `Authorizer` roles versus immutable or inherited access-control paths.
- External Yearn V3 vault and optional ERC4626 reserve vault behavior.

### Attacker Capabilities

- Untrusted users can deposit, withdraw, redeem, start cooldowns, transfer shares, fund reserves, and deploy factory tranches.
- Pending core-role holders can call public role-management entrypoints during handoff.
- A former governance address may remain available after an `Authorizer` handoff unless all local gates follow the live role.

### Security Objectives

- Only governance-registered tranches may mutate controller accounting or route shared vault assets.
- Governance and default-admin handoffs must not create stale or extra authority.
- Hook rate limits and cooldowns must preserve intended exit liveness and lockup policy.
- Factory-created tranches must be safe when activated through normal production setup.

### Assumptions

- Governance and management are trusted, but handoff, setup, and stale-authority mistakes are in scope when they expand privileges beyond the intended model.
- The reserve vault is intended to be same-asset and synchronously redeemable unless a concrete deployment proves otherwise.
- Vendored dependencies are reviewed only where first-party code relies on their exact behavior.

## Findings

| Finding | Severity | Confidence |
| --- | --- | --- |
| [Factory-created tranches retain Yearn default fees unless manually repaired](#finding-1) | medium | medium |
| [Pending core-role holder can revoke the live core role and brick recovery](#finding-2) | medium | high |
| [Direct main-vault withdrawals can consume the bucket used to cap all tranche exits](#finding-3) | medium | medium |
| [Pending core-role holder can redirect handoff to an arbitrary account](#finding-4) | medium | high |
| [Old immutable governance can still rotate tranche hooks after governance handoff](#finding-5) | medium | high |
| [Stale cooldown record can be reused after cooldown is temporarily disabled](#finding-6) | medium | high |

### Confidence Scale

| Label | Meaning |
| --- | --- |
| high | Direct evidence supports the finding with no material unresolved blocker. |
| medium | Evidence supports a plausible issue, but material runtime or reachability proof remains. |
| low | Evidence is incomplete and the item is retained only for explicit follow-up. |

<a id="finding-1"></a>

### [1] Factory-created tranches retain Yearn default fees unless manually repaired

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | The static initialization path is direct, but user exposure depends on operational activation and runtime profit accrual. |
| Category | Improper initialization / unsafe default configuration |
| CWE | CWE-665, CWE-266 |
| Affected lines | src/TrancheFactory.sol:97-100, src/TrancheFactory.sol:26-29, lib/tokenized-strategy/src/BaseStrategy.sol:131-134, lib/tokenized-strategy/src/TokenizedStrategy.sol:482-491, lib/tokenized-strategy/src/TokenizedStrategy.sol:1268-1312 |

#### Summary

`TrancheFactory` stores a `performanceFeeRecipient`, but `_configureStrategy` only sets keeper, emergency admin, and pending management. Since `BaseStrategy` initializes the Yearn TokenizedStrategy with the factory as fee recipient and TokenizedStrategy defaults to a 10 percent performance fee and 10 day profit unlock, an activated factory-created tranche can dilute users and strand fee shares at the factory unless management manually repairs the settings.

#### Root Cause

Factory-created tranches should receive the same production fee configuration as directly deployed tranches before they can be activated. `_configureStrategy` omits fee recipient, performance-fee, and profit-unlock setup, leaving inherited Yearn defaults in place.

**Factory stores fee-recipient settings** — `src/TrancheFactory.sol:26-29`

The factory stores `performanceFeeRecipient`, but this value is not applied in `_configureStrategy`.

```solidity
    address public management;
    address public performanceFeeRecipient;
    address public keeper;

```

**Factory configuration omits fee repair** — `src/TrancheFactory.sol:97-100`

`_configureStrategy` sets keeper, emergency admin, and pending management only.

```solidity
    function _configureStrategy(ITrancheStrategy _strategy) internal {
        _strategy.setKeeper(keeper);
        _strategy.setEmergencyAdmin(EMERGENCY_ADMIN);
        _strategy.setPendingManagement(management);
```

#### Validation

Factory entrypoints are permissionless, but user exposure requires governance registration and management activation. Once activated without repair, inherited Yearn defaults remain and fee shares can mint to the factory.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**Factory configuration omits fee repair** — `src/TrancheFactory.sol:97-100`

`_configureStrategy` sets keeper, emergency admin, and pending management only.

```solidity
    function _configureStrategy(ITrancheStrategy _strategy) internal {
        _strategy.setKeeper(keeper);
        _strategy.setEmergencyAdmin(EMERGENCY_ADMIN);
        _strategy.setPendingManagement(management);
```

**Factory becomes initial fee recipient** — `lib/tokenized-strategy/src/BaseStrategy.sol:131-134`

The inherited constructor initializes management, fee recipient, and keeper to `msg.sender`, which is the factory during deployment.

```solidity
    constructor(address _asset, string memory _name) {
        asset = ERC20(_asset);
        _initialize(_asset, _name, msg.sender, msg.sender, msg.sender);
    }
```

**TokenizedStrategy applies default fee settings** — `lib/tokenized-strategy/src/TokenizedStrategy.sol:482-491`

TokenizedStrategy defaults to 10 days unlock and 1000 bps performance fee.

```solidity
        // Default to a 10 day profit unlock period.
        S.profitMaxUnlockTime = 10 days;
        // Set address to receive performance fees.
        // Can't be address(0) or we will be burning fees.
        require(_performanceFeeRecipient != address(0), "ZERO ADDRESS");
        // Can't mint shares to its self because of profit locking.
        require(_performanceFeeRecipient != address(this), "self");
        S.performanceFeeRecipient = _performanceFeeRecipient;
        // Default to a 10% performance fee.
        S.performanceFee = 1_000;
```

**Reports mint fee shares to the configured recipient** — `lib/tokenized-strategy/src/TokenizedStrategy.sol:1268-1312`

When profit is reported, fee shares are minted to `performanceFeeRecipient` if performance fee is nonzero.

```solidity
        uint16 fee = S.performanceFee;
        if (fee == 0 || S.totalSupply == 0) return (0, 0, 0);

        // Asses performance fees.
        unchecked {
            // Get in `asset` for the event.
            totalFees = (profit * fee) / MAX_BPS;
        }

        // Get fee shares based on PPS that the txn will end on.
        // During live accrual or when profit unlock is 0,
        // we use the new diluted PPS. During locked-profit
        // reports we need to use the old PPS since it does not change.
        totalFeeShares = _convertToSharesFromTotals(
            totalFees,
            _totalSupply(S),
            useNewPps ? newTotalAssets - totalFees : S.lastTotalAssets,
            Math.Rounding.Down
        );

        (uint16 protocolFeeBps, address protocolFeesRecipient) = IFactory(
            FACTORY
        ).protocol_fee_config();

        uint256 protocolFeeShares;
        // Check if there is a protocol fee to charge.
        if (protocolFeeBps != 0) {
            unchecked {
                // Calculate protocol fees based on the performance Fees.
                protocolFeeShares = (totalFeeShares * protocolFeeBps) / MAX_BPS;
                // Need amount in underlying for event.
                protocolFees = (totalFees * protocolFeeBps) / MAX_BPS;
            }

            // Mint the protocol fees to the recipient.
            _mint(S, protocolFeesRecipient, protocolFeeShares);
        }

        // Mint the difference to the strategy fee recipient.
        unchecked {
            _mint(
                S,
                S.performanceFeeRecipient,
                totalFeeShares - protocolFeeShares
            );
```

Evidence:
- Direct deployment setup scripts explicitly set zero performance fee and zero profit unlock, showing the intended production configuration differs from factory defaults.
- Factory tests assert keeper, emergency admin, pending management, and registry behavior but do not assert fee recipient, performance fee, or profit unlock settings.

Counterevidence and remaining uncertainty:
- Management can repair the settings before user deposits, so the finding is an operational setup hazard rather than a direct permissionless exploit.

#### Dataflow

Anyone deploys factory tranche -\> factory config omits fee settings -\> governance/management registers and opens tranche -\> report accrues profit -\> TokenizedStrategy mints default fee shares to the factory.

- **Source:** Factory-created tranche later activated by operators.

- **Sink:** Yearn TokenizedStrategy performance-fee minting.

- **Outcome:** User share dilution and fee shares minted to a factory contract that may not have a recovery path.

**Factory configuration omits fee repair** — `src/TrancheFactory.sol:97-100`

`_configureStrategy` sets keeper, emergency admin, and pending management only.

```solidity
    function _configureStrategy(ITrancheStrategy _strategy) internal {
        _strategy.setKeeper(keeper);
        _strategy.setEmergencyAdmin(EMERGENCY_ADMIN);
        _strategy.setPendingManagement(management);
```

**TokenizedStrategy applies default fee settings** — `lib/tokenized-strategy/src/TokenizedStrategy.sol:482-491`

TokenizedStrategy defaults to 10 days unlock and 1000 bps performance fee.

```solidity
        // Default to a 10 day profit unlock period.
        S.profitMaxUnlockTime = 10 days;
        // Set address to receive performance fees.
        // Can't be address(0) or we will be burning fees.
        require(_performanceFeeRecipient != address(0), "ZERO ADDRESS");
        // Can't mint shares to its self because of profit locking.
        require(_performanceFeeRecipient != address(this), "self");
        S.performanceFeeRecipient = _performanceFeeRecipient;
        // Default to a 10% performance fee.
        S.performanceFee = 1_000;
```

**Reports mint fee shares to the configured recipient** — `lib/tokenized-strategy/src/TokenizedStrategy.sol:1268-1312`

When profit is reported, fee shares are minted to `performanceFeeRecipient` if performance fee is nonzero.

```solidity
        uint16 fee = S.performanceFee;
        if (fee == 0 || S.totalSupply == 0) return (0, 0, 0);

        // Asses performance fees.
        unchecked {
            // Get in `asset` for the event.
            totalFees = (profit * fee) / MAX_BPS;
        }

        // Get fee shares based on PPS that the txn will end on.
        // During live accrual or when profit unlock is 0,
        // we use the new diluted PPS. During locked-profit
        // reports we need to use the old PPS since it does not change.
        totalFeeShares = _convertToSharesFromTotals(
            totalFees,
            _totalSupply(S),
            useNewPps ? newTotalAssets - totalFees : S.lastTotalAssets,
            Math.Rounding.Down
        );

        (uint16 protocolFeeBps, address protocolFeesRecipient) = IFactory(
            FACTORY
        ).protocol_fee_config();

        uint256 protocolFeeShares;
        // Check if there is a protocol fee to charge.
        if (protocolFeeBps != 0) {
            unchecked {
                // Calculate protocol fees based on the performance Fees.
                protocolFeeShares = (totalFeeShares * protocolFeeBps) / MAX_BPS;
                // Need amount in underlying for event.
                protocolFees = (totalFees * protocolFeeBps) / MAX_BPS;
            }

            // Mint the protocol fees to the recipient.
            _mint(S, protocolFeesRecipient, protocolFeeShares);
        }

        // Mint the difference to the strategy fee recipient.
        unchecked {
            _mint(
                S,
                S.performanceFeeRecipient,
                totalFeeShares - protocolFeeShares
            );
```

#### Reachability

The bug is reachable only after trusted operators make a factory-created tranche part of the live protocol, but deployment and operational setup are in scope for this scan.

- **Attacker:** Operator mistake or integration relying on official factory output.

- **Entry point:** `newTrancheStrategy` or `newLockedTrancheStrategy`, followed by management acceptance and tranche use.

- **Outcome:** Unexpected default fees and delayed profit unlock for users.

Preconditions:
- A factory-created tranche is registered/opened without manual calls to set fee recipient, zero performance fee, and zero profit unlock.

#### Severity

**Medium** — The impact can be meaningful value dilution and stranded fee shares, but exposure requires governance/management to activate a factory-created tranche without applying the same zero-fee setup used in direct deployments.

Severity would rise if the factory is the intended production path for user-facing tranches, and would fall if factory-created tranches are never registered or are always repaired before deposits.

#### Remediation

Have `_configureStrategy` set the intended performance fee recipient, set performance fee to zero, and set profit max unlock time to zero, or enforce an activation check that these values match production policy.

Tests:
- Extend `TrancheFactory.t.sol` to assert the deployed tranche's `performanceFeeRecipient`, `performanceFee`, and `profitMaxUnlockTime` after factory configuration.

Preventive controls:
- Add deployment checklists or automated post-deploy assertions for every Yearn TokenizedStrategy setting that direct deployments configure manually.

<a id="finding-2"></a>

### [2] Pending core-role holder can revoke the live core role and brick recovery

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | Static validation directly traces the inherited `revokeRole` admin check and no local override blocks it. |
| Category | Access control / privilege management |
| CWE | CWE-269, CWE-284 |
| Affected lines | src/periphery/Authorizer.sol:64-67, src/periphery/Authorizer.sol:93-100, lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162, lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol:60-62 |

#### Summary

During a two-step `Authorizer` handoff, the pending governance or default-admin role is made the admin of the live core role, but inherited `revokeRole` remains callable. A pending holder can revoke the only live holder, leaving the core role with zero members and blocking the normal recovery path.

#### Root Cause

A pending core-role holder should be able to complete the handoff, not destroy the live role set. `Authorizer` makes the pending role the admin of the live role and special-cases grants, but it leaves inherited `revokeRole` available, so the pending holder can remove the only live holder.

**Pending roles administer live core roles** — `src/periphery/Authorizer.sol:64-67`

The pending governance and pending default-admin roles are configured as the admins of the live core roles.

```solidity
        _setRoleAdmin(PENDING_GOVERNANCE_ROLE, GOVERNANCE_ROLE);
        _setRoleAdmin(GOVERNANCE_ROLE, PENDING_GOVERNANCE_ROLE);
        _setRoleAdmin(PENDING_DEFAULT_ADMIN_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(DEFAULT_ADMIN_ROLE, PENDING_DEFAULT_ADMIN_ROLE);
```

**Core grants are special-cased but revokes are not** — `src/periphery/Authorizer.sol:93-100`

`Authorizer` overrides core-role grants, but does not override the inherited revoke path.

```solidity
    function grantRole(bytes32 role, address account) public override(AccessControl, IAccessControl) {
        if (role == GOVERNANCE_ROLE) {
            _grantTwoStepRole(role, account, PENDING_GOVERNANCE_ROLE);
            return;
        }
        if (role == DEFAULT_ADMIN_ROLE) {
            _grantTwoStepRole(role, account, PENDING_DEFAULT_ADMIN_ROLE);
            return;
```

**Inherited revoke checks only the role admin** — `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162`

`revokeRole` authorizes whoever has the admin role, so a pending holder passes this check for the live role.

```solidity
    function revokeRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }
```

#### Validation

A nominated pending holder can call inherited `revokeRole` against the live governance or default-admin holder. The disabled `renounceRole` path and happy-path two-step tests do not cover or block this inherited revoke path.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**Pending roles administer live core roles** — `src/periphery/Authorizer.sol:64-67`

The pending governance and pending default-admin roles are configured as the admins of the live core roles.

```solidity
        _setRoleAdmin(PENDING_GOVERNANCE_ROLE, GOVERNANCE_ROLE);
        _setRoleAdmin(GOVERNANCE_ROLE, PENDING_GOVERNANCE_ROLE);
        _setRoleAdmin(PENDING_DEFAULT_ADMIN_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(DEFAULT_ADMIN_ROLE, PENDING_DEFAULT_ADMIN_ROLE);
```

**Inherited revoke checks only the role admin** — `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162`

`revokeRole` authorizes whoever has the admin role, so a pending holder passes this check for the live role.

```solidity
    function revokeRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }
```

**Revocation removes enumerable membership** — `lib/openzeppelin-contracts/contracts/access/AccessControlEnumerable.sol:60-62`

The inherited state change really removes the only live holder from the role member set.

```solidity
    function _revokeRole(bytes32 role, address account) internal virtual override {
        super._revokeRole(role, account);
        _roleMembers[role].remove(account);
```

Evidence:
- The live core-role member count starts at one and `_grantTwoStepRole` later requires exactly one live holder, so a zero-holder state breaks public recovery.
- Existing tests cover normal pending claims and disabled renounce, but no test asserts that pending holders cannot revoke live core roles.

Counterevidence and remaining uncertainty:
- A pending core-role holder is trusted enough to complete the handoff, so the issue is scoped to destructive authority during the pending phase rather than an arbitrary public takeover.

#### Dataflow

`grantRole(PENDING_*_ROLE, pending)` -\> inherited `revokeRole(liveRole, oldHolder)` -\> enumerable role removal -\> zero live governance or default-admin members.

- **Source:** A nominated or compromised pending governance/default-admin holder.

- **Sink:** Inherited `AccessControl.revokeRole` and enumerable role removal.

- **Outcome:** Governance or default-admin recovery is bricked through public APIs.

**Pending roles administer live core roles** — `src/periphery/Authorizer.sol:64-67`

The pending governance and pending default-admin roles are configured as the admins of the live core roles.

```solidity
        _setRoleAdmin(PENDING_GOVERNANCE_ROLE, GOVERNANCE_ROLE);
        _setRoleAdmin(GOVERNANCE_ROLE, PENDING_GOVERNANCE_ROLE);
        _setRoleAdmin(PENDING_DEFAULT_ADMIN_ROLE, DEFAULT_ADMIN_ROLE);
        _setRoleAdmin(DEFAULT_ADMIN_ROLE, PENDING_DEFAULT_ADMIN_ROLE);
```

**Inherited revoke checks only the role admin** — `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:160-162`

`revokeRole` authorizes whoever has the admin role, so a pending holder passes this check for the live role.

```solidity
    function revokeRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _revokeRole(role, account);
    }
```

#### Reachability

The path is reachable during a normal core-role handoff. The attacker must control the pending holder, which is lower than arbitrary public access but is still a distinct handoff trust boundary.

- **Attacker:** Pending governance or pending default-admin holder.

- **Entry point:** `revokeRole` inherited by `Authorizer`.

- **Outcome:** Zero live core-role members and loss of normal governance or admin recovery.

Preconditions:
- A live holder nominates the attacker's account or the nominated pending key is compromised.

#### Severity

**Medium** — The impact is high because governance or default-admin recovery can be bricked, but exploitation requires nomination or compromise of a pending core-role holder rather than any public user.

Severity would rise if pending handoffs are routinely granted to lower-trust operational accounts, and would fall if the pending role is treated as fully equivalent to the live role before nomination.

#### Remediation

Override `revokeRole` for `GOVERNANCE_ROLE` and `DEFAULT_ADMIN_ROLE` so pending-role holders cannot revoke the live holder directly, or enforce the same one-live-holder invariant before and after any revoke.

Tests:
- Add an `Authorizer.t.sol` regression where the pending holder attempts to revoke the live holder and assert it reverts.

Preventive controls:
- Keep core-role handoff invariants in one override path for grant, revoke, and renounce.
- Add invariant tests that core roles never have zero or more than one live holder.

<a id="finding-3"></a>

### [3] Direct main-vault withdrawals can consume the bucket used to cap all tranche exits

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | The static source path is direct, but runtime proof is blocked locally by the missing `vyper` dependency and product policy around shared egress is ambiguous. |
| Category | Denial of service / rate-limit scope coupling |
| CWE | CWE-400, CWE-770 |
| Affected lines | src/Hook.sol:183-190, src/Hook.sol:211-219, src/Hook.sol:249-258, src/TrancheController.sol:333-336 |

#### Summary

Tranche withdrawal caps call `CONTROLLER.vaultMaxWithdraw()`, which depends on the main Yearn vault's hook-aware `maxRedeem(controller)`. Direct main-vault withdrawals consume `withdrawRateLimit[address(VAULT)]`, and that same bucket is consulted for controller deliverability, so a direct vault holder can temporarily deny all tranche exits under a finite main-vault withdraw limit.

#### Root Cause

A direct main-vault user's withdrawal budget should not unexpectedly consume the capacity used to keep tranche exits live. `withdrawCap` combines tranche-local capacity with `CONTROLLER.vaultMaxWithdraw()`, and that controller path includes the same `address(VAULT)` withdraw bucket that direct vault withdrawals consume.

**Tranche withdraw cap also depends on controller deliverability** — `src/Hook.sol:183-190`

`withdrawCap` takes the minimum of the tranche bucket and `CONTROLLER.vaultMaxWithdraw()`.

```solidity
    function withdrawCap(address _tranche) external view returns (uint256) {
        // Withdrawals are never allow-list gated — holders can always exit, so
        // there is no owner to check. Bound by the rolling rate limit and the
        // controller's main-vault deliverable so a redemption never out-runs
        // main-vault liquidity (the reserve is a settlement-time backstop, not
        // a redemption source).
        return _min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw());
    }
```

**Controller deliverability uses hook-aware vault maxRedeem** — `src/TrancheController.sol:333-336`

The controller converts `VAULT.maxRedeem(controller)` into assets for tranche exit capacity.

```solidity
    /// @notice Maximum amount the controller can currently pull out of the vault.
    function vaultMaxWithdraw() external view returns (uint256) {
        return VAULT.convertToAssets(VAULT.maxRedeem(address(this)));
    }
```

**Main-vault bucket constrains Yearn vault withdrawals** — `src/Hook.sol:211-219`

`available_withdraw_limit` includes `withdrawRateLimit[address(VAULT)]`.

```solidity
    function available_withdraw_limit(address _owner, uint256 _maxLoss, address[] calldata _strategies)
        external
        view
        returns (uint256)
    {
        return _min(
            _rateLimitAvailable(withdrawRateLimit[address(VAULT)]),
            VaultV3WithdrawLimit.maxWithdraw(VAULT, _owner, _maxLoss, _strategies)
        );
```

#### Validation

The same `address(VAULT)` withdraw bucket is consumed by direct main-vault withdrawals and later read through the controller deliverability path for every tranche exit.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**Tranche withdraw cap also depends on controller deliverability** — `src/Hook.sol:183-190`

`withdrawCap` takes the minimum of the tranche bucket and `CONTROLLER.vaultMaxWithdraw()`.

```solidity
    function withdrawCap(address _tranche) external view returns (uint256) {
        // Withdrawals are never allow-list gated — holders can always exit, so
        // there is no owner to check. Bound by the rolling rate limit and the
        // controller's main-vault deliverable so a redemption never out-runs
        // main-vault liquidity (the reserve is a settlement-time backstop, not
        // a redemption source).
        return _min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw());
    }
```

**Controller deliverability uses hook-aware vault maxRedeem** — `src/TrancheController.sol:333-336`

The controller converts `VAULT.maxRedeem(controller)` into assets for tranche exit capacity.

```solidity
    /// @notice Maximum amount the controller can currently pull out of the vault.
    function vaultMaxWithdraw() external view returns (uint256) {
        return VAULT.convertToAssets(VAULT.maxRedeem(address(this)));
    }
```

**Main-vault bucket constrains Yearn vault withdrawals** — `src/Hook.sol:211-219`

`available_withdraw_limit` includes `withdrawRateLimit[address(VAULT)]`.

```solidity
    function available_withdraw_limit(address _owner, uint256 _maxLoss, address[] calldata _strategies)
        external
        view
        returns (uint256)
    {
        return _min(
            _rateLimitAvailable(withdrawRateLimit[address(VAULT)]),
            VaultV3WithdrawLimit.maxWithdraw(VAULT, _owner, _maxLoss, _strategies)
        );
```

**Post-withdraw consumes the caller bucket** — `src/Hook.sol:249-258`

`post_withdraw` consumes `withdrawRateLimit[msg.sender]`; for Yearn vault redemptions the caller is the vault.

```solidity
    function post_withdraw(
        address, /*_sender*/
        address, /*_receiver*/
        address, /*_owner*/
        uint256 _assets,
        uint256 /*_shares*/
    )
        external
    {
        _consume(withdrawRateLimit[msg.sender], _assets);
```

Evidence:
- Tests and setup demonstrate direct main-vault deposits can be opened or allow-listed.
- Runtime reproduction was not completed because the Foundry setup requires a missing `vyper` binary.

Counterevidence and remaining uncertainty:
- A finite `withdrawRateLimit[address(VAULT)]` could be intended as a global egress cap; the repo does not clearly document direct vault holders blocking tranche exits as intended policy.

#### Dataflow

Direct main-vault holder withdraws -\> `Hook.post_withdraw` consumes `withdrawRateLimit[address(VAULT)]` -\> `VAULT.maxRedeem(controller)` falls -\> `Hook.withdrawCap(tranche)` returns zero or less for all tranches.

- **Source:** A direct main-vault share holder controls withdrawal timing and amount.

- **Sink:** Shared main-vault withdraw bucket used inside tranche exit caps.

- **Outcome:** Temporary denial or throttling of tranche withdrawals until the rate-limit window rolls.

**Tranche withdraw cap also depends on controller deliverability** — `src/Hook.sol:183-190`

`withdrawCap` takes the minimum of the tranche bucket and `CONTROLLER.vaultMaxWithdraw()`.

```solidity
    function withdrawCap(address _tranche) external view returns (uint256) {
        // Withdrawals are never allow-list gated — holders can always exit, so
        // there is no owner to check. Bound by the rolling rate limit and the
        // controller's main-vault deliverable so a redemption never out-runs
        // main-vault liquidity (the reserve is a settlement-time backstop, not
        // a redemption source).
        return _min(_rateLimitAvailable(withdrawRateLimit[_tranche]), CONTROLLER.vaultMaxWithdraw());
    }
```

**Main-vault bucket constrains Yearn vault withdrawals** — `src/Hook.sol:211-219`

`available_withdraw_limit` includes `withdrawRateLimit[address(VAULT)]`.

```solidity
    function available_withdraw_limit(address _owner, uint256 _maxLoss, address[] calldata _strategies)
        external
        view
        returns (uint256)
    {
        return _min(
            _rateLimitAvailable(withdrawRateLimit[address(VAULT)]),
            VaultV3WithdrawLimit.maxWithdraw(VAULT, _owner, _maxLoss, _strategies)
        );
```

**Post-withdraw consumes the caller bucket** — `src/Hook.sol:249-258`

`post_withdraw` consumes `withdrawRateLimit[msg.sender]`; for Yearn vault redemptions the caller is the vault.

```solidity
    function post_withdraw(
        address, /*_sender*/
        address, /*_receiver*/
        address, /*_owner*/
        uint256 _assets,
        uint256 /*_shares*/
    )
        external
    {
        _consume(withdrawRateLimit[msg.sender], _assets);
```

#### Reachability

The path is reachable when direct main-vault deposits are open or the attacker is allow-listed and the main-vault withdraw bucket is finite.

- **Attacker:** Direct Yearn main-vault share holder.

- **Entry point:** Yearn vault `withdraw` or `redeem` through the configured hook.

- **Outcome:** All tranche holders inherit the depleted shared bucket through `vaultMaxWithdraw`.

Preconditions:
- Direct main-vault deposits are open or allow-listed.
- `withdrawRateLimit[address(VAULT)]` is finite and can be filled.

#### Severity

**Medium** — The impact is a protocol-level exit-liveness denial for tranche holders, and likelihood is meaningful whenever direct main-vault deposits are open or allow-listed with a finite main-vault withdraw bucket.

Severity would rise if direct deposits are expected to be broadly open with tight withdrawal windows, and would fall if operators intentionally document one shared global egress bucket and keep direct deposits closed.

#### Remediation

Separate direct main-vault egress accounting from controller deliverability for tranche exits, or explicitly reserve a controller-only bucket so direct holders cannot consume tranche exit capacity.

Tests:
- In a Vyper-enabled environment, fill `withdrawRateLimit[address(VAULT)]` through a direct vault withdrawal and assert tranche `maxWithdraw` is not unexpectedly zeroed.

Preventive controls:
- Document whether main-vault direct users intentionally share egress with tranches.
- Keep direct deposits closed when finite shared withdraw buckets are configured.

<a id="finding-4"></a>

### [4] Pending core-role holder can redirect handoff to an arbitrary account

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The source trace shows no binding between the pending caller and the grantee, and the pending clear targets the grantee rather than the caller. |
| Category | Access control / role handoff bypass |
| CWE | CWE-269, CWE-284 |
| Affected lines | src/periphery/Authorizer.sol:114-123, src/periphery/Authorizer.sol:93-100, lib/openzeppelin-contracts/contracts/access/AccessControl.sol:145-146 |

#### Summary

`_grantTwoStepRole` lets the pending caller grant the live governance or default-admin role to any `account`. It never requires `account == msg.sender`, and then clears the pending role from `account` instead of from the caller, allowing the pending holder to install a third party and retain latent replacement authority.

#### Root Cause

A two-step core-role claim should promote the nominated pending account and then clear that pending account. `_grantTwoStepRole` authorizes the caller through OpenZeppelin's admin check, but grants the live role to an arbitrary `account` argument and clears pending from that grantee instead of from `msg.sender`.

**Core grant entrypoint accepts arbitrary account** — `src/periphery/Authorizer.sol:93-100`

`grantRole` forwards the caller-supplied grantee into `_grantTwoStepRole`.

```solidity
    function grantRole(bytes32 role, address account) public override(AccessControl, IAccessControl) {
        if (role == GOVERNANCE_ROLE) {
            _grantTwoStepRole(role, account, PENDING_GOVERNANCE_ROLE);
            return;
        }
        if (role == DEFAULT_ADMIN_ROLE) {
            _grantTwoStepRole(role, account, PENDING_DEFAULT_ADMIN_ROLE);
            return;
```

**Two-step grant is not bound to the pending caller** — `src/periphery/Authorizer.sol:114-123`

`_grantTwoStepRole` never requires `account == msg.sender` and revokes the pending role from `account` rather than from the caller.

```solidity
    function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
        require(account != address(0), "ZERO_ADDRESS");
        require(getRoleMemberCount(role) == 1, "bad core role count");

        address previous = getRoleMember(role, 0);
        require(previous != account, "already live role");

        super.grantRole(role, account);
        _revokeRole(pendingRole, account);
        _revokeRole(role, previous);
```

#### Validation

A pending holder can call `grantRole(GOVERNANCE_ROLE, thirdParty)` or `grantRole(DEFAULT_ADMIN_ROLE, thirdParty)`. The inherited admin check authorizes the caller, and the local code never verifies the grantee is the pending caller.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**Two-step grant is not bound to the pending caller** — `src/periphery/Authorizer.sol:114-123`

`_grantTwoStepRole` never requires `account == msg.sender` and revokes the pending role from `account` rather than from the caller.

```solidity
    function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
        require(account != address(0), "ZERO_ADDRESS");
        require(getRoleMemberCount(role) == 1, "bad core role count");

        address previous = getRoleMember(role, 0);
        require(previous != account, "already live role");

        super.grantRole(role, account);
        _revokeRole(pendingRole, account);
        _revokeRole(role, previous);
```

**OpenZeppelin checks caller admin only** — `lib/openzeppelin-contracts/contracts/access/AccessControl.sol:145-146`

The inherited grant checks the caller's admin role and does not require the grantee to hold the pending role.

```solidity
    function grantRole(bytes32 role, address account) public virtual override onlyRole(getRoleAdmin(role)) {
        _grantRole(role, account);
```

Evidence:
- Normal self-claim tests only prove the happy path clears pending when the grantee is the caller.
- The single pending-holder invariant limits the number of pending holders, but not the account that the pending holder can promote.

Counterevidence and remaining uncertainty:
- The pending holder is already trusted to become the live holder if the current holder does not cancel, so impact is the redirect and retained latent authority rather than a fully public takeover.

#### Dataflow

Pending role nomination -\> pending caller invokes live-role `grantRole` with third-party grantee -\> inherited grant succeeds -\> old live holder is revoked while pending remains on the caller.

- **Source:** A pending governance/default-admin holder controls the `account` argument.

- **Sink:** `_grantTwoStepRole` grants the live core role and revokes pending from the wrong account.

- **Outcome:** An unapproved third party becomes live governance/default admin, while the pending caller can retain replacement power.

**Core grant entrypoint accepts arbitrary account** — `src/periphery/Authorizer.sol:93-100`

`grantRole` forwards the caller-supplied grantee into `_grantTwoStepRole`.

```solidity
    function grantRole(bytes32 role, address account) public override(AccessControl, IAccessControl) {
        if (role == GOVERNANCE_ROLE) {
            _grantTwoStepRole(role, account, PENDING_GOVERNANCE_ROLE);
            return;
        }
        if (role == DEFAULT_ADMIN_ROLE) {
            _grantTwoStepRole(role, account, PENDING_DEFAULT_ADMIN_ROLE);
            return;
```

**Two-step grant is not bound to the pending caller** — `src/periphery/Authorizer.sol:114-123`

`_grantTwoStepRole` never requires `account == msg.sender` and revokes the pending role from `account` rather than from the caller.

```solidity
    function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
        require(account != address(0), "ZERO_ADDRESS");
        require(getRoleMemberCount(role) == 1, "bad core role count");

        address previous = getRoleMember(role, 0);
        require(previous != account, "already live role");

        super.grantRole(role, account);
        _revokeRole(pendingRole, account);
        _revokeRole(role, previous);
```

#### Reachability

The entrypoint is public `grantRole` during a normal two-step handoff. Only the nominated pending holder can exercise it because that holder has the required role admin.

- **Attacker:** Pending governance or pending default-admin holder.

- **Entry point:** `grantRole(GOVERNANCE_ROLE, account)` or `grantRole(DEFAULT_ADMIN_ROLE, account)`.

- **Outcome:** Unauthorized successor installation and retained pending authority.

Preconditions:
- A live holder nominates the attacker's account as pending for a core role.

#### Severity

**Medium** — The bug crosses the intended handoff boundary and can install an unapproved live governance/default-admin holder, but the attacker must already be the nominated pending holder.

Severity would rise if pending roles are delegated to automations or multisigs with weaker controls than live governance, and would fall if protocol policy treats a pending holder as free to choose any successor.

#### Remediation

Require `account == msg.sender` for core-role acceptance, require the grantee to hold the matching pending role, and clear the pending role from `msg.sender` after a successful handoff.

Tests:
- Add a test where a pending holder attempts to claim the live role for a third party and assert it reverts or clears the caller's pending role.

Preventive controls:
- Assert postconditions that the new live holder is the former pending holder and that no pending holder remains after handoff.

<a id="finding-5"></a>

### [5] Old immutable governance can still rotate tranche hooks after governance handoff

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The immutable authority check and the separate live `Authorizer` handoff path are both explicit in source. |
| Category | Stale authority / access control drift |
| CWE | CWE-269, CWE-284 |
| Affected lines | src/TrancheStrategy.sol:77-80, src/TrancheStrategy.sol:46-66, src/periphery/Authorizer.sol:93-123, script/Deploy.s.sol:47-51 |

#### Summary

`TrancheStrategy` stores an immutable `GOVERNANCE` address and uses it for `setHook`, while the rest of the protocol follows the live `Authorizer` governance role. After an `Authorizer` governance handoff, the old governance address is demoted for `isAuthorized` contracts but can still replace each tranche's policy hook.

#### Root Cause

Tranche hook rotation should follow the same current governance authority as the rest of the protocol. `TrancheStrategy` instead pins constructor-time `GOVERNANCE` in an immutable field, so `Authorizer` governance handoffs do not update the hook owner for existing tranches.

**Tranche stores immutable governance** — `src/TrancheStrategy.sol:46-66`

The strategy stores a constructor-supplied immutable governance address separate from `Authorizer`.

```solidity
    /// @notice Address allowed to rotate the Hook.
    address public immutable GOVERNANCE;

    /*//////////////////////////////////////////////////////////////
                               STORAGE
    //////////////////////////////////////////////////////////////*/

    /// @notice Settable Hook contract — security / policy gate.
    IHook public hook;

    /*//////////////////////////////////////////////////////////////
                             CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(address _asset, string memory _name, address _controller, address _hook, address _governance)
        BaseHealthCheck(_asset, _name)
    {
        require(_controller != address(0) && _hook != address(0) && _governance != address(0), "ZERO");
        CONTROLLER = ITrancheController(_controller);
        GOVERNANCE = _governance;
        hook = IHook(_hook);
```

**Hook rotation checks the immutable address** — `src/TrancheStrategy.sol:77-80`

`setHook` authorizes only the immutable `GOVERNANCE` address.

```solidity
    function setHook(address _newHook) external {
        require(msg.sender == GOVERNANCE, "!governance");
        require(_newHook != address(0), "ZERO hook");
        hook = IHook(_newHook);
```

#### Validation

After a live `Authorizer` governance handoff, existing tranches still require the old immutable governance address for hook rotation. `TrancheStrategy` does not inherit `Authorized` or query live governance.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**Hook rotation checks the immutable address** — `src/TrancheStrategy.sol:77-80`

`setHook` authorizes only the immutable `GOVERNANCE` address.

```solidity
    function setHook(address _newHook) external {
        require(msg.sender == GOVERNANCE, "!governance");
        require(_newHook != address(0), "ZERO hook");
        hook = IHook(_newHook);
```

**Authorizer handoff updates live core roles only** — `src/periphery/Authorizer.sol:93-123`

The `Authorizer` two-step flow updates live governance/default-admin membership for `isAuthorized` contracts, not immutable strategy fields.

```solidity
    function grantRole(bytes32 role, address account) public override(AccessControl, IAccessControl) {
        if (role == GOVERNANCE_ROLE) {
            _grantTwoStepRole(role, account, PENDING_GOVERNANCE_ROLE);
            return;
        }
        if (role == DEFAULT_ADMIN_ROLE) {
            _grantTwoStepRole(role, account, PENDING_DEFAULT_ADMIN_ROLE);
            return;
        }

        // Pending roles are single-holder.
        if (role == PENDING_GOVERNANCE_ROLE || role == PENDING_DEFAULT_ADMIN_ROLE) {
            require(getRoleMemberCount(role) == 0, "pending role set");
        }

        super.grantRole(role, account);
    }

    /// @dev Claim a single-holder role through its pending role. The pending
    ///      role is the admin for `role`, so `super.grantRole` still enforces
    ///      that only the nominated account can complete the handoff.
    function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
        require(account != address(0), "ZERO_ADDRESS");
        require(getRoleMemberCount(role) == 1, "bad core role count");

        address previous = getRoleMember(role, 0);
        require(previous != account, "already live role");

        super.grantRole(role, account);
        _revokeRole(pendingRole, account);
        _revokeRole(role, previous);
```

**Deployment passes the initial governance address to tranches** — `script/Deploy.s.sol:47-51`

The deployment script binds tranches to the initial governance address at construction.

```solidity
        TrancheStrategy aTranche = new TrancheStrategy(asset, "Tranche A", address(controller), address(hook), gov);
        LockedTrancheStrategy bTranche =
            new LockedTrancheStrategy(asset, "Tranche B", address(controller), address(hook), gov, 14 days, 7 days);
        LockedTrancheStrategy eTranche =
            new LockedTrancheStrategy(asset, "Tranche E", address(controller), address(hook), gov, 14 days, 7 days);
```

Evidence:
- Hook policy gates tranche deposits, withdrawals, and post-flow accounting through the strategy-local hook reference.
- Factory and deployment paths pass the initial governance address into tranche constructors, so the stale authority applies to factory and script-created tranches.

Counterevidence and remaining uncertainty:
- The finding does not prove the old address can rotate the main Yearn vault hook or directly drain funds; impact is control of tranche-local policy and availability.

#### Dataflow

Initial governance deploys tranche -\> `Authorizer` governance moves to a new address -\> old address calls `TrancheStrategy.setHook(newHook)` -\> tranche deposit/withdraw policy uses the replaced hook.

- **Source:** Former governance address or compromised old governance key.

- **Sink:** Strategy-local hook reference used by deposit and withdrawal limits.

- **Outcome:** Stale authority can freeze flows, bypass local caps, or install broken hook accounting on tranches.

**Hook rotation checks the immutable address** — `src/TrancheStrategy.sol:77-80`

`setHook` authorizes only the immutable `GOVERNANCE` address.

```solidity
    function setHook(address _newHook) external {
        require(msg.sender == GOVERNANCE, "!governance");
        require(_newHook != address(0), "ZERO hook");
        hook = IHook(_newHook);
```

**Authorizer handoff updates live core roles only** — `src/periphery/Authorizer.sol:93-123`

The `Authorizer` two-step flow updates live governance/default-admin membership for `isAuthorized` contracts, not immutable strategy fields.

```solidity
    function grantRole(bytes32 role, address account) public override(AccessControl, IAccessControl) {
        if (role == GOVERNANCE_ROLE) {
            _grantTwoStepRole(role, account, PENDING_GOVERNANCE_ROLE);
            return;
        }
        if (role == DEFAULT_ADMIN_ROLE) {
            _grantTwoStepRole(role, account, PENDING_DEFAULT_ADMIN_ROLE);
            return;
        }

        // Pending roles are single-holder.
        if (role == PENDING_GOVERNANCE_ROLE || role == PENDING_DEFAULT_ADMIN_ROLE) {
            require(getRoleMemberCount(role) == 0, "pending role set");
        }

        super.grantRole(role, account);
    }

    /// @dev Claim a single-holder role through its pending role. The pending
    ///      role is the admin for `role`, so `super.grantRole` still enforces
    ///      that only the nominated account can complete the handoff.
    function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
        require(account != address(0), "ZERO_ADDRESS");
        require(getRoleMemberCount(role) == 1, "bad core role count");

        address previous = getRoleMember(role, 0);
        require(previous != account, "already live role");

        super.grantRole(role, account);
        _revokeRole(pendingRole, account);
        _revokeRole(role, previous);
```

#### Reachability

The entrypoint remains externally callable by the old immutable governance address for every affected tranche after governance handoff.

- **Attacker:** Old governance key after handoff, or an attacker that compromises it.

- **Entry point:** `TrancheStrategy.setHook`.

- **Outcome:** Unauthorized hook rotation despite demotion in live `Authorizer` governance.

Preconditions:
- The protocol has completed an `Authorizer` governance handoff or wants the old key demoted.

#### Severity

**Medium** — A stale governance key can control deposit and withdrawal policy on existing tranches, but the path depends on a governance handoff or old-key compromise and does not by itself prove direct asset theft.

Severity would rise if hook rotation can be used to bypass loss controls or mint/redeem against user funds beyond caps; it would fall if old immutable governance is intentionally retained as the hook owner after handoff.

#### Remediation

Route hook rotation through `Authorizer` live governance or add a handoff-aware governance reference to tranches. Existing deployments need a migration or a governance-controlled hook-owner update path.

Tests:
- Transfer `Authorizer` governance to a new address, assert the old address cannot call `setHook`, and assert the new governance address can.

Preventive controls:
- Avoid immutable operational authorities when the rest of the protocol supports role handoff.
- Add drift tests for every privileged path after governance/default-admin transfer.

<a id="finding-6"></a>

### [6] Stale cooldown record can be reused after cooldown is temporarily disabled

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The state-machine trace is explicit: disabling cooldowns skips the transfer guard, and re-enabled withdrawals trust the stale record. |
| Category | State machine bypass / stale authorization |
| CWE | CWE-693, CWE-672 |
| Affected lines | src/LockedTrancheStrategy.sol:214-231, src/LockedTrancheStrategy.sol:107-111, src/LockedTrancheStrategy.sol:130-145, src/LockedTrancheStrategy.sol:156-169 |

#### Summary

When management sets `cooldownDuration` to zero, `_preTransferHook` returns before enforcing or cleaning cooldown state. A holder can start a cooldown, transfer shares while cooldowns are disabled, later reacquire shares before the old window expires, and use the stale record to withdraw without a fresh cooldown.

#### Root Cause

Cooldown withdrawal capacity should remain bound to shares that stayed locked for the cooldown window, or be invalidated when that binding is broken. Disabling cooldowns makes `_preTransferHook` skip enforcement without clearing records, then re-enabled withdrawals trust the stale `cooldowns[owner]` bucket.

**Management can disable cooldowns without clearing records** — `src/LockedTrancheStrategy.sol:107-111`

`setCooldownDuration` assigns the new duration but does not invalidate existing cooldown records.

```solidity
    function setCooldownDuration(uint256 _newCooldownDuration) external onlyManagement {
        require(_newCooldownDuration <= MAX_COOLDOWN_DURATION, "cooldown too long");
        cooldownDuration = _newCooldownDuration;

        emit CooldownDurationUpdated(_newCooldownDuration);
```

**Disabled cooldown skips transfer enforcement** — `src/LockedTrancheStrategy.sol:214-231`

`_preTransferHook` returns early while disabled and cannot clean stale state.

```solidity
    function _preTransferHook(address _from, address _to, uint256 _amount) internal view override {
        if (_from == address(0) || _to == address(0)) {
            return;
        }

        if (cooldownDuration == 0 || TokenizedStrategy.isShutdown()) {
            return;
        }

        UserCooldown memory cooldown = cooldowns[_from];
        if (cooldown.shares == 0) {
            return;
        }

        uint256 userBalance = TokenizedStrategy.balanceOf(_from);
        uint256 nonCooldownShares = userBalance > cooldown.shares ? userBalance - cooldown.shares : 0;

        require(_amount <= nonCooldownShares, "Cannot transfer shares in cooldown");
```

#### Validation

Normal transfers of cooled shares are blocked while cooldowns are enabled, but disabling cooldowns skips the guard without clearing per-user records. Re-enable then makes `availableWithdrawLimit` trust the stale record.

Validation method: static source trace plus existing test and documentation review; runtime Foundry validation was blocked by missing `vyper` for Yearn V3 FFI setup

**User records cooled shares** — `src/LockedTrancheStrategy.sol:156-169`

`startCooldown` stores share count and withdrawal window for the caller.

```solidity
    function startCooldown(uint256 _shares) external {
        require(_shares > 0, "Invalid shares");
        require(cooldownDuration > 0, "no cooldown");

        uint256 bal = TokenizedStrategy.balanceOf(msg.sender);
        require(_shares <= bal, "Insufficient balance for cooldown");

        uint256 cooldownEnd = block.timestamp + cooldownDuration;
        uint256 windowEnd = cooldownEnd + withdrawalWindow;

        cooldowns[msg.sender] =
            UserCooldown({cooldownEnd: uint64(cooldownEnd), windowEnd: uint64(windowEnd), shares: uint128(_shares)});

        emit CooldownStarted(msg.sender, _shares, cooldownEnd, windowEnd);
```

**Disabled cooldown skips transfer enforcement** — `src/LockedTrancheStrategy.sol:214-231`

`_preTransferHook` returns early while disabled and cannot clean stale state.

```solidity
    function _preTransferHook(address _from, address _to, uint256 _amount) internal view override {
        if (_from == address(0) || _to == address(0)) {
            return;
        }

        if (cooldownDuration == 0 || TokenizedStrategy.isShutdown()) {
            return;
        }

        UserCooldown memory cooldown = cooldowns[_from];
        if (cooldown.shares == 0) {
            return;
        }

        uint256 userBalance = TokenizedStrategy.balanceOf(_from);
        uint256 nonCooldownShares = userBalance > cooldown.shares ? userBalance - cooldown.shares : 0;

        require(_amount <= nonCooldownShares, "Cannot transfer shares in cooldown");
```

**Withdraw limit trusts the stored cooldown record** — `src/LockedTrancheStrategy.sol:130-145`

After re-enable, `availableWithdrawLimit` reads the old share bucket and window.

```solidity
    function availableWithdrawLimit(address _owner) public view override returns (uint256) {
        uint256 baseLimit = hook.withdrawCap(address(this));

        if (cooldownDuration == 0 || TokenizedStrategy.isShutdown()) {
            return baseLimit;
        }

        UserCooldown memory cooldown = cooldowns[_owner];
        if (cooldown.shares == 0) return 0;

        if (block.timestamp < cooldown.cooldownEnd) return 0;

        if (block.timestamp > cooldown.windowEnd) return 0;

        uint256 cooldownAssets = TokenizedStrategy.convertToAssets(cooldown.shares);
        return baseLimit < cooldownAssets ? baseLimit : cooldownAssets;
```

Evidence:
- The bypass remains capped by the user's current share balance and the old withdrawal window.
- Existing cooldown tests cover normal transfer blocks and stale-after-window behavior, but not disable-transfer-reenable.

Counterevidence and remaining uncertainty:
- Trusted management must toggle cooldowns to zero, so the issue is conditional on an operator action; it is still an untrusted-user bypass once that state occurs.

#### Dataflow

User starts cooldown -\> management disables cooldown -\> user transfers shares away without cleanup -\> management re-enables -\> user holds or reacquires shares -\> old cooldown authorizes withdrawal.

- **Source:** A locked-tranche shareholder controls cooldown start, transfers, and later withdrawal timing.

- **Sink:** `availableWithdrawLimit` authorizes assets from a stale `cooldowns[owner].shares` bucket.

- **Outcome:** Withdrawal delay is bypassed for current or reacquired shares during the old valid window.

**User records cooled shares** — `src/LockedTrancheStrategy.sol:156-169`

`startCooldown` stores share count and withdrawal window for the caller.

```solidity
    function startCooldown(uint256 _shares) external {
        require(_shares > 0, "Invalid shares");
        require(cooldownDuration > 0, "no cooldown");

        uint256 bal = TokenizedStrategy.balanceOf(msg.sender);
        require(_shares <= bal, "Insufficient balance for cooldown");

        uint256 cooldownEnd = block.timestamp + cooldownDuration;
        uint256 windowEnd = cooldownEnd + withdrawalWindow;

        cooldowns[msg.sender] =
            UserCooldown({cooldownEnd: uint64(cooldownEnd), windowEnd: uint64(windowEnd), shares: uint128(_shares)});

        emit CooldownStarted(msg.sender, _shares, cooldownEnd, windowEnd);
```

**Disabled cooldown skips transfer enforcement** — `src/LockedTrancheStrategy.sol:214-231`

`_preTransferHook` returns early while disabled and cannot clean stale state.

```solidity
    function _preTransferHook(address _from, address _to, uint256 _amount) internal view override {
        if (_from == address(0) || _to == address(0)) {
            return;
        }

        if (cooldownDuration == 0 || TokenizedStrategy.isShutdown()) {
            return;
        }

        UserCooldown memory cooldown = cooldowns[_from];
        if (cooldown.shares == 0) {
            return;
        }

        uint256 userBalance = TokenizedStrategy.balanceOf(_from);
        uint256 nonCooldownShares = userBalance > cooldown.shares ? userBalance - cooldown.shares : 0;

        require(_amount <= nonCooldownShares, "Cannot transfer shares in cooldown");
```

**Withdraw limit trusts the stored cooldown record** — `src/LockedTrancheStrategy.sol:130-145`

After re-enable, `availableWithdrawLimit` reads the old share bucket and window.

```solidity
    function availableWithdrawLimit(address _owner) public view override returns (uint256) {
        uint256 baseLimit = hook.withdrawCap(address(this));

        if (cooldownDuration == 0 || TokenizedStrategy.isShutdown()) {
            return baseLimit;
        }

        UserCooldown memory cooldown = cooldowns[_owner];
        if (cooldown.shares == 0) return 0;

        if (block.timestamp < cooldown.cooldownEnd) return 0;

        if (block.timestamp > cooldown.windowEnd) return 0;

        uint256 cooldownAssets = TokenizedStrategy.convertToAssets(cooldown.shares);
        return baseLimit < cooldownAssets ? baseLimit : cooldownAssets;
```

#### Reachability

The attack is reachable for any shareholder during a management disable period if cooldowns are re-enabled before the old window expires.

- **Attacker:** Locked-tranche shareholder.

- **Entry point:** `startCooldown`, ERC20 transfer hooks, and later `redeem` or `withdraw`.

- **Outcome:** Stale cooldown capacity applies to shares that were not continuously locked in the account.

Preconditions:
- Management sets `cooldownDuration` to zero and later re-enables it before the attacker's old window expires.
- The attacker currently holds or reacquires shares.

#### Severity

**Medium** — The finding bypasses the locked tranche withdrawal-delay policy, but it is time-bounded and requires a management toggle to zero plus current or reacquired shares.

Severity would rise if cooldowns are expected to be toggled during stressed exits or if locked-tranche delay is a primary risk control; it would fall if old cooldown windows are intentionally honored after any disable period.

#### Remediation

Invalidate cooldown records when cooldowns are disabled, or clear/decrement sender cooldown state during transfers made while cooldowns are disabled.

Tests:
- Add a regression for start cooldown, disable, transfer out, re-enable, reacquire, and assert withdrawal remains blocked without a new cooldown.

Preventive controls:
- Add state-machine invariants that cooled capacity cannot outlive the shares it was started for across management toggles.

## Reviewed Surfaces

| Surface | Risk Area | Outcome | Notes |
| --- | --- | --- | --- |
| Registered tranche to controller | Authz/accounting bypass | No issue found | Controller asset routing is gated by governance-registered `onlyTranche`; malicious governance registration is trusted-admin scope. Evidence: artifacts/03_coverage/repository_coverage_ledger.md |
| Keeper settlement and reserve loss handling | Waterfall accounting | Needs follow-up | `YTRANCHE-001` was rejected as intended retained-excess resurfacing; `YTRANCHE-008` remains deployment-dependent reserve follow-up. Evidence: artifacts/05_findings/YTRANCHE-001/validation_report.md, artifacts/05_findings/YTRANCHE-008/validation_report.md |
| External Yearn V3 vault boundary | Vault withdraw/deposit compatibility | No issue found | Local withdraw-limit mirroring matched inspected Yearn queue/loss semantics; residual risk is external compatibility. Evidence: artifacts/03_coverage/repository_coverage_ledger.md |
| Hook policy | Deposit/withdraw caps and rate buckets | Reported | `YTRANCHE-004` and `YTRANCHE-005` became final findings. Evidence: artifacts/05_findings/YTRANCHE-004/attack_path_analysis_report.md, artifacts/05_findings/YTRANCHE-005/attack_path_analysis_report.md |
| Locked tranche cooldowns | Withdrawal-delay state machine | Reported | `YTRANCHE-006` became a final finding. Evidence: artifacts/05_findings/YTRANCHE-006/attack_path_analysis_report.md |
| Authorizer roles | Governance/default-admin handoff | Reported | `YTRANCHE-002`, `YTRANCHE-003`, and `YTRANCHE-004` became final findings. Evidence: artifacts/05_findings/YTRANCHE-002/attack_path_analysis_report.md, artifacts/05_findings/YTRANCHE-003/attack_path_analysis_report.md, artifacts/05_findings/YTRANCHE-004/attack_path_analysis_report.md |
| Emergency operations | Privileged action abuse | No issue found | Emergency entrypoints are role-gated locally and require external Yearn permissions for effect. Evidence: artifacts/03_coverage/repository_coverage_ledger.md |
| Permissionless factory and deployment | Initialization and canonicality | Reported | `YTRANCHE-007` became a final finding; registry-only canonicality was rejected by governance-gated controller registration. Evidence: artifacts/05_findings/YTRANCHE-007/attack_path_analysis_report.md |
| Reserve ERC4626 boundary | Reserve funding/draw/sweep | Needs follow-up | `YTRANCHE-008` remains follow-up until a supported reserve can be shown positive-valued but under-redeemable. Evidence: artifacts/05_findings/YTRANCHE-008/attack_path_analysis_report.md |
| Classic web/runtime families | RCE, injection, SSRF, path traversal, parser, and database classes | Not applicable | The first-party runtime is Solidity with no off-chain file, process, network, database, XML, template, or archive sink. Evidence: artifacts/03_coverage/repository_coverage_ledger.md |

## Open Questions And Follow Up

- Which concrete reserve vault classes are intended for production deployments, and can any become temporarily under-redeemable while still positive-valued?
  - Follow-up prompt: At commit a24f859da9d9b8ea344b65caed7daef0ed36a2e2, verify each intended ytranche reserve vault against `src/TrancheController.sol` settlement by checking `convertToAssets(balanceOf(controller))`, `maxRedeem(controller)`, and redeem behavior during pause/liquidity-limit states.
- Can runtime proofs be rerun in an environment with `vyper` available for the Yearn V3 vault FFI setup?
  - Follow-up prompt: Install the repository's required Vyper binary and rerun focused Foundry regressions for the six final findings plus the deferred reserve candidate.
- Determine whether the intended `RESERVE_VAULT` can report positive `convertToAssets` while `maxRedeem(controller)` is below the shares needed for current settlement loss.
  - Follow-up prompt: Review deferred unit YTRANCHE-008 and close its stated proof gap. Paths: src/TrancheController.sol, src/interfaces/IReserveVault.sol. Surfaces: rw-002, rw-009.
