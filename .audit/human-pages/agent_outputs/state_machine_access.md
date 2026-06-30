# State Machine And Access Control

Validated findings:

1. Core handoff state machine is broken. `Authorizer` intends pending governance/default-admin roles to claim live roles. In `grantRole`, core roles route to `_grantTwoStepRole`; that helper grants the live role to caller-supplied `account`, revokes pending from `account`, and revokes the previous live holder. It never requires `account == msg.sender`. Because the pending role is the admin for the live role, a pending holder can redirect the live role, keep their pending role, rotate again, or use inherited `revokeRole` to remove the sole live holder. PoCs `HP01` and `HP02` pass.

2. Hook rotation has stale authority. `TrancheStrategy` stores immutable `GOVERNANCE` and gates `setHook` on `msg.sender == GOVERNANCE`. Live `Authorizer` governance can move independently. PoC `HP03` passes: after handoff, new governance cannot rotate the hook and old governance can.

Other state-machine observations:

- Tranche registration is one-shot and priority insertion is bounded.
- There is no proxy initializer surface in scoped production contracts.
- `Keeper.settleAndReport` is atomic but brittle: any tranche report revert rolls back the whole helper. This is operational liveness, not a new validated exploit in this lane.
