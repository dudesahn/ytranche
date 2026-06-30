# Validation Report: YTRANCHE-006

## Decision

`reportable`

## Summary

Normal transfers of cooled shares are blocked while cooldowns are enabled, but disabling cooldowns skips the guard without clearing per-user records. Re-enable then makes `availableWithdrawLimit` trust the stale record.

## Evidence

- The bypass remains capped by the user's current share balance and the old withdrawal window.
- Existing cooldown tests cover normal transfer blocks and stale-after-window behavior, but not disable-transfer-reenable.

## Counterevidence And Uncertainty

- Trusted management must toggle cooldowns to zero, so the issue is conditional on an operator action; it is still an untrusted-user bypass once that state occurs.

## Source Validation File

`artifacts/05_findings/validation_hook_cooldown.md`
