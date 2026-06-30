H-03: CONTESTED | [CODE-TRACE] | Migration grief is code-supported but depends on attacker-held old reserve shares and non-atomic governance execution.

H-04: CONFIRMED | [CODE-TRACE] | Controller-receiver deposits bypass the hook gate and balance-based controller NAV treats the received shares as settlement profit.

H-05: CONFIRMED | [CODE-TRACE] | `unfreeze()` clears frozen state without the profitable-settlement recovery condition and resumes accrual.

H-06: CONFIRMED | [CODE-TRACE] | Unallocated excess remains outside claims and is remeasured as fresh profit on repeated settlements.

H-07: CONFIRMED | [CODE-TRACE] | Deposit caps read live `totalAssets()` while pending excess is excluded until report, allowing cap overshoot after realization.