# Template Recommendations

Phase 1 Task 10 refreshed output for the ytranche EVM audit. This is based on finalized local artifacts only: `detected_patterns.md`, `attack_surface.md`, `contract_inventory.md`, `setter_list.md`, `emit_list.md`, `function_list.md`, `design_context.md`, and `.audit/plamen/docs.md`.

### Template: SEMI_TRUSTED_ROLES
**Trigger**: SEMI_TRUSTED_ROLE flag detected.
**Relevance**: Governance, management, keeper, emergency, and default-admin roles can alter tranche ordering, rates, settlement timing, reserve movement, hook limits, cooldown policy, and Yearn emergency controls.
**Instantiation Parameters**:
- ROLE_SYSTEM: `Authorizer`, `Authorized`, `Roles`
- ROLES: `GOVERNANCE_ROLE`, `DEFAULT_ADMIN_ROLE`, `MANAGEMENT_ROLE`, `KEEPER_ROLE`, `EMERGENCY_ROLE`
- PRIVILEGED_ENTRYPOINTS: `registerTranche`, `registerTrancheAt`, `setReserveVault`, `setTrancheTargetBps`, `setTrancheExcessShareBps`, `unfreeze`, `withdrawReserve`, `settle`, `settleAndReport`, Hook setters, EmergencyAdmin functions
- TRUST_BOUNDARY: governance is a runtime superuser through `isAuthorized`; management administers keeper/emergency roles
**Key Questions**:
1. Can a keeper or manager influence `settle -> report -> realizeExcess` timing to move value across tranches?
2. Do two-step governance/default-admin transitions and role-admin changes avoid bricking, escalation, or unintended authority overlap?

### Template: TOKEN_FLOW_TRACING
**Trigger**: BALANCE_DEPENDENT flag detected.
**Relevance**: Controller accounting depends on external vault share balances and before/after asset balance deltas; direct transfers, share donations, fees, and redeem shortfalls can affect NAV and payouts.
**Instantiation Parameters**:
- BALANCE_DEPENDENCIES: `VAULT.balanceOf(address(this))`, `reserveVault.balanceOf(address(this))`, `ASSET.balanceOf(address(this))`
- TOKEN_SURFACES: underlying `ASSET`, Yearn V3 main vault shares, reserve ERC4626 shares, tranche strategy shares
- FLOW_ENTRYPOINTS: `depositFromTranche`, `withdrawFromTranche`, `fundReserve`, `_drawReserveToMain`, `withdrawReserve`, inherited tranche deposit/withdraw/report paths
- ACCOUNTING_FIELDS: `baselineAssets`, `pendingExcess`, `lastAccrual`, `frozen`, `reserveDepositInProgress`
**Key Questions**:
1. Can unsolicited asset, main-vault-share, or reserve-share transfers distort `vaultAssets`, `reserveAssets`, `backingAssets`, or `trancheCoverage`?
2. Do state debits before external redemption correctly handle Yearn/ ERC4626 shortfalls, fees, pause/shutdown states, and rounding?

### Template: MIGRATION_ANALYSIS
**Trigger**: MIGRATION flag detected.
**Relevance**: The reserve vault is mutable and reserve shares can be swept, creating migration-like states where same-asset assumptions, old share residue, or reserve accounting can break.
**Instantiation Parameters**:
- MIGRATION_ENTRYPOINTS: `setReserveVault`, `withdrawReserve`, `fundReserve`
- MIGRATED_COMPONENT: mutable `reserveVault`
- OLD_STATE_REQUIREMENT: old reserve share balance must be zero before replacement
- SAFETY_CHECKS: `asset() == ASSET`, old reserve empty check, receiver of swept reserve shares, event amounts
**Key Questions**:
1. Can reserve migration strand shares, bypass same-asset assumptions, or create windows where settlement reads the wrong reserve?
2. Does reserve sweeping preserve authorization, observability, and accounting invariants across partial migration states?

### Template: ZERO_STATE_RETURN
**Trigger**: ERC4626 flag detected.
**Relevance**: Yearn V3 and reserve ERC4626 conversion behavior determines first deposits, zero-supply settlement, empty reserve draws, and share inflation/rounding risk.
**Instantiation Parameters**:
- VAULTS: Yearn V3 `VAULT`, mutable ERC4626 `reserveVault`
- ZERO_STATE_PATHS: first tranche deposit, first reserve funding, zero reserve balance, zero A/B supply settlement, empty/paused vault redeem paths
- CONVERSION_FUNCTIONS: `deposit`, `redeem`, `maxRedeem`, `previewWithdraw`, `convertToAssets`, `balanceOf`
- VALUE_INVARIANTS: no asset loss on zero-share mint, no free shares, no settlement distortion when a tranche has zero supply
**Key Questions**:
1. Can first depositors or first reserve funders exploit empty vault state, rounding, or share inflation?
2. Are zero-supply tranches and empty reserve states neutral across `settle`, `report`, and `realizeExcess`?

### Template: TEMPORAL_PARAMETER_STALENESS
**Trigger**: TEMPORAL flag detected.
**Relevance**: `block.timestamp` controls target accrual, cooldown eligibility, withdrawal windows, and Hook rolling buckets; stale or reordered checkpoints can shift economic outcomes.
**Instantiation Parameters**:
- TEMPORAL_FIELDS: `lastAccrual`, `cooldownEnd`, `windowEnd`, `cooldownDuration`, `withdrawalWindow`, Hook bucket `windowStart`
- TIME_SOURCE: `block.timestamp`
- SEQUENCES: `settle -> report -> realizeExcess`, `startCooldown -> withdraw/redeem`, Hook `post_deposit`/`post_withdraw` bucket consumption
- MUTABLE_PARAMETERS: target rate, cooldown duration, withdrawal window, rate-limit window
**Key Questions**:
1. Can changing cooldown or rate-limit parameters after users enter a time-dependent state create unfair stale checkpoints?
2. Can delayed or repeated `settle`/`report` calls double count, skip accrual, or change when pending excess becomes user-visible NAV?

### Template: EVENT_CORRECTNESS
**Trigger**: More than 15 in-scope events detected in `emit_list.md`.
**Relevance**: Monitoring depends on events for tranche config, reserve changes, settlement, loss/freeze state, Hook limits, cooldowns, and deployments; finalized artifacts also show local event gaps.
**Instantiation Parameters**:
- EVENT_COUNT: 25-plus local/inherited event surfaces including controller, Hook, cooldown, factory, keeper, and OZ role events
- CRITICAL_EVENTS: `Settled`, `TrancheLoss`, `TrancheFrozenSet`, `ExcessRealized`, `ReserveFunded`, `ReserveSwept`, `ReserveVaultSet`, Hook limit events, cooldown events
- EVENT_GAPS: `TrancheFactory.setAddresses`, EmergencyAdmin forwarding functions, Hook bucket consumption, controller deposit/withdraw, profitable auto-unfreeze
- ACCOUNTING_EVENTS: reserve share amounts vs asset amounts, loss amounts, pending excess realization
**Key Questions**:
1. Do emitted parameters match the exact state transition and asset/share unit, especially reserve and settlement flows?
2. Are authority changes, reserve draws, bucket consumption, and auto-unfreeze behavior observable enough for operators?

### Template: SHARE_ALLOCATION_FAIRNESS
**Trigger**: SHARE_ALLOCATION flag detected.
**Relevance**: Priority ordering, target accrual, pending excess, reserve-first losses, and junior-to-senior loss absorption define the core tranche waterfall.
**Instantiation Parameters**:
- ALLOCATION_FIELDS: `targetRatePerSecondWad`, `baselineAssets`, `pendingExcess`, `excessShareBps`, `frozen`
- ORDERING: `tranchesByPriority`, priority index `0` as most senior, reverse-priority loss loop
- ENTRYPOINTS: `registerTrancheAt`, `setTrancheTargetBps`, `setTrancheExcessShareBps`, `settle`, `realizeExcess`, tranche `report`
- FAIRNESS_BOUND: total `excessShareBps <= 10_000`
**Key Questions**:
1. Can tranche insertion, stale tranches, or excess-share changes let late entrants capture yield or push losses to others?
2. Are profit, loss, pending excess, and freeze/unfreeze transitions fair across senior, junior, and equity-like tranches?

### Template: ECONOMIC_DESIGN_AUDIT
**Trigger**: MONETARY_PARAMETER flag detected.
**Relevance**: Target rates, excess-share splits, Hook caps, reserve size, and Yearn yield/loss assumptions directly determine tranche solvency and value distribution.
**Instantiation Parameters**:
- MONETARY_PARAMETERS: `targetRatePerSecondWad`, `excessShareBps`, `depositLimit`, deposit/withdraw rate limits, cooldown window values
- ECONOMIC_FORMULAS: live NAV accrual, `pnl = vaultAssets - totalClaims`, reserve-first loss draw, pending-excess realization
- SETTERS: `setTrancheTargetBps`, `setTrancheExcessShareBps`, Hook limit setters, reserve funding/sweeping
- STRESS_AREAS: negative yield, low Yearn liquidity, reserve exhaustion, stale pending excess
**Key Questions**:
1. Are target returns and excess shares sustainable under Yearn V3 loss, unrealized loss, shutdown, and liquidity limits?
2. Can governance-set parameters create insolvency, withdrawal unfairness, or economic griefing without violating local bounds?

### Template: EXTERNAL_PRECONDITION_AUDIT
**Trigger**: External interactions detected in `attack_surface.md`.
**Relevance**: Correctness depends on Yearn V3 vault behavior, Yearn strategy queue math, TokenizedStrategy hooks, ERC4626 reserve semantics, ERC20 asset behavior, and OZ role semantics.
**Instantiation Parameters**:
- EXTERNAL_DEPENDENCIES: underlying `ASSET`, Yearn V3 main vault, Yearn strategies, reserve ERC4626 vault, Yearn TokenizedStrategy, Hook-as-Yearn-hook, OpenZeppelin AccessControl
- PRECONDITIONS: same-asset reserve, synchronous redeemability, transferable/non-malicious shares, correct `convertToAssets`, correct `maxRedeem` and queue semantics
- LOCAL_BOUNDARIES: controller state updates before external redemption, Hook bucket keying by `msg.sender`, reserve draw bypass flag
- UNVERIFIED_PRODUCTION_BEHAVIOR: deployed token/vault/reserve behavior and live Yearn permissions
**Key Questions**:
1. Which external assumptions must hold for tranche NAV, settlement, and withdrawal caps to remain correct?
2. What happens if reserve ERC4626 or Yearn V3 semantics diverge through fees, async redeem, pause/shutdown, loss rounding, or nonstandard ERC20 behavior?

### Template: INTEGRATION_HAZARD_RESEARCH
**Trigger**: NAMED_EXTERNAL_PROTOCOL flag detected.
**Relevance**: Yearn V3 vault, TokenizedStrategy, BaseHooks, and strategy queue behavior are named external protocol dependencies; the local `VaultV3WithdrawLimit` mirror must match Yearn semantics.
**Instantiation Parameters**:
- NAMED_PROTOCOLS: Yearn V3, Yearn TokenizedStrategy
- LOCAL_MIRROR: `VaultV3WithdrawLimit.maxWithdraw`
- YEARn_SURFACES: `convertToAssets`, `maxRedeem`, `previewWithdraw`, `totalAssets`, `totalIdle`, `strategies`, `process_report`, shutdown/pause behavior
- FOCUS: withdraw-limit mirroring, report ordering, hook wiring, unrealized-loss rounding
**Key Questions**:
1. Does the local withdraw-limit mirror stay equivalent to Yearn V3 behavior under strategy queues, unrealized losses, and paused/shutdown states?
2. Can Yearn hook/report semantics cause reordering, callback, or accounting assumptions to fail for tranche strategies?

### Template: VERIFICATION_PROTOCOL
**Trigger**: Always used by verifiers.
**Relevance**: All candidate findings from tranche accounting, authority, external-precondition, and niche analysis must be independently validated before reporting.
**Instantiation Parameters**:
- VERIFICATION_SCOPE: Medium-plus findings and chained findings from breadth, depth, and niche agents
- REQUIRED_CONTEXT: finalized recon artifacts, candidate findings, source code, existing tests
- PROOF_STYLE: executable PoC or source-level proof with concrete state transitions
**Key Questions**:
1. Does each candidate produce a concrete exploit or invariant violation under stated preconditions?
2. Are external assumptions explicit enough to separate confirmed code bugs from dependency-risk notes?

## BINDING MANIFEST

| Template | Pattern Trigger | Required? | Reason |
|----------|-----------------|-----------|--------|
| SEMI_TRUSTED_ROLES | SEMI_TRUSTED_ROLE flag | YES | Keeper `settle`, `Keeper.settleAndReport`, management Hook/cooldown/unfreeze controls, governance tranche/reserve controls, emergency Yearn controls, and governance superuser behavior were detected. |
| TOKEN_FLOW_TRACING | BALANCE_DEPENDENT flag | YES | `VAULT.balanceOf(address(this))`, `reserveVault.balanceOf(address(this))`, and before/after `ASSET.balanceOf(address(this))` deltas drive NAV and redemption accounting. |
| MIGRATION_ANALYSIS | MIGRATION flag | YES | `setReserveVault` replaces reserve vaults after an old-share-empty check, and `withdrawReserve` sweeps reserve shares for migration. |
| CROSS_CHAIN_TIMING | CROSS_CHAIN flag | NO | No bridge, L1/L2, messenger, tunnel, or cross-chain state pattern was detected. |
| STAKING_RECEIPT_TOKENS | Receipt token detected | NO | No staking receipt, delegation, validator, unbonding, or liquid-staking receipt lifecycle was detected. |
| ZERO_STATE_RETURN | ERC4626/first-depositor pattern | YES | ERC4626/Yearn-like main vault and mutable reserve vault paths include first deposit, zero reserve, zero-supply tranche, and redeem conversion states. |
| TEMPORAL_PARAMETER_STALENESS | TEMPORAL flag | YES | `lastAccrual`, cooldown timestamps, withdrawal windows, and Hook rolling buckets all use timestamp-dependent state. |
| EVENT_CORRECTNESS | >15 events in event_definitions.md | YES | `emit_list.md` shows more than 15 event surfaces across controller, Hook, locked strategy, factory, keeper, and inherited OZ role events. |
| SHARE_ALLOCATION_FAIRNESS | SHARE_ALLOCATION flag | YES | Priority-ordered tranches, `excessShareBps`, target accrual, `pendingExcess`, reserve-first loss draw, and reverse-priority loss absorption were detected. |
| FLASH_LOAN_INTERACTION | FLASH_LOAN flag | NO | No native flash-loan entrypoint or flash-loan callback naming was detected. |
| FLASH_LOAN_INTERACTION | FLASH_LOAN_EXTERNAL flag | NO | No AMM/router/pool swap or liquidity integration pattern was detected. |
| ORACLE_ANALYSIS | ORACLE flag | NO | No oracle, TWAP, Chainlink, slot0, or price-feed pattern was detected. |
| ECONOMIC_DESIGN_AUDIT | MONETARY_PARAMETER flag | YES | Target rates, excess-share BPS, Hook caps/rate limits, and reserve settlement economics are monetary parameters. |
| EXTERNAL_PRECONDITION_AUDIT | External interactions detected | YES | External dependencies include underlying ERC20, Yearn V3 vault, Yearn strategy queue, TokenizedStrategy framework, reserve ERC4626 vault, and OZ role primitives. |
| STORAGE_LAYOUT_SAFETY | STORAGE_LAYOUT flag | NO | No proxy, upgradeable, delegatecall, inline assembly, `sstore`, or `sload` pattern was detected in in-scope contracts. |
| CROSS_CHAIN_MESSAGE_INTEGRITY | CROSS_CHAIN_MSG flag | NO | No LayerZero, CCIP, Wormhole, trusted-remote, or cross-chain receiver pattern was detected. |
| INTEGRATION_HAZARD_RESEARCH | NAMED_EXTERNAL_PROTOCOL flag | YES | Yearn V3 and Yearn TokenizedStrategy are named external protocols used by controller, Hook, and the withdraw-limit mirror. |

### Binding Rules
- SEMI_TRUSTED_ROLE flag detected -> SEMI_TRUSTED_ROLES **REQUIRED**
- BALANCE_DEPENDENT flag detected -> TOKEN_FLOW_TRACING **REQUIRED**
- STAKING_RECEIPT flag detected -> STAKING_RECEIPT_TOKENS **REQUIRED**
- MIGRATION flag detected -> MIGRATION_ANALYSIS **REQUIRED**
- CROSS_CHAIN flag detected -> CROSS_CHAIN_TIMING **REQUIRED**
- TEMPORAL flag detected -> TEMPORAL_PARAMETER_STALENESS **REQUIRED**
- SHARE_ALLOCATION flag detected -> SHARE_ALLOCATION_FAIRNESS **REQUIRED**
- FLASH_LOAN flag detected -> FLASH_LOAN_INTERACTION **REQUIRED**
- FLASH_LOAN_EXTERNAL flag detected -> FLASH_LOAN_INTERACTION **REQUIRED**
- ORACLE flag detected -> ORACLE_ANALYSIS **REQUIRED**
- MONETARY_PARAMETER flag detected -> ECONOMIC_DESIGN_AUDIT **REQUIRED**
- External interactions detected in attack_surface.md -> EXTERNAL_PRECONDITION_AUDIT **REQUIRED**
- ERC4626 flag detected -> ZERO_STATE_RETURN **REQUIRED**
- STORAGE_LAYOUT flag detected -> STORAGE_LAYOUT_SAFETY **REQUIRED**
- CROSS_CHAIN_MSG flag detected -> CROSS_CHAIN_MESSAGE_INTEGRITY **REQUIRED**
- NAMED_EXTERNAL_PROTOCOL flag detected -> INTEGRATION_HAZARD_RESEARCH **REQUIRED** (injectable into depth-external)
- MIXED_DECIMALS flag detected -> DIMENSIONAL_ANALYSIS **niche agent** RECOMMENDED (standalone agent, 1 budget slot)

### Injectable Skills

Protocol type classification: `vault`. ytranche is a tranche layer over a shared Yearn V3 vault with ERC4626-like tranche and reserve accounting.

| Injectable Skill | Protocol Type Trigger | Recommended? | Inject Into | Reason |
|------------------|-----------------------|--------------|-------------|--------|
| VAULT_ACCOUNTING | `vault` | YES | Core state or economic design agent (M4) | Controller, tranche strategies, Yearn V3 main vault, reserve ERC4626, and live/share accounting are the core protocol surface. |
| ACCOUNT_ABSTRACTION_SECURITY | `account_abstraction` | NO | Breadth agents, depth-external | No EntryPoint, UserOperation, paymaster, or ERC-4337 pattern detected. |
| NFT_PROTOCOL_SECURITY | `nft` | NO | Breadth agents, depth-token-flow, depth-edge-case | No ERC721/ERC1155/NFT marketplace, staking, or collateral logic detected. |
| GOVERNANCE_ATTACK_VECTORS | `governance` | NO | Breadth agents, depth-external, depth-edge-case | The protocol has privileged roles, but it is not a Governor/Timelock/voting/quorum/delegate governance protocol. |
| OUTCOME_DETERMINISM | `outcome_determinism` | NO | Breadth agents, depth-edge-case | No finite-pool selection, delayed fallback assignment, or observable default outcome pattern detected. |
| LENDING_PROTOCOL_SECURITY | `lending` | NO | Breadth agents, depth-token-flow, depth-edge-case, depth-state-trace | No borrow, repay, collateral, liquidation, LTV, health-factor, or debt-token surface detected. |
| DEX_INTEGRATION_SECURITY | `dex_integration` | NO | Breadth agents, depth-external, depth-edge-case | No swap, router, pool, add/remove liquidity, or amountOutMin integration detected. |
| INTEGRATION_HAZARD_RESEARCH | `NAMED_EXTERNAL_PROTOCOL` | YES | depth-external | Yearn V3 and TokenizedStrategy are named external protocol dependencies with mirrored withdraw-limit semantics. |

### Niche Agent Binding Rules
- MISSING_EVENT flag detected (setter_list.md has MISSING EVENT entries OR emit_list.md shows state-changing functions without events) -> EVENT_COMPLETENESS **niche agent** REQUIRED
- HAS_SIGNATURES flag detected (ecrecover/ECDSA.recover/permit/EIP712/domainSeparator/nonces/isValidSignature patterns found) -> SIGNATURE_VERIFICATION_AUDIT **niche agent** REQUIRED
- DOCUMENTATION is non-empty AND contains testable protocol claims (fee structures, thresholds, permissions, distribution logic) -> SPEC_COMPLIANCE_AUDIT **niche agent** REQUIRED (set `HAS_DOCS` flag)
- HAS_MULTI_CONTRACT flag detected (2+ in-scope contracts AND constraint_variables.md shows shared parameters/formulas across contracts) -> SEMANTIC_CONSISTENCY_AUDIT **niche agent** REQUIRED
- MULTI_STEP_OPS flag detected (approve/safeApprove/increaseAllowance/permit or depositFor/stakeFor/delegateTo/mintFor/withdrawFor/OnBehalf/claimFor/harvestFor/compoundFor patterns found) -> MULTI_STEP_OPERATION_SAFETY **niche agent** REQUIRED
- OUTCOME_CALLBACK flag detected (onERC721Received/onERC1155Received/tokensReceived/onTransferReceived/onFlashLoan/executeOperation patterns found) -> CALLBACK_RECEIVER_SAFETY **niche agent** REQUIRED

### Niche Agents (Phase 4b - standalone focused agents, 1 budget slot each)

| Niche Agent | Trigger | Required? | Reason |
|-------------|---------|-----------|--------|
| EVENT_COMPLETENESS | MISSING_EVENT flag (setter_list.md / emit_list.md) | YES | `setter_list.md` and `emit_list.md` identify silent or partially silent state changes: `TrancheFactory.setAddresses`, EmergencyAdmin forwarding functions, Hook bucket consumption, controller deposit/withdraw, reserve draw, and profitable auto-unfreeze. |
| SIGNATURE_VERIFICATION_AUDIT | HAS_SIGNATURES flag (detected_patterns.md) | NO | No `ecrecover`, ECDSA, permit, EIP712, domain separator, nonce, or ERC1271 pattern was detected. |
| SEMANTIC_CONSISTENCY_AUDIT | HAS_MULTI_CONTRACT flag (contract_inventory.md + constraint_variables.md) | YES | Multiple in-scope contracts share economic and limit semantics: controller live/backing accounting, strategy `totalAssets`/report realization, locked cooldown withdraw limits, Hook caps, and `VaultV3WithdrawLimit` mirror formulas. |
| MULTI_STEP_OPERATION_SAFETY | MULTI_STEP_OPS flag (detected_patterns.md) | NO | No approve-batch, on-behalf-of, delegated deposit/withdraw, permit, or claim/harvest/compound-for pattern was detected; keeper settle/report ordering is covered by role and temporal templates. |
| CALLBACK_RECEIVER_SAFETY | OUTCOME_CALLBACK flag (detected_patterns.md) | YES | Outcome-callback-like post hooks and token/vault calls were detected: tranche post-deposit/post-withdraw hooks, Hook public post hooks, safe transfers, reserve sweep, and Yearn/TokenizedStrategy callback-style integration. |
| SPEC_COMPLIANCE_AUDIT | HAS_DOCS flag (non-empty DOCUMENTATION with testable claims) | YES | Documentation and x-ray sources contain testable claims about waterfall accounting, settlement/report ordering, Yearn withdraw-limit mirroring, reserve behavior, cooldown lifecycle, Hook bucket keying, and authority boundaries. |
| DIMENSIONAL_ANALYSIS | MIXED_DECIMALS flag (mulDiv/mulWad + 1e6/1e8/decimals()/10** in scope) | NO | Mixed-decimal markers were not detected; code uses WAD-style 1e18 math without detected token-decimal conversions. |

### Manifest Summary
- **Total Required Breadth Agents**: 10
- **Total Required Niche Agents**: 4
- **Total Optional Agents**: 13
- **HARD GATE**: Orchestrator MUST spawn agent for each REQUIRED template AND each REQUIRED niche agent
