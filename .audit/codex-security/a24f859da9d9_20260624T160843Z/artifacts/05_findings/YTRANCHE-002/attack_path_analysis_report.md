# Attack Path Analysis: YTRANCHE-002

## Title

Pending core-role holder can revoke the live core role and brick recovery

## Final Policy Decision

`report` as `medium` severity with `high` confidence.

## Attack Path

1. Pending governance or pending default-admin holder. reaches ``revokeRole` inherited by `Authorizer`.`.
2. `grantRole(PENDING_*_ROLE, pending)` -> inherited `revokeRole(liveRole, oldHolder)` -> enumerable role removal -> zero live governance or default-admin members.
3. Outcome: Governance or default-admin recovery is bricked through public APIs.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Pending governance or pending default-admin holder..
- Preconditions: A live holder nominates the attacker's account or the nominated pending key is compromised.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: A pending core-role holder is trusted enough to complete the handoff, so the issue is scoped to destructive authority during the pending phase rather than an arbitrary public takeover.
- Confidence: Static validation directly traces the inherited `revokeRole` admin check and no local override blocks it.

## Severity Calibration

The impact is high because governance or default-admin recovery can be bricked, but exploitation requires nomination or compromise of a pending core-role holder rather than any public user. Severity would rise if pending handoffs are routinely granted to lower-trust operational accounts, and would fall if the pending role is treated as fully equivalent to the live role before nomination.
