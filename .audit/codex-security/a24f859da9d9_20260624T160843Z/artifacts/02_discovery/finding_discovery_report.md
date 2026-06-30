# Finding Discovery Report

Scan id: `a24f859da9d9_20260624T160843Z`

Scope reviewed: first-party Solidity runtime under `src/**/*.sol` excluding `src/test/**`, plus `script/Deploy.s.sol`. Vendored dependencies were treated as supporting semantics where first-party code directly calls them. The bundled rank-input helper does not include `.sol` in its source-like extension list in this environment, so the parent agent replaced the helper output with a deterministic first-party Solidity worklist.

## Worklist Closure

All 17 rows in `deep_review_input.jsonl` have completion receipts in `work_ledger.jsonl`.

Discovery used five owned file-review lanes:

- `controller.md`: `src/TrancheController.sol`
- `hook-withdraw.md`: `src/Hook.sol`, `src/libraries/VaultV3WithdrawLimit.sol`
- `strategies.md`: `src/TrancheStrategy.sol`, `src/LockedTrancheStrategy.sol`
- `roles-ops.md`: periphery roles, authorization, emergency admin, keeper
- `factory-interfaces-deploy.md`: factory, interfaces, deploy script

## Raw Candidates

Eight plausible candidates were preserved for validation:

| Candidate | Source | Instance Key | Ledger Rows | Summary |
| --- | --- | --- | --- | --- |
| `YTRANCHE-001` | `CONTROLLER-001` | `economic-accounting:src/TrancheController.sol:511` | `RW-002` | Repeated `settle()` can geometrically allocate retained surplus when total excess share is below 100%. |
| `YTRANCHE-002` | `ROLE-001` | `access-control:src/periphery/Authorizer.sol:64` | `RW-006` | Pending core-role holder can use inherited `revokeRole` to zero live governance/default-admin membership. |
| `YTRANCHE-003` | `ROLE-002` | `access-control:src/periphery/Authorizer.sol:114` | `RW-006` | Pending core-role holder can redirect a handoff to a third party and keep the pending role. |
| `YTRANCHE-004` | parent reconciliation | `access-control:src/TrancheStrategy.sol:78` | `RW-004`, `RW-006` | `setHook` uses immutable governance, leaving stale hook authority after Authorizer governance handoff. |
| `YTRANCHE-005` | `HOOK-001` | `rate-limit:src/Hook.sol:189` | `RW-004` | Direct main-vault withdrawals can deplete the shared vault withdraw bucket used by tranche exit caps. |
| `YTRANCHE-006` | `STRAT-001` | `cooldown-state-machine:src/LockedTrancheStrategy.sol:219` | `RW-005` | Cooldown record can become stale when cooldowns are disabled, shares transfer, and cooldowns are re-enabled. |
| `YTRANCHE-007` | `FACTORY-001` | `config-initialization:src/TrancheFactory.sol:97` | `RW-008` | Factory-created tranches retain Yearn default performance fee and factory fee recipient unless manually repaired. |
| `YTRANCHE-008` | `CONTROLLER-002` | `reserve-accounting:src/TrancheController.sol:525` | `RW-002`, `RW-009` | Settlement can book tranche losses while reserve assets exist but are currently nonredeemable. |

Each candidate has a discovery receipt in `artifacts/05_findings/<candidate_id>/candidate_ledger.jsonl`.

## Suppressed Or Not Applicable Rows

`RW-001` is suppressed: controller asset-routing and pending-excess realization are gated by `onlyTranche`, and tranche registration is governance-gated. Malicious governance registration is trusted-admin scope.

`RW-003` is suppressed as a standalone mirror bug: `VaultV3WithdrawLimit` matches the inspected Yearn V3 withdraw queue and loss math; remaining Yearn assumptions are external compatibility assumptions, not local mismatches.

`RW-007` is suppressed: emergency actions are role-gated locally and depend on external Yearn permissions or strategy emergency-admin configuration. Arbitrary target naming is an operator configuration precondition.

`RW-010` remains not applicable: the first-party runtime is on-chain Solidity and has no HTTP route, database, shell, filesystem, XML parser, template engine, archive, network client, or off-chain agent/tool sink class.

## Validation Notes

`forge test` was attempted as a general runtime check and failed because the local environment lacks `vyper` for the Yearn V3 vault FFI setup. Validation should prefer focused code tracing plus existing test evidence unless a disposable validation harness can avoid that dependency.
