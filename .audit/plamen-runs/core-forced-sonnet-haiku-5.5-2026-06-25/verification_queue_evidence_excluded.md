# Verification Queue Evidence-Excluded
| Finding ID | Severity | Title | Exclusion Reason |
|------------|----------|-------|------------------|
| H-09 | Low | Changing the global rate-limit window reinterprets active hook buckets | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-10 | Low | Cooldown withdrawals mutate cooldown records without update or cancel events | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-11 | Low | Existing cooldowns keep stale duration and window policy after management changes | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-12 | Low | Factory future-deployment authority and config changes are silent | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-13 | Low | Hook rolling bucket consumption is not emitted | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-14 | Low | Profitable settlement clears frozen flags without an unfreeze event | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-15 | Low | Reserve draw during loss settlement is silent while Settled(pnl) reports pre-draw PnL | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-17 | Low | EmergencyAdmin privileged forwards have no local action events | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| INV-21 | Low | Cooldown and hook bucket state mutations are not event-complete | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
| H-18 | Informational | Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit | Excluded from active SC verification in core mode (Low/Info verify shards run only in Thorough mode) |
Total: 10 excluded finding(s)
