# Audit Context

## Scope

This run audits the production Solidity contracts in `src/` of the ytranche repository. Test contracts, mocks, vendored dependencies under `lib/`, and any project `.context/` files are out of scope except where they help understand intended behavior or construct verification tests.

In-scope contracts:
- `src/TrancheController.sol`
- `src/TrancheStrategy.sol`
- `src/LockedTrancheStrategy.sol`
- `src/Hook.sol`
- `src/libraries/VaultV3WithdrawLimit.sol`
- `src/periphery/Authorizer.sol`
- `src/periphery/Authorized.sol`
- `src/periphery/Roles.sol`
- `src/periphery/EmergencyAdmin.sol`
- `src/periphery/Keeper.sol`
- `src/TrancheFactory.sol`
- `src/interfaces/*.sol` as integration surface

## Protocol Classification

Blockchain: Ethereum/EVM.

Protocol type: Yield aggregator / ERC4626 strategy-vault system with structured-credit tranche accounting, Yearn V3 vault dependency, optional same-asset ERC4626 reserve, keeper settlement, and role-controlled emergency operations.

## Threat Model

Primary assets at risk are user deposits held through tranche strategy shares and routed through the shared Yearn V3 main vault. The most relevant attackers are untrusted users interacting with deposits, withdrawals, cooldowns, and reserve funding; keepers or operators affecting timing; compromised or mistaken governance/management roles; and external dependency behavior from the main vault, reserve vault, and ERC20 asset.

## Findings Summary

Validated findings:
- `H-01`: Existing tranche holders lose settled profit to deposits made before report.
- `H-02`: Old governance keeps tranche hook authority after Authorizer handoff.

PoC artifacts:
- `.context/outputs/1/PendingExcessDilution.t.sol`
- `.context/outputs/1/GovernanceHookAuthority.t.sol`

Verification summary:
- Baseline suite passed with `104 passed, 0 failed, 1 skipped`.
- Coverage completed with `87.69%` total line coverage.
- Both PoCs passed when temporarily mirrored into `src/test/` for Foundry discovery.
