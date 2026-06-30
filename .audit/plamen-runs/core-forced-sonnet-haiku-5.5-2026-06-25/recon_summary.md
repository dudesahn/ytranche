# Phase 1 Recon Summary

## Target

- Project: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
- Language: `evm`
- Mode: `core`
- Pipeline: `sc`
- Documentation: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/docs.md`
- Scope file: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.audit/plamen/scope.txt`
- Scope notes: exclude `lib/`, `out/`, `cache/`, and `src/test/` except when needed to understand dependency semantics or existing coverage. Focus on tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries.

## Build Status

Status: SUCCESS.

`forge build --no-auto-detect` completed in `/Users/dudesahn/Documents/GitHub/codex/review/ytranche` with exit code 0. The compiler run succeeded with Solidity 0.8.23. Recorded diagnostics were lint-style warnings and notes in test files and interface naming, not build blockers. Slither and Medusa availability were not recorded in `build_status.md`; MCP/network tooling was unavailable for this recon task.

## Contracts

`contract_inventory.md` records 34 Solidity files and 4,460 total lines discovered by local filesystem walk.

Key in-scope production components include:

- `TrancheController`: central ledger for tranche registration, priority ordering, baseline accrual, pending excess, settlement, reserve draw, and Yearn main-vault asset routing.
- `TrancheStrategy`: Yearn TokenizedStrategy-style tranche vault surface that delegates accounting to the controller and realizes pending excess during reports.
- `LockedTrancheStrategy`: tranche strategy variant with one cooldown bucket per user, transfer restrictions for active cooled shares, and cooldown-window withdrawal caps.
- `Hook`: deposit/withdraw policy module, Yearn hook surface, rolling bucket limiter keyed by `msg.sender`, direct main-vault deposit gate, and Yearn V3 withdraw-limit exposure.
- `VaultV3WithdrawLimit`: local mirror of Yearn V3 queue and strategy withdraw-limit behavior.
- `TrancheFactory`: permissionless deployment of tranche and locked-tranche strategy instances.
- `Authorizer`, `Authorized`, `Keeper`, and `EmergencyAdmin`: role, settlement batching, and emergency-control periphery.

## Design Context

ytranche is a tranche layer over a shared Yearn V3 vault. Users enter ERC4626-like tranche strategies; the controller owns the economic accounting and routes all tranche capital into one Yearn main vault. Tranches are priority ordered, with index 0 most senior. Profit settlement allocates excess by configured excess-share BPS, while losses draw the reserve first and then hit tranches junior-to-senior.

The model is claim-ledger first and asset-realization second. `baselineAssets`, `pendingExcess`, `lastAccrual`, `frozen`, `targetRatePerSecondWad`, and `excessShareBps` form the core per-tranche accounting tuple. `pendingExcess` is included in settlement claims but does not enter strategy live NAV until report-time realization, making `settle -> report -> realizeExcess` ordering economically important.

## External Dependencies

`attack_surface.md` records 8 external or boundary dependencies:

1. Underlying `ASSET`
2. Yearn V3 Main Vault
3. Yearn V3 Strategy Queue / Tokenized Strategies
4. Reserve ERC4626 Vault
5. Hook Contract
6. Yearn TokenizedStrategy / BaseHealthCheck Surface
7. Authorizer / OpenZeppelin AccessControl
8. Emergency Admin Targets

Production behavior for external token, vault, reserve, Yearn, and emergency target semantics was marked unverified because network, chain, MCP, curl, and wget access were unavailable.

## Detected Patterns

Detected flags from `detected_patterns.md`:

- `TEMPORAL`
- `ERC4626`
- `BALANCE_DEPENDENT`
- `SEMI_TRUSTED_ROLE`
- `MIGRATION`
- `SHARE_ALLOCATION`
- `MONETARY_PARAMETER`
- `OUTCOME_CALLBACK`
- `NAMED_EXTERNAL_PROTOCOL`

## Risk Themes

- Tranche waterfall accounting: priority insertion, excess-share totals, target accrual, reserve-first losses, pending-excess treatment, freeze state, and junior-to-senior loss absorption control value allocation.
- Settle/report ordering: `settle()` updates pending excess or losses, while strategy `report()` realizes pending excess into baseline; keeper-triggered `settleAndReport()` timing can affect when user-facing NAV and locked profit move.
- Yearn V3 withdraw-limit mirroring: `VaultV3WithdrawLimit` must match Yearn V3 queue, strategy `maxRedeem`, unrealized-loss, pause, and shutdown behavior or Hook withdrawal caps can overstate or understate exit liquidity.
- Reserve ERC4626 behavior: reserve correctness assumes same-asset, synchronous, redeemable ERC4626 behavior; share donations, fees, rounding, pause states, or async/nonstandard reserves can affect settlement loss coverage.
- Locked cooldown share lifecycle: each user has one overwriteable cooldown record; cooldown start, cancel, transfer blocking, partial withdrawal burn-down, and parameter changes are key lifecycle edges.
- Hook bucket keying: deposit and withdraw rolling buckets are keyed by `msg.sender`, so correctness depends on expected caller identity for tranche strategy flows versus Yearn main-vault hook flows and reserve-deposit bypass.
- Authority boundaries: governance is a superuser through `isAuthorized`; management, keeper, emergency, and default-admin roles can change limits, ordering, settlement timing, reserve movement, cooldown policy, and Yearn emergency state.

## Recommended Templates

Required templates from `template_recommendations.md`:

- `SEMI_TRUSTED_ROLES`: privileged actors can affect tranche ordering, rates, settlement timing, reserve movement, hook limits, cooldown policy, and Yearn emergency controls.
- `TOKEN_FLOW_TRACING`: NAV and redemption accounting depend on external vault share balances and before/after underlying balance deltas.
- `MIGRATION_ANALYSIS`: mutable reserve vault and reserve-share sweep paths create migration-like states.
- `ZERO_STATE_RETURN`: ERC4626/Yearn-like conversion behavior matters for first deposits, zero reserve, zero-supply tranche, and empty redeem states.
- `TEMPORAL_PARAMETER_STALENESS`: timestamps drive accrual, cooldown eligibility, withdrawal windows, and Hook rolling buckets.
- `EVENT_CORRECTNESS`: more than 15 event surfaces exist and several accounting or emergency transitions have partial or external-only observability.
- `SHARE_ALLOCATION_FAIRNESS`: priority ordering, target accrual, pending excess, reserve-first losses, and reverse-priority loss absorption define core fairness.
- `ECONOMIC_DESIGN_AUDIT`: target rates, excess shares, hook caps, reserve size, and Yearn yield/loss assumptions determine solvency and distribution.
- `EXTERNAL_PRECONDITION_AUDIT`: correctness depends on Yearn V3, TokenizedStrategy, ERC4626 reserve, ERC20 asset, Hook, and OZ role preconditions.
- `INTEGRATION_HAZARD_RESEARCH`: Yearn V3 and TokenizedStrategy are named protocol dependencies, especially for withdraw-limit mirroring and report/hook semantics.

## Produced Artifacts

All required recon artifacts exist in `/Users/dudesahn/Documents/GitHub/codex/review/ytranche/.scratchpad`:

- `build_status.md`
- `contract_inventory.md`
- `design_context.md`
- `attack_surface.md`
- `detected_patterns.md`
- `template_recommendations.md`
- `state_variables.md`
- `function_list.md`
- `setter_list.md`
- `emit_list.md`

RECON COMPLETE: 34 contracts, 8 dependencies, 10 templates recommended, patterns: [TEMPORAL, ERC4626, BALANCE_DEPENDENT, SEMI_TRUSTED_ROLE, MIGRATION, SHARE_ALLOCATION, MONETARY_PARAMETER, OUTCOME_CALLBACK, NAMED_EXTERNAL_PROTOCOL]
