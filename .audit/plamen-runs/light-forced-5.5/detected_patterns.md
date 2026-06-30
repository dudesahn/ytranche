# Detected Patterns - Recon Agent 3B

Scope: in-scope Solidity under `src/`, excluding `src/test/`, `lib/`, `out/`, and `cache/`. External call dependent research unavailable; no web/MCP used.

## Phase 1 Pattern Flags
| Flag | Detected | Evidence | Notes |
|---|---:|---|---|
| SEMI_TRUSTED_ROLE | YES | `src/periphery/Roles.sol:14-17` defines governance/management/keeper/emergency roles; `src/periphery/Authorized.sol:28-35` gates via `isAuthorized`/`hasRole`; `src/periphery/Authorizer.sol:75-78` makes governance a superuser for `isAuthorized`. | Multiple operational roles with different trust boundaries. |
| BALANCE_DEPENDENT | YES | `src/TrancheController.sol:329-341` uses `VAULT.balanceOf(address(this))` and `reserveVault.balanceOf(address(this))`; `src/TrancheController.sol:432-436` measures received assets by local balance delta; `src/libraries/VaultV3WithdrawLimit.sol:24` and `:83-84` read vault/strategy balances. | Token/share donation and external accounting dependency. |
| STAKING_RECEIPT | YES | `src/TrancheStrategy.sol:30` extends Yearn `BaseHooks`; `src/TrancheController.sol:329-335` values Yearn vault shares; `src/TrancheController.sol:339-341` values reserve ERC4626 shares. | ERC4626/Yearn vault share receipt model. |
| MIGRATION | YES | `src/TrancheController.sol:216-229` reserve vault replacement requires old reserve empty; `src/TrancheStrategy.sol:77-82` hook rotation; `src/TrancheFactory.sol:89-95` future deployment address rotation. | No proxy upgrade, but explicit migration/rotation surfaces exist. |
| CROSS_CHAIN | NO | No bridge, chain-id sync, L2 messenger, Wormhole, LayerZero, CCIP, or cross-chain timing patterns found in scoped Solidity. | Not recommended. |
| TEMPORAL | YES | `src/TrancheController.sol:200`, `:261`, `:595-603` accrual timestamps; `src/Hook.sol:267-284` rolling rate-limit windows; `src/LockedTrancheStrategy.sol:140-164` cooldown/window timing. | Time-dependent accounting and exit gates. |
| SHARE_ALLOCATION | YES | `src/TrancheController.sol:511-513` excess profit allocation by `excessShareBps`; `src/TrancheController.sol:540-549` loss allocation pending-first then baseline; inherited strategy share mint/burn routes through controller assets. | Tranche waterfall and share/NAV fairness. |
| FLASH_LOAN | NO | No `flashLoan`, `onFlashLoan`, `executeOperation`, or AMM callback patterns detected. | Not recommended. |
| FLASH_LOAN_EXTERNAL | YES | External vault interactions with Yearn and ERC4626 reserve are synchronous and value-bearing: `src/TrancheController.sol:401`, `:433`, `:575-583`; `src/Hook.sol:211-219` mirrors external Yearn withdraw queue. | No explicit flash-loan API, but atomic external vault paths merit adversarial sequence analysis under this flag. |
| ORACLE | NO | No Chainlink/TWAP/oracle imports or price feed reads found. `convertToAssets` is vault accounting, not a price oracle in local code. | Not recommended. |
| MONETARY_PARAMETER | YES | `src/TrancheController.sol:234-252` target/excess setters; `src/Hook.sol:118-147` cap/rate setters; `src/LockedTrancheStrategy.sol:107-118` cooldown/window setters. | Rates, caps, shares, windows directly affect user value. |
| ERC4626 / first-depositor | YES | Tranche strategies are Yearn TokenizedStrategy ERC4626-like vaults; controller reserve is `IERC4626`; main Yearn vault uses ERC4626-like `convertToAssets`, `maxRedeem`, `previewWithdraw`, `redeem`. Evidence: `src/TrancheController.sol:6`, `:329-341`, `:574-585`. | First-deposit, zero-supply, rounding, and donation paths required. |
| STORAGE_LAYOUT | NO | No proxy/upgradeable/diamond/delegatecall/inline assembly/sstore/sload patterns found in scoped production Solidity. | Not recommended. |
| CROSS_CHAIN_MSG | NO | No `lzReceive`, `ccipReceive`, `receiveWormholeMessages`, `setPeer`, or `setTrustedRemote` patterns found. | Not recommended. |
| NAMED_EXTERNAL_PROTOCOL | YES | Yearn V3 vault imports and TokenizedStrategy imports: `src/TrancheController.sol:8`, `src/Hook.sol:4`, `src/libraries/VaultV3WithdrawLimit.sol:4-5`, `src/TrancheStrategy.sol:8`, `src/LockedTrancheStrategy.sol:5`. | External hazard research would normally compare exact Yearn revision; unavailable offline. |
| HAS_SIGNATURES | NO | No `ecrecover`, `ECDSA.recover`, `SignatureChecker`, `permit`, `EIP712`, `domainSeparator`, or `isValidSignature` patterns found. | Not recommended. |
| OUTCOME_CALLBACK | NO | No ERC721/1155/777/1363 callback, flash callback, `receive`, or `fallback` handlers found. `safeTransfer` hits ERC20 only. | Not recommended. |
| MULTI_STEP_OPS | NO | No `depositFor`, `stakeFor`, `delegateTo`, `mintFor`, `withdrawFor`, on-behalf flows, or batch/multicall approval loops found. | Not recommended. |
| MIXED_DECIMALS | YES | Fixed-point/constants and bps mix: `src/TrancheController.sol:95-97` WAD/BPS/year constants; `src/TrancheController.sol:511` bps allocation; `src/libraries/VaultV3WithdrawLimit.sol:58-60` maxLoss bps; `src/LockedTrancheStrategy.sol:47-50` day-based windows. | No explicit `decimals()` calls, but WAD/BPS/share/assets dimensional checks are important. |
| MISSING_EVENT | YES | `src/TrancheFactory.sol:89-95` `setAddresses` changes management/performanceFeeRecipient/keeper with no event; `src/Hook.sol:277-284` bucket consumption mutates rate state with no event; `src/TrancheController.sol:501-508` profit unfreeze mutates frozen flag with no false event. | Niche event completeness recommended. |
| HAS_DOCS | YES | `README.md`, `x-ray/x-ray.md`, `x-ray/entry-points.md`, and `x-ray/invariants.md` contain testable claims about settlement, reserve, roles, hook limits, and cooldowns. | Spec compliance niche recommended. |
| HAS_MULTI_CONTRACT | YES | Controller, strategy, locked strategy, hook, keeper, authorizer, factory share parameters and assumptions across 9+ contracts. | Semantic consistency niche recommended. |

## Explicit Negative Primitive Search
- No `delegatecall`, `selfdestruct`, `tx.origin`, `callcode`, inline `assembly`, low-level `.call{...}`, or low-level `.call(...)` found in in-scope Solidity.
- No proxy initializer or upgrade storage pattern found.
- No native ETH transfer/receive/fallback surface found.

## External Research Status
External contract verification, production ABI/source comparison, and web documentation research are UNAVAILABLE by instruction. Yearn V3 and reserve ERC4626 behavior must be analyzed from local imports/interfaces and dependency code only if later agents choose to read dependency sources under `lib/` for semantics.
