# Economic And Game Theory

Validated economic findings:

- Post-settle/pre-report deposit dilution. Settlement assigns tranche profit to `pendingExcess`, but tranche share pricing reads `CONTROLLER.liveAssets`, and live assets exclude pending excess. A new depositor can buy shares before report, then participate when report realizes pre-existing pending excess. PoC `HP04` shows the new depositor's shares become worth more than their deposit after report.
- Pre-settlement loss exit. The intended waterfall charges losses reserve-first and junior-to-senior only during `settle()`. Before settlement, `withdrawCap` is based on main-vault deliverability, not priority-aware coverage. PoC `HP05` shows the junior holder exits near face value while under-covered, then settlement leaves the senior tranche with the remaining loss.

Medium lead:

- Factory-created tranches retain inherited Yearn defaults unless manually repaired. The factory stores `performanceFeeRecipient` but does not call strategy setters for fee recipient, performance fee, or profit unlock. Direct deployment script repairs those values explicitly. If a factory-created tranche is registered/opened without repair, performance-fee shares can accrue to the factory and profit unlock differs from direct deployment assumptions.

These are not oracle or price-manipulation findings; they are state-timing and configuration economic failures.
