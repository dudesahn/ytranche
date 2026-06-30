# Attack Path Analysis: YTRANCHE-007

## Title

Factory-created tranches retain Yearn default fees unless manually repaired

## Final Policy Decision

`report` as `medium` severity with `medium` confidence.

## Attack Path

1. Operator mistake or integration relying on official factory output. reaches ``newTrancheStrategy` or `newLockedTrancheStrategy`, followed by management acceptance and tranche use.`.
2. Anyone deploys factory tranche -> factory config omits fee settings -> governance/management registers and opens tranche -> report accrues profit -> TokenizedStrategy mints default fee shares to the factory.
3. Outcome: User share dilution and fee shares minted to a factory contract that may not have a recovery path.

## Facts

- In-scope status: in scope. The affected contracts are first-party ytranche runtime or directly relied-on Yearn dependencies.
- Exposure: on-chain contract entrypoints; not HTTP/network service exposure.
- Vector: remote on-chain transaction by the stated actor.
- Auth scope: Operator mistake or integration relying on official factory output..
- Preconditions: A factory-created tranche is registered/opened without manual calls to set fee recipient, zero performance fee, and zero profit unlock.
- Impact surface: tranche governance, accounting, exit liveness, cooldown policy, or strategy fee configuration.
- Counterevidence: Management can repair the settings before user deposits, so the finding is an operational setup hazard rather than a direct permissionless exploit.
- Confidence: The static initialization path is direct, but user exposure depends on operational activation and runtime profit accrual.

## Severity Calibration

The impact can be meaningful value dilution and stranded fee shares, but exposure requires governance/management to activate a factory-created tranche without applying the same zero-fee setup used in direct deployments. Severity would rise if the factory is the intended production path for user-facing tranches, and would fall if factory-created tranches are never registered or are always repaired before deposits.
