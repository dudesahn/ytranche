# Factory Initialization Validation

## YTRANCHE-007 - Factory-deployed tranches keep Yearn default performance fee and factory fee recipient unless repaired

- Candidate id: `YTRANCHE-007`
- Source candidate id: `FACTORY-001`
- Instance key: `config-initialization:src/TrancheFactory.sol:97`
- Ledger row id: `RW-008`
- Root-control: `src/TrancheFactory.sol:97`
- Affected locations: `src/TrancheFactory.sol:26`, `src/TrancheFactory.sol:50`, `src/TrancheFactory.sol:64`, `src/TrancheFactory.sol:89`, `src/TrancheFactory.sol:97`, `lib/tokenized-strategy/src/BaseStrategy.sol:131`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:482`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:489`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:491`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1254`
- Confidence: `0.65` / medium-high static confidence
- Disposition: `reportable`
- Survives validation: `yes`
- Validation method: static code trace plus existing-test/deploy-script review. `forge test` was not rerun because the scan rubric already records the local blocker: the test setup depends on Vyper/FFI for Yearn V3 vault deployment.

### Rubric Checklist

- [x] Source and preconditions are realistic under the threat model: factory deployment is permissionless, and governance/management can later register, accept, open, and configure a factory-created tranche for user use.
- [x] Broken control is present: `_configureStrategy` configures keeper, emergency admin, and pending management, but does not apply the factory's `performanceFeeRecipient`, does not zero `performanceFee`, and does not zero `profitMaxUnlockTime`.
- [x] Reachable sink is present after operator activation: a registered/open tranche can accept user deposits and later `report()`, which reaches Yearn TokenizedStrategy accrual/fee minting.
- [x] Security impact is meaningful: the default 10 percent performance fee can mint fee shares to the factory contract, diluting tranche holders and potentially stranding those fee shares at a contract with no share-recovery path.
- [x] Counterevidence scopes but does not defeat the issue: governance registration and management activation are required, and management can manually repair the settings, but first-party tests and deploy scripts show zero-fee/zero-unlock as the intended operating configuration and the factory has an unused fee-recipient field.

### Evidence Observed

`TrancheFactory` stores `management`, `performanceFeeRecipient`, and `keeper`, but its deployment configuration only calls `setKeeper`, `setEmergencyAdmin`, and `setPendingManagement` (`src/TrancheFactory.sol:26-29`, `src/TrancheFactory.sol:89-100`). The stored `performanceFeeRecipient` is never passed to the created strategy.

Both factory entrypoints are permissionless and create either `TrancheStrategy` or `LockedTrancheStrategy`, then call `_configureStrategy` (`src/TrancheFactory.sol:50-81`). During `new TrancheStrategy(...)`, the inherited `BaseStrategy` constructor initializes the Yearn TokenizedStrategy state with `msg.sender` for management, performance fee recipient, and keeper (`lib/tokenized-strategy/src/BaseStrategy.sol:131-134`). For a factory deployment, that `msg.sender` is the factory contract.

Yearn TokenizedStrategy initialization defaults `profitMaxUnlockTime` to `10 days`, requires and stores the provided `_performanceFeeRecipient`, and defaults `performanceFee` to `1_000` basis points (`lib/tokenized-strategy/src/TokenizedStrategy.sol:482-491`). The fee sink mints fee shares to `S.performanceFeeRecipient` when profit is accrued and `performanceFee` is nonzero (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1268-1312`).

The post-deployment repair path exists but is manual. `setPerformanceFee`, `setPerformanceFeeRecipient`, and `setProfitMaxUnlockTime` are all `onlyManagement` (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1881-1942`). The factory sets only `pendingManagement`; the intended manager must call `acceptManagement()` before it can repair fee settings (`lib/tokenized-strategy/src/TokenizedStrategy.sol:1826-1843`).

Governance registration does not verify or repair these TokenizedStrategy settings. `registerTranche` / `registerTrancheAt` only set controller tranche accounting metadata and priority (`src/TrancheController.sol:164-213`). Once registered, tranche deposits route assets through `depositFromTranche`, while reports call `CONTROLLER.realizeExcess()` and return live assets to Yearn accounting (`src/TrancheController.sol:391-401`, `src/TrancheStrategy.sol:101-106`).

Existing tests and scripts support intended configuration but leave the factory gap uncovered. `src/test/utils/Setup.sol:191-203` explicitly sets `setProfitMaxUnlockTime(0)` and `setPerformanceFee(0)` for directly deployed tranches. `script/Deploy.s.sol:59-72` does the same for all three production-script tranches. `src/test/TrancheFactory.t.sol:43-80` asserts factory asset, hook, keeper, emergency admin, pending management, registry tracking, and management acceptance, but never asserts `performanceFeeRecipient`, `performanceFee`, or `profitMaxUnlockTime` on the deployed tranche. `src/test/Fork.t.sol:48-75` demonstrates that when performance fee is 10 percent, fee shares are minted to `performanceFeeRecipient` during live accrual/reporting.

### Counterevidence and Scope

This is not a direct permissionless-drain path. An arbitrary caller can deploy a factory tranche, but user funds are not exposed solely by that creation. Before management acceptance/configuration, the created tranche is initialized with the factory as management and the inherited tranche deposit gate is closed by default. Practical exposure requires governance to register the tranche and management/operators to accept, open/configure limits, and use it without repairing the fee/unlock settings.

That scope does not suppress the candidate under this scan's threat model. The threat model explicitly treats deployment and operational setup as part of the security model, and medium-severity issues include operational footguns with meaningful user impact. Here, the official factory stores a fee-recipient value, tests assert that stored factory value, and analogous Yearn periphery factories call `setPerformanceFeeRecipient` during factory configuration. The omission can silently leave an activated tranche charging Yearn's default 10 percent performance fee to the factory contract, which is materially different from the direct deployment script's zero-fee configuration.

### Validation Notes

No target repository files were modified. No PoC or disposable build copy was created because the static source/control/sink tuple is direct and the scan rubric already records the Vyper test-environment blocker.

The strongest next step, if dynamic confirmation is needed, is a focused test in a Vyper-enabled Foundry environment that deploys a factory tranche, accepts management, registers and opens it, deposits, advances time/settles or otherwise creates positive tranche NAV delta, then asserts:

1. `performanceFeeRecipient() == address(trancheFactory)` before repair.
2. `performanceFee() == 1000` and `profitMaxUnlockTime() == 10 days` before repair.
3. report/accrual mints fee shares to `address(trancheFactory)`.

### Closure Table

| ledger row id | instance key | advisory/source reference | seed anchor | root-control | entrypoint/source | sink/control | disposition | counterevidence or proof gap | survives |
|---|---|---|---|---|---|---|---|---|---|
| `RW-008` | `config-initialization:src/TrancheFactory.sol:97` | `FACTORY-001` | n/a | `src/TrancheFactory.sol:97` | Permissionless `newTrancheStrategy` / `newLockedTrancheStrategy`, later governance registration and management/operator activation | `_configureStrategy` omits fee-recipient, zero-fee, and zero-unlock initialization; Yearn defaults remain and fee shares mint to `performanceFeeRecipient` | `reportable` | Requires trusted governance/management activation; manual repair is possible before user deposits, so this is an operator/setup-risk finding rather than an untrusted-user exploit | `yes` |

