# Report Index

## Report Header Info
- Project Name: ytranche
- Date: 2026-06-25
- Components: TrancheController, TrancheStrategy, LockedTrancheStrategy, Hook, VaultV3WithdrawLimit, TrancheFactory, Authorizer, Authorized, Keeper, EmergencyAdmin, and interfaces/periphery listed in contract_inventory.md.
- Build / Bake Status: forge build --no-auto-detect succeeded with Solidity 0.8.23; diagnostics were lint-style warnings/notes, not build blockers.

## Summary Counts
| Severity | Count |
|----------|-------|
| Critical | 0 |
| High | 2 |
| Medium | 6 |
| Low | 0 |
| Informational | 0 |

## Master Finding Index

| Report ID | Title | Severity | Location | Verification | Trust Adj. | Internal Hypothesis |
|-----------|-------|----------|----------|--------------|-----------|--------------------|
| H-01 | Junior tranches can withdraw before settlement and bypass the loss waterfall | High | src/TrancheController.sol:413-437; src/TrancheController.sol:482-562 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-01 |
| H-02 | Pending excess excluded from share pricing lets late or first deposits capture settled profit | High | src/TrancheController.sol:447-457; src/TrancheController.sol:497-515; src/TrancheStrategy.sol:97-106; src/periphery/Keeper.sol:19-26 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-02 |
| M-01 | Dust reserve-share transfers can repeatedly block reserve-vault migration | Medium | src/TrancheController.sol:220-227; src/TrancheController.sol:280-288 | CONTESTED: mechanism present, impact depends on non-atomic governance and old share availability | - | H-03 |
| M-02 | Main-vault deposits to the controller bypass direct-deposit gating and enter accounting as profit | Medium | src/Hook.sol:196-208; src/Hook.sol:227-244; src/TrancheController.sol:328-346 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-04 |
| M-03 | Management can manually unfreeze loss-hit tranches without recovery checks | Medium | src/TrancheController.sol:256-263; src/TrancheController.sol:592-603 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-05 |
| M-04 | Partial excess-share configurations recycle unallocated profit into recipients | Medium | src/TrancheController.sol:245-252; src/TrancheController.sol:482-518; src/TrancheController.sol:352-357 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-06 |
| M-05 | Pending excess is excluded from tranche aggregate deposit caps until report | Medium | src/Hook.sol:176-180; src/Hook.sol:298-302; src/TrancheController.sol:322-357 | VERIFIED: CONFIRMED in verify_core.md; [CODE-TRACE] | - | H-07 |
| M-06 | Immutable tranche hook authority survives Authorizer governance handoff | Medium | src/TrancheStrategy.sol:46-80; src/TrancheFactory.sol:23-85; src/periphery/Authorizer.sol:75-127; src/periphery/Authorized.sol:27-36 | UNVERIFIED: LIVE in hypotheses.md; no verifier shard present | - | H-08 |

## Tier Assignments

### Critical+High Tier (for Opus writer)
- H-01: H-01; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-01.md
- H-02: H-02; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-02.md

### Medium Tier (for Sonnet writer)
- M-01: H-03; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-03.md
- M-02: H-04; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-04.md
- M-03: H-05; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-05.md
- M-04: H-06; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-06.md
- M-05: H-07; verification file: /Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad/verify_H-07.md
- M-06: H-08; verification file: none present

### Low+Info Tier (for Sonnet writer)
- No body findings assigned. Low and Informational candidates are retained in Appendix A as traceable, low-impact operational, observability, policy-staleness, or external-assumption notes.

## Consolidation Map
| Report ID | Consolidated From | Consolidation Reason |
|-----------|------------------|---------------------|
| H-01 | H-01 | No report-stage consolidation; duplicate source IDs EDA-1, CC-09, A-02, VS-001 are already grouped under H-01. Broken invariant retained: junior/equity withdrawal before waterfall settlement exits loss exposure before settlement debits. |
| H-02 | H-02 | No report-stage consolidation; STR-1, SAF-1, ZS-1, CC-06, VS-002, and BSC-002 are already grouped under H-02. Zero-supply and late-deposit variants share the same settle/report pricing root cause. |
| M-01 | H-03 | No report-stage consolidation; MIG-1, STR-3, CC-08, and A-04 are already grouped under H-03. Contested disposition retained: requires old reserve shares and non-atomic governance sequencing. |
| M-02 | H-04 | No report-stage consolidation; TF-1, CC-15, DEPTH-EXTERNAL-1, BSB-001, BSC-003, and A-03 are already grouped under H-04. Terminal mechanism retained: controller receives Yearn shares and later treats them as settlement backing/profit. |
| M-03 | H-05 | No report-stage consolidation; STR-2 and CC-07 are already grouped under H-05. Distinct fix surface is adding recovery/solvency checks to manual unfreeze. |
| M-04 | H-06 | No report-stage consolidation; EDA-2, CC-10, and VS-003 are already grouped under H-06. Repeated settlement recycling of unallocated positive PnL is retained as the terminal mechanism. |
| M-05 | H-07 | No report-stage consolidation; IHR-1, CC-14, SPEC-1, and A-08 are already grouped under H-07. Kept separate from H-02 because this fixes cap accounting, not share pricing. |
| M-06 | H-08 | No report-stage consolidation; BSC-001 and BSB-002 are already grouped under H-08. Kept separate from factory event gaps because the fix changes hook authority lifecycle, not event emission. |

## Cross-Reference Map
| Report ID | References | Context |
|-----------|-----------|---------|
| H-02 | M-02 | CH-1 describes direct controller deposits creating positive settlement PnL, then H-02's settle/report pricing gap enabling late-depositor capture. |
| M-05 | M-02 | CH-2 describes direct controller deposits creating pending excess that M-05 omits from aggregate cap accounting until report. |
| APPENDIX:H-14 | M-02 | CH-3 describes direct controller deposits forcing or amplifying the profitable settlement branch that silently clears frozen flags and mutates pending allocations. |

## Excluded Findings (for Appendix A)
| Internal ID | Severity | Title | Exclusion Reason (APPENDIX_ONLY / DROP_* / FALSE_POSITIVE / DUPLICATE OF X-NN / MERGE_INTO X-NN only) |
|-------------|----------|-------|---------------------------------------------------------------------------------------------------|
| H-09 | Low | Changing the global rate-limit window reinterprets active hook buckets | APPENDIX_ONLY: partial operational capacity/policy-staleness issue; no direct bypass of current on-chain bucket enforcement. |
| H-10 | Low | Cooldown withdrawals mutate cooldown records without update or cancel events | APPENDIX_ONLY: confirmed event-derived UX/monitoring stale-state issue; on-chain cooldown enforcement remains intact. |
| H-11 | Low | Existing cooldowns keep stale duration and window policy after management changes | APPENDIX_ONLY: partial policy-staleness issue bounded by trusted management, max cooldown, and cancel/restart ability. |
| H-12 | Low | Factory future-deployment authority and config changes are silent | APPENDIX_ONLY: privileged future-deployment observability issue; no direct user fund-loss or privilege-escalation path. |
| H-13 | Low | Hook rolling bucket consumption is not emitted | APPENDIX_ONLY: confirmed rate-limit monitoring/UX stale-state issue; on-chain bucket enforcement remains intact. |
| H-14 | Low | Profitable settlement clears frozen flags without an unfreeze event | APPENDIX_ONLY: operational observability gap for auto-unfreeze and pending-excess allocation; no direct exploit path independent of settlement accounting findings. |
| H-15 | Low | Reserve draw during loss settlement is silent while Settled(pnl) reports pre-draw PnL | APPENDIX_ONLY: accounting/monitoring attribution issue; settlement loss handling remains locally enforced. |
| H-16 | Low | Yearn withdraw-limit mirror can overstate zero-loss withdraw path | APPENDIX_ONLY: dependency-version-sensitive semantic consistency risk; no confirmed local exploit path in verifier aggregate. |
| H-17 | Low | EmergencyAdmin privileged forwards have no local action events | APPENDIX_ONLY: incident-response observability issue requiring target-log monitoring; emergency calls are privileged. |
| H-18 | Informational | Reserve and Yearn external preconditions remain deployment constraints without confirmed local exploit | APPENDIX_ONLY: integration-assumption note; local code review did not confirm silent theft or accounting bypass by itself. |
| INV-021 / VS-005 | Low | Cooldown and hook bucket state mutations are not event-complete | APPENDIX_ONLY: split across H-10 and H-13 so both cooldown lifecycle and hook bucket terminal mechanisms are retained. |
