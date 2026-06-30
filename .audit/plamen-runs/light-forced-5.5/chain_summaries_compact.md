# Chain Summaries (extracted by driver)

### Source: depth_edge_case_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| DEPTH-EDGE-1 | `src/LockedTrancheStrategy.sol:156-169` | `uint256` cooldown input is stored as `uint128` without a range check | CONFIRMED | Low | User holds more than `type(uint128).max` locked-tranche shares | Cooldown storage/enforcement covers only truncated low bits |
| INV-007 edge recheck | `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106`, `src/Hook.sol:176-180` | Pending excess intentionally excluded from live NAV until report | Existing finding unchanged | Medium | `settle()` profit occurs before tranche `report()` | Deposit cap/share pricing lag persists |
| INV-004 edge recheck | `src/TrancheController.sol:413-437`, `src/Hook.sol:183-190` | User exits use main-vault deliverability, not settlement reserve | Existing finding unchanged | Medium | Observable Yearn loss before `settle()` | Fast redeemers can bear/pass timing-dependent loss allocation |

DONE: 1 new findings, 3 combinations, 4 coverage gaps, 0 REFUTED updates

---

### Source: depth_external_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------:|---------|----------|-------------------|-------------------|
| DEPTH-EXTERNAL-1 | `TrancheController.sol:447-518`; `TrancheStrategy.sol:97-106`; `Hook.sol:176-302` | Settled or accrued Yearn profit is excluded from tranche pricing/caps until report | CONFIRMED duplicate/refinement | Medium | Keeper/report sequencing gap | Profit dilution and cap over-admission |
| DEPTH-EXTERNAL-2 | `Hook.sol:183-190`; `TrancheController.sol:333-336`; `TokenizedStrategy.sol:580-620`; `VaultV3.vy:2087-2124` | Withdraw cap uses lenient redeem-oriented Yearn capacity while standard withdraw defaults to zero loss | CONFIRMED duplicate/refinement | Medium | Main vault lossy withdrawal path | ERC4626 maxWithdraw overstatement/revert |
| DEPTH-EXTERNAL-3 | `TrancheController.sol:413-437`; `TokenizedStrategy.sol:1133-1190`; `VaultV3.vy:772-929` | Inventory loss-exit claim omitted redeemer loss/revert semantics | PARTIAL / CONTESTED | Informational | Pre-settlement recognized Yearn loss | Evidence gap for loss-free junior exit |
| DEPTH-EXTERNAL-4 | `TrancheStrategy.sol:46-82`; `TrancheFactory.sol:89-101`; `TokenizedStrategy.sol:1826-1869`; `Keeper.sol:19-28` | Shared Authorizer and Yearn strategy-local authorities can diverge | CONFIRMED grouping | Medium | Governance/management handoff or local rotation | Hook/emergency/keeper authority drift |

---

### Source: depth_state_trace_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| DEPTH-STATE-1 / INV-007 | `TrancheController.sol:447-457`, `497-518`; `Hook.sol:298-302` | `pendingExcess` assigned by settle is omitted from strategy NAV and cap current-assets until report | CONFIRMED | Medium | Keeper calls settle without immediate report; deposits remain open | Existing holders diluted; cap admits extra deposits |
| INV-008 | `TrancheStrategy.sol:97-106`; `TrancheController.sol:482-563` | External vault profit is not assigned to tranche accounting until settle | CONFIRMED | Medium | Vault profit observable before settlement | Late depositor captures pre-earned profit |
| DEPTH-STATE-2 / INV-001 | `TrancheStrategy.sol:46-80`; `Authorizer.sol:93-127` | Tranche hook authority uses immutable governance instead of shared Authorizer role | CONFIRMED | High | Shared governance handoff completed | Old governor can rotate live tranche hooks |
| INV-003 | `TrancheFactory.sol:23-101`; `Authorizer.sol:52-72` | Factory deployment defaults are local state, not Authorizer-sourced | CONFIRMED | Medium | Operational role/default migration | New deployments inherit stale config |
| INV-010 | `TrancheFactory.sol:97-101`; Yearn-local strategy admin surface | Emergency admin set once and mutable in Yearn-local management domain | CONFIRMED | Medium | Strategy manager accepts management | Shared emergency response can be severed |
| DEPTH-STATE-3 / INV-005 | `LockedTrancheStrategy.sol:156-176`, `196-210` | Cooldown consumption mutates bucket without lifecycle event | CONFIRMED | Medium | User withdraws/redeems cooled shares | Event-only cooldown reconstruction is lossy |
| INV-006 | `Hook.sol:183-190`; Yearn withdraw semantics | Tranche cap uses redeem-oriented deliverability while inherited withdraw may use zero max loss | CONFIRMED | Medium | Yearn loss semantics on standard withdraw | Integrators see overstated maxWithdraw |
| DEPTH-STATE-4 / INV-009 | `TrancheController.sol:280-288`, `338-345` | Reserve sweep transfers shares but event amount is generic | CONFIRMED | Medium | Reserve share price not 1:1 | Off-chain reserve movement misread |
| INV-004 | `TrancheController.sol:413-437`, `482-563` | Withdrawals can occur before loss waterfall settlement updates claims | CONFIRMED | Medium | Loss known before keeper settlement | Fast redeemers avoid junior loss allocation |
| INV-011 | `Hook.sol:196-208`, `227-244` | Direct main-vault receiver=controller bypasses open/allowed gate | CONFIRMED | Low | Caller donates into main vault for controller | Forced accounting injection / policy bypass |
| INV-012 | `TrancheController.sol:255-263`, `497-515` | Profit-path unfreeze omits matching event emitted by manual unfreeze | CONFIRMED | Low | Frozen tranche later settles profitably | Event-only frozen state stale |
| Hook bucket direct-call check | `Hook.sol:222-259`, `277-285` | Buckets keyed by `msg.sender`, not user-supplied target | REFUTED as live vuln | Informational | Attacker calls hook directly | Only attacker's own bucket consumed |

---

### Source: depth_token_flow_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------:|---------|----------|-------------------|-------------------|
| INV-004 | `src/TrancheController.sol:413`, `src/Hook.sol:183`, `src/TrancheStrategy.sol:148` | Withdraw caps trust stale tranche claims before loss waterfall settlement | CONFIRMED | Medium | Keeper settlement gap after observable vault loss | Junior exits debit stale baseline and leave loss to slower capital |
| INV-005 | `src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:206` | Burned cooled shares are consumed silently after withdraw | CONFIRMED | Medium | Locked tranche withdrawal/redeem burns shares from an active cooldown bucket | Event-only replay cannot reconstruct cooldown consumption |
| INV-006 | `src/Hook.sol:183`, `src/TrancheController.sol:333`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:580` | Tranche cap uses redeem-oriented vault capacity while standard withdraw uses stricter loss defaults | CONFIRMED | Medium | Yearn path can deliver only with tolerated loss | `maxWithdraw()` can advertise an amount that `withdraw()` reverts |
| INV-007 | `src/TrancheController.sol:447`, `src/TrancheController.sol:497`, `src/TrancheStrategy.sol:97`, `src/Hook.sol:176` | `pendingExcess` is assigned economic profit but excluded from live share pricing and cap metering until report | CONFIRMED | Medium | Profitable `settle()` occurs without same-tx tranche `report()` | Deposits in the gap mint at stale PPS and caps admit extra capital |
| INV-008 | `src/TrancheStrategy.sol:97`, `src/TrancheController.sol:329`, `src/TrancheController.sol:482` | External Yearn profit is not in tranche NAV until keeper settlement | CONFIRMED | Medium | Main vault shares appreciate before `settle()` | Late deposits buy stale tranche PPS and capture accrued profit |
| INV-009 | `src/TrancheController.sol:280`, `src/TrancheController.sol:338` | Reserve sweep event amount is reserve-vault shares while nearby reserve views are asset-denominated | CONFIRMED | Medium | Reserve ERC4626 share price differs from 1:1 | Off-chain reserve accounting can misclassify swept value |
| INV-011 | `src/Hook.sol:196`, `src/Hook.sol:227` | Main-vault direct deposit gate exempts receiver `controller` outside reserve top-up | CONFIRMED | Low | Main vault is gated but attacker deposits with receiver = controller | Forced donation mints vault shares to controller and perturbs settlement/caps |
| TF-SAFE-001 | `src/Hook.sol:222`, `src/Hook.sol:249`, `src/Hook.sol:277` | Permissionless hook calls consume only the caller's own bucket | SAFE / COVERED | Informational | Attacker directly calls `post_deposit` or `post_withdraw` | No victim bucket mutation because bucket key is `msg.sender` |
| TF-SAFE-002 | `src/TrancheController.sol:574`, `src/TrancheController.sol:581` | Reserve draw flag is set only around main-vault deposit and reverts atomically on failure | SAFE / COVERED | Informational | Reserve redeem succeeds but main-vault deposit reverts | No persistent `reserveDepositInProgress` state after transaction revert |

