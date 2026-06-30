# Template Recommendations

## Protocol Classification

- Protocol type: `vault`
- Secondary characteristics: `structured_credit`, `waterfall_accounting`, `ERC4626`, `receipt_token`, `role_gated_ops`
- Named external protocol detected: `Yearn V3`

## Recommended Templates

### `SEMI_TRUSTED_ROLES`

- Trigger: governance superuser bypass in `Authorizer.isAuthorized()` and multiple privileged planes (`src/periphery/Authorizer.sol:75-78`, `src/TrancheStrategy.sol:77-83`, `src/TrancheFactory.sol:89-95`)
- Relevance: governance satisfies every `isAuthorized` role, while tranche hook rotation and future factory deployment config live outside the shared authorizer path
- Instantiation Parameters:
  - privileged_roles: `GOVERNANCE_ROLE`, `DEFAULT_ADMIN_ROLE`, `MANAGEMENT_ROLE`, `KEEPER_ROLE`, `EMERGENCY_ROLE`, immutable tranche `GOVERNANCE`, factory-local `management`
  - critical_functions: `registerTranche*`, `setReserveVault`, `setTrancheTargetBps`, `setTrancheExcessShareBps`, `unfreeze`, `setHook`, `setAddresses`, emergency actions
  - authority_boundaries: `Authorizer`, `TrancheStrategy`, `TrancheFactory`, external Yearn roles
- Key Questions:
  - Can governance or factory-local management alter economic or operational invariants without equivalent logging or downstream guardrails?
  - Are keeper/emergency powers narrower in practice than they appear from their call surfaces?
  - Do immutable governance and authorizer governance ever diverge in a way that strands or duplicates authority?

### `TOKEN_FLOW_TRACING`

- Trigger: balance-dependent accounting across controller, vault, reserve, and cooldown conversions (`src/TrancheController.sol:329-346`, `src/TrancheController.sol:391-436`, `src/LockedTrancheStrategy.sol:144-145`)
- Relevance: token movement and accounting movement are intentionally decoupled across settlement, reserve draw, Yearn redeem, and share cooldown paths
- Instantiation Parameters:
  - assets: underlying ERC20, main-vault shares, reserve-vault shares, tranche shares
  - flow_roots: tranche deposit, tranche withdraw, reserve funding, reserve draw, settle profit/loss, realize excess, cooldown redemption
  - edge_state: `pendingExcess`, `baselineAssets`, `reserveDepositInProgress`, `cooldowns[user]`
- Key Questions:
  - Where can asset movement and claim movement diverge temporarily or permanently?
  - Does any path debit claims before confirming external asset delivery?
  - Can reserve or cooldown conversions create asymmetric rounding or stale-cap behavior?

### `STAKING_RECEIPT_TOKENS`

- Trigger: receipt tokens at multiple layers: Yearn main-vault shares, reserve ERC4626 shares, tranche shares
- Relevance: the system prices and throttles assets through receipt-token conversions rather than raw balances alone
- Instantiation Parameters:
  - receipt_tokens: controller-held Yearn shares, controller-held reserve shares, user-held tranche shares
  - conversion_functions: `convertToAssets`, `maxRedeem`, `previewWithdraw`, `balanceOf`
  - trust_assumptions: same-asset reserve, queue-based Yearn valuation, TokenizedStrategy share accounting
- Key Questions:
  - Which receipt-token conversions are trusted as exact vs approximate?
  - Can share-price movement during cooldown or settlement change user-visible entitlement in surprising ways?
  - Is any receipt-token layer treated as redeemable when it may only be transferable or partially liquid?

### `ZERO_STATE_RETURN`

- Trigger: ERC4626/receipt-token valuation patterns and first-state-sensitive conversions
- Relevance: reserve-vault and main-vault conversions are used for accounting and capacity, while tranche shares feed cooldown `convertToAssets()` during exit
- Instantiation Parameters:
  - zero_state_surfaces: empty reserve vault, empty main-vault position, stale cooldown bucket after full burn, newly registered tranche with zero baseline
  - conversion_calls: `vaultAssets`, `reserveAssets`, `availableWithdrawLimit` in locked tranche
- Key Questions:
  - Are empty-state conversions or zero-share transitions safe and monotonic?
  - Can the first reserve funding or first reserve draw introduce unexpected rounding or revert behavior?
  - Does a zeroed cooldown record always align with zero remaining exit capacity?

### `TEMPORAL_PARAMETER_STALENESS`

- Trigger: settle/report ordering, rate-limit windows, cooldown windows, freeze/unfreeze timing
- Relevance: the protocol is highly timing-sensitive even without oracle inputs
- Instantiation Parameters:
  - temporal_params: `rateLimitWindow`, `cooldownDuration`, `withdrawalWindow`, `lastAccrual`, `frozen`, `pendingExcess`
  - temporal_flows: `settle` -> `report`, reserve draw hook bypass, cooldown overwrite/cancel/restart
  - privileged_time_controls: management setters, keeper cadence
- Key Questions:
  - What stale state persists if keepers settle without reporting, or report late?
  - Can parameter updates mid-lifecycle strand users or alter realized economics unexpectedly?
  - Are cooldown and freeze lifecycles synchronized with the accounting assumptions users see through `totalAssets` and withdraw caps?

### `EVENT_CORRECTNESS`

- Trigger: 24 locally declared events and several high-impact silent local setters
- Relevance: event coverage is broad but incomplete for factory config, role-admin rewiring, and local emergency target selection
- Instantiation Parameters:
  - event_count: `24`
  - missing_event_sites: `TrancheFactory.setAddresses`, `Authorizer.setRoleAdmin`
  - local_silent_external_effects: all `EmergencyAdmin` functions
- Key Questions:
  - Are critical authority or configuration changes missing first-party events?
  - Do emitted parameters expose enough information to reconstruct economic state transitions?
  - Should local silent external-effect functions be treated as observability gaps even if Yearn emits downstream events?

### `SHARE_ALLOCATION_FAIRNESS`

- Trigger: explicit tranche priority, target accrual, excess-share allocation, junior-first loss waterfall
- Relevance: fair and intended claim allocation is the protocol’s core product
- Instantiation Parameters:
  - allocation_variables: `priority`, `targetRatePerSecondWad`, `excessShareBps`, `baselineAssets`, `pendingExcess`, `frozen`
  - allocation_functions: `registerTrancheAt`, `_liveAssetsView`, `settle`, `realizeExcess`, `trancheCoverage`
  - focus_cases: inserted tranches, partial excess-share totals, reserve-assisted losses, frozen tranche reactivation
- Key Questions:
  - Do late-added or inserted tranches gain or lose unfairly relative to incumbents?
  - Are profit and loss always allocated in the intended order under partial reserve support and delayed reporting?
  - Can target accrual or freeze state bias one tranche cohort over another beyond the design intent?

### `ECONOMIC_DESIGN_AUDIT`

- Trigger: monetary-parameter setters and complex economic state machine
- Relevance: the main risk is economic correctness, not merely access control
- Instantiation Parameters:
  - monetary_params: target bps, excess share bps, deposit limits, rate limits, reserve choice, cooldown/window
  - economic_edges: settle profit/loss, reserve backstop, Yearn withdraw loss pass-through, pending excess realization
  - assumptions: same-asset reserve, main-vault profit/loss as sole PnL source, reserve not used for direct redemptions
- Key Questions:
  - Are there states where tranche claims drift from backing assets longer than intended?
  - Does reserve support preserve intended tranche economics under rounding, partial liquidity, or paused external systems?
  - Are rate limits and deposit caps consistent with the advertised solvency and withdrawability model?

### `EXTERNAL_PRECONDITION_AUDIT`

- Trigger: material external interactions throughout controller, hook, emergency admin, and withdraw-limit library
- Relevance: Yearn and reserve behavior are foundational preconditions rather than optional integrations
- Instantiation Parameters:
  - external_systems: underlying ERC20, Yearn V3 vault, Yearn strategy queue, reserve ERC4626, inherited TokenizedStrategy/BaseHooks
  - unverified_surfaces: `convertToAssets`, `maxRedeem`, `previewWithdraw`, hook callbacks, `setPaused`, shutdown methods, strategy withdraw limits
  - critical_local_callers: `TrancheController`, `Hook`, `EmergencyAdmin`, `TrancheStrategy`, `LockedTrancheStrategy`
- Key Questions:
  - Which invariants fail closed vs fail open when an external dependency behaves unexpectedly?
  - Can external liveness or queue changes trap value or misstate withdraw limits?
  - Where does the code assume specific external hook ordering or ERC4626 rounding semantics?

### `INTEGRATION_HAZARD_RESEARCH`

- Trigger: named external protocol integration with `Yearn V3`
- Relevance: the protocol explicitly mirrors and depends on Yearn V3 queue and vault semantics
- Instantiation Parameters:
  - named_protocols: `Yearn V3`
  - integration_points: controller deposit/redeem/NAV, hook withdraw-limit mirror, emergency admin target operations, TokenizedStrategy inheritance
  - repo_focus: withdraw-limit mirroring, shutdown semantics, hook callback order, strategy queue losses
- Key Questions:
  - Does the local mirror in `VaultV3WithdrawLimit` match the specific Yearn V3 behavior assumed by the controller and hook?
  - Are there Yearn lifecycle states where ytranche accounting stays live while the integration effectively stops being redeemable or depositable?
  - Can emergency actions or main-vault direct deposit rules conflict with tranche expectations?

## Injectable Skills

| Skill | Required? | Inject Into | Reason |
|-------|-----------|-------------|--------|
| `VAULT_ACCOUNTING` | YES | core economic-design breadth lane / depth state-trace | protocol is a vault-of-vaults with waterfall accounting, receipt-token valuation, and delayed profit realization |
| `INTEGRATION_HAZARD_RESEARCH` | YES | depth-external | named external protocol `Yearn V3` is central to solvency, withdraw caps, and emergency behavior |

## Niche Agents

| Niche Agent | Trigger | Required? | Reason |
|-------------|---------|-----------|--------|
| `EVENT_COMPLETENESS` | `MISSING_EVENT` | YES | `TrancheFactory.setAddresses` and `Authorizer.setRoleAdmin` are true local silent setters; `EmergencyAdmin` is locally silent for high-impact external operations |
| `SIGNATURE_VERIFICATION_AUDIT` | `HAS_SIGNATURES` | NO | no local signature, permit, EIP-712, or `isValidSignature` patterns detected |
| `SEMANTIC_CONSISTENCY_AUDIT` | `HAS_MULTI_CONTRACT` | YES | controller, hook, strategies, keeper, and reserve path share timing/accounting variables; see `constraint_variables.md` |
| `MULTI_STEP_OPERATION_SAFETY` | `MULTI_STEP_OPS` | NO | no on-behalf-of user flow or approval choreography beyond standard ERC20 approvals to trusted externals |
| `CALLBACK_RECEIVER_SAFETY` | `OUTCOME_CALLBACK` | NO | no callback receiver handlers or flash-loan callbacks in scope |
| `SPEC_COMPLIANCE_AUDIT` | `HAS_DOCS` | YES | `README.md` and x-ray notes contain testable claims about reserve usage, settle/report ordering, hook gating, and role boundaries |
| `DIMENSIONAL_ANALYSIS` | `MIXED_DECIMALS` | NO | fixed-point WAD math exists, but no mixed token-decimal vocabulary or `1e6/1e8/decimals()` cross-scale patterns were found in scope |

## BINDING MANIFEST

| Template | Pattern Trigger | Required? | Reason |
|----------|-----------------|-----------|--------|
| `SEMI_TRUSTED_ROLES` | `SEMI_TRUSTED_ROLE` flag | YES | governance superuser bypass plus separate immutable tranche governance and factory-local management planes |
| `TOKEN_FLOW_TRACING` | `BALANCE_DEPENDENT` flag | YES | `balanceOf/convertToAssets/maxRedeem/previewWithdraw` drive accounting and exit paths across controller, reserve, and cooldown flows |
| `MIGRATION_ANALYSIS` | `MIGRATION` flag | NO | no proxy, upgrade, or migration flow in scope beyond reserve sweep/rotation |
| `CROSS_CHAIN_TIMING` | `CROSS_CHAIN` flag | NO | no bridge or cross-chain messaging surface detected |
| `STAKING_RECEIPT_TOKENS` | Receipt token detected | YES | Yearn vault shares, reserve vault shares, and tranche shares are all receipt-style tokens |
| `ZERO_STATE_RETURN` | ERC4626/first-depositor pattern | YES | ERC4626-style conversions and empty-state accounting matter for reserve/main-vault/cooldown transitions |
| `TEMPORAL_PARAMETER_STALENESS` | `TEMPORAL` flag | YES | settle/report cadence, rate windows, cooldown windows, and freeze timing are core correctness drivers |
| `EVENT_CORRECTNESS` | `>15` events in scope | YES | 24 local events plus silent local setters justify dedicated event analysis |
| `SHARE_ALLOCATION_FAIRNESS` | `SHARE_ALLOCATION` flag | YES | tranche priority and target/excess/loss distribution define user outcomes |
| `FLASH_LOAN_INTERACTION` | `FLASH_LOAN` flag | NO | no flash-loan entry point or callback surface detected |
| `FLASH_LOAN_INTERACTION` | `FLASH_LOAN_EXTERNAL` flag | NO | external integrations exist, but none are flash-loan style |
| `ORACLE_ANALYSIS` | `ORACLE` flag | NO | no price oracle or oracle-fed parameter detected |
| `ECONOMIC_DESIGN_AUDIT` | `MONETARY_PARAMETER` flag | YES | economic parameters are mutable and central to solvency/fairness |
| `EXTERNAL_PRECONDITION_AUDIT` | External interactions detected | YES | 6 material external dependency surfaces, most UNVERIFIED from local code |
| `STORAGE_LAYOUT_SAFETY` | `STORAGE_LAYOUT` flag | NO | no proxy/diamond/delegatecall/assembly storage pattern detected |
| `CROSS_CHAIN_MESSAGE_INTEGRITY` | `CROSS_CHAIN_MSG` flag | NO | no LayerZero/CCIP/Wormhole-style message handlers detected |
| `INTEGRATION_HAZARD_RESEARCH` | `NAMED_EXTERNAL_PROTOCOL` flag | YES | Yearn V3 semantics are central to withdraw limits, accounting, and emergency operations |

### Binding Rules Applied

- `SEMI_TRUSTED_ROLE`: YES
- `BALANCE_DEPENDENT`: YES
- `STAKING_RECEIPT`: YES
- `MIGRATION`: NO
- `CROSS_CHAIN`: NO
- `TEMPORAL`: YES
- `SHARE_ALLOCATION`: YES
- `FLASH_LOAN`: NO
- `FLASH_LOAN_EXTERNAL`: NO
- `ORACLE`: NO
- `MONETARY_PARAMETER`: YES
- External interactions detected: YES
- ERC4626 / receipt-token pattern: YES
- `STORAGE_LAYOUT`: NO
- `CROSS_CHAIN_MSG`: NO
- `NAMED_EXTERNAL_PROTOCOL`: YES (`Yearn V3`)
- `HAS_DOCS`: YES
- `HAS_MULTI_CONTRACT`: YES
- `MISSING_EVENT`: YES

### Manifest Summary

- Total Required Breadth Agents: `10`
- Total Required Niche Agents: `3`
- Total Optional Agents: `11`
- Hard Gate: orchestrator should queue every `Required? = YES` template plus `EVENT_COMPLETENESS`, `SEMANTIC_CONSISTENCY_AUDIT`, and `SPEC_COMPLIANCE_AUDIT`
