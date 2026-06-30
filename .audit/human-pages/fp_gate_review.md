# False Positive Gate Review

## HP-H-01: Pending core role holders can redirect, retain, or brick handoffs

Gate 1 Reachability: PASS - current governance/default-admin can nominate a pending holder, and that pending holder can call `grantRole` or inherited `revokeRole`.
Gate 2 Validation Chain: PASS - no `account == msg.sender` check and no core-role `revokeRole` override.
Gate 3 Math Bounds: PASS - no numeric bounds needed.
Gate 4 State Preconditions: PASS - normal pending handoff state is reachable.
Gate 5 Economic Viability: PASS - compromise or misuse of pending nominee controls governance/default-admin.
Gate 6 Environment: PASS - no timelock or secondary guard at contract level.
Verdict: TRUE POSITIVE, validated by PoCs `HP01` and `HP02`.

## HP-H-02: Old governance can rotate tranche hook after Authorizer handoff

Gate 1 Reachability: PASS - `setHook` is external and callable by immutable constructor governance.
Gate 2 Validation Chain: PASS - `setHook` does not consult current `Authorizer`.
Gate 3 Math Bounds: PASS - no numeric bounds needed.
Gate 4 State Preconditions: PASS - Authorizer governance handoff is reachable.
Gate 5 Economic Viability: PASS - hook controls deposit/withdraw caps and post-flow accounting.
Gate 6 Environment: PASS - no timelock or management recovery path in tranche contract.
Verdict: TRUE POSITIVE, validated by PoC `HP03`.

## HP-H-03: Deposits between settle and report capture assigned pending excess

Gate 1 Reachability: PASS - `settle()` and tranche `report()` are separate calls; deposit remains reachable between them.
Gate 2 Validation Chain: PASS - deposit path does not block `pendingExcess > 0` or realize before pricing.
Gate 3 Math Bounds: PASS - pending excess increases post-report PPS, giving new shares value they did not pay for.
Gate 4 State Preconditions: PASS - profitable settlement with pending excess is normal.
Gate 5 Economic Viability: PASS - new depositor captures part of prior holders' assigned profit.
Gate 6 Environment: PASS - hook caps can limit size but do not remove the condition.
Verdict: TRUE POSITIVE, validated by PoC `HP04`.

## HP-H-04: Lower-priority holders can exit before unsettled loss waterfall

Gate 1 Reachability: PASS - holder withdrawal is reachable before keeper settlement.
Gate 2 Validation Chain: PASS - `withdrawCap` does not use `trancheCoverage` or force settlement.
Gate 3 Math Bounds: PASS - when backing is below claims but vault deliverability remains sufficient, junior can redeem near face value.
Gate 4 State Preconditions: PASS - Yearn loss processed before controller settlement is reachable in tests.
Gate 5 Economic Viability: PASS - exiting holder avoids waterfall loss and leaves remaining holders worse off.
Gate 6 Environment: PASS - cooldown can delay locked tranches but does not block matured exits.
Verdict: TRUE POSITIVE, validated by PoC `HP05`.

## Medium Leads

Factory fee/defaults lead: plausible manual trace. No PoC run in this lane, so status remains plausible.

Controller-receiver main-vault deposit exception: needs more evidence against exact Yearn V3 hook caller/receiver behavior and recoverability. Not promoted to validated.
