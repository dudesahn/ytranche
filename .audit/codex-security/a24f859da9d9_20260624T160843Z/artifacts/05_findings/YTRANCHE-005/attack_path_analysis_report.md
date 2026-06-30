# Attack Path Analysis: YTRANCHE-005

## Title

Direct main-vault withdrawals can consume the bucket used to cap all tranche exits

## Final Policy Decision

`report` as `medium` severity with `medium` confidence.

## Attack Path

1. Direct Yearn main-vault share holder. reaches `Yearn vault `withdraw` or `redeem` through the configured hook.`.
2. Direct main-vault holder withdraws -> `Hook.post_withdraw` consumes `withdrawRateLimit[address(VAULT)]` -> `VAULT.maxRedeem(controller)` falls -> `Hook.withdrawCap(tranche)` returns zero or less for all tranches.
3. Outcome: Temporary denial or throttling of tranche withdrawals until the rate-limit window rolls.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Direct Yearn main-vault share holder..
- Preconditions: Direct main-vault deposits are open or allow-listed.; `withdrawRateLimit[address(VAULT)]` is finite and can be filled.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: A finite `withdrawRateLimit[address(VAULT)]` could be intended as a global egress cap; the repo does not clearly document direct vault holders blocking tranche exits as intended policy.
- Confidence: The static source path is direct, but runtime proof is blocked locally by the missing `vyper` dependency and product policy around shared egress is ambiguous.

## Severity Calibration

The impact is a protocol-level exit-liveness denial for tranche holders, and likelihood is meaningful whenever direct main-vault deposits are open or allow-listed with a finite main-vault withdraw bucket. Severity would rise if direct deposits are expected to be broadly open with tight withdrawal windows, and would fall if operators intentionally document one shared global egress bucket and keep direct deposits closed.
