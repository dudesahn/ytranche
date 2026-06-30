# Chain Summaries (extracted by driver)

### Source: depth_edge_case_findings.md

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DEPTH-EDGE-1 | `TrancheController.sol:497-514`, `FlatTokenizedStrategy.sol:2175-2183` | Controller can realize profit into a zero-supply tranche while Yearn first deposit mints 1:1 | CONFIRMED | High | Empty registered tranche with positive excess share and realized profit | First depositor owns prior baseline and can redeem it |
| DEPTH-EDGE-2 | `LockedTrancheStrategy.sol:130-145`, `LockedTrancheStrategy.sol:213-231` | Withdrawal expiry predicate is not mirrored in transfer-lock predicate | CONFIRMED | Low | User misses cooldown withdrawal window with nonzero cooled shares | Transfers remain blocked until explicit cleanup |
| C-EDGE-1 | settlement/report ordering | Stale pending-excess and tranche insertion/retune can feed the zero-supply capture state | ABSORBED | High | Delayed settle/report plus empty tranche profit allocation | Amplifies DEPTH-EDGE-1 capture amount/timing |
| INV-012/013 reserve edge update | `TrancheController.sol:523-585` | Reserve value is a semi-trusted ERC4626 view but settlement needs live redeem plus main-vault deposit | CONFIRMED-INVENTORY | Medium | Positive reserve with limited redeemability or paused main vault | Settlement stalls or reserve coverage is overstated |

---

### Source: depth_external_findings.md

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| EXT-001 | `Keeper.sol:19-26`; `BaseHealthCheck.sol:138-168` | Atomic helper makes controller settlement depend on every tranche report health-check succeeding | Confirmed | Medium | Operational configuration / inherited strategy report boundary | Settlement rollback and delayed loss/profit recognition |
| EXT-002 | `TrancheController.sol:220-227,523-529,574-585`; `IReserveVault.sol:4-13` | Reserve value is counted as backing without enforcing synchronous redeemability or main-vault redeposit liveness | Confirmed | Medium | External ERC4626 / Yearn vault liveness | Overstated coverage, partial reserve absorption, or settlement revert |
| INV-018 | `Hook.sol:176-180,298-302` | Main-vault aggregate deposit cap keys off total vault assets including third-party deposits | Confirmed existing | Low | Open direct main-vault deposit | Tranche ingress denial |
| INV-015 | `LockedTrancheStrategy.sol:137-145,213-231` | Expired cooldown record is not withdrawable but still transfer-blocks stored shares | Confirmed existing | Low | User misses withdrawal window | Transfer friction until cancel/restart |
| Hook bucket keying candidate | `Hook.sol:227-259`; `TrancheStrategy.sol:111-123` | Caller-keyed buckets depend on expected tranche/vault caller identity | No new live finding | Informational | Yearn/tranche hook call-path alignment | Dependency drift risk only |
| Withdraw deliverability candidate | `TrancheController.sol:413-436`; `Hook.sol:183-190` | Withdrawals use main-vault deliverability rather than tranche coverage or reserve backing | Existing coverage only | Informational | Yearn liquidity stress | UX/integration mismatch, not new exploit |
| Cooldown nominal value candidate | `LockedTrancheStrategy.sol:130-145` | Cooled shares convert to current asset value but still require hook/vault deliverability | Existing coverage only | Informational | Matured cooldown during stress | Nominal-readiness mismatch |
| Authority boundary candidate | `TrancheStrategy.sol:77-83`; `Authorizer.sol:75-127` | Tranche hook rotation uses immutable governance outside shared Authorizer handoff | Existing confirmed | High | Governance handoff | Stale governor retains hook power |
| Yearn withdraw-limit mirror candidate | `VaultV3WithdrawLimit.sol:17-70`; `Hook.sol:211-219` | Local queue/loss mirror must stay aligned with deployed Yearn semantics | Unresolved dependency risk | Informational | Upstream Yearn semantic drift | Hook cap mismatch |

---

### Source: depth_state_trace_findings.md

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DEPTH-STATE-1 | TrancheController.sol:447-457; 497-518; TrancheStrategy.sol:97-106 | `pendingExcess` is a claim in settlement reads but excluded from share-pricing reads until report | CONFIRMED | High | Keeper/report ordering delay | Incumbent profit diluted to post-settle depositor |
| DEPTH-STATE-2 | TrancheController.sol:181-213; 244-252; 497-518 | Current excess-share/order map allocates all accumulated unsettled PnL | CONFIRMED | Medium | Governance retunes before delayed settlement | Historical profit reassigned |
| DEPTH-STATE-3 | Authorizer.sol:91-127; TrancheStrategy.sol:60-80 | Tranche hook rotation reads immutable governance instead of Authorizer | CONFIRMED | High | Governance handoff or stale key compromise | Old governor retains hook-rotation capability |
| DEPTH-STATE-4 | TrancheController.sol:216-229; 338-346; 523-529; 574-585 | Same-asset reserve value is counted as backing without enforcing synchronous redeem/deposit liveness | CONFIRMED | Medium | Illiquid reserve or main vault deposit disabled | Reserve support shortfall or settlement revert |
| DEPTH-STATE-5 | LockedTrancheStrategy.sol:137-145; 213-231 | Expiry check exists in withdraw limit but not transfer lock | CONFIRMED | Low | User misses withdrawal window | Shares remain transfer-locked until clear/overwrite |
| INV-001 | TrancheController.sol:523-529; 574-585 | Reserve draw lacks granular event | INFO/covered | High | Loss settlement with reserve | Observability gap only |
| INV-005 | TrancheController.sol:363-380; 413-436; Hook.sol:183-189 | Withdrawal path ignores tranche coverage priority before settlement | CONFIRMED/covered | High | Stress window before keeper settlement | Faster exits consume shared main-vault liquidity |
| INV-006 | TrancheStrategy.sol:109-113; LockedTrancheStrategy.sol:107-118 | Yearn local management is separate from Authorizer | CONFIRMED/covered | High | Local manager drift | Ongoing tranche-local operational power |
| INV-007 | TrancheController.sol:328-380; Hook.sol:183-190 | Solvency views use NAV, not executable liquidity | INFO/covered | Medium | Yearn liquidity constrained | Integrator liquidity misread |
| INV-008 | EmergencyAdmin.sol:34-58 | Emergency wrapper lacks wrapper-level logs | INFO/covered | Medium | Emergency action | Forensic/monitoring gap |
| INV-010 | TrancheFactory.sol:26-28; 89-100 | Factory stores but does not apply fee recipient | CONFIRMED/covered | Medium | Fresh tranche deployment | Fee route misconfiguration |
| INV-011 | TrancheController.sol:447-457; 482-518 | Profit settlement lacks tranche-granular unfreeze/pending events | INFO/covered | Medium | Profit settlement | Monitoring gap |
| INV-014 | TrancheController.sol:181-213 | Priority insertion shifts incumbents silently | INFO/covered | Medium | Mid-list registration | Log-only seniority reconstruction gap |
| INV-016 | TrancheFactory.sol:89-95 | Future operator defaults change silently | INFO/covered | Low | Factory default update | Deployment traceability gap |
| INV-017 | LockedTrancheStrategy.sol:130-145; 156-167 | Cooldown readiness is nominal share-to-asset value, not cash guarantee | INFO/covered | Low | Yearn liquidity stress | UX/integration misread |
| INV-018 | Hook.sol:176-180; 298-302 | Main-vault aggregate cap reads totalAssets including direct deposits | CONFIRMED/covered | Low | Direct Yearn deposits allowed | Tranche ingress capacity exhausted |
| INV-002 | TrancheController.sol:188-203; 447-455 | Empty tranche can receive/realize value before first depositor mints | CONFIRMED/covered | High | Registered zero-supply tranche with pending/realized assets | First depositor captures stranded value |
| INV-012/013 | TrancheController reserve paths | Reserve assumptions depend on external ERC4626 and main-vault lifecycle | CONFIRMED in DEPTH-STATE-4 | Medium | Reserve/main-vault liveness mismatch | Loss support unavailable |

---

### Source: depth_token_flow_findings.md

## Chain Summary (MANDATORY)

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| DT-1 | TrancheController.sol:447 / TrancheStrategy.sol:97 | Pending excess is excluded from deposit pricing until report realizes it | CONFIRMED | High | TIMING / STATE | BALANCE / STATE |
| DT-2 | TrancheController.sol:220 / 339 / 523 | Same-asset reserve setter does not enforce synchronous redeemability assumed by settlement | CONFIRMED | Medium | EXTERNAL / STATE | BALANCE / STATE |
| DT-3 | LockedTrancheStrategy.sol:130 / 214 | Transfer lock ignores cooldown expiry while withdrawal limit honors it | CONFIRMED | Low | TIMING / STATE | STATE |
| DT-4 | Hook.sol:176 / 298 | Shared deposit cap uses whole main-vault `totalAssets`, including non-controller deposits | CONFIRMED | Low | ACCESS / BALANCE | BALANCE / STATE |

Coverage: 8/8 finding cards.

Covered cards: INV-002, INV-004, INV-005, INV-012, INV-013, INV-015, INV-017, INV-018.

---

### Source: blind_spot_a_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| BSA-001 | `src/LockedTrancheStrategy.sol:114-118`, `src/LockedTrancheStrategy.sol:156-169` | Unbounded `withdrawalWindow` and `_shares` are stored through narrowing casts into cooldown records. | Live | Low | Trusted-operator misconfiguration or oversized share balance | Cooldown timing/share lock state diverges from accepted parameters |
| SAFE-001 | `src/TrancheController.sol:400`, `src/TrancheController.sol:436` | Local ERC20 transfers use SafeERC20 wrappers. | SAFE | Informational | Standard SafeERC20-compatible token | Transfer return-value handling does not create a local issue |
| SAFE-002 | `src/TrancheController.sol:220-223`, `src/TrancheController.sol:328-346` | Accounting uses one same-asset unit and ERC4626 asset conversions. | SAFE | Informational | Same-asset vault configuration | No decimals normalization mismatch found |
| SAFE-003 | `src/TrancheController.sol:391-401`, `src/TrancheController.sol:271-277` | Ingress uses requested amounts, so nonstandard token behavior is a deployment precondition. | SAFE | Informational | Conventional non-rebasing, non-fee-on-transfer asset | No additional live issue under stated precondition |
| SAFE-004 | `src/TrancheController.sol:523-528`, `src/TrancheController.sol:574-583` | Reserve settlement uses share-exact redeem and received-asset delta. | SAFE | Informational | Honest synchronous same-asset ERC4626 reserve | Rounding does not overstate actual reserve draw locally |
| SAFE-005 | `src/Hook.sol:183-190`, `src/TrancheController.sol:430-436` | Tranche exits are capped by controller max redeem and balance-delta delivery. | SAFE | Informational | Yearn V3 semantics match local assumptions | No local withdraw-limit overdelivery found |
| SAFE-006 | `src/TrancheController.sol:188-198`, `src/LockedTrancheStrategy.sol:95-118` | Arithmetic-sensitive economic params are mostly bounded; missing window upper bound is BSA-001. | SAFE | Informational | Trusted governance/management | No additional parameter arithmetic issue found |
| SAFE-007 | `src/TrancheController.sol:391-457`, `src/LockedTrancheStrategy.sol:156-169` | Zero/dust paths mostly short-circuit or rely on ERC4626 rounding. | SAFE | Informational | Standard ERC4626 rounding and conventional asset units | No extra dust exploit found |

---

### Source: blind_spot_b_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SAFE-B-01 | src/TrancheController.sol:86, src/TrancheController.sol:391, src/TrancheController.sol:413, src/TrancheController.sol:447 | Accounting write entrypoints are restricted to registered tranche callers. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-02 | src/Hook.sol:196, src/Hook.sol:227, src/Hook.sol:249, src/Hook.sol:298 | Hook callbacks key buckets by `msg.sender`; public calls can only consume caller-local buckets. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-03 | src/TrancheStrategy.sol:89, src/TrancheStrategy.sol:101, lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:19 | Local strategy overrides preserve Yearn hook ordering and rely on inherited nonReentrant ERC4626/report entries. | SAFE | Informational | ACCESS | STATE |
| SAFE-B-04 | src/periphery/Keeper.sol:19, src/periphery/Keeper.sol:20, src/periphery/Keeper.sol:24 | Keeper helper enforces settle-before-report ordering for its batch path. | SAFE | Informational | ACCESS | TIMING |
| SAFE-B-05 | src/TrancheController.sol:220, src/TrancheController.sol:271, src/TrancheController.sol:574, src/Hook.sol:196 | Reserve bridge bypass is narrow and identity/sentinel gated; broader reserve limitations are already inventoried. | SAFE | Informational | EXTERNAL | STATE |
| SAFE-B-06 | src/periphery/Authorizer.sol:75, src/TrancheStrategy.sol:77, src/periphery/EmergencyAdmin.sol:34 | Multi-plane authority drift exists, but the distinct root causes are already covered in inventory. | SAFE | Informational | ACCESS | ACCESS |

---

### Source: blind_spot_c_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| BSC-SAFE-001 | `src/periphery/Authorizer.sol:93`, `src/periphery/Authorizer.sol:114`, `src/periphery/Authorizer.sol:140` | Core role handoff is two-step, single-holder, and renounce-disabled for governance/default-admin. | SAFE | Informational | Trusted role admin action | Core role remains single-holder after claim |
| BSC-SAFE-002 | `src/Hook.sol:118`, `src/Hook.sol:134`, `src/Hook.sol:143`, `src/Hook.sol:156`, `src/Hook.sol:163` | Hook policy setters are gated by `MANAGEMENT_ROLE` through Authorizer; no non-admin config write path found. | SAFE | Informational | Management/governance authorization | Policy mappings update only by authorized caller |
| BSC-SAFE-003 | `src/Hook.sol:196`, `src/Hook.sol:227`, `src/Hook.sol:249`, `src/Hook.sol:298` | Hook callbacks are public but consume buckets by `msg.sender`, not by untrusted sender/owner/receiver parameters. | SAFE | Informational | Actual caller identity is vault/tranche for intended flows | Untrusted parameters cannot charge/bypass another bucket |
| BSC-SAFE-004 | `src/TrancheController.sol:86`, `src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447` | State-changing accounting hooks require `tranches[msg.sender].registered`; user-provided tranche address views do not mutate state. | SAFE | Informational | Governance-registered tranche caller | Controller accounting writes are reachable only by registered tranche addresses |
| BSC-SAFE-005 | `src/LockedTrancheStrategy.sol:156`, `src/LockedTrancheStrategy.sol:172`, `src/LockedTrancheStrategy.sol:196`, `src/LockedTrancheStrategy.sol:214` | Cooldown lifecycle is reachable by the share owner and bounded by balance, maturity, expiry, and post-withdraw burn-down. | SAFE | Informational | User owns shares and cooldown is enabled | Cooled shares are reserved or consumed according to local bucket state |
| BSC-SAFE-006 | `src/TrancheFactory.sol:50`, `src/TrancheFactory.sol:64`, `src/TrancheController.sol:164`, `src/TrancheController.sol:181` | Permissionless factory deployment does not by itself authorize controller accounting; separate governance registration is required. | SAFE | Informational | Governance registration after deployment | Factory-created lookalikes cannot mutate controller until registered |

---

### Source: validation_sweep_findings.md

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| VS-001 | `TrancheController.sol:322-356,447-457,497-514`; `TrancheStrategy.sol:97-106` | Pending excess is a claim in settlement views but excluded from share pricing until report | CONFIRMED | High | TIMING / STATE | BALANCE / STATE |
| VS-002 | `TrancheController.sol:181-213,244-252,482-518` | Current tranche order/excess-share map allocates all accumulated unsettled PnL | CONFIRMED | Medium | GOVERNANCE / TIMING | BALANCE / STATE |
| VS-003 | `Authorizer.sol:75-127`; `TrancheStrategy.sol:46-83`; `TrancheFactory.sol:50-85` | Existing tranches use immutable governance for hook rotation outside Authorizer handoff | CONFIRMED | High | GOVERNANCE HANDOFF / STALE KEY | ACCESS / STATE |
| VS-004 | `TrancheController.sol:220-227,338-346,523-529,574-585` | Reserve value is counted as backing without enforcing synchronous redeem plus main-vault redeposit liveness | CONFIRMED | Medium | EXTERNAL / STATE | BALANCE / STATE / LIVENESS |
| VS-005 | `Keeper.sol:19-28`; `TrancheStrategy.sol:101-106`; `BaseHooks.sol:93-97`; `BaseHealthCheck.sol:138-168` | Atomic helper makes settlement depend on every tranche report health check succeeding | CONFIRMED | Medium | OPERATIONAL CONFIGURATION / INHERITED REPORT BOUNDARY | STATE ROLLBACK / DELAYED RECOGNITION |
| VS-006 | `LockedTrancheStrategy.sol:130-145,156-176,213-231` | Withdraw expiry predicate is not mirrored by transfer-lock predicate | CONFIRMED | Low | TIMING / STATE | STATE / AVAILABILITY |
| VS-007 | `Hook.sol:176-180,196-208,298-302` | Main-vault aggregate deposit cap reads total vault assets including third-party deposits | CONFIRMED | Low | ACCESS / BALANCE | BALANCE / AVAILABILITY |
| SAFE-001 | `TrancheController.sol:397,426,455,513,542,548,601-603` | Controller write sites were complete for baseline/pending/accrual fields | SAFE | Informational | N/A | N/A |
| SAFE-002 | `Hook.sol:196-199,235-240`; `TrancheController.sol:581-584` | Reserve bridge sentinel predicates align across controller and Hook local code | SAFE | Informational | N/A | N/A |
| SAFE-003 | `Hook.sol:222-258`; `TrancheStrategy.sol:111-123` | Hook bucket metering is consistently caller-keyed in local call paths | SAFE | Informational | N/A | N/A |
| SAFE-004 | `LockedTrancheStrategy.sol:107-119,156-176,196-210` | Cooldown record write sites are complete | SAFE | Informational | N/A | N/A |

Coverage: 18 inventory findings cross-checked; 7 live sweep findings retained; 4 SAFE rows included in chain summary plus additional consistency rows above.

---

### Source: niche_semantic_gap_findings.md

## Chain Summary (MANDATORY)
| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|---|---|---|---|---|---|---|
| SGI-1 | `TrancheController.sol:511`, `TrancheStrategy.sol:97`, `TrancheController.sol:451` | Profitable `settle()` assigns `pendingExcess` while ERC4626 deposit pricing reads `liveAssets` that excludes it until later `report()`. | EXPLOITABLE | Medium | Positive pending excess plus non-atomic settle/report window plus deposit capacity | Old holders' already-assigned profit is diluted to entrants who deposit before realization |

