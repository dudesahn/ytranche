# Validation Report: YTRANCHE-007

## Decision

`reportable`

## Summary

Factory entrypoints are permissionless, but user exposure requires governance registration and management activation. Once activated without repair, inherited Yearn defaults remain and fee shares can mint to the factory.

## Evidence

- Direct deployment setup scripts explicitly set zero performance fee and zero profit unlock, showing the intended production configuration differs from factory defaults.
- Factory tests assert keeper, emergency admin, pending management, and registry behavior but do not assert fee recipient, performance fee, or profit unlock settings.

## Counterevidence And Uncertainty

- Management can repair the settings before user deposits, so the finding is an operational setup hazard rather than a direct permissionless exploit.

## Source Validation File

`artifacts/05_findings/validation_factory.md`
