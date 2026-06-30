# Attack Path Analysis: YTRANCHE-008

## Title

Reserve assets under-redeemable during settlement

## Final Policy Decision

`defer`

## Reason

The code path is concrete if a configured reserve has positive `convertToAssets` but low `maxRedeem`, but repository docs require synchronously redeemable reserves and no intended deployment with that state was proven.

## Facts

- Instance key: `reserve-accounting:src/TrancheController.sol:525`
- Ledger rows: `RW-002`, `RW-009`
- Counterevidence or proof gap: The code path is concrete if a configured reserve has positive `convertToAssets` but low `maxRedeem`, but repository docs require synchronously redeemable reserves and no intended deployment with that state was proven.
