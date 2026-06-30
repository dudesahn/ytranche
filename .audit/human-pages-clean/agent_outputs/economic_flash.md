## Economic / Flash-Composability Slice

Reviewed source-only surfaces: `TrancheController`, `TrancheStrategy`,
`LockedTrancheStrategy`, `Hook`, `Keeper`, deployment wiring, and relevant
Yearn TokenizedStrategy/Vault behavior. I did not find a pure flash-loan drain:
tranche deposits and withdrawals enter TokenizedStrategy `nonReentrant` flows,
and controller asset routing is reachable only from registered tranches. Direct
main-vault deposits to a non-controller receiver do not alter controller-owned
vault shares, and direct donations appear to be cost-negative unless combined
with a timing gap below.

The main economic risks are settlement timing gaps. `settle()` is the only place
the waterfall books profit/loss, but deposits and withdrawals remain live
around it. Withdrawals source assets by debiting only the caller's tranche
baseline, redeeming shared main-vault shares, and sending whatever is received
(`src/TrancheController.sol:413-436`). The hook withdrawal cap checks only rate
limit and main-vault deliverability, not tranche coverage or unsettled loss
(`src/Hook.sol:183-190`). Thus, after a main-vault loss is reported/reflected
but before controller settlement, a junior tranche can redeem at vault PPS and
avoid the junior-first loss that `settle()` would apply later
(`src/TrancheController.sol:482-559`).

Profit timing has the mirror issue. Settlement assigns excess to `pendingExcess`
by fixed tranche BPS (`src/TrancheController.sol:497-514`), while live NAV and
deposit pricing exclude pending excess until report
(`src/TrancheController.sol:316-325`, `src/TrancheStrategy.sol:101-106`). A
keeper helper batches settle plus tranche reports (`src/periphery/Keeper.sol:19-26`),
but plain `settle()` is callable by any keeper-role holder. Even with the helper,
users can front-run the settlement transaction and enter before historical excess
is assigned. Deployment sets tranche profit unlock time to zero
(`script/Deploy.s.sol:59-71`), so realized excess is not time-smoothed.

| ID | Severity | Candidate | Exploit scenario | False-positive considerations | Foundry PoC? |
|---|---|---|---|---|---|
| EF-1 | High | Junior loss-waterfall bypass before settlement | After main-vault loss/report but before `controller.settle()`, E/B redeems; later settlement pushes remaining loss to lower-priority remaining holders. Refs: `src/TrancheController.sol:413-436`, `src/Hook.sol:183-190`, `src/TrancheController.sol:482-559`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:1893-1916`. | Requires an operational gap between vault loss recognition and controller settlement; atomic report+settle or pausing withdrawals closes it, but not enforced in code. | Yes, simulate A/B/E, realized vault loss, E redeem before settle, compare waterfall outcome. |
| EF-2 | Medium | Excess-profit harvest/front-run by depositing before settle/report | Attacker deposits into B/E immediately before keeper settlement or between `settle()` and tranche `report()`, buying at NAV that excludes historical excess, then receives part of the excess on report. Refs: `src/TrancheController.sol:497-514`, `src/TrancheController.sol:316-325`, `src/TrancheStrategy.sol:101-106`, `src/Hook.sol:176-180`. | Cooldowns and deposit caps limit speed/size; batching settle+report removes only the post-settle gap, not mempool front-running before settlement. | Yes, compare incumbent holder value with/without attacker deposit around settlement. |
| EF-3 | Medium | Empty-tranche pending excess capture | A zero-supply tranche with nonzero `excessShareBps` can accumulate pending/baseline excess; the first later depositor mints against zero supply and can capture prior profit. Refs: `src/TrancheController.sol:501-514`, `src/TrancheController.sol:447-455`, `src/TrancheStrategy.sol:101-106`. | Only applies if a configured excess tranche is empty or near-empty during profitable settlements; operationally avoidable by seeding/burning shares or disabling excess share until live. | Yes, settle profit with E supply zero, report, then first E deposit/redeem after cooldown. |
