# Template Recommendations - Recon Agent 3B

Network/MCP/web unavailable by instruction. External call dependent research is UNAVAILABLE; later agents should use only local dependency code/docs unless the orchestrator changes constraints.

## Recommended Templates

### Template: SEMI_TRUSTED_ROLES
**Trigger**: `SEMI_TRUSTED_ROLE` flag.
**Relevance**: Governance is a runtime superuser for `isAuthorized`, management controls limits/cooldowns/emergency shutdowns, keeper controls waterfall timing, and default admin controls role topology.
**Instantiation Parameters**:
- `Role contract`: `src/periphery/Authorizer.sol`
- `Gated contracts`: `TrancheController`, `Hook`, `Keeper`, `EmergencyAdmin`, `LockedTrancheStrategy`
- `Key roles`: `GOVERNANCE_ROLE`, `MANAGEMENT_ROLE`, `KEEPER_ROLE`, `EMERGENCY_ROLE`, `DEFAULT_ADMIN_ROLE`
**Key Questions**:
1. Can governance/default-admin divergence create unexpected superuser or stranded-admin states?
2. Can keeper timing around `settle`/`report` shift value across tranches?

### Template: TOKEN_FLOW_TRACING
**Trigger**: `BALANCE_DEPENDENT` flag.
**Relevance**: Main vault shares, reserve shares, and underlying balance deltas directly influence PnL, withdrawal proceeds, and reserve support.
**Instantiation Parameters**:
- `Asset`: controller immutable `ASSET`
- `Balance reads`: controller Yearn/reserve share balances, redeem balance deltas, VaultV3 withdraw mirror
- `Flow paths`: deposit, withdraw, reserve fund/draw/sweep, settle/report
**Key Questions**:
1. What happens if Yearn vault shares or reserve shares are sent unsolicited to the controller?
2. Are fee-on-transfer/rebasing assets incompatible with baseline accounting?

### Template: STAKING_RECEIPT_TOKENS
**Trigger**: receipt token / ERC4626 share model.
**Relevance**: Tranches are ERC4626-like Yearn strategies over a shared Yearn vault; reserve is also ERC4626.
**Instantiation Parameters**:
- `Receipt tokens`: tranche strategy shares, Yearn main vault shares, reserve vault shares
- `Conversion functions`: `convertToAssets`, `previewWithdraw`, `maxRedeem`, `redeem`
**Key Questions**:
1. Do share/asset conversions round in favor of the system or users under zero/dust states?
2. Can receipt-token donations alter settlement or reserve coverage?

### Template: MIGRATION_ANALYSIS
**Trigger**: migration/rotation surfaces.
**Relevance**: Reserve vault rotation, hook rotation, and factory future deployment address rotation are explicit operational migration paths.
**Instantiation Parameters**:
- `Rotation points`: `setReserveVault`, `setHook`, `setAddresses`
- `Safety checks`: old reserve empty check, zero-address checks, governance/management gates
**Key Questions**:
1. Can reserve shares become stranded during reserve migration?
2. Can hook/factory address rotation split canonical vs active system assumptions?

### Template: TEMPORAL_PARAMETER_STALENESS
**Trigger**: `TEMPORAL` flag.
**Relevance**: Accrual timestamps, rate-limit windows, cooldown windows, and freeze/unfreeze timing all impact exits and waterfall accounting.
**Instantiation Parameters**:
- `Temporal state`: `lastAccrual`, `rateLimitWindow`, `windowStart`, `cooldownEnd`, `windowEnd`, `frozen`
- `Time functions`: `_accrue`, `settle`, `unfreeze`, `_consume`, `availableWithdrawLimit`, `startCooldown`
**Key Questions**:
1. Can config changes during an active cooldown or rate window create stale/mispriced limits?
2. Does profit auto-unfreeze restart accrual from the intended timestamp?

### Template: SHARE_ALLOCATION_FAIRNESS
**Trigger**: `SHARE_ALLOCATION` flag.
**Relevance**: Profit and loss are assigned by tranche priority, target rates, and excess-share bps; users enter and exit via inherited share mint/burn logic.
**Instantiation Parameters**:
- `Allocation rules`: excess shares by bps, junior-first loss absorption, pending-before-baseline loss order
- `Entry and exit points`: strategy deposit/mint/withdraw/redeem and controller `settle`
**Key Questions**:
1. Can late depositors capture accrued target or pending excess unfairly?
2. Can withdrawals before/after `settle` or `report` shift losses/profits between users?

### Template: FLASH_LOAN_INTERACTION
**Trigger**: `FLASH_LOAN_EXTERNAL` flag.
**Relevance**: No direct flash-loan API was found, but atomic deposits/withdrawals and external Yearn/reserve calls can be sequenced around settlement/report.
**Instantiation Parameters**:
- `Atomic paths`: tranche deposit, tranche withdraw, reserve fund, keeper settle/report
- `External contracts`: Yearn V3 main vault, reserve ERC4626
**Key Questions**:
1. Can an attacker use same-block deposit/withdraw around keeper settlement to capture or avoid PnL?
2. Can reserve funding immediately before settlement change who absorbs a loss?

### Template: ECONOMIC_DESIGN_AUDIT
**Trigger**: `MONETARY_PARAMETER` flag.
**Relevance**: Target bps, excess shares, deposit/withdraw caps, and cooldown windows define economic behavior and liveness.
**Instantiation Parameters**:
- `Monetary setters`: `setTrancheTargetBps`, `setTrancheExcessShareBps`, hook limit setters, cooldown/window setters
- `Bounds`: `MAX_BPS`, `MAX_COOLDOWN_DURATION`, `MIN_WITHDRAWAL_WINDOW`, rate limit window > 0
**Key Questions**:
1. Are monetary bounds sufficient under extreme tranche counts and long elapsed time?
2. Can total excess share < 100% cause repeated profit resurfacing or value skew?

### Template: EXTERNAL_PRECONDITION_AUDIT
**Trigger**: external interactions detected.
**Relevance**: Correctness depends on Yearn V3 vault semantics, ERC4626 reserve behavior, inherited TokenizedStrategy hooks, and OpenZeppelin AccessControl.
**Instantiation Parameters**:
- `External dependencies`: Yearn V3 `IVault`, Yearn TokenizedStrategy/BaseHooks, reserve `IERC4626`, OpenZeppelin AccessControl
- `Local boundaries`: controller deposits/redeems, hook withdraw mirror, emergency admin target calls
**Key Questions**:
1. Which external functions can revert, round down, pause, or return less than requested?
2. Does `VaultV3WithdrawLimit` exactly match the local Yearn V3 dependency revision?

### Template: ZERO_STATE_RETURN
**Trigger**: ERC4626/first-depositor pattern.
**Relevance**: Empty tranche, empty main vault position, empty reserve, and zero-rate states affect conversion and cap logic.
**Instantiation Parameters**:
- `Zero states`: no registered tranches, zero baseline, zero pending excess, empty reserve, zero rate limits, disabled cooldown
- `Conversion points`: strategy `totalAssets`, reserve/main vault `convertToAssets`, `previewWithdraw`
**Key Questions**:
1. Are first deposits after donations/frozen states priced correctly?
2. Can zero rate limits or zero reserve vault state unexpectedly block critical operations?

### Template: EVENT_CORRECTNESS
**Trigger**: >15 events and `MISSING_EVENT` flag.
**Relevance**: System has 24 local declared events plus inherited role/strategy events; several state paths are silent or rely on external target events.
**Instantiation Parameters**:
- `Eventful contracts`: `TrancheController`, `Hook`, `TrancheFactory`, `LockedTrancheStrategy`, `Keeper`, `TrancheStrategy`
- `Silent paths`: `setAddresses`, hook bucket consumption, profit auto-unfreeze, reserve draw, emergency pass-through
**Key Questions**:
1. Are emitted parameters sufficient for off-chain reconstruction of waterfall state?
2. Which silent paths matter for incident response or accounting monitors?

### Template: INTEGRATION_HAZARD_RESEARCH
**Trigger**: `NAMED_EXTERNAL_PROTOCOL` flag.
**Relevance**: Yearn V3 and TokenizedStrategy are identifiable external protocols.
**Instantiation Parameters**:
- `Named protocols`: Yearn V3 vault, Yearn TokenizedStrategy
- `Status`: External/web research unavailable; use local dependency code only if permitted by phase scope.
**Key Questions**:
1. Are local interface assumptions consistent with the bundled Yearn dependencies?
2. Are Yearn shutdown/pause/withdraw-queue edge cases mirrored correctly?

## BINDING MANIFEST

| Template | Pattern Trigger | Required? | Reason |
|---|---|---:|---|
| SEMI_TRUSTED_ROLES | SEMI_TRUSTED_ROLE flag | YES | Governance/management/keeper/emergency/default-admin roles found across Authorizer and periphery. |
| TOKEN_FLOW_TRACING | BALANCE_DEPENDENT flag | YES | Controller and withdraw mirror rely on `balanceOf(address(this))` and balance deltas. |
| MIGRATION_ANALYSIS | MIGRATION flag | YES | Reserve vault rotation, hook rotation, and factory config rotation found. |
| CROSS_CHAIN_TIMING | CROSS_CHAIN flag | NO | No cross-chain timing or bridge patterns found. |
| STAKING_RECEIPT_TOKENS | Receipt token detected | YES | Yearn vault shares, tranche strategy shares, and reserve ERC4626 shares. |
| ZERO_STATE_RETURN | ERC4626/first-depositor pattern | YES | ERC4626-like strategy and reserve/main vault conversion surfaces found. |
| TEMPORAL_PARAMETER_STALENESS | TEMPORAL flag | YES | Accrual timestamps, cooldowns, rolling rate windows, freeze/unfreeze timing. |
| EVENT_CORRECTNESS | >15 events in event definitions | YES | 24 local declared events; event gaps detected. |
| SHARE_ALLOCATION_FAIRNESS | SHARE_ALLOCATION flag | YES | Profit/loss waterfall and inherited share mint/burn routes found. |
| FLASH_LOAN_INTERACTION | FLASH_LOAN flag | NO | No explicit flash-loan API/callback found. |
| FLASH_LOAN_INTERACTION | FLASH_LOAN_EXTERNAL flag | YES | Atomic external Yearn/reserve interactions around settle/report. |
| ORACLE_ANALYSIS | ORACLE flag | NO | No oracle imports/price feeds found. |
| ECONOMIC_DESIGN_AUDIT | MONETARY_PARAMETER flag | YES | Target/excess bps, limits, rates, cooldown/window setters found. |
| EXTERNAL_PRECONDITION_AUDIT | External interactions detected | YES | Yearn V3, reserve ERC4626, TokenizedStrategy, AccessControl dependencies. |
| STORAGE_LAYOUT_SAFETY | STORAGE_LAYOUT flag | NO | No proxy/delegatecall/assembly/sstore/sload patterns found. |
| CROSS_CHAIN_MESSAGE_INTEGRITY | CROSS_CHAIN_MSG flag | NO | No LayerZero/CCIP/Wormhole/OFT receiver/trusted remote patterns found. |
| INTEGRATION_HAZARD_RESEARCH | NAMED_EXTERNAL_PROTOCOL flag | YES | Yearn V3/TokenizedStrategy detected; external call research unavailable, local dependency analysis only. |

## Injectable Skills
| Injectable Skill | Protocol Type Trigger | Required? | Inject Into | Reason |
|---|---|---:|---|---|
| VAULT_ACCOUNTING | vault | YES | Core state or economic design agent | Protocol is a tranche/vault accounting layer over Yearn V3 with ERC4626-like strategies. |
| ACCOUNT_ABSTRACTION_SECURITY | account_abstraction | NO | Breadth/depth-external | No ERC-4337/EntryPoint/UserOperation patterns. |
| NFT_PROTOCOL_SECURITY | nft | NO | Breadth/depth-token-flow/depth-edge-case | No ERC721/ERC1155 protocol logic. |
| GOVERNANCE_ATTACK_VECTORS | governance | NO | Breadth/depth-external/depth-edge-case | Role/admin system exists but no Governor/Timelock/voting proposal mechanics. Cover through SEMI_TRUSTED_ROLES. |
| OUTCOME_DETERMINISM | outcome_determinism | NO | Breadth/depth-edge-case | No finite-pool selection or callback outcome-default pattern. |
| LENDING_PROTOCOL_SECURITY | lending | NO | Breadth/depth-token-flow/depth-edge-case/depth-state-trace | No borrow/repay/liquidation/collateral logic. |
| DEX_INTEGRATION_SECURITY | dex_integration | NO | Breadth/depth-external/depth-edge-case | No swap/router/liquidity integration. |
| INTEGRATION_HAZARD_RESEARCH | NAMED_EXTERNAL_PROTOCOL | YES | depth-external | Yearn V3/TokenizedStrategy are named external protocols; research constrained to local files. |

## Niche Agents
| Niche Agent | Trigger | Required? | Reason |
|---|---|---:|---|
| EVENT_COMPLETENESS | MISSING_EVENT flag | YES | `setAddresses`, hook bucket consumption, profit auto-unfreeze, reserve draw, and emergency pass-through have local event gaps. |
| SIGNATURE_VERIFICATION_AUDIT | HAS_SIGNATURES flag | NO | No signature/EIP712/permit patterns found. |
| SEMANTIC_CONSISTENCY_AUDIT | HAS_MULTI_CONTRACT flag | YES | Multiple contracts share controller/hook/rate/cap/accounting formulas and authority assumptions. |
| MULTI_STEP_OPERATION_SAFETY | MULTI_STEP_OPS flag | NO | No on-behalf or batch approval/multicall patterns found. |
| CALLBACK_RECEIVER_SAFETY | OUTCOME_CALLBACK flag | NO | No callback receiver or low-level value-call handlers found. |
| SPEC_COMPLIANCE_AUDIT | HAS_DOCS flag | YES | README and x-ray docs contain testable claims about settlement, reserve, roles, hooks, cooldowns, and invariants. |
| DIMENSIONAL_ANALYSIS | MIXED_DECIMALS flag | YES | WAD/BPS/share/assets/time units mix across controller, hook, locked strategy, and withdraw mirror. |
| SEMANTIC_GAP_INVESTIGATOR | Phase 4a.5 semantic gap flags | NO | No Phase 4a.5 artifact available in this phase. |
| STABLESWAP_COMPLIANCE | STABLESWAP_FORK flag | NO | No Curve/StableSwap `get_d/get_y/ramp_a` patterns found. |

## Manifest Summary
- Total Required Standard Templates: 10
- Total Required Injectable Skills: 2
- Total Required Niche Agents: 4
- Total Optional/Not-Triggered Entries: 14
- HARD GATE: Orchestrator should spawn or merge every `Required? = YES` template/skill/niche agent subject to mode and budget rules.
- External research status: UNAVAILABLE. Do not use web/MCP for Yearn, reserve vault, or production ABI/source lookup under the current phase constraints.
