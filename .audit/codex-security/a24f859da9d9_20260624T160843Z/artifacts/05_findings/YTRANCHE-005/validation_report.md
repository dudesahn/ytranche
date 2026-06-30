# Validation Report: YTRANCHE-005

## Decision

`reportable`

## Summary

The same `address(VAULT)` withdraw bucket is consumed by direct main-vault withdrawals and later read through the controller deliverability path for every tranche exit.

## Evidence

- Tests and setup demonstrate direct main-vault deposits can be opened or allow-listed.
- Runtime reproduction was not completed because the Foundry setup requires a missing `vyper` binary.

## Counterevidence And Uncertainty

- A finite `withdrawRateLimit[address(VAULT)]` could be intended as a global egress cap; the repo does not clearly document direct vault holders blocking tranche exits as intended policy.

## Source Validation File

`artifacts/05_findings/validation_hook_cooldown.md`
