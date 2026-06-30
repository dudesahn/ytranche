# Attack Path Analysis: YTRANCHE-004

## Title

Old immutable governance can still rotate tranche hooks after governance handoff

## Final Policy Decision

`report` as `medium` severity with `high` confidence.

## Attack Path

1. Old governance key after handoff, or an attacker that compromises it. reaches ``TrancheStrategy.setHook`.`.
2. Initial governance deploys tranche -> `Authorizer` governance moves to a new address -> old address calls `TrancheStrategy.setHook(newHook)` -> tranche deposit/withdraw policy uses the replaced hook.
3. Outcome: Stale authority can freeze flows, bypass local caps, or install broken hook accounting on tranches.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Old governance key after handoff, or an attacker that compromises it..
- Preconditions: The protocol has completed an `Authorizer` governance handoff or wants the old key demoted.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: The finding does not prove the old address can rotate the main Yearn vault hook or directly drain funds; impact is control of tranche-local policy and availability.
- Confidence: The immutable authority check and the separate live `Authorizer` handoff path are both explicit in source.

## Severity Calibration

A stale governance key can control deposit and withdrawal policy on existing tranches, but the path depends on a governance handoff or old-key compromise and does not by itself prove direct asset theft. Severity would rise if hook rotation can be used to bypass loss controls or mint/redeem against user funds beyond caps; it would fall if old immutable governance is intentionally retained as the hook owner after handoff.
