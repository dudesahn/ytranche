# X-Ray Report

> ytranche | 972 nSLOC | a24f859 (`review`) | Foundry | 24/06/26

---

## 1. Protocol Overview

**What it does:** ytranche layers multiple Yearn TokenizedStrategy ERC4626 tranches over a shared Yearn V3 vault and settles profit/loss through a priority waterfall.

- **Users**: Deposit into base or locked tranche strategies; locked tranche users start cooldowns before exit.
- **Core flow**: Tranche deposits route assets to `TrancheController`, then into the Yearn V3 main vault.
- **Key mechanism**: Controller baseline accounting plus keeper-settled target accrual, pending excess, reserve support, and junior-first loss absorption.
- **Token model**: Each tranche is an ERC4626-like strategy share token over the same underlying asset.
- **Admin model**: `Authorizer` grants governance, management, keeper, and emergency roles; governance is a superuser for `isAuthorized` checks.

For a visual overview of the protocol's architecture, see the [architecture diagram](architecture.svg).

### Contracts in Scope

| Subsystem | Key Contracts | nSLOC | Role |
|-----------|--------------|------:|------|
| Tranche accounting | `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy` | 509 | Waterfall accounting, asset routing, strategy hooks, cooldown gates |
| Policy and limits | `Hook`, `VaultV3WithdrawLimit` | 223 | Deposit/withdraw limits and Yearn V3 withdraw-queue mirror |
| Access and operations | `Authorizer`, `Authorized`, `Roles`, `EmergencyAdmin`, `Keeper` | 154 | Shared roles, emergency actions, batch settlement/reporting |
| Deployment | `TrancheFactory` | 86 | Deploys base and locked tranche strategy instances |

### How It Fits Together

The core trick: tranche strategies expose user vault shares while `TrancheController` owns the shared claim ledger and routes actual capital into one Yearn V3 main vault.

### Deposit Into A Tranche

```text
User
└─ inherited TokenizedStrategy.deposit()/mint()
   ├─ TrancheStrategy.availableDepositLimit()
   │  └─ Hook.depositCap(tranche)
   ├─ TrancheStrategy._deployFunds(amount)
   │  └─ TrancheController.depositFromTranche(amount)
   │     ├─ _accrue(tranche)
   │     ├─ baselineAssets += amount
   │     └─ Yearn V3 Vault.deposit(amount, controller)
   └─ TrancheStrategy._postDepositHook()
      └─ Hook.post_deposit(...) consumes caller bucket
```

### Withdraw From A Tranche

```text
User
└─ inherited TokenizedStrategy.withdraw()/redeem()
   ├─ TrancheStrategy.availableWithdrawLimit()
   │  └─ Hook.withdrawCap(tranche)
   │     └─ TrancheController.vaultMaxWithdraw()
   ├─ TrancheStrategy._freeFunds(amount)
   │  └─ TrancheController.withdrawFromTranche(amount)
   │     ├─ baselineAssets -= capped amount
   │     ├─ Yearn V3 Vault.redeem(sharesToRedeem)
   │     └─ transfer received assets to tranche
   └─ Hook.post_withdraw(...) consumes caller bucket
```

### Locked Tranche Exit

```text
User
├─ LockedTrancheStrategy.startCooldown(shares)
│  └─ cooldowns[user] = (cooldownEnd, windowEnd, shares)
└─ inherited redeem()/withdraw()
   ├─ availableWithdrawLimit() mins Hook cap with matured cooldown assets
   └─ _postWithdrawHook() burns down cooldown shares
```

### Settlement And Reporting

```text
Keeper
└─ TrancheController.settle()
   ├─ accrue all baselines
   ├─ compare vaultAssets() against baseline + pendingExcess
   ├─ profit: pendingExcess += excessShareBps slice
   └─ loss: reserve first, then junior-to-senior pending/baseline

Keeper helper
└─ Keeper.settleAndReport()
   ├─ controller.settle()
   └─ each tranche.report() -> TrancheStrategy._harvestAndReport() -> realizeExcess()
```

---

## 2. Threat & Trust Model

### Protocol Threat Profile

> Protocol classified as: **Yield Aggregator / Vault** with **structured credit / waterfall accounting** characteristics

Signals: ERC4626-like Yearn strategies, `totalAssets` sourced from controller state, capital routed into an external Yearn V3 vault, and keeper settlement that redistributes profit/loss across tranches.

### Actors & Adversary Model

| Actor | Trust Level | Capabilities |
|-------|-------------|--------------|
| Users | Untrusted | Deposit/withdraw inherited strategy flows, fund reserve, deploy unregistered tranche instances, start/cancel cooldowns. |
| Governance | Trusted superuser | Registers tranches, rotates hook, sets reserve vault, sets tranche rates/excess shares, withdraws reserve shares; also satisfies `isAuthorized` gates. |
| Management | Trusted operator | Sets hook caps/gates/rate windows, unfreezes tranches, sets locked-tranche cooldown parameters, shuts down vaults/strategies. |
| Keeper | Bounded | Calls `settle` and optionally `report` on every tranche through the helper. |
| Emergency | Bounded | Pauses vault/strategy targets, calls strategy emergency withdraw, and zeroes vault strategy max debt. |
| Default Admin | Trusted role root | Grants/revokes roles and can alter non-core role admin relationships. |

**Adversary Ranking**

1. **Compromised governance/default admin** — governance is the runtime superuser for many operational gates and default admin controls role membership.
2. **Keeper timing/operator error** — settlement and report timing decide when profit/loss moves between main vault accounting and tranche accounting.
3. **External vault or reserve behavior change** — controller accounting depends on Yearn V3 and optional ERC4626 reserve conversions/redeems.
4. **Untrusted user interacting with empty/locked states** — users control deposits, cooldown starts, reserve funding, and permissionless factory deployments.

See [entry-points.md](entry-points.md) for the full permissionless entry point map.

### Trust Boundaries

- **Strategy-to-controller registration boundary** &nbsp;[[G-9](invariants.md#g-9), [X-1](invariants.md#x-1)] — `onlyTranche` in `TrancheController.sol:87` is the gate between inherited user-facing strategy flows and controller accounting.

- **Governance superuser boundary** — `Authorizer.isAuthorized:76-78` lets governance satisfy any role checked through `isAuthorized`; `hasRole` is the strict alternative.

- **Reserve-vault boundary** &nbsp;[[G-14](invariants.md#g-14), [G-15](invariants.md#g-15)] — `setReserveVault:220-227` verifies same-asset and empty old reserve shares, but the ERC4626 reserve's conversion/redeem behavior is external.

- **Yearn V3 main-vault boundary** &nbsp;[[X-3](invariants.md#x-3), [X-4](invariants.md#x-4)] — deposits, redeems, `maxRedeem`, and strategy queue behavior are delegated to the external vault.

### Key Attack Surfaces

- **Waterfall accounting across settle/report** &nbsp;[[I-4](invariants.md#i-4), [I-7](invariants.md#i-7), [I-8](invariants.md#i-8), [E-1](invariants.md#e-1)] — `settle:482-563`, `_harvestAndReport:101-106`, and `realizeExcess:447-457` are the highest-leverage state transitions to trace together.

- **Withdraw-limit mirror of Yearn V3 queue** &nbsp;[[X-4](invariants.md#x-4)] — `Hook.available_withdraw_limit:211-219` and `VaultV3WithdrawLimit.maxWithdraw:17-70` depend on the vault-provided strategy queue and loss math matching VaultV3 semantics.

- **Factory deployment registry semantics** &nbsp;[[I-13](invariants.md#i-13)] — `TrancheFactory.newTrancheStrategy:50-61` and `newLockedTrancheStrategy:64-86` are permissionless and mark deployments without constraining controller/hook canonicality.

- **Hook-rate bucket keying** &nbsp;[[I-12](invariants.md#i-12)] — `Hook.post_deposit:227-244` and `post_withdraw:249-259` key buckets by `msg.sender`, so auditors should confirm every call path reaches the intended tranche or vault bucket.

- **Cooldown share lifecycle** &nbsp;[[I-9](invariants.md#i-9), [I-10](invariants.md#i-10), [I-11](invariants.md#i-11)] — `LockedTrancheStrategy.startCooldown:156-170`, `_postWithdrawHook:196-211`, and `_preTransferHook:214-232` jointly enforce locked-share accounting.

- **EmergencyAdmin target freedom** — `EmergencyAdmin.sol:34-59` lets authorized callers name arbitrary vault/strategy targets; actual effect depends on external Yearn roles held by this contract.

### Upgrade Architecture Concerns

- No proxy or initializer pattern exists in scoped production contracts; rotation is explicit via `TrancheStrategy.setHook:77-83`, `TrancheController.setReserveVault:220-229`, and role grants in `Authorizer`.

### Protocol-Type Concerns

**As a Yield Aggregator / Vault:**
- `TrancheController.vaultAssets:329-331` values the main vault position via `VAULT.convertToAssets(VAULT.balanceOf(address(this)))`; check behavior under Yearn loss, shutdown, and queue changes.
- `TrancheController._drawReserveToMain:574-586` redeems reserve shares and deposits into the main vault during settlement; check reserve ERC4626 rounding and pause behavior.
- `VaultV3WithdrawLimit._assessShareOfUnrealisedLosses:77-98` explicitly mirrors Yearn loss rounding; this deserves direct comparison to the exact VaultV3 revision in use.

### Temporal Risk Profile

**Deployment & Initialization:**
- `TrancheFactory` deploys strategy instances permissionlessly, but controller registration is governance-gated at `TrancheController.sol:164-185`.

**Market Stress:**
- `settle:482-563` is the only waterfall transition and `vaultMaxWithdraw:334-336` bounds exits by main-vault redeemability, making Yearn liquidity/loss behavior central in stress.

**Deprecation:**
- README documents no tranche removal path; wind-down is zeroing target/excess shares and letting holders exit, matching `TrancheController.sol:176-179`.

### Composability & Dependency Risks

> **Yearn V3 Vault** — via `TrancheController` and `Hook`
> - Assumes: `convertToAssets`, `deposit`, `redeem`, `maxRedeem`, pause, and strategy queue semantics are consistent.
> - Validates: withdraw caps replay queue/loss math; reserve deposits bypass hook caps during a controller flag.
> - Mutability: external Yearn vault implementation/configuration.
> - On failure: most calls revert or limit availability to zero.

> **Reserve ERC4626 Vault** — via `TrancheController`
> - Assumes: same asset, standard ERC4626 share/accounting behavior, redeemability during settlement.
> - Validates: `asset()` equality and old-reserve empty balance on rotation.
> - Mutability: external reserve vault.
> - On failure: settlement reserve draw reverts or delivers less than requested.

**Token Assumptions**
- Underlying asset transfers use `SafeERC20`, but fee-on-transfer/rebasing behavior is not normalized beyond actual balance checks on redeem paths.

---

## 3. Invariants

> ### Full invariant map: **[invariants.md](invariants.md)**
>
> A dedicated reference file contains the complete invariant analysis.
>
> - **34 Enforced Guards** (`G-1` ... `G-34`) — per-call preconditions with `Check` / `Location` / `Purpose`
> - **13 Single-Contract Invariants** (`I-1` ... `I-13`) — Conservation, Bound, Ratio, StateMachine, Temporal
> - **5 Cross-Contract Invariants** (`X-1` ... `X-5`) — caller/callee pairs that cross scope boundaries
> - **2 Economic Invariants** (`E-1` ... `E-2`) — higher-order properties deriving from `I-N` + `X-N`
>
> Every inferred block cites a concrete delta pair, guard lift, state edge, temporal predicate, or caller/callee pair. The **On-chain=No** block is a scope/canonicality caveat, not a confirmed exploit.

---

## 4. Documentation Quality

| Aspect | Status | Notes |
|--------|--------|-------|
| README | Present | `README.md` gives system shape, roles, settlement, hook, and test configuration. |
| NatSpec | Adequate | NatSpec is dense on core contracts and role/periphery helpers. |
| Spec/Whitepaper | Missing | No separate spec/whitepaper found beyond README. |
| Inline Comments | Thorough | Settlement, hook bypasses, cooldown behavior, and withdraw-limit mirror are commented. |

---

## 5. Test Analysis

| Metric | Value | Source |
|--------|-------|--------|
| Test files | 17 | File scan under `src/test` including mocks/support |
| Test functions | 105 | `rg` scan for `function test...` |
| Line coverage | Unavailable — `forge coverage` failed because `vyper` is missing for `VaultV3.vy` FFI setup | Coverage tool |
| Branch coverage | Unavailable — same `vyper` failure | Coverage tool |

### Test Depth

| Category | Count | Contracts Covered |
|----------|-------|-------------------|
| Unit | 105 | broad: controller, hook, cooldown, registry, factory, authorizer, keeper, emergency |
| Fork | 5 | `Fork.t.sol`, `Spark.t.sol` |
| Stateless Fuzz | 0 | none detected |
| Stateful Fuzz (Foundry) | 0 | none detected |
| Formal Verification | 0 | no Certora/Halmos/HEVM specs detected |

### Gaps

- No `testFuzz` or Foundry `invariant_` functions were detected, despite many invariant-style unit tests.
- Coverage metrics require a local `vyper` binary for the Yearn V3 vault FFI setup.

---

## 6. Developer & Git History

> Repo shape: normal_dev — 7 source-touching commits on `review` from 2026-06-16 to 2026-06-18.

### Contributors

| Author | Commits | Source Lines (+/-) | % of Source Changes |
|--------|--------:|--------------------|--------------------:|
| Schlagonia | 7 | +4827 / -461 | 100% |

### Review & Process Signals

| Signal | Value | Assessment |
|--------|-------|------------|
| Unique contributors | 1 | Single-developer branch history |
| Merge commits | 0 of 7 | No merge commits visible on branch |
| Repo age | 2026-06-16 -> 2026-06-18 | 2 days of visible source history |
| Recent source activity (30d) | 7 commits | All source commits are recent |
| Test co-change rate | 100% | Every source-changing commit also changed tests per git analysis |

### File Hotspots

| File | Modifications | Note |
|------|--------------:|------|
| `src/Hook.sol` | 6 | Policy and limit surface with high churn |
| `src/periphery/Authorizer.sol` | 5 | Access-control surface with high churn |
| `src/TrancheController.sol` | 5 | Core accounting/waterfall surface |
| `src/TrancheStrategy.sol` | 3 | Strategy hook/asset-routing surface |
| `src/LockedTrancheStrategy.sol` | 3 | Cooldown and transfer-lock surface |

### Security-Relevant Commits

| SHA | Date | Subject | Score | Key Signal |
|-----|------|---------|------:|------------|
| f331294 | 2026-06-18 | fix: pending role | 16 | Pending-role handoff and access-control guard changes |
| 5ae38f4 | 2026-06-17 | fix: authorizer | 14 | Authorizer and controller guard changes |
| f3d420d | 2026-06-16 | fix: keep periphery helpers local | 14 | Access/fund-flow/state-machine surface movement |
| 8bd9f23 | 2026-06-17 | fix: withdraw limit | 12 | Withdraw-limit and Yearn queue mirror changes |
| 33ec7ff | 2026-06-16 | feat: split admin roles and allow exits | 11 | Role split and exit behavior |
| a24f859 | 2026-06-18 | build: factory | 5 | Factory and deployment-surface addition |

### Security Observations

- **Single-developer history** — all visible branch commits and source additions are by Schlagonia.
- **High-churn critical files** — `Hook.sol`, `Authorizer.sol`, and `TrancheController.sol` are both central and repeatedly modified.
- **Fix-like history** — six commits scored 5+ by the git security script, all with test co-changes.
- **Dependency scan noisy** — `lib/` dependencies are vendored in the checkout; branch conclusions above are scoped to authored `src` files.

### Cross-Reference Synthesis

- **Hook is both hotspot and attack surface** — limit bucket keying, main-vault gating, and withdraw-queue mirroring all route through `Hook.sol`.
- **Authorizer fixes align with role-boundary risk** — pending-role changes in history map directly to governance/default-admin handoff semantics.
- **Withdraw-limit fix history aligns with X-4** — `VaultV3WithdrawLimit` deserves exact Yearn VaultV3 comparison before relying on the mirror.

---

## X-Ray Verdict

**FRAGILE** — Tests and docs are present, but coverage could not run locally, no fuzz/formal tests were detected, and governance/management powers are broad and immediate.

**Structural facts:**
1. 972 nSLOC across 11 production contracts/libraries at `a24f859` on `review`.
2. 105 test functions were detected, but coverage failed locally because `vyper` is missing for FFI setup.
3. `TrancheController`, `Hook`, and `Authorizer` are the highest-churn authored files.
4. Governance is a runtime superuser for `isAuthorized` role checks.
5. No proxy initializer pattern exists in scoped production code.
