# Recon Summary

## Target

- Project: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
- Language: `evm`
- Scope: 15 in-scope Solidity files from `.audit/plamen/scope.txt`, totaling 1,959 lines
- Protocol shape: bespoke tranche-accounting layer wrapped around a Yearn V3 vault, with tranche strategies inheriting Yearn tokenized-strategy periphery behavior

## Build Status

- Status: success
- Build: `forge build --no-auto-detect` cache hit and forced rebuild both succeeded
- Tests: `forge test` passed with 104 passed, 0 failed, 1 skipped
- Static analysis: Slither unavailable locally; grep/parser fallback artifacts were produced instead
- Tool availability: Foundry available, Medusa unavailable, direct `solc` binary not on PATH

## Key Components

- `TrancheController`: source of truth for tranche registration, baseline accrual, `pendingExcess`, reserve routing, settlement, freeze/unfreeze, and reserve-backed loss absorption
- `TrancheStrategy` / `LockedTrancheStrategy`: user-facing ERC4626-style tranche strategies that route through the controller and inherited Yearn hook/report flows
- `Hook`: shared policy surface for deposit caps, rolling deposit/withdraw rate limits, and main-vault access gating
- `VaultV3WithdrawLimit`: local mirror of Yearn V3 withdraw-limit logic used by hook-side withdraw-cap accounting
- `Authorizer` / `Authorized` / `EmergencyAdmin` / `Keeper`: authority, emergency, and settle-then-report orchestration layer
- `TrancheFactory`: permissionless deployment helper, with canonicality determined later by controller registration

## External Dependencies

Material external surfaces detected: 6

- underlying ERC20 asset
- Yearn V3 main vault (`IVault`)
- Yearn strategy queue behind the main vault (`IStrategy`)
- optional reserve vault (`IERC4626` / `IReserveVault`)
- Yearn Tokenized Strategy / `BaseHooks` / `BaseHealthCheck`
- OpenZeppelin access and token helpers

All major external integrations are locally `UNVERIFIED`; downstream analysis should treat mock or interface assumptions as adversarial where behavior matters.

## Detected Patterns

- `TEMPORAL`
- `ERC4626`
- `BALANCE_DEPENDENT`
- `SEMI_TRUSTED_ROLE`
- `SHARE_ALLOCATION`
- `MONETARY_PARAMETER`
- `NAMED_EXTERNAL_PROTOCOL`
- `HAS_MULTI_CONTRACT`

Not detected in primary in-scope source pass:

- `STORAGE_LAYOUT`
- `MULTI_STEP_OPS`
- `MIGRATION`
- `FLASH_LOAN`
- `ORACLE`
- `CROSS_CHAIN`
- `HAS_SIGNATURES`

## Risk Themes

- Waterfall accounting is split across `settle()` and later tranche `report()` / `realizeExcess()`, making ordering and timing first-class security concerns.
- Reserve support is modeled as same-asset ERC4626 backstop liquidity, but withdrawals still depend on Yearn deliverable assets rather than tranche coverage.
- Hook bucket metering keys on `msg.sender`, so correctness depends on exact caller identity in Yearn and tranche hook paths.
- Locked cooldown shares remain economically active while transfer and withdrawal rights are time-gated, creating lifecycle/accounting coupling.
- Yearn V3 queue-loss, shutdown, `maxRedeem`, and `convertToAssets` semantics are mirrored or trusted locally rather than verified on-chain in this phase.
- Governance, management, keeper, emergency, and default-admin powers overlap across different control planes and can materially influence system behavior.

## Selected Templates

Required breadth templates:

- `SEMI_TRUSTED_ROLES`: management, keeper, emergency, and governance timing/power analysis
- `TOKEN_FLOW_TRACING`: direct balance-dependent accounting and Yearn/reserve share conversions
- `STAKING_RECEIPT_TOKENS`: receipt-token style behavior inherited through Yearn/tokenized strategy shares
- `ZERO_STATE_RETURN`: ERC4626 first-depositor and empty-state edge cases
- `TEMPORAL_PARAMETER_STALENESS`: accrual timestamps, rate-limit windows, cooldown windows, and settle/report delay
- `EVENT_CORRECTNESS`: broad event surface with silent setters and cross-contract observability gaps
- `SHARE_ALLOCATION_FAIRNESS`: tranche priority, `pendingExcess`, reserve-first losses, and junior-first haircut logic
- `ECONOMIC_DESIGN_AUDIT`: target-rate, excess-share, reserve, and cap parameter reasoning
- `EXTERNAL_PRECONDITION_AUDIT`: Yearn and reserve semantic assumptions
- `INTEGRATION_HAZARD_RESEARCH`: Yearn-specific integration hazards and inherited behavior drift

Required niche agents:

- `EVENT_COMPLETENESS`
- `SEMANTIC_CONSISTENCY_AUDIT`
- `SPEC_COMPLIANCE_AUDIT`

## Produced Artifacts

Required recon artifacts:

- `recon_summary.md`
- `design_context.md`
- `attack_surface.md`
- `state_variables.md`
- `function_list.md`
- `contract_inventory.md`
- `template_recommendations.md`
- `detected_patterns.md`
- `setter_list.md`
- `emit_list.md`
- `build_status.md`

Support artifacts produced for downstream phases:

- `call_graph.md`
- `modifiers.md`
- `event_definitions.md`
- `external_interfaces.md`
- `static_analysis.md`
- `test_results.md`
- `caller_map.md`
- `callee_map.md`
- `state_write_map.md`
- `function_summary.md`
- `constraint_variables.md`

## Downstream Handoff

- Target protocol is a multi-contract Yearn-integrated tranche system, not a single-vault implementation.
- Main audit attention should stay on settle/report sequencing, reserve draw ordering, Yearn withdraw-limit mirroring, cooldown share lifecycle, hook bucket keying, and authority boundary interactions.
- External dependency behavior is not production-verified in this phase; findings that depend on Yearn or reserve semantics should not be refuted solely from local mocks or interfaces.
