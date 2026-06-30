Title: Governance handoff leaves live tranche hook rotation under the old governor
Severity: High
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

### Impact Premise
The claimed harm is that, after protocol governance is transferred in the central `Authorizer`, the prior governor can still rotate a live tranche's hook and thereby keep control over deposit/withdraw policy for that tranche.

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
- Output: No meaningful local harm assertion exists in this shard without creating auxiliary test artifacts. Verification is by source trace of the governance handoff path versus the immutable tranche hook authority.

### Verification Trace
`Authorizer.grantRole(GOVERNANCE_ROLE, account)` finalizes governance transfer by granting the live role to `account` and revoking it from the previous holder (`src/periphery/Authorizer.sol:91-127`). That updates the authority used by contracts that consult `isAuthorized(...)`.

Each tranche, however, stores a separate immutable `GOVERNANCE` address in its constructor and gates `setHook()` with `require(msg.sender == GOVERNANCE)` (`src/TrancheStrategy.sol:60-80`). There is no setter for that field.

`TrancheFactory` passes its own immutable `GOVERNANCE` value into every new tranche deployment (`src/TrancheFactory.sol:50-85`). Existing tranches therefore keep the constructor-time governance address permanently.

Concrete trace: if `oldGov` deploys a tranche via the factory, the tranche stores `GOVERNANCE = oldGov`. If central governance is later transferred so `Authorizer.GOVERNANCE_ROLE = newGov`, `newGov` becomes the live superuser for `isAuthorized(...)` checks, but `setHook()` still accepts only `oldGov`. `oldGov` can keep calling `setHook(maliciousOrDifferentHook)`, while `newGov` cannot rotate that hook unless `oldGov` cooperates.

### Conclusion
The handoff in `Authorizer` does not propagate to the tranche-local hook authority, so the stale governor retains a live control plane over hook rotation. The issue is established by code trace, but without an executed PoC it remains CONTESTED under the shard evidence policy.

**Preferred Tag**: [CODE-TRACE]
