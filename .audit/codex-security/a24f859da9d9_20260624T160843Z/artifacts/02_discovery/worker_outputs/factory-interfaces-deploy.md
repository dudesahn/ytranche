# Factory / Interfaces / Deploy File Review

Scan id: `a24f859da9d9_20260624T160843Z`
Worker output: `factory-interfaces-deploy.md`
Scope owned: `src/TrancheFactory.sol`, `src/interfaces/IHook.sol`, `src/interfaces/IReserveVault.sol`, `src/interfaces/ITrancheController.sol`, `src/interfaces/ITrancheStrategy.sol`, `src/periphery/interfaces/IAuthorizer.sol`, `script/Deploy.s.sol`
Threat-model row focus: RW-008 permissionless factory/deploy strategy creation and configuration.

## Full-File Receipts

Assigned files read in full:

| File | Lines | Receipt / coverage notes |
| --- | ---: | --- |
| `src/TrancheFactory.sol` | 1-102 | Reviewed constructor, public factory deploy paths, registry booleans, `setAddresses`, and `_configureStrategy`. One candidate survives on incomplete strategy fee/unlock configuration. Permissionless registry-only canonicality is not a standalone candidate because controller registration remains governance-gated. |
| `src/interfaces/IHook.sol` | 1-32 | Interface-only policy surface; no state writes or authority logic. Reviewed cap and shared hook method signatures for compatibility with `Hook` and `TrancheStrategy`. No standalone candidate. |
| `src/interfaces/IReserveVault.sol` | 1-14 | Interface-only ERC4626 reserve surface; no state writes or authority logic. Reserve external-vault behavior belongs to RW-009, not this worker row. No standalone candidate. |
| `src/interfaces/ITrancheController.sol` | 1-36 | Interface-only controller surface; notes `msg.sender` keyed tranche model and `isTranche` view. Concrete authorization checked in `TrancheController`. No standalone candidate. |
| `src/interfaces/ITrancheStrategy.sol` | 1-33 | Interface-only strategy and locked strategy surface. `setHook` is concrete-governance-gated in `TrancheStrategy`; cooldown setters are concrete-management-gated in `LockedTrancheStrategy`. No standalone candidate. |
| `src/periphery/interfaces/IAuthorizer.sol` | 1-14 | Interface-only role surface; concrete `Authorizer` confirms governance superuser semantics. No standalone candidate. |
| `script/Deploy.s.sol` | 1-94 | Reviewed deployment setup. Direct deployment manually zeroes performance fees and sets keepers/emergency admins on all tranches; script follow-ups are operational and do not create a separate runtime candidate in this worker. |

Supporting files/segments read for source/control/sink reasoning:

- `src/TrancheStrategy.sol` lines 1-139: constructor stores controller/hook/governance, pre-approves controller, governance-gated `setHook`, and controller calls from strategy deposit/withdraw/report hooks.
- `src/LockedTrancheStrategy.sol` lines 1-220: constructor and management-gated cooldown setters; no factory-specific additional authority.
- `src/TrancheController.sol` lines 80-230 and 300-470: `onlyTranche`, governance-gated registration, `isTranche`, `liveAssets`, and registered-tranche-only asset routing/realize paths.
- `src/Hook.sol` lines 150-308: management-gated hook configuration, tranche/main-vault caps, and bucket consumption keyed by caller.
- `src/periphery/Authorizer.sol` lines 1-170: governance superuser and role-admin semantics.
- `src/test/TrancheFactory.t.sol` lines 1-93: test coverage for factory deployment/configuration and management-gated factory default updates.
- `lib/tokenized-strategy/src/BaseStrategy.sol` lines 120-160 and `lib/tokenized-strategy/src/TokenizedStrategy.sol` lines 450-510, 1250-1315, 1320-1525, 1680-1735, and 1810-1935: Yearn strategy initialization defaults, fee minting sink, getters, and management setters.
- `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol` lines 1-100 and `lib/tokenized-strategy-periphery/src/Bases/HealthCheck/BaseHealthCheck.sol` lines 1-150: user-facing deposit/withdraw/report hooks and tranche open/allow-list management.

## Candidate FACTORY-001

Title: Factory-deployed tranches keep Yearn's default performance-fee recipient and fee unless operators manually repair them.

Instance key: `config-initialization:src/TrancheFactory.sol:97`

Affected locations:

- `src/TrancheFactory.sol:26-28` (`root_control`): factory stores `management`, `performanceFeeRecipient`, and `keeper`, making the fee recipient look like part of the deployment defaults.
- `src/TrancheFactory.sol:50-58` (`entrypoint/wrapper`): `newTrancheStrategy` is permissionless, deploys a tranche with caller-provided asset/controller/hook, calls `_configureStrategy`, then marks `isDeployedTranche`.
- `src/TrancheFactory.sol:64-82` (`entrypoint/wrapper`): `newLockedTrancheStrategy` is the analogous permissionless locked-tranche path.
- `src/TrancheFactory.sol:89-94` (`root_control`): management can update the stored `performanceFeeRecipient`, but that value is not applied to newly deployed strategies.
- `src/TrancheFactory.sol:97-100` (`root_control`): `_configureStrategy` sets keeper, emergency admin, and pending management, but does not call `setPerformanceFeeRecipient`, `setPerformanceFee(0)`, or `setProfitMaxUnlockTime(0)`.
- `lib/tokenized-strategy/src/BaseStrategy.sol:131-133` (`concrete_implementation`): a newly deployed strategy initializes management, performance-fee recipient, and keeper to `msg.sender`; when deployed by this factory, `msg.sender` is the factory contract.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:484-491` (`concrete_implementation`): initialization sets `performanceFeeRecipient` to the supplied deployer/default recipient and defaults `performanceFee` to `1_000` BPS.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1254-1313` (`sink`): `_chargeFees` mints fee shares to `S.performanceFeeRecipient` whenever `S.performanceFee != 0` and supply is nonzero.
- `script/Deploy.s.sol:59-72` (`closest_safe_control`): the direct deployment path explicitly calls `setProfitMaxUnlockTime(0)`, `setPerformanceFee(0)`, `setKeeper`, and `setEmergencyAdmin` for each tranche, but factory deployments do not mirror the fee/unlock setup.

Attacker source or privileged boundary:

- Permissionless source: any address can create factory deployments via `newTrancheStrategy` or `newLockedTrancheStrategy`.
- Impact boundary: the candidate becomes value-impacting only if governance/management later treats a factory deployment as canonical enough to register/configure/open it, or if an integration routes users into a factory deployment without enforcing the controller's registered-tranche/config checks.
- Privileged/report boundary: once the strategy is in use, a keeper or management report can realize profit and trigger the Yearn fee-mint sink.

Broken control or sink:

- Broken initialization control: `_configureStrategy` leaves Yearn's default 10% performance fee and factory-as-fee-recipient in place even though the factory has a `performanceFeeRecipient` variable and direct deployment zeroes fees.
- Sink: Yearn `TokenizedStrategy._chargeFees` mints fee shares to `S.performanceFeeRecipient`, which is the `TrancheFactory` contract for factory-created strategies unless management manually changes it after accepting management.

Impact:

- A registered and used factory-deployed tranche can divert 10% of reported profits into shares held by the factory contract, diluting tranche users and misallocating yield.
- Because `TrancheFactory.sol` exposes no ERC20/share rescue or transfer method, fee shares minted to the factory appear practically stranded from the reviewed first-party code.
- Default `profitMaxUnlockTime` also remains the Yearn default 10 days instead of the direct deploy script's zero-unlock configuration, changing tranche accounting/timing expectations, though the fee recipient/fee default is the stronger value-impact path.

Closest controls and why incomplete:

- `src/TrancheController.sol:86-88` and `src/TrancheController.sol:164-188` correctly prevent unregistered factory outputs from calling controller asset-routing hooks and require governance to register a tranche. This closes the pure "any factory deployment can move controller funds" path, but does not repair a misconfigured strategy after governance registers it.
- `lib/tokenized-strategy/src/TokenizedStrategy.sol:1826-1843` lets current management nominate and accept management, and `lib/tokenized-strategy/src/TokenizedStrategy.sol:1881-1903` lets management later set fee and fee recipient. This is an operator repair path, not an enforced factory invariant; fee-bearing reports remain possible if operators rely on factory configuration alone.
- `script/Deploy.s.sol:59-72` shows the direct deploy path knows to zero fees and set operational addresses, but the factory's `_configureStrategy` only performs the operational-address subset.
- `src/test/TrancheFactory.t.sol:43-79` asserts keeper, emergency admin, and pending management after factory deploy, but does not assert `performanceFee()`, `performanceFeeRecipient()`, or `profitMaxUnlockTime()`, so the unsafe defaults are not covered by current factory tests.

Candidate-local validation evidence:

- Static proof complete for initialization and sink:
  - Factory deployment makes the factory the strategy deployer/initial management via `BaseStrategy` initialization (`BaseStrategy.sol:131-133`).
  - Yearn initialization stores that default recipient and a 10% fee (`TokenizedStrategy.sol:484-491`).
  - Factory configuration never overwrites fee recipient, performance fee, or unlock time (`TrancheFactory.sol:97-100`).
  - Profit reporting mints fee shares to the stored recipient (`TokenizedStrategy.sol:1254-1313` and report path `TokenizedStrategy.sol:1402-1453`).
- Exact proof gap: I did not run a dynamic Foundry harness that registers a factory-deployed tranche, creates profit, and asserts shares minted to the factory. That harness would quantify impact but is not needed to see the initialization/sink mismatch.

Attack-path facts:

1. A factory-created tranche is deployed through `src/TrancheFactory.sol:50-58` or `src/TrancheFactory.sol:64-82`.
2. During construction, Yearn `BaseStrategy` initializes strategy management, performance fee recipient, and keeper from `msg.sender`; in this call frame `msg.sender` is `TrancheFactory`.
3. `_configureStrategy` changes keeper/emergency admin and nominates external management, but leaves `performanceFeeRecipient == address(TrancheFactory)` and `performanceFee == 1000`.
4. If governance registers that tranche in the controller and management opens/configures it for deposits, users can deposit into a strategy that still has the unsafe fee defaults.
5. On a profitable report, `TokenizedStrategy._chargeFees` mints fee shares to the factory, causing user dilution and stranded value unless the fee defaults were manually repaired before the report.

Taxonomy:

- CWE-665: Improper Initialization.
- Related class: business-logic/configuration hazard in permissionless factory deployment.

Validation recommended:

- Yes. Add a focused Foundry test that deploys via `TrancheFactory`, reads `performanceFee()`, `performanceFeeRecipient()`, and `profitMaxUnlockTime()` before manual management repair, then either asserts the expected safe defaults or demonstrates fee shares minted to the factory after a profitable registered report.

## RW-008 And Interface/Deploy Coverage Notes

- Pure canonicality/confused-deputy path did not survive as a standalone on-chain candidate: factory registry booleans (`src/TrancheFactory.sol:30-31`, `src/TrancheFactory.sol:58`, `src/TrancheFactory.sol:81`) are informational, while controller-sensitive routes are protected by `onlyTranche` (`src/TrancheController.sol:86-88`) and governance-only registration (`src/TrancheController.sol:164-188`). A malicious factory deployment cannot call `depositFromTranche`, `withdrawFromTranche`, `realizeExcess`, or `liveAssets` as a registered tranche without governance registration.
- The interfaces reviewed here define callable shapes only; no authority, accounting, or external-call sinks live in `IHook`, `IReserveVault`, `ITrancheController`, `ITrancheStrategy`, or `IAuthorizer`.
- `script/Deploy.s.sol` does not create a separate runtime candidate in this worker: it directly deploys and registers known tranches, then zeroes performance fees and sets operational roles on each tranche (`script/Deploy.s.sol:47-72`). Its operator follow-up logs for vault hooks/roles (`script/Deploy.s.sol:84-92`) are setup reminders, not deployed contract logic.

Disposition:

- RW-008: `reportable-candidate` via `FACTORY-001` for factory strategy initialization/configuration.
- Interface coverage: `no standalone candidate`.
- Deploy script coverage: `no standalone candidate`; direct deploy path is useful negative control for `FACTORY-001`.
