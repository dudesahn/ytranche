# Report Index

## Report Header Info
- Project Name: ytranche
- Date: 2026-06-25
- Components: `Hook.sol`, `LockedTrancheStrategy.sol`, `TrancheController.sol`, `TrancheFactory.sol`, `TrancheStrategy.sol`, interfaces, `VaultV3WithdrawLimit.sol`, and periphery authority/keeper/emergency contracts from `contract_inventory.md`.
- Build / Bake Status: Foundry `forge build --no-auto-detect` succeeded. Compilation was skipped as unchanged; forge lint reported unsafe `uint128` casts in `LockedTrancheStrategy.sol`, import style notes, and mixed-case hook interface naming.

## Summary Counts
| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 1 |
| Medium | 9 |
| Low | 3 |
| Informational | 0 |

## Master Finding Index

| Report ID | Title | Severity | Location | Verification | Trust Adj. | Internal Hypothesis |
|-----------|-------|----------|----------|--------------|-----------|--------------------|
| H-01 | Governance handoff does not migrate tranche hook authority | High | `src/TrancheStrategy.sol:46-82`; `src/TrancheFactory.sol:50-76`; `src/periphery/Authorizer.sol:52-127` | CONFIRMED `[CODE-TRACE]` via `verify_H-1.md` | - | H-1 |
| M-01 | Pre-settlement deposits can capture already-earned Yearn vault profit at stale tranche PPS | Medium | `src/TrancheStrategy.sol:97-106`; `src/TrancheController.sol:318-357`; `src/TrancheController.sol:482-563` | CONFIRMED `[CODE-TRACE]` via `verify_H-5.md` | - | H-5 |
| M-02 | Pending excess is excluded from tranche NAV and caps between settle() and report() | Medium | `src/TrancheController.sol:447-457`; `src/TrancheController.sol:497-518`; `src/TrancheStrategy.sol:97-106`; `src/Hook.sol:176-180`; `src/Hook.sol:298-302` | CONFIRMED `[CODE-TRACE]` via `verify_H-6.md` | - | H-6 |
| M-03 | Junior holders can exit against stale face-value claims before a loss is settled | Medium | `src/TrancheController.sol:413-437`; `src/Hook.sol:183-190`; `src/TrancheStrategy.sol:148-158`; `src/TrancheController.sol:482-563` | CONFIRMED `[CODE-TRACE]` via `verify_H-7.md`; impact details contested by mapped depth source but not judge-demoted | - | H-7 |
| M-04 | A tranche manager can break the shared settleAndReport() automation path | Medium | `src/periphery/Keeper.sol:19-28`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1402-1406`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1852-1855`; `src/TrancheFactory.sol:97-101` | CONFIRMED `[CODE-TRACE]` via `verify_H-2.md` | - | H-2 |
| M-05 | Factory operator migration is split from Authorizer and can seed stale tranche config | Medium | `src/TrancheFactory.sol:26-28`; `src/TrancheFactory.sol:89-101`; `src/periphery/Authorizer.sol:52-72` | CONFIRMED `[CODE-TRACE]` via `verify_H-3.md` | - | H-3 |
| M-06 | Strategy-local management can sever shared emergency control over a tranche | Medium | `src/TrancheFactory.sol:97-101`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1837-1843`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:1864-1869`; `src/periphery/EmergencyAdmin.sol:34-58` | CONFIRMED `[CODE-TRACE]` via `verify_H-4.md` | - | H-4 |
| M-07 | maxWithdraw() can overstate standard-withdraw success under Yearn loss semantics | Medium | `src/Hook.sol:183-190`; `src/TrancheController.sol:333-336`; `src/TrancheController.sol:428-436`; `lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620` | CONFIRMED `[CODE-TRACE]` via `verify_H-8.md` | - | H-8 |
| M-08 | ReserveSwept emits reserve-vault shares as an ambiguous amount | Medium | `src/TrancheController.sol:280-288`; `src/TrancheController.sol:338-345` | CONFIRMED `[CODE-TRACE]` via `verify_H-9.md` | - | H-9 |
| M-09 | Locked cooldown shares are consumed without replayable lifecycle events | Medium | `src/LockedTrancheStrategy.sol:156-176`; `src/LockedTrancheStrategy.sol:196-210`; `src/TrancheStrategy.sol:118-124` | CONFIRMED `[CODE-TRACE]` via `verify_H-10.md` | - | H-10 |
| L-01 | Profit-path auto-unfreeze omits the matching tranche-unfrozen event | Low | `src/TrancheController.sol:255-263`; `src/TrancheController.sol:497-515` | CONFIRMED by `hypotheses.md` and `finding_mapping.md`; no verifier file emitted | - | H-11 |
| L-02 | Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller | Low | `src/Hook.sol:196-208`; `src/Hook.sol:227-244` | CONFIRMED by `hypotheses.md` and `finding_mapping.md`; no verifier file emitted | - | H-12 |
| L-03 | startCooldown(uint256) can truncate extreme share amounts into uint128 cooldown state | Low | `src/LockedTrancheStrategy.sol:156-169`; `src/LockedTrancheStrategy.sol:209` | CONFIRMED by `hypotheses.md`, `finding_mapping.md`, and build lint signal; no verifier file emitted | - | H-13 |

## Tier Assignments

### Critical+High Tier (for Opus writer)
- H-01: H-1, `verify_H-1.md`

### Medium Tier (for Sonnet writer)
- M-01: H-5, `verify_H-5.md`
- M-02: H-6, `verify_H-6.md`
- M-03: H-7, `verify_H-7.md`
- M-04: H-2, `verify_H-2.md`
- M-05: H-3, `verify_H-3.md`
- M-06: H-4, `verify_H-4.md`
- M-07: H-8, `verify_H-8.md`
- M-08: H-9, `verify_H-9.md`
- M-09: H-10, `verify_H-10.md`

### Low+Info Tier (for Sonnet writer)
- L-01: H-11, no verifier file; source `INV-012`
- L-02: H-12, no verifier file; source `INV-011`
- L-03: H-13, no verifier file; source `DEPTH-EDGE-1`

## Consolidation Map
| Report ID | Consolidated From | Consolidation Reason |
|-----------|------------------|---------------------|
| H-01 | H-1 | Standalone. Authority-rooted hook migration bug has a distinct immutable-governance root cause and fix pattern. |
| M-01 | H-5 | Standalone. Pre-settlement stale PPS occurs before `settle()` and has a distinct terminal mechanism from post-settle pending-excess lag. |
| M-02 | H-6 | Standalone. Post-settle/pre-report `pendingExcess` lag affects NAV and cap metering; source duplicates AZ-1, AZ-2, EX-2, FL-2, TE-2, TF-1, CC-07, DEPTH-STATE-1, and DEPTH-EXTERNAL-1 are retained under this report ID. |
| M-03 | H-7 | Standalone. Loss-path stale withdrawal claims are retained separately from H-6 despite line overlap because the branch precondition and terminal mechanism differ. |
| M-04 | H-2 | Standalone. Keeper/report authority drift has a separate fix from emergency-admin drift even though both involve Yearn-local authority. |
| M-05 | H-3 | Standalone. Factory-local deployment defaults require separate migration/default sourcing fixes. |
| M-06 | H-4 | Standalone. Emergency-admin severance targets a different inherited setter and response failure mode from keeper drift. |
| M-07 | H-8 | Standalone. ERC4626 `maxWithdraw()` overstatement is not merged with H-12 because severity and vulnerability class differ. |
| M-08 | H-9 | Standalone. Reserve sweep event unit ambiguity has an observation/accounting root cause. |
| M-09 | H-10 | Standalone. Cooldown consumption event gap is distinct from profit-path unfreeze event gap because it affects per-user locked-share lifecycle. |
| L-01 | H-11 | Standalone. Profit-path auto-unfreeze omits a state-transition event and is lower-impact than cooldown consumption. |
| L-02 | H-12 | Standalone. Receiver-controller direct-deposit bypass is a forced-donation/accounting-injection path, not a withdraw-limit reporting issue. |
| L-03 | H-13 | Standalone. Cooldown share truncation has a distinct unsafe cast/root-cause from cooldown event replay. |

## Cross-Reference Map
| Report ID | References | Context |
|-----------|-----------|---------|
| M-02 | M-04 | Chain candidate H-14 observed that keeper/report authority drift can prolong the post-settle pending-excess stale-NAV/cap window, but no verifier file promoted the chain as a separate body finding. |
| M-01 | M-02 | Chain candidate H-15 observed adjacent stale-pricing windows across the same profit lifecycle, but H-5 and H-6 retain distinct pre-settle and post-settle mechanisms. |
| L-02 | M-01, M-02 | Chain candidate H-16 observed that receiver-controller direct deposits can feed stale profit states, but the donation-funded chain was not separately verified. |

## Excluded Findings (for Appendix A)
| Internal ID | Severity | Title | Exclusion Reason (APPENDIX_ONLY / DROP_* / FALSE_POSITIVE / DUPLICATE OF X-NN / MERGE_INTO X-NN only) |
|-------------|----------|-------|--------------------------------------------------------------------------------------------|
| H-14 | High | Keeper/report authority drift can prolong the post-settle pendingExcess stale-NAV/cap window | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-04 and M-02, and the unverified combined chain is deferred for human review. |
| H-15 | High | Pre-settlement vault profit outside tranche NAV becomes post-settlement pendingExcess across adjacent stale windows | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; constituent mechanisms are retained in M-01 and M-02 without semantic loss. |
| H-16 | Medium | Receiver-controller direct deposits can feed stale pre-settlement profit and post-settle pending-excess states | APPENDIX_ONLY: chain candidate was not assigned an individual verifier file in this light run; donation-funded source path is retained in L-02 and related stale-profit contexts are retained in M-01 and M-02. |
| Hook bucket direct-call check | N/A | Direct hook calls consume caller-owned buckets only | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as refuted/safe, confirming expected bucket-keying behavior rather than a vulnerability. |
| TF-SAFE-001 | N/A | Hook bucket keying is safe for direct calls | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |
| TF-SAFE-002 | N/A | Reserve draw flag resets atomically on revert | DROP_DESIGN_CONFIRMATION: finding_mapping.md records this as safe/covered with no reportable security impact. |
