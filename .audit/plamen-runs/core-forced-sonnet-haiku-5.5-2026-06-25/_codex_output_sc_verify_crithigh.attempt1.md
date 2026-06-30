H-01: CONFIRMED | [CODE-TRACE] | Junior withdrawal debits its own baseline before `settle()` applies reverse-priority losses, allowing pre-settlement exit to shift loss to remaining claims.

H-02: CONFIRMED | [CODE-TRACE] | Profitable `settle()` records `pendingExcess` outside live share-pricing NAV until `report()`, so deposits in that gap can capture already-settled profit.