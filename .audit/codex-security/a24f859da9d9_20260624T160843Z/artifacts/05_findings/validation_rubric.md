# Validation Rubric

For each candidate, validation uses up to five criteria:

1. Source and preconditions: the attacker or privileged actor and setup conditions are realistic under the repository threat model.
2. Broken control: the cited guard, accounting rule, role rule, initialization step, or rate-limit boundary is absent, incomplete, stale, or mis-scoped.
3. Reachable sink: the vulnerable state transition or external call is reachable through the reviewed contracts under the stated preconditions.
4. Security impact: the path causes value movement, authority misbinding, exit denial, withdrawal-delay bypass, unrecoverable administration, or another security-relevant effect.
5. Counterevidence: nearby tests, comments, deployment scripts, trusted-role assumptions, or dependency semantics do not defeat the exact source/control/sink tuple.

Runtime validation was attempted with `forge test`, but the repo test setup fails before tests run because the local environment has no `vyper` binary for the Yearn V3 vault FFI setup. Static validation therefore uses direct code tracing plus existing tests and deploy/config evidence, with dynamic proof gaps recorded per candidate.
