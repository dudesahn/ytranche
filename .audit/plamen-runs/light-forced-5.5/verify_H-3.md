# H-3 Verification

Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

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
- Output: Structural migration/authority split. The harm is stale future deployment configuration after a partial operator migration, which is established by direct state and authorization tracing.

### Verification Notes
The claimed harm is that moving operational authority in `Authorizer` does not migrate factory-local deployment defaults, allowing stale manager/keeper values to seed future tranches.

`TrancheFactory` stores its own mutable `management`, `performanceFeeRecipient`, and `keeper` values (`src/TrancheFactory.sol:26-28`). `setAddresses()` is gated only by `require(msg.sender == management, "!management")` and updates those local slots (`src/TrancheFactory.sol:89-95`). When deploying a tranche, `_configureStrategy()` pushes the factory-local `keeper`, `EMERGENCY_ADMIN`, and `management` into the new strategy (`src/TrancheFactory.sol:97-101`).

By contrast, `Authorizer` initializes and administers protocol roles separately: it grants `MANAGEMENT_ROLE` at construction and makes management the admin for keeper and emergency roles (`src/periphery/Authorizer.sol:52-72`). There is no code in the cited factory path that reads `Authorizer`, checks `MANAGEMENT_ROLE`, or synchronizes factory defaults with Authorizer role changes.

The primary artifact `MG-2` describes the same mismatch. A management migration can be complete in `Authorizer` while the factory still accepts updates only from the old factory-local manager and continues using stale keeper/management defaults for newly deployed tranches.

**Preferred Tag**: [CODE-TRACE]
