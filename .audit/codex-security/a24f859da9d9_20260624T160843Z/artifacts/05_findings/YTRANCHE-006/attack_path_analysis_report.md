# Attack Path Analysis: YTRANCHE-006

## Title

Stale cooldown record can be reused after cooldown is temporarily disabled

## Final Policy Decision

`report` as `medium` severity with `high` confidence.

## Attack Path

1. Locked-tranche shareholder. reaches ``startCooldown`, ERC20 transfer hooks, and later `redeem` or `withdraw`.`.
2. User starts cooldown -> management disables cooldown -> user transfers shares away without cleanup -> management re-enables -> user holds or reacquires shares -> old cooldown authorizes withdrawal.
3. Outcome: Withdrawal delay is bypassed for current or reacquired shares during the old valid window.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Locked-tranche shareholder..
- Preconditions: Management sets `cooldownDuration` to zero and later re-enables it before the attacker's old window expires.; The attacker currently holds or reacquires shares.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: Trusted management must toggle cooldowns to zero, so the issue is conditional on an operator action; it is still an untrusted-user bypass once that state occurs.
- Confidence: The state-machine trace is explicit: disabling cooldowns skips the transfer guard, and re-enabled withdrawals trust the stale record.

## Severity Calibration

The finding bypasses the locked tranche withdrawal-delay policy, but it is time-bounded and requires a management toggle to zero plus current or reacquired shares. Severity would rise if cooldowns are expected to be toggled during stressed exits or if locked-tranche delay is a primary risk control; it would fall if old cooldown windows are intentionally honored after any disable period.
