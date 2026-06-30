# Report Index

## Report Header Info
- Project Name: ytranche
- Date: 2026-06-25
- Components: TrancheController, Hook, TrancheStrategy, LockedTrancheStrategy, TrancheFactory, VaultV3WithdrawLimit, Authorizer, EmergencyAdmin, Keeper
- Build / Bake Status: `forge build` succeeded; `forge test` passed (104 passed, 0 failed, 1 skipped); Slither and Medusa unavailable in this runtime

## Summary Counts
| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 5 |
| Medium | 7 |
| Low | 2 |
| Informational | 0 |

## Master Finding Index

| Report ID | Title | Severity | Location | Verification | Trust Adj. | Internal Hypothesis |
|-----------|-------|----------|----------|--------------|-----------|--------------------|
| H-01 | Empty tranches can accumulate realized assets and hand them to the first depositor | High | src/TrancheController.sol:188-203, src/TrancheController.sol:447-455, lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/flattened/FlatTokenizedStrategy.sol:2175-2183 (+2 more) | CONTESTED | - | H-01 |
| H-02 | Pre-settlement redemptions bypass tranche seniority and let faster junior exits outrun coverage | High | src/TrancheController.sol:363-380, src/TrancheController.sol:413-436, src/Hook.sol:183-189 | CONTESTED | - | H-07 |
| H-03 | Governance handoff leaves live tranche hook rotation under the old governor | High | src/periphery/Authorizer.sol:91-127, src/TrancheStrategy.sol:60-80, src/TrancheFactory.sol:50-85 | CONTESTED | - | H-03 |
| H-04 | Tranche-local Yearn management stays outside central Authorizer control | High | src/TrancheStrategy.sol:109-113, src/LockedTrancheStrategy.sol:107-118, lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1502-1579 | CONTESTED | - | H-04 |
| H-05 | Automatic reserve consumption during loss settlement is not emitted | High | src/TrancheController.sol:523-529, src/TrancheController.sol:574-585 (+1 more) | CONTESTED | - | H-12 |
| M-01 | Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit | Medium | src/TrancheController.sol:188-213, src/TrancheController.sol:244-252, src/TrancheController.sol:482-518 | CONTESTED | - | H-02 |
| M-02 | Reserve accounting assumes synchronous ERC4626 redeemability that governance cannot enforce | Medium | src/TrancheController.sol:216-229, src/TrancheController.sol:338-341, src/TrancheController.sol:523-529 (+2 more) | CONTESTED | - | H-05 |
| M-03 | Keeper settleAndReport can roll back settlement on one tranche report failure | Medium | src/periphery/Keeper.sol:19-28, src/TrancheStrategy.sol:101-106, lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:93-97, lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol:138-168 | CONTESTED | - | H-06 |
| M-04 | Controller solvency views expose main-vault NAV as if it were current executable liquidity | Medium | src/TrancheController.sol:328-380, src/Hook.sol:183-190 | CONTESTED | - | H-15 |
| M-05 | Factory performance fee recipient configuration is dead and new tranches default fees to the factory | Medium | src/TrancheFactory.sol:26-28, src/TrancheFactory.sol:89-100 | CONTESTED | - | H-11 |
| M-06 | Emergency wrapper executes critical actions without canonical protocol logs | Medium | src/periphery/EmergencyAdmin.sol:34-58 | CONTESTED | - | H-13 |
| M-07 | Silent priority rewiring when inserting a tranche breaks log-only reconstruction of waterfall seniority | Medium | src/TrancheController.sol:181-213 | CONTESTED | - | H-14 |
| L-01 | Expired cooldown records stop being withdrawable but continue to lock transfers | Low | src/LockedTrancheStrategy.sol:137-145, src/LockedTrancheStrategy.sol:213-231 | UNVERIFIED | - | H-08 |
| L-02 | Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure | Low | src/Hook.sol:176-180, src/Hook.sol:298-302 | UNVERIFIED | - | H-09 |

## Tier Assignments

### Critical+High Tier (for Opus writer)
- H-01 -> H-01 (`verify_H-01.md`)
- H-02 -> H-07 (`verify_H-07.md`)
- H-03 -> H-03 (`verify_H-03.md`)
- H-04 -> H-04 (`verify_H-04.md`)
- H-05 -> H-12 (`verify_H-12.md`)

### Medium Tier (for Sonnet writer)
- M-01 -> H-02 (`verify_H-02.md`)
- M-02 -> H-05 (`verify_H-05.md`)
- M-03 -> H-06 (`verify_H-06.md`)
- M-04 -> H-15 (`verify_H-15.md`)
- M-05 -> H-11 (`verify_H-11.md`)
- M-06 -> H-13 (`verify_H-13.md`)
- M-07 -> H-14 (`verify_H-14.md`)

### Low+Info Tier (for Sonnet writer)
- L-01 -> H-08 (hypothesis-only; no `verify_H-08.md` present)
- L-02 -> H-09 (hypothesis-only; no `verify_H-09.md` present)

## Consolidation Map
| Report ID | Consolidated From | Consolidation Reason |
|-----------|------------------|---------------------|
| H-01 | H-01, VS-001, INV-002, INV-004, INV-19, SGI-1, DT-1, DEPTH-STATE-1, DEPTH-EDGE-1 | Same stale-pricing / zero-supply capture root cause and same fix area around `settle`, `realizeExcess`, and tranche share-pricing. Zero-supply capture is a boundary condition of the same broken invariant: economically committed value is excluded from live mint pricing until `report()`. |
| H-03 | H-03, VS-003, INV-003, DEPTH-STATE-3 | Same authority-boundary defect: tranche hook control remains pinned to immutable tranche governance after Authorizer handoff. Same fix pattern: rotate or indirect hook authority through the live governance plane. |
| H-05 | H-12, INV-001, INV-011 | Same settlement telemetry root cause and same fix pattern: emit tranche- and reserve-granular events for reserve draw, pending-excess staging, and unfreeze transitions. No distinct terminal mechanism is lost by writing this as one settlement observability finding. |
| M-01 | H-02, VS-002, INV-009, INV-24, DEPTH-STATE-2, C-EDGE-1 | Same mutable unsettled-profit allocation defect and same fix area in tranche insertion / excess-share mutation before delayed settlement. `INV-24` is a verification-queue duplicate of H-02 and adds no distinct branch precondition or terminal mechanism beyond the canonical H-02 description. |
| M-02 | H-05, VS-004, INV-012, INV-013, INV-22, DT-2, DEPTH-STATE-4, EXT-002 | Same reserve-deliverability root cause and same fix pattern: do not count reserve value as settlement backing unless executable redeemability and redeposit liveness are enforced. The paused-main-vault branch is retained as an external liveness mechanism within the same shared defect. |
| M-03 | H-06, VS-005, INV-23, EXT-001 | Same helper atomicity / rollback defect and same fix pattern in `Keeper.settleAndReport()`. External and inventory rows are supporting proofs, not separate vulnerabilities. |
| L-01 | H-08, VS-006, INV-015, DT-3, DEPTH-STATE-5, DEPTH-EDGE-2 | Same cooldown lifecycle mismatch and same fix pattern: align cooldown expiry handling across withdrawal eligibility and transfer-lock enforcement. The absorbed rows all preserve the same terminal mechanism: expired cooldown records still lock transfers. |
| L-02 | H-09, VS-007, INV-018, DT-4 | Same ingress headroom accounting defect and same fix area in `Hook._vaultDepositLimit`. Third-party direct Yearn deposits are the enabling branch, not a separate root cause. |

## Cross-Reference Map
| Report ID | References | Context |
|-----------|-----------|---------|
| H-01 | M-01 | Compound path CH-01: mutable unsettled-profit allocation can be used to feed the stale-NAV / zero-supply capture path promoted as H-01. |
| H-02 | M-02 | Compound path CH-02: optimistic reserve accounting amplifies the pre-settlement seniority-bypass exit path promoted as H-02. |
| H-03 | L-02, H-02 | Design-context amplification only: stale hook governance can retune ingress or egress policy and worsen the conditions behind L-02 and H-02, but no standalone chain report ID was promoted. |

## Excluded Findings (for Appendix A)
| Internal ID | Severity | Title | Exclusion Reason (APPENDIX_ONLY / DROP_* / FALSE_POSITIVE / DUPLICATE OF X-NN / MERGE_INTO X-NN only) |
|-------------|----------|-------|---------------------------------------------------------------------------------------------------------|
| H-10 | Low | Cooldown records store share and time fields through narrowing casts without upper-bound enforcement | APPENDIX_ONLY: low-severity bounds-enforcement hardening item from the blind-spot lane; bounded inputs do not show a separate verifier-backed loss path beyond defensive parameter validation. |
| H-16 | Low | Factory changes to future deployment defaults are silent in logs | APPENDIX_ONLY: true observability issue for future deployments, but it is traceability-only and lower priority than the client-body findings already covering live accounting, authority, and reserve semantics. |
| H-17 | Low | Cooldown readiness surfaces nominal asset value that still depends on hook and Yearn deliverability | APPENDIX_ONLY: true UX/integration warning, but it is weaker client-body material than H-15 and H-08 and does not add a distinct live exploit mechanism. |
