# DoS, Griefing, And Fund Locking

No new standalone fund-locking or permanent-DoS finding was validated.

Observed griefing/liveness surfaces:

- `Keeper.settleAndReport` calls `settle()` and then every tranche `report()` in one transaction. A single tranche report revert rolls back the helper. This is operationally important but direct `settle()` and direct per-tranche `report()` remain available if role setup allows.
- `EmergencyAdmin` forwards arbitrary target addresses for pause/shutdown/emergency actions, but target contracts still enforce their own Yearn roles. This is expected authority plumbing.
- `LockedTrancheStrategy` cooldown records can be overwritten by users, and expired windows require restart. That is documented behavior.
- Main-vault pause/shutdown and token pause/blacklist can temporarily block flows. This is dependency risk, not a repo-local bug.

Static analysis highlighted cooldown downcasts to `uint128`. This can distort records only for extreme share balances above `type(uint128).max`; no practical exploit path was validated in current tests.
