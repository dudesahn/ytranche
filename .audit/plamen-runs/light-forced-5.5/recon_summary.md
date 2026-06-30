# Recon Summary

## Target

- Project root: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
- Language: EVM / Solidity
- Network: none
- Mode: light
- Scope source: `.audit/plamen/scope.txt`
- Scope notes: exclude `lib/`, `out/`, `cache/`, and `src/test/` except when needed for dependency semantics or coverage. Focus on tranche waterfall accounting, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, locked cooldown share lifecycle, hook bucket keying, and authority boundaries.

## Build Status

- Tool: Foundry / forge
- Command: `forge build --no-auto-detect`
- Status: SUCCESS
- Notes: compilation skipped because no files changed; forge lint emitted warnings/notes including unsafe `uint128` casts in `LockedTrancheStrategy.sol`, unaliased imports, and mixed-case hook interface names.
- MCP/web status: unavailable by runtime instruction. Recon used local source, docs, grep, and prepass artifacts only.

## Contracts

- `contract_inventory.md` lists 34 Solidity/script/test files totaling 4,460 lines.
- Production non-test/non-script inventory contains 16 files totaling 1,973 lines.
- Explicit audit scope contains 15 files totaling 1,959 lines.
- Largest scoped files: `TrancheController.sol` 625 lines, `Hook.sol` 308 lines, `LockedTrancheStrategy.sol` 233 lines, `Authorizer.sol` 168 lines, `TrancheStrategy.sol` 159 lines, `VaultV3WithdrawLimit.sol` 103 lines.

## Key Components

- `TrancheController.sol`: core tranche waterfall accounting, reserve handling, settlement, report coupling, and Yearn vault asset routing.
- `TrancheStrategy.sol`: Yearn TokenizedStrategy integration and tranche strategy hook surface.
- `LockedTrancheStrategy.sol`: cooldown and locked-share lifecycle over the tranche strategy flow.
- `Hook.sol`: Yearn-compatible deposit and withdraw cap/rate bucket enforcement.
- `VaultV3WithdrawLimit.sol`: local mirror of Yearn V3 withdraw-limit behavior.
- `TrancheFactory.sol`: deployment, registry, and canonicality surface.
- `Authorized.sol`, `Authorizer.sol`, `EmergencyAdmin.sol`, `Keeper.sol`, `Roles.sol`: governance, management, keeper, emergency, and default-admin authority boundaries.
- Interfaces: `IHook`, `IReserveVault`, `ITrancheController`, and `ITrancheStrategy`.

## External Dependencies

- Underlying ERC20 `ASSET`: normal transfer semantics are assumed; fee-on-transfer, rebasing, and unsolicited balance changes require adversarial review.
- Yearn V3 `IVault`: main vault share accounting, `deposit`, `redeem`, `previewWithdraw`, `maxRedeem`, `convertToAssets`, withdraw queues, shutdown/pause, and debt-management behavior.
- Reserve ERC4626 vault: same-asset assumption, `deposit`, `convertToAssets`, `balanceOf`, `maxRedeem`, `previewWithdraw`, `redeem`, rounding, and redeemability.
- Yearn TokenizedStrategy/BaseHooks/BaseHealthCheck: inherited ERC4626 flow, `report`, management controls, transfer hooks, shutdown, health checks, and strategy accounting.
- OpenZeppelin AccessControl/Enumerable: role grant/revoke/admin/member enumeration behavior.
- Production ABI/source comparison is unavailable; downstream analysis should treat unverified external dependency behavior adversarially unless proved from local dependency code.

## Detected Patterns

- Required-positive flags: `SEMI_TRUSTED_ROLE`, `BALANCE_DEPENDENT`, `STAKING_RECEIPT`, `MIGRATION`, `TEMPORAL`, `SHARE_ALLOCATION`, `FLASH_LOAN_EXTERNAL`, `MONETARY_PARAMETER`, `ERC4626`, `NAMED_EXTERNAL_PROTOCOL`, `MIXED_DECIMALS`, `MISSING_EVENT`, `HAS_DOCS`, `HAS_MULTI_CONTRACT`.
- Explicit negative flags: no cross-chain messaging, oracle feed, direct flash-loan callback/API, proxy/delegatecall/inline assembly storage-layout pattern, signature/EIP712/permit path, callback receiver, or on-behalf/multicall approval pattern found in scoped production Solidity.
- High-risk themes: settle/report ordering, profit/loss waterfall branch asymmetry, reserve draw and sweep semantics, Yearn V3 withdraw-limit mirroring, ERC4626 share/asset rounding and donation effects, hook bucket keying by caller, cooldown overwrite/stale-window behavior, and authority separation across governance/management/keeper/emergency/default-admin.

## Selected Templates

- `SEMI_TRUSTED_ROLES`: governance, management, keeper, emergency, and default-admin boundaries.
- `TOKEN_FLOW_TRACING`: balance-dependent Yearn/reserve shares and asset deltas.
- `STAKING_RECEIPT_TOKENS`: Yearn vault shares, tranche strategy shares, and reserve ERC4626 shares.
- `MIGRATION_ANALYSIS`: reserve vault, hook, and factory address rotation.
- `TEMPORAL_PARAMETER_STALENESS`: accrual, cooldown, withdrawal window, rate-limit, freeze/unfreeze timing.
- `SHARE_ALLOCATION_FAIRNESS`: tranche profit/loss allocation and inherited share mint/burn timing.
- `FLASH_LOAN_INTERACTION`: atomic sequencing around Yearn/reserve external calls even without a native flash-loan API.
- `ECONOMIC_DESIGN_AUDIT`: target/excess bps, caps, limits, rates, windows, and cooldown parameters.
- `EXTERNAL_PRECONDITION_AUDIT`: Yearn V3, reserve ERC4626, TokenizedStrategy, and AccessControl assumptions.
- `ZERO_STATE_RETURN`: first depositor, empty reserve, zero baseline, and zero-rate behavior.
- `EVENT_CORRECTNESS`: 24 local events plus observed silent state paths.
- `INTEGRATION_HAZARD_RESEARCH`: Yearn V3 and TokenizedStrategy local dependency hazard review.
- Injectable recommendations: `VAULT_ACCOUNTING` and `INTEGRATION_HAZARD_RESEARCH`.
- Required niche agents: `EVENT_COMPLETENESS`, `SEMANTIC_CONSISTENCY_AUDIT`, `SPEC_COMPLIANCE_AUDIT`, and `DIMENSIONAL_ANALYSIS`.

## Produced Artifacts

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
- Supporting artifacts present for downstream use: `meta_buffer.md`, `call_graph.md`, `modifiers.md`, `event_definitions.md`, `external_interfaces.md`, `static_analysis.md`, `test_results.md`, `caller_map.md`, `callee_map.md`, `state_write_map.md`, `function_summary.md`, `constraint_variables.md`, `external_production_behavior.md`.

RECON COMPLETE: 15 scoped production files, 5 critical dependency families, 12 standard templates recommended, patterns: SEMI_TRUSTED_ROLE, BALANCE_DEPENDENT, STAKING_RECEIPT, MIGRATION, TEMPORAL, SHARE_ALLOCATION, FLASH_LOAN_EXTERNAL, MONETARY_PARAMETER, ERC4626, NAMED_EXTERNAL_PROTOCOL, MIXED_DECIMALS, MISSING_EVENT, HAS_DOCS, HAS_MULTI_CONTRACT.
