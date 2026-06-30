# Enabler Results

## Cross-Domain Dependency Scan

Scanned `depth_*_findings.md` for `[CROSS-DOMAIN-DEP:*]` tags before grouping.

| Tagged Domain | Covered By | Result |
|---|---|---|
| inherited Yearn ERC4626 share pricing | H-01 / DEPTH-EDGE-1 | Covered; zero-supply and stale-pricing boundaries were already promoted. |
| keeper/report timing | H-01, H-06 | Covered; timing is part of the stale-pricing and helper-rollback chains. |
| hook deposit caps | H-09 plus reviewed hook-keying candidate | Covered; no extra dangerous state beyond direct-deposit headroom exhaustion. |
| governance trust | H-02 | Covered; mutable unsettled-profit allocation is governance-gated by design. |
| main-vault PnL timing | H-02 | Covered. |
| hook behavior | H-03 | Covered; stale hook authority is already the live finding. |
| governance offboarding process | H-03 | Covered; offboarding failure amplifies but does not change the root cause. |
| Yearn tranche inherited limit hooks | H-03, reviewed hook-keying candidate | Covered; no separate local exploit path found. |
| reserve ERC4626 redeemability | H-05 | Covered. |
| main Yearn vault deposit lifecycle | H-05 | Covered. |
| hook reserve bypass caller identity | SAFE-002 review | Covered locally; no new live finding. |
| inherited ERC20 transfer hook ordering | H-08 review | Covered; expiry mismatch stayed local to tranche cooldown logic. |
| strategy shutdown state | H-08 review | Covered; shutdown bypass exists and does not create a new exploit path. |

No uncovered cross-domain dependency required a new `[EN-*]` finding. Dangerous states below were still enumerated across actor categories.

## Dangerous State Summary

| State ID | Source Finding(s) | Dangerous State S | Current Known Path(s) to S | Known Actor Category |
|---|---|---|---|---|
| DS-1 | H-01 | `pendingExcess > 0` exists while tranche deposits still price from `liveAssets()` that excludes it | keeper/profit `settle()` lands before tranche `report()` | Natural operation |
| DS-2 | H-01 | registered tranche has `totalSupply == 0` but positive realized/baseline assets | empty tranche receives profit and reports before first new deposit | Natural operation / semi-trusted governance |
| DS-3 | H-02 | accumulated unsettled PnL will be allocated under a mutated tranche list or `excessShareBps` map | governance retunes/inserts before delayed settlement | Semi-trusted role |
| DS-4 | H-03 | old governance key still controls `setHook()` on existing tranches after Authorizer handoff | live governance handoff rotates Authorizer only | Natural operation |
| DS-5 | H-05 | reserve value is counted in `backingAssets()` but cannot be fully or synchronously turned into main-vault backing | illiquid reserve, partial `maxRedeem`, or failed redeposit during loss settlement | Natural operation / external event |
| DS-6 | H-06 | controller settlement progress depends on every tranche report succeeding in the same transaction | keeper uses `settleAndReport()` while one report hits inherited health-check or report failure | Natural operation |
| DS-7 | H-07 | junior/fast redeemers can access shared main-vault liquidity before unsettled losses are applied by waterfall order | negative PnL exists but keeper has not settled yet | External attacker / user sequence |
| DS-8 | H-08 | cooldown record is stale for withdrawals but still active for transfer blocking | user misses `windowEnd` with nonzero cooled shares | User action sequence |
| DS-9 | H-09 | shared tranche ingress headroom is consumed without increasing controller exposure | direct third-party Yearn deposits raise vault `totalAssets()` | External attacker / natural operation |

## Actor Enumeration

### DS-1: stale pending-excess pricing window

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No path; attacker exploits DS-1 after it exists but cannot write `pendingExcess` or force `settle()` | NO | H-01 | N/A |
| 2 | Semi-trusted role (within permissions) | Keeper calls `settle()` and does not immediately complete tranche `report()` calls | YES | H-01 | N/A |
| 3 | Natural operation (normal protocol flow) | Profit accrues, `settle()` runs, tranche reporting is delayed/non-atomic | YES | H-01 | N/A |
| 4 | External event (slash, pause, governance) | No direct path; a failed batch helper rolls back settlement entirely rather than creating DS-1 | NO | H-06 | N/A |
| 5 | User action sequence (normal usage) | No path; user deposits depend on DS-1 already existing | NO | H-01 | N/A |

### DS-2: zero-supply tranche with realized assets

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No direct path; attacker can be first depositor after state exists but cannot alone assign/realize tranche profit | NO | H-01 | N/A |
| 2 | Semi-trusted role (within permissions) | Governance registers or leaves an empty tranche with nonzero excess share, then settlement/report realizes profit into it | YES | H-01, H-02 | N/A |
| 3 | Natural operation (normal protocol flow) | Existing holders fully redeem to zero, later profit settlement plus report recreates tranche assets before a new deposit | YES | H-01 | N/A |
| 4 | External event (slash, pause, governance) | No path; shocks change asset levels but do not create a zero-supply tranche by themselves | NO | NONE | N/A |
| 5 | User action sequence (normal usage) | Users can collectively exit a tranche to zero supply, after which normal settlement/report can realize assets back into it | YES | H-01 | N/A |

### DS-3: unsettled PnL allocated under a mutated waterfall map

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No path; attacker cannot change tranche order or `excessShareBps` | NO | H-02 | N/A |
| 2 | Semi-trusted role (within permissions) | Governance changes `excessShareBps` or inserts a tranche before delayed settlement | YES | H-02 | N/A |
| 3 | Natural operation (normal protocol flow) | No path; normal earnings alone do not mutate the allocation map | NO | H-02 | N/A |
| 4 | External event (slash, pause, governance) | Governance handoff/change process can coincide with delayed settlement and new tranche insertion | YES | H-02 | N/A |
| 5 | User action sequence (normal usage) | No path; users cannot mutate the map | NO | H-02 | N/A |

### DS-4: stale hook authority after governance handoff

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No path; attacker needs control of the old governance key, not open access | NO | H-03 | N/A |
| 2 | Semi-trusted role (within permissions) | Old governor retains live `setHook()` capability after central handoff | YES | H-03 | N/A |
| 3 | Natural operation (normal protocol flow) | Normal Authorizer handoff creates the state because existing tranches keep immutable `GOVERNANCE` | YES | H-03 | N/A |
| 4 | External event (slash, pause, governance) | Key compromise or offboarding failure after handoff weaponizes the already-created state | YES | H-03 | N/A |
| 5 | User action sequence (normal usage) | No path; users do not control tranche hook rotation | NO | H-03 | N/A |

### DS-5: reserve counted as backing before executable draw is known

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No direct path in local code; attacker cannot install reserve or pause Yearn vault | NO | H-05 | N/A |
| 2 | Semi-trusted role (within permissions) | Governance selects a same-asset reserve with throttles/cooldowns or retains a reserve that becomes illiquid | YES | H-05 | N/A |
| 3 | Natural operation (normal protocol flow) | Reserve `maxRedeem` or preview behavior falls below accounting expectations during a normal loss settlement | YES | H-05 | N/A |
| 4 | External event (slash, pause, governance) | Main vault pause/shutdown or reserve-side emergency state prevents redeposit or redemption | YES | H-05 | N/A |
| 5 | User action sequence (normal usage) | No direct path; reserve usability depends on external vault semantics, not user calls | NO | H-05 | N/A |

### DS-6: batch helper rollback boundary

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No path; helper use and tranche report permissions are not permissionless | NO | H-06 | N/A |
| 2 | Semi-trusted role (within permissions) | Management/keeper leaves report health checks enabled or misconfigured, then uses `settleAndReport()` | YES | H-06 | N/A |
| 3 | Natural operation (normal protocol flow) | Batch helper is the intended keeper path and one tranche report can revert the whole transaction | YES | H-06 | N/A |
| 4 | External event (slash, pause, governance) | Large vault move or inherited report boundary breach trips health checks during batch reporting | YES | H-06 | N/A |
| 5 | User action sequence (normal usage) | No direct path; users do not call the keeper helper | NO | H-06 | N/A |

### DS-7: shared liquidity exit before waterfall settlement

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | Junior holder redeems while negative PnL exists and before keeper settlement reorders losses | YES | H-07 | N/A |
| 2 | Semi-trusted role (within permissions) | Keeper/manager delay settlement long enough for favored tranche exits to clear first | YES | H-07 | N/A |
| 3 | Natural operation (normal protocol flow) | Normal lag between vault loss and `settle()` creates the state | YES | H-07 | N/A |
| 4 | External event (slash, pause, governance) | Sudden Yearn loss/liquidity shock creates the under-covered window before settlement updates tranche coverage | YES | H-07 | N/A |
| 5 | User action sequence (normal usage) | Fast ordinary withdrawals by junior users consume deliverable liquidity first | YES | H-07 | N/A |

### DS-8: expired cooldown remains a transfer lock

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | No path; attacker cannot create another user's cooldown record | NO | H-08 | N/A |
| 2 | Semi-trusted role (within permissions) | No path needed; operators do not write user cooldowns in normal flow | NO | H-08 | N/A |
| 3 | Natural operation (normal protocol flow) | Cooldown window simply expires while the stored share count remains nonzero | YES | H-08 | N/A |
| 4 | External event (slash, pause, governance) | No direct path; external events do not create the stale record | NO | H-08 | N/A |
| 5 | User action sequence (normal usage) | User starts cooldown and misses the withdrawal window | YES | H-08 | N/A |

### DS-9: third-party direct deposits consume shared ingress headroom

| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker (permissionless) | If the main vault is open/allowlisted, an unrelated direct deposit raises `VAULT.totalAssets()` and shrinks tranche headroom | YES | H-09 | N/A |
| 2 | Semi-trusted role (within permissions) | Management can enable direct main-vault deposits or allowlist callers that consume shared headroom | YES | H-09 | N/A |
| 3 | Natural operation (normal protocol flow) | Legitimate third-party Yearn usage can consume the same headroom used by tranche ingress | YES | H-09 | N/A |
| 4 | External event (slash, pause, governance) | No direct path; governance changes may permit the surface, but asset usage itself is the real trigger | NO | H-09 | N/A |
| 5 | User action sequence (normal usage) | Ordinary direct Yearn deposits by non-tranche users create the state | YES | H-09 | N/A |

## Cross-State Interactions

| Interaction | Combined Path | Result |
|---|---|---|
| DS-3 -> DS-1 -> DS-2 | governance mutates the excess map before delayed settlement, `pendingExcess` is assigned under the new map, then report realizes value into a zero-supply tranche | strongest value-capture chain; combines H-02 and H-01 |
| DS-5 -> DS-7 | reserve is counted but not executable, then early redeemers consume shared main-vault liquidity before losses are formally allocated | worsens senior impairment beyond stated coverage views |
| DS-4 -> DS-9 / DS-7 | stale governor rotates a hostile hook after handoff | creates or widens ingress/egress policy failures without regaining central Authorizer power |
| DS-6 -> DS-7 | batch-helper failures push operators toward slower/manual settlement | extends the practical time window for under-covered exits |

## Enabler Count

Reachable actor-path rows enumerated: 24.
New enabler findings created: 0.
