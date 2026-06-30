# Attack Path Analysis: YTRANCHE-001

## Title

Repeated retained excess allocation

## Final Policy Decision

`ignore`

## Reason

The arithmetic exists, but source comments explicitly state that unallocated excess remains in the main vault and resurfaces on the next settlement.

## Facts

- Instance key: `economic-accounting:src/TrancheController.sol:511`
- Ledger rows: `RW-002`
- Counterevidence or proof gap: The arithmetic exists, but source comments explicitly state that unallocated excess remains in the main vault and resurfaces on the next settlement.
