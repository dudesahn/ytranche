# Validation Report: YTRANCHE-004

## Decision

`reportable`

## Summary

After a live `Authorizer` governance handoff, existing tranches still require the old immutable governance address for hook rotation. `TrancheStrategy` does not inherit `Authorized` or query live governance.

## Evidence

- Hook policy gates tranche deposits, withdrawals, and post-flow accounting through the strategy-local hook reference.
- Factory and deployment paths pass the initial governance address into tranche constructors, so the stale authority applies to factory and script-created tranches.

## Counterevidence And Uncertainty

- The finding does not prove the old address can rotate the main Yearn vault hook or directly drain funds; impact is control of tranche-local policy and availability.

## Source Validation File

`artifacts/05_findings/validation_access_control.md`
