# Critical and High Findings

### [H-01] Verification [UNVERIFIED]

**Severity**: High

**Location**: `src/TrancheStrategy.sol:46-82`; `src/TrancheFactory.sol:50-76`; `src/periphery/Authorizer.sol:52-127`

**Description**:
Governance handoff in the shared authorizer does not migrate the authority used by already deployed tranche strategies to rotate their hook. Each tranche stores the governance address as an immutable constructor value, and `setHook()` authorizes only that fixed address. The factory passes its own immutable governance address into every new atomic or locked tranche, so existing deployments remain tied to the deployment-time key. Separately, `Authorizer` has a mutable two-step governance handoff that revokes the prior governance holder and installs a new live holder, but tranche hook rotation does not consult that live role.

```solidity
/// @notice Address allowed to rotate the Hook.
address public immutable GOVERNANCE;

constructor(address _asset, string memory _name, address _controller, address _hook, address _governance)
    BaseHealthCheck(_asset, _name)
{
    require(_controller != address(0) && _hook != address(0) && _governance != address(0), "ZERO");
    CONTROLLER = ITrancheController(_controller);
    GOVERNANCE = _governance;
    hook = IHook(_hook);
}

/// @notice Rotate to a new Hook contract. Governance only.
function setHook(address _newHook) external {
    require(msg.sender == GOVERNANCE, "!governance");
    require(_newHook != address(0), "ZERO hook");
    hook = IHook(_newHook);
}
```

```solidity
function newTrancheStrategy(address _asset, string calldata _name, address _controller, address _hook)
    external
    returns (address)
{
    ITrancheStrategy tranche =
        ITrancheStrategy(address(new TrancheStrategy(_asset, _name, _controller, _hook, GOVERNANCE)));
```

```solidity
function isAuthorized(bytes32 role, address account) public view returns (bool) {
    return hasRole(role, account) || hasRole(GOVERNANCE_ROLE, account);
}

function _grantTwoStepRole(bytes32 role, address account, bytes32 pendingRole) internal {
    require(account != address(0), "ZERO_ADDRESS");
    require(getRoleMemberCount(role) == 1, "bad core role count");

    address previous = getRoleMember(role, 0);
    require(previous != account, "already live role");

    super.grantRole(role, account);
    _revokeRole(pendingRole, account);
    _revokeRole(role, previous);
}
```

**Impact**:
After governance is handed off through `Authorizer`, the retired governance address can still call `setHook()` on deployed tranche strategies. Because the hook controls deposit caps, withdrawal caps, and post-flow accounting for tranche deposits and withdrawals, the retired key retains practical control over tranche ingress and egress policy even after it no longer holds the live governance role. This creates a persistent authority-boundary failure: operational governance appears to have moved, while a critical tranche policy control remains with the old address.

**PoC Result**:
Verification was not executed as a local test. The finding is structural and was confirmed by code trace: the vulnerable path is the immutable address comparison in tranche hook rotation combined with a separate mutable governance role in the authorizer.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Make tranche hook authority resolve through the same live governance source used by the rest of the authorization system. For example, store an `Authorizer` reference in each tranche and require `authorizer.isAuthorized(GOVERNANCE_ROLE, msg.sender)` or an equivalent dedicated hook-admin role before allowing `setHook()`. If immutable governance must remain, add an explicit, governed migration path that updates tranche hook authority during governance handoff and ensure the old address cannot retain hook rotation rights after the handoff completes.
