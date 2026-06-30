# Flash loan and external interaction analysis

## Scope

Focus: same-transaction / external interaction risk across tranche deposits and withdrawals, `settle`/`report` ordering, Yearn V3 vault calls, reserve ERC4626 behavior, hooks, cooldown exits, and reentrancy-adjacent state transitions.

## Candidate findings

### [FL-1] Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS

- Affected paths:
  - `TrancheStrategy._strategyTotalAssets()` -> `CONTROLLER.liveAssets(address(this))` in `src/TrancheStrategy.sol:97-106`
  - `TrancheController.liveAssets()` / `_liveAssetsView()` in `src/TrancheController.sol:318-357, 591-603`
  - `TrancheController.settle()` in `src/TrancheController.sol:482-563`
- What happens:
  - Tranche share pricing is driven by `liveAssets`, which only reflects tranche `baselineAssets` plus target accrual.
  - The controller's actual Yearn position is tracked separately by `vaultAssets()` via `VAULT.convertToAssets(VAULT.balanceOf(address(this)))`.
  - Any profit already present in the Yearn V3 vault before the next keeper `settle()` is invisible to tranche `totalAssets()` and therefore invisible to deposit pricing.
  - A depositor can enter immediately before `settle()` at a stale low PPS, then benefit when `settle()` later recognizes the already-earned external profit and allocates it into tranche economics.
- Why this is external-interaction driven:
  - The stale window is created by asynchronous external accounting between the Yearn main vault and the tranche controller.
  - A large depositor can time entry around Yearn `report`/vault PnL updates or around predictable keeper settlement cadence.
- Impact:
  - Dilution of incumbent tranche holders.
  - Profit that economically accrued before the new deposit can be partially reassigned to the late entrant.
  - This is stronger when Yearn profit has already landed on the controller's vault shares but the controller has not yet settled.
- Likelihood:
  - Medium. `Keeper.settleAndReport()` helps only after settlement starts; it does not remove the pre-settlement stale-NAV window.
  - A flash-loan is not enough by itself if profit unlock is time-locked downstream, but short-duration capital can still farm the stale pricing window around keeper operations.

### [FL-2] A profitable `settle()` opens a second stale window until each tranche `report()` realizes `pendingExcess`

- Affected paths:
  - `TrancheController.settle()` profit path in `src/TrancheController.sol:497-518`
  - `TrancheController.realizeExcess()` in `src/TrancheController.sol:447-457`
  - `TrancheStrategy._harvestAndReport()` in `src/TrancheStrategy.sol:101-106`
  - `Keeper.settleAndReport()` in `src/periphery/Keeper.sol:19-29`
  - `Hook.depositCap()` / `_vaultDepositLimit()` in `src/Hook.sol:176-180, 298-302`
- What happens:
  - On profit, `settle()` stores each tranche's allocation in `pendingExcess`, but explicitly does not include it in live NAV.
  - Until that tranche's `report()` runs and calls `realizeExcess()`, deposits still mint against `liveAssets()` without the pending amount.
  - The same lag also affects tranche-level deposit ceilings because `Hook.depositCap()` uses `IVault(_target).totalAssets()`, and the tranche's `totalAssets()` is still the stale controller NAV during this window.
- Exploit shape:
  - If a keeper calls `settle()` standalone, or reports only later, a user can deposit after profit has already been assigned but before it is realized into the tranche baseline.
  - That user buys shares too cheaply and can participate in profit that was already earmarked for pre-existing holders.
- Impact:
  - Direct dilution / profit leakage from old holders to new entrants.
  - Deposit-cap bypass in the narrow sense that pending profit does not consume tranche cap headroom until report, so the tranche may admit more assets than intended during the lag.
- Likelihood:
  - Medium to high if operators ever call `settle()` without same-transaction tranche reports.
  - Lower if the system exclusively uses `Keeper.settleAndReport()`, but the protocol does not enforce that sequencing on-chain.

## Notes where no issue was found

- Withdrawal-side loss socialization looks intentionally bounded:
  - `withdrawFromTranche()` debits the withdrawing tranche's baseline, redeems from Yearn, and transfers only the assets actually received (`src/TrancheController.sol:413-436`).
  - This means an exit during an unrealized Yearn loss makes the redeemer eat that loss instead of raiding reserve or other tranches.
- Hook bucket keying looks correct for cross-contract rate-limit isolation:
  - `post_deposit()` and `post_withdraw()` key consumption by `msg.sender`, so the main vault bucket and each tranche bucket remain distinct (`src/Hook.sol:222-259`).
  - Direct external calls can only consume the caller's own bucket, not another tranche's.
- Reserve bypass scope is narrow:
  - The `reserveDepositInProgress` exemption only applies to the controller's reserve-to-main-vault replenishment tuple (`src/TrancheController.sol:574-585`, `src/Hook.sol:196-208, 235-240`).
  - I did not find a generic path that turns this into unrestricted third-party ingress.
- Reentrancy exposure is mostly trust-boundary dependent:
  - Core state changes do occur around external `VAULT.deposit/redeem` and reserve `deposit/redeem`, but the callable targets are governance-chosen Yearn / ERC4626 integrations rather than user-supplied contracts.
  - I did not find a concrete untrusted callback path in scoped code that lets an attacker mutate another tranche's accounting mid-flow.
