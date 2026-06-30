# Attack Path Analysis: YTRANCHE-003

## Title

Pending core-role holder can redirect handoff to an arbitrary account

## Final Policy Decision

`report` as `medium` severity with `high` confidence.

## Attack Path

1. Pending governance or pending default-admin holder. reaches ``grantRole(GOVERNANCE_ROLE, account)` or `grantRole(DEFAULT_ADMIN_ROLE, account)`.`.
2. Pending role nomination -> pending caller invokes live-role `grantRole` with third-party grantee -> inherited grant succeeds -> old live holder is revoked while pending remains on the caller.
3. Outcome: An unapproved third party becomes live governance/default admin, while the pending caller can retain replacement power.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Pending governance or pending default-admin holder..
- Preconditions: A live holder nominates the attacker's account as pending for a core role.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: The pending holder is already trusted to become the live holder if the current holder does not cancel, so impact is the redirect and retained latent authority rather than a fully public takeover.
- Confidence: The source trace shows no binding between the pending caller and the grantee, and the pending clear targets the grantee rather than the caller.

## Severity Calibration

The bug crosses the intended handoff boundary and can install an unapproved live governance/default-admin holder, but the attacker must already be the nominated pending holder. Severity would rise if pending roles are delegated to automations or multisigs with weaker controls than live governance, and would fall if protocol policy treats a pending holder as free to choose any successor.
