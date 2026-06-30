# Enabler Results

Chain Agent 1 enabler enumeration. `[CROSS-DOMAIN-DEP: ...]` scan across `depth_*_findings.md` found no tags, so no candidate states were added from cross-domain assumptions. MCP unavailable in this runtime; fallback was direct code and artifact analysis.

## Dangerous States

| State ID | Finding(s) | Dangerous state S | Current known path(s) to S | Known actor category |
|---|---|---|---|---|
| S-01 | INV-001 | Reflected main-vault loss exists before keeper settlement while junior/equity tranche has withdrawable baseline and vault liquidity. | Yearn value drops or withdrawal realizes loss; keeper has not called `settle`; user withdraws through `withdrawFromTranche`. | External event + user action sequence |
| S-02 | INV-002/BSC-002 | Positive `pendingExcess` exists after `settle()` but before tranche `report()`. | Keeper calls raw `TrancheController.settle()` without immediately reporting all tranches. | Semi-trusted role |
| S-03 | INV-003 | Old reserve share balance at controller is nonzero during reserve rotation. | Governance sweeps old reserve shares, then transferable old reserve shares are sent back before `setReserveVault`. | External attacker + governance sequence |
| S-04 | INV-004/BSC-003 | Controller holds additional main-vault shares not sourced through tranche deposit or reserve draw. | Any main-vault depositor chooses `receiver = controller`; hook admits controller receiver. | External attacker/user action |
| S-05 | INV-005 | Loss-hit tranche is unfrozen before economic recovery. | Management calls `unfreeze` after loss settlement. | Semi-trusted role |
| S-06 | INV-006 | Positive PnL remainder is left in main vault outside tracked liabilities/surplus. | `sum(excessShareBps) < MAX_BPS`; profitable settlement allocates only configured fraction. | Natural operation + governance configuration |
| S-07 | INV-007/SPEC-1 | Aggregate deposit cap headroom ignores assigned but unrealized pending excess. | Profitable `settle` before report; hook uses strategy `totalAssets()`/live assets in `_vaultDepositLimit`. | Natural operation + user action |
| S-08 | BSC-001 | Existing tranche hook authority is stale after Authorizer governance handoff. | Factory deployed tranche with immutable `GOVERNANCE`; Authorizer governance later changes. | Semi-trusted role/governance lifecycle |
| S-09 | INV-008 | Active bucket is evaluated under a new global rate-limit window. | Management changes `rateLimitWindow` while buckets have nonzero `used`/old `windowStart`. | Semi-trusted role |
| S-10 | INV-009 | Cooldown record is decremented/deleted without update/completion event. | User withdraws cooled shares; `_postWithdrawHook` mutates `cooldowns`. | User action sequence |
| S-11 | INV-010 | Existing cooldown uses old absolute endpoints after policy change. | User starts cooldown, then management changes duration/window. | User action + semi-trusted role |
| S-12 | INV-011 | Future deployment authority/config changes without local event. | Factory management calls `setAddresses`. | Semi-trusted role |
| S-13 | INV-012 | Hook bucket usage/reset changes without event. | Deposit/withdraw hooks call `_consume`. | User action/natural operation |
| S-14 | INV-013 | Frozen flag is cleared and pending-excess allocation changes without per-tranche event. | Profit settlement after prior freeze and/or configured excess shares. | Natural operation + keeper |
| S-15 | INV-014 | Reserve draw occurs without explicit reserve attribution event. | Loss settlement calls `_drawReserveToMain`. | Natural operation + keeper |
| S-16 | SC-1 | Advertised withdraw cap reflects loss-tolerant Yearn queue availability while zero-loss withdraw may revert/shortfall. | Yearn vault has unrealized loss or strategy max-loss sensitivity; hook mirror returns higher capacity. | External event + user action |
| S-17 | INV-18/EVT-3 | Emergency action is forwarded without local protocol action event. | Authorized emergency/management role calls `EmergencyAdmin` forwarder. | Semi-trusted role |
| S-18 | INV-015 | Reserve/Yearn external semantic assumption fails deployment expectations. | Nonstandard or changed ERC4626/Yearn behavior around asset identity, sync redemption, pause, fee/loss, or queue math. | External event/deployment configuration |

## Five-Actor Enabler Tables

### S-01: Unsettled loss before junior withdrawal
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot directly create Yearn loss in local code; can only exploit once loss exists by withdrawing own junior shares. | YES as user sequence after loss | INV-001 | N/A |
| 2 | Semi-trusted role | Keeper can delay settlement; management/emergency can affect Yearn operations but no local direct loss creation shown. | YES | INV-001 | N/A |
| 3 | Natural operation | Strategy loss or vault NAV decline before next settlement creates the precondition. | YES | INV-001 | N/A |
| 4 | External event | Yearn strategy loss, pause, or liquidity shock can create/refine the state. | YES | INV-001, INV-015 | N/A |
| 5 | User action sequence | Junior/equity holder withdraws after loss reflection and before settlement. | YES | INV-001 | N/A |

### S-02: Pending excess before report
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot call `settle`; can deposit after a keeper-created gap. | YES as exploiter, not creator | INV-002 | N/A |
| 2 | Semi-trusted role | Keeper calls raw `settle()` and delays reports. | YES | INV-002, BSC-002 | N/A |
| 3 | Natural operation | Normal helper `settleAndReport` avoids most gap; raw controller settle is still a normal permitted flow. | YES | INV-002 | N/A |
| 4 | External event | Vault profit/realized gain supplies positive PnL before keeper action. | YES | INV-002 | N/A |
| 5 | User action sequence | Deposit/mint or zero-supply first deposit during the gap captures value. | YES | INV-002, ZS-1 | N/A |

### S-03: Old reserve shares block migration
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | If attacker owns old reserve shares, transfer dust to controller between sweep and rotation. | YES, conditional | INV-003 | N/A |
| 2 | Semi-trusted role | Governance creates the vulnerable interval by non-atomic sweep then set. | YES | INV-003 | N/A |
| 3 | Natural operation | No spontaneous path; reserve shares must be transferred or left behind. | NO | INV-003 | N/A |
| 4 | External event | Reserve share transferability/market availability enables attacker sourcing; not sufficient alone. | YES, conditional | INV-015 | N/A |
| 5 | User action sequence | Holding/acquiring old reserve shares then front-running or interleaving governance reaches S. | YES, conditional | INV-003 | N/A |

### S-04: Controller receives unsolicited main-vault shares
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Deposit to Yearn main vault with `receiver = controller`; hook admits controller receiver. | YES | INV-004, BSC-003 | N/A |
| 2 | Semi-trusted role | Management can set permissive bucket/open parameters but cannot alone cause third-party donation. | YES as enabler | INV-004 | N/A |
| 3 | Natural operation | Legitimate reserve deposit also credits controller, but has `reserveDepositInProgress` bypass and is intended. | YES, intended path | INV-004 | N/A |
| 4 | External event | None required beyond Yearn accepting transferable shares/deposits. | YES | INV-015 | N/A |
| 5 | User action sequence | User/direct depositor chooses controller as receiver. | YES | INV-004 | N/A |

### S-05: Premature manual unfreeze
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | No direct path to `unfreeze`; only benefits/loses after management action. | NO | INV-005 | N/A |
| 2 | Semi-trusted role | Management calls `unfreeze` without recovery check. | YES | INV-005 | N/A |
| 3 | Natural operation | Automatic profit unfreeze requires profitable settlement and is separate. | NO | INV-005 | N/A |
| 4 | External event | Loss/recovery state can make the action dangerous but does not call `unfreeze`. | YES as precondition | INV-005 | N/A |
| 5 | User action sequence | Users cannot call `unfreeze`. | NO | INV-005 | N/A |

### S-06: Unallocated profit remainder reclassified
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot set BPS or settle, but may time deposits around repeated settlements. | YES as beneficiary | INV-006 | N/A |
| 2 | Semi-trusted role | Governance configures aggregate excess shares below 100%; keeper repeats settlements. | YES | INV-006 | N/A |
| 3 | Natural operation | Profitable settlement with partial allocation leaves remainder by design. | YES | INV-006 | N/A |
| 4 | External event | Vault profit creates the surplus that recycles. | YES | INV-006 | N/A |
| 5 | User action sequence | Deposits/withdrawals do not create the accounting remainder alone. | NO as creator | INV-006 | N/A |

### S-07: Deposit-cap headroom excludes pending excess
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Deposits into apparent cap headroom during settle/report gap. | YES | INV-007, SPEC-1 | N/A |
| 2 | Semi-trusted role | Keeper creates gap by raw settle or delayed report. | YES | INV-007 | N/A |
| 3 | Natural operation | Profit settlement before report naturally puts claim value in pending excess. | YES | INV-007 | N/A |
| 4 | External event | Vault profit supplies PnL; cap mismatch still local. | YES | INV-007 | N/A |
| 5 | User action sequence | Deposit before report causes post-report cap exceedance. | YES | INV-007 | N/A |

### S-08: Stale tranche hook authority after governance handoff
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | No path unless they control old governance key/address. | NO under trust model | BSC-001 | N/A |
| 2 | Semi-trusted role | Authorizer governance handoff occurs while tranche `GOVERNANCE` remains immutable. | YES | BSC-001, BSB-002 | N/A |
| 3 | Natural operation | Factory deployment always fixes immutable hook authority; no handoff means no stale split. | YES as latent state | BSC-001 | N/A |
| 4 | External event | Governance key retirement/compromise after handoff can make stale authority exploitable. | YES, conditional | BSC-001 | N/A |
| 5 | User action sequence | Ordinary users cannot rotate hooks. | NO | BSC-001 | N/A |

### S-09: Active bucket uses changed global window
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing |
|---|---|---|---|---|---|
| 1 | External attacker | Can consume own/tranche bucket through normal flows but cannot change window. | YES as setup only | INV-008 | N/A |
| 2 | Semi-trusted role | Management changes `rateLimitWindow` mid-bucket. | YES | INV-008 | N/A |
| 3 | Natural operation | Bucket aging plus global read applies new window automatically. | YES | INV-008 | N/A |
| 4 | External event | None required. | NO | INV-008 | N/A |
| 5 | User action sequence | User deposits/withdraws to consume bucket before management change. | YES as setup | INV-008 | N/A |

### S-10 through S-18 Summary Matrix
| State | External attacker | Semi-trusted role | Natural operation | External event | User action sequence | Existing coverage |
|---|---|---|---|---|---|---|
| S-10 cooldown mutation without event | No direct privileged path; can be the withdrawing user. | Management not required. | Withdrawal hook mutates record after burn. | None required. | Full/partial cooled withdrawal reaches S. | INV-009, VS-005 |
| S-11 stale cooldown terms | No direct path except own cooldown before policy change. | Management changes duration/window. | Stored absolute endpoints continue being checked. | Incident-response context may motivate change. | User starts cooldown before change. | INV-010 |
| S-12 silent factory config change | No direct path. | Factory management calls `setAddresses`. | No automatic path. | None required. | Users cannot reach S. | INV-011, EVT-1 |
| S-13 bucket mutation without event | External users can trigger bucket consumption for their caller surface. | Management sets limits; not required for mutation. | Hook `_consume` updates state during flows. | None required. | Deposits/withdrawals reach S. | INV-012, VS-005 |
| S-14 silent profit auto-unfreeze/allocation | External user cannot call settle but can observe stale state. | Keeper calls profitable settle. | Profit branch clears `frozen`/adds `pendingExcess`. | Vault profit creates positive PnL. | Deposits after stale event state can compound with H-02/H-07. | INV-013, EVT-2 |
| S-15 silent reserve draw attribution | No direct path. | Keeper settles loss; governance configured reserve. | Loss branch draws reserve before tranche loss. | Vault loss creates need for reserve support. | Users affected by accounting visibility only. | INV-014 |
| S-16 withdraw cap overstates zero-loss path | User can rely on cap and hit revert/shortfall. | Management/emergency affects Yearn queues indirectly. | Hook mirror reads external vault state. | Yearn unrealized loss/liquidity condition creates mismatch. | Withdraw using zero-loss semantics after cap preview. | SC-1 |
| S-17 emergency forward without local event | No direct path. | Emergency/management role calls forwarder. | No automatic path. | Incident event motivates emergency action. | Users cannot reach S. | INV-18, EVT-3 |
| S-18 external semantic precondition failure | No local direct path unless attacker controls/deploys dependency. | Governance selects reserve/vault/dependency. | Dependency behavior can diverge from assumptions. | Pause, fee, async redemption, queue drift, version drift. | Users interact with affected flow after deployment. | INV-015 |

## Cross-State Interactions

| Interaction | Combined path | Result |
|---|---|---|
| S-02 + S-07 | Keeper calls raw profitable `settle`; pending excess is outside live NAV; users deposit before report. | Same gap enables both profit extraction (H-02) and aggregate cap exceedance (H-07). Kept separate because fixes differ: pricing/report ordering vs cap accounting. |
| S-04 + S-14 | Third party donates main-vault shares to controller; later profitable settlement records PnL and clears frozen flags without event. | Direct donation can create or amplify the profit branch that silently auto-unfreezes tranches. |
| S-04 + S-06 | Donated main-vault shares become positive PnL while aggregate excess shares are below 100%. | Donation can feed repeated reclassification of unallocated surplus. |
| S-01 + S-15 | Vault loss exists; users withdraw before settlement; later settlement draws reserve and emits only pre-draw aggregate PnL. | Economic loss-shift and monitoring attribution can co-occur; reserve event gap does not mitigate withdrawal-before-settle. |
| S-08 + S-09/S-13 | Stale immutable hook authority rotates deployed tranche to a hook or policy with different limits/window/event behavior. | Authority-lifecycle issue can control rate-limit/cap enforcement surfaces, but remains separate from bucket event/window mechanics. |
| S-11 + S-16 | Existing cooldown windows can preserve old exit timing while Yearn cap mirror overstates zero-loss liquidity. | Users may have a valid cooldown window but still fail withdrawal due to external Yearn semantics. |

## Enabler Findings

No new `[EN-N]` findings were created. Every reachable missing-path candidate had existing coverage in inventory, depth/blind-spot, validation, niche, or promoted findings. Total actor-category checks performed: 90 (18 dangerous states x 5 categories).

