# Validation Report: YTRANCHE-008

## Decision

`deferred`

## Summary

The code path is concrete if a configured reserve has positive `convertToAssets` but low `maxRedeem`, but repository docs require synchronously redeemable reserves and no intended deployment with that state was proven.

## Source Validation File

`artifacts/05_findings/validation_settlement_reserve.md`
