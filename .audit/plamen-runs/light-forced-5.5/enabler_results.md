# Enabler Enumeration Results

Inputs read: inventory, compact chain summaries, attack surface, depth tag scan, and source files for referenced findings. `confidence_scores.md` was missing. No `[CROSS-DOMAIN-DEP:*]` tags were present in `depth_*_findings.md`; no cross-domain dependency candidate was added from tags.

## Dangerous States

| State ID | Origin | Dangerous state S | Known path(s) to S | Actor category of known path |
|---|---|---|---|---|
| S-1 | INV-001 | Old governance key can still rotate a live tranche hook after Authorizer governance changes. | `TrancheStrategy.GOVERNANCE` immutable is set from factory governance and checked directly by `setHook`. | Semi-trusted / governance handoff |
| S-2 | INV-002 | Batch `settleAndReport()` reverts because one tranche no longer authorizes the batch keeper. | Strategy-local management calls inherited `setKeeper` away from the shared batch keeper. | Semi-trusted role |
| S-3 | INV-003 | Future tranches are deployed with stale management, keeper, or fee-recipient defaults. | Factory `setAddresses` is controlled by factory-local `management`, not Authorizer management. | Semi-trusted role / natural migration |
| S-4 | INV-010 | Shared emergency responder loses authority over a live tranche. | Strategy-local management calls inherited `setEmergencyAdmin`. | Semi-trusted role |
| S-5 | INV-008 | Vault profit exists before tranche accounting assigns it. | Main vault shares appreciate or vault shares are donated before `settle()`. | Natural operation / external event / user donation |
| S-6 | INV-007 | Assigned profit sits in `pendingExcess` outside tranche NAV and cap metering. | Keeper calls `settle()` without same-transaction tranche `report()`, or a report later reverts. | Natural operation / semi-trusted keeper |
| S-7 | INV-004 | Tranche claims remain stale after recognized Yearn loss and before waterfall settlement. | Yearn loss is observable before `settle()`; users withdraw against stale baseline and vault deliverability. | External event / user action |
| S-8 | INV-006 | Reported `maxWithdraw` is positive but standard `withdraw` can revert under zero-loss default. | Hook/controller cap mirrors redeem-oriented vault capacity while inherited `withdraw` calls `withdraw(..., 0)`. | External event / user action |
| S-9 | INV-009 | Reserve sweep event amount is ambiguous between shares and assets. | Governance transfers reserve-vault shares and emits `ReserveSwept(receiver, _shares)`. | Semi-trusted role |
| S-10 | INV-005 | Cooldown state changes cannot be reconstructed from events. | User withdraw/redeem burns cooled shares and `_postWithdrawHook` deletes or decrements the bucket silently. | User action |
| S-11 | INV-012 | Off-chain frozen state remains stale after profit settlement auto-unfreezes. | Profitable `settle()` clears `tranche.frozen` without `TrancheFrozenSet(false)`. | Natural operation / keeper |
| S-12 | INV-011 | Main-vault direct deposit policy is bypassed for receiver equal to controller. | Any caller deposits directly to Yearn vault with controller as receiver while not in reserve top-up. | External attacker |
| S-13 | DEPTH-EDGE-1 | Cooldown shares are truncated to `uint128`. | User starts cooldown with more than `type(uint128).max` shares. | User action |

## Five-Actor Tables

### S-1: Old governance key can rotate hooks
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | No path; `setHook` requires exact immutable governance address. | NO | N/A | N/A |
| 2 | Semi-trusted role | Retired governance holder calls `TrancheStrategy.setHook` after Authorizer handoff. | YES | INV-001 | N/A |
| 3 | Natural operation | A normal governance migration creates the split between Authorizer governance and immutable tranche governance. | YES | INV-001 | N/A |
| 4 | External event | Key compromise of the retired governance address enables the stale authority path. | YES | INV-001 | N/A |
| 5 | User action sequence | No direct user path; users cannot call privileged hook rotation unless they are the stale governance address. | NO | N/A | N/A |

### S-2: Batch settle/report reverts
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | No path to rotate a tranche keeper without local management. | NO | N/A | N/A |
| 2 | Semi-trusted role | Accepted strategy manager calls inherited `setKeeper` to remove the batch keeper. | YES | INV-002 | N/A |
| 3 | Natural operation | Deployment or migration forgets to preserve the batch keeper on one tranche. | YES | INV-002 | N/A |
| 4 | External event | Keeper key loss does not by itself change strategy authorization; no direct path. | NO | N/A | N/A |
| 5 | User action sequence | Ordinary users cannot affect Yearn-local keeper state. | NO | N/A | N/A |

### S-3: Factory deploys stale configuration
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Anyone can call deployment functions, but cannot alter factory defaults. | NO | N/A | N/A |
| 2 | Semi-trusted role | Factory-local management fails to update or incorrectly updates defaults. | YES | INV-003 | N/A |
| 3 | Natural operation | Shared Authorizer migration completes while factory-local state remains unchanged. | YES | INV-003 | N/A |
| 4 | External event | Loss of the factory-management key can freeze stale defaults. | YES | INV-003 | N/A |
| 5 | User action sequence | Users can deploy from stale defaults, but only after the stale state already exists. | YES | INV-003 | N/A |

### S-4: Emergency authority severed
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | No path unless the attacker compromises strategy-local management. | NO | N/A | N/A |
| 2 | Semi-trusted role | Strategy manager accepts management and calls `setEmergencyAdmin`. | YES | INV-010 | N/A |
| 3 | Natural operation | Operational handoff to a manager creates a new authority domain that can drift later. | YES | INV-010 | N/A |
| 4 | External event | Compromised or unavailable local manager can leave shared emergency response ineffective. | YES | INV-010 | N/A |
| 5 | User action sequence | Users cannot set emergency admin through user-facing flows. | NO | N/A | N/A |

### S-5: Pre-settlement profit exists outside tranche NAV
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Directly deposit/donate to the main vault with controller as receiver, increasing controller vault shares. | YES | INV-011 / INV-008 | N/A |
| 2 | Semi-trusted role | Keeper delays `settle()` after observable Yearn profit. | YES | INV-008 | N/A |
| 3 | Natural operation | Yearn vault strategies earn profit between settlement cycles. | YES | INV-008 | N/A |
| 4 | External event | External strategy harvest or vault PPS movement increases controller vault value before settlement. | YES | INV-008 | N/A |
| 5 | User action sequence | Late depositor enters tranche before settlement and later captures allocated profit. | YES | INV-008 | N/A |

### S-6: Post-settle `pendingExcess` excluded until report
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot call `settle()` unless authorized; can only deposit into an existing gap. | YES | INV-007 | N/A |
| 2 | Semi-trusted role | Keeper calls standalone `settle()` and does not report every tranche. | YES | INV-007 | N/A |
| 3 | Natural operation | `settle()` and each tranche `report()` are separate public maintenance steps. | YES | INV-007 | N/A |
| 4 | External event | A report revert, missing keeper, or queue disruption prolongs the gap. | YES | INV-002 / INV-007 | N/A |
| 5 | User action sequence | Depositors enter during the gap and mint against stale NAV/caps. | YES | INV-007 | N/A |

### S-7: Pre-settlement loss claims stale
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | No direct state write; attacker can act as a fast withdrawing holder once loss is observable. | YES | INV-004 | N/A |
| 2 | Semi-trusted role | Keeper delays `settle()` after a known vault loss. | YES | INV-004 | N/A |
| 3 | Natural operation | Vault loss recognition can precede the next settlement cadence. | YES | INV-004 | N/A |
| 4 | External event | Strategy loss, vault shutdown, or market loss creates reduced backing before waterfall allocation. | YES | INV-004 | N/A |
| 5 | User action sequence | Holder withdraws/redeems before settlement and may shift loss to remaining capital. | YES | INV-004 / DEPTH-EXTERNAL-3 | N/A |

### S-8: `maxWithdraw` overstates executable withdraw
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | No privileged state write; attacker can only be an affected integrator/user. | YES | INV-006 | N/A |
| 2 | Semi-trusted role | Keeper/manager does not cause the mismatch directly. | NO | N/A | N/A |
| 3 | Natural operation | Vault queue/liquidity requires tolerated loss for delivery. | YES | INV-006 | N/A |
| 4 | External event | Yearn strategy loss creates a lossy withdrawal path. | YES | INV-006 | N/A |
| 5 | User action sequence | Router reads `maxWithdraw` then calls standard `withdraw()` with zero-loss default. | YES | INV-006 | N/A |

### S-9: Reserve sweep unit ambiguity
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot sweep reserve without governance. | NO | N/A | N/A |
| 2 | Semi-trusted role | Governance calls `withdrawReserve`, transferring shares and emitting `_shares`. | YES | INV-009 | N/A |
| 3 | Natural operation | Reserve migration or treasury sweep emits the ambiguous event. | YES | INV-009 | N/A |
| 4 | External event | Reserve-vault PPS moves away from 1:1, making the unit ambiguity economically material. | YES | INV-009 | N/A |
| 5 | User action sequence | Users do not trigger reserve sweeps. | NO | N/A | N/A |

### S-10: Cooldown consumption not event-replayable
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot mutate another holder's cooldown through direct hook calls. | NO | N/A | N/A |
| 2 | Semi-trusted role | Management parameter changes do not consume a user's bucket. | NO | N/A | N/A |
| 3 | Natural operation | Normal withdrawal after cooldown consumes the bucket silently. | YES | INV-005 | N/A |
| 4 | External event | Shutdown disables cooldown gating but does not create silent consumption alone. | NO | N/A | N/A |
| 5 | User action sequence | User starts cooldown then withdraws/redeems cooled shares. | YES | INV-005 | N/A |

### S-11: Profit auto-unfreeze lacks event
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot call `settle()` without keeper role; can only create/donate profit covered by other findings. | NO | N/A | N/A |
| 2 | Semi-trusted role | Keeper calls profitable `settle()` after a prior frozen state. | YES | INV-012 | N/A |
| 3 | Natural operation | System recovers from loss and later records profit. | YES | INV-012 | N/A |
| 4 | External event | Vault profit after a loss creates the condition for auto-unfreeze. | YES | INV-012 | N/A |
| 5 | User action sequence | Users cannot settle, but deposits/withdrawals may be interpreted against stale off-chain frozen state. | YES | INV-012 | N/A |

### S-12: Receiver-controller direct deposit bypass
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Deposit directly into the main vault with `_receiver == CONTROLLER` while `open == false`. | YES | INV-011 | N/A |
| 2 | Semi-trusted role | Management can open/allow deposits, but the bypass exists without the role. | YES | INV-011 | N/A |
| 3 | Natural operation | Reserve top-up is intended to use the controller receiver, but guarded by `reserveDepositInProgress`. | YES | SAFE / covered | N/A |
| 4 | External event | None required; only asset approval and vault availability. | NO | N/A | N/A |
| 5 | User action sequence | User supplies assets and creates forced vault shares for the controller. | YES | INV-011 | N/A |

### S-13: Cooldown share truncation
| # | Actor Category | Path to State S? | Reachable? | Existing Finding? | If Missing: New Finding |
|---|---|---|---|---|---|
| 1 | External attacker | Cannot truncate another account's cooldown unless controlling that account's shares. | NO | N/A | N/A |
| 2 | Semi-trusted role | Management cannot directly write user cooldown shares. | NO | N/A | N/A |
| 3 | Natural operation | Extreme share supply and normal cooldown call can hit the cast. | YES | DEPTH-EDGE-1 | N/A |
| 4 | External event | Share price or supply growth can make huge share balances more plausible, but does not call `startCooldown`. | YES | DEPTH-EDGE-1 | N/A |
| 5 | User action sequence | User with more than `type(uint128).max` shares calls `startCooldown`. | YES | DEPTH-EDGE-1 | N/A |

## Cross-State Interactions

| Interaction | Combined path | Existing coverage |
|---|---|---|
| S-2 enables S-6 persistence | Local manager removes the batch keeper from one tranche, causing `Keeper.settleAndReport()` to revert; operators may call `settle()` separately, leaving `pendingExcess` outside tranche NAV until manual reports succeed. | INV-002 + INV-007 |
| S-12 feeds S-5 / S-6 | A permissionless direct deposit with receiver equal to the controller mints main-vault shares to the controller, creating or increasing apparent vault profit that later becomes exploitable through stale pre-settlement NAV or post-settle `pendingExcess`. | INV-011 + INV-008 + INV-007 |
| S-5 followed by S-6 | Vault profit accrues before `settle()`, then `settle()` moves it into `pendingExcess` but tranche `report()` lags, producing two adjacent stale-pricing windows. | INV-008 + INV-007 |
| S-7 and S-8 share Yearn loss preconditions | A lossy Yearn path can both leave stale pre-settlement tranche claims and make `maxWithdraw()` report an amount that standard zero-loss `withdraw()` cannot execute; verification should separate economic loss shifting from pure revert behavior. | INV-004 + INV-006 + DEPTH-EXTERNAL-3 |
| S-1, S-2, S-4 authority drift cluster | Governance/management migration can leave old hook control, stale keeper authority, and severed emergency response in different authority domains. These are not merged because the exploit paths and fixes differ. | INV-001 + INV-002 + INV-010 |
| S-9 and S-11 observability cluster | Reserve unit ambiguity and silent auto-unfreeze both affect off-chain incident dashboards during reserve/frozen lifecycle operations, but fixes target different events. | INV-009 + INV-012 |

## Enabler Findings

No new `[EN-N]` findings were created. Every reachable path to a dangerous state either maps to an existing confirmed/partial finding or is an economic donation/normal-operation precondition already covered by INV-011, INV-008, INV-007, or INV-004. Total reachable enabler paths enumerated across the actor tables: 43.
