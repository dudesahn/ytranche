# H-1 Verification

Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

### Finding
Governance handoff does not migrate tranche hook authority.

### Claimed Harm
After governance is handed off through the shared `Authorizer`, an already-deployed tranche still lets the retired governance address rotate its hook, so the old key retains control over tranche deposit and withdrawal policy.

### PoC Attempt
- PoC Required: NO
- PoC Class: structural
- Attempted: NO
- PoC Not Attempted Because: STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION
- Test File: N/A
- Command: N/A

### Execution Result
- Compiled: NO (attempts: 0)
- Result: NOT_EXECUTED
- Output: The queued row is structural. The issue is proven by immutable authority wiring and role-handoff code at the cited locations; a local test would only restate that a hard-coded address passes `msg.sender == GOVERNANCE`, not assert an additional executable economic harm.

### Code Trace
1. `TrancheStrategy` stores `GOVERNANCE` as an immutable address and assigns it once in the constructor:
   - `src/TrancheStrategy.sol:46-47`: `address public immutable GOVERNANCE`.
   - `src/TrancheStrategy.sol:60-66`: constructor receives `_governance`, requires it nonzero, and stores it in `GOVERNANCE`.
2. Hook rotation in each tranche checks only that immutable address:
   - `src/TrancheStrategy.sol:76-80`: `setHook(address _newHook)` requires `msg.sender == GOVERNANCE` and then writes `hook = IHook(_newHook)`.
   - There is no call to `Authorizer.governance()`, `Authorizer.isAuthorized(...)`, or any role check in this path.
3. `TrancheFactory` also stores its deployment governance as an immutable:
   - `src/TrancheFactory.sol:23-25`: `GOVERNANCE` is immutable.
   - `src/TrancheFactory.sol:50-76`: new atomic and locked tranches are constructed with the factory's immutable `GOVERNANCE`.
4. `Authorizer` has a separate live governance role that can move:
   - `src/periphery/Authorizer.sol:52-78`: constructor grants `GOVERNANCE_ROLE` and `isAuthorized` treats the role holder as superuser.
   - `src/periphery/Authorizer.sol:93-127`: `grantRole(GOVERNANCE_ROLE, account)` performs a two-step handoff, revoking the prior live holder and making `account` the single governance holder.
5. Because deployed tranches do not reference `Authorizer`, the handoff in step 4 does not update the immutable address used in steps 1-2.

### Impact Assessment
The retired governance address can continue calling `setHook()` on deployed tranches after it no longer holds `GOVERNANCE_ROLE` in the shared `Authorizer`. Since the hook supplies `depositCap(address(this))`, `withdrawCap(address(this))`, and post-flow metering for tranche deposits and withdrawals, retaining hook rotation authority preserves practical control over tranche ingress and egress policy. This confirms the authority-boundary split described by source IDs `MG-1` and `CC-09`.

### Notes
No executable PoC was written because the finding is not about a branch whose harm can be asserted independently in a local unit test. The direct proof is the absence of any dynamic governance lookup in `TrancheStrategy.setHook()` combined with a separate mutable governance role in `Authorizer`.

**Preferred Tag**: [CODE-TRACE]
