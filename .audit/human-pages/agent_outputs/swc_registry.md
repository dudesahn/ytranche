# SWC Registry Scanner

Relevant SWC-style findings:

- SWC-105 / access control class: `Authorizer.grantRole` special-cases core-role claims but does not require the pending nominee to grant the live role to themselves. The pending holder can redirect governance/default-admin to an arbitrary account and retain the pending role. PoC tests `HP01` and `HP02` validate redirect, retained pending authority, and live-role bricking through inherited `revokeRole`.
- SWC-105 / stale authority class: `TrancheStrategy.setHook` is gated by immutable `GOVERNANCE`, while the rest of runtime governance moves through `Authorizer`. PoC `HP03` proves the new live governance cannot rotate the hook while the old constructor address still can.
- SWC-114 / transaction-order dependence: deposits between `settle()` and tranche `report()` capture pending excess assigned before the depositor joined. PoC `HP04` validates the economic transfer.
- SWC-114 / transaction-order dependence: lower-priority holders can exit before a loss waterfall is settled. PoC `HP05` validates junior exit before settlement and senior loss afterward.

Non-findings:

- No selfdestruct, delegatecall, tx.origin authorization, randomness, or signature verification in scoped production contracts.
- Solidity pragma `^0.8.18` compiled under solc `0.8.23`; arithmetic has checked overflow except explicit casts noted in static analysis.
