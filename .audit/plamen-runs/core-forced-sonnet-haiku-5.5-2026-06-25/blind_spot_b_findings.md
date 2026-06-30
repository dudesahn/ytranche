# Blind Spot Scanner B Findings - Phase 4b

Focus: Guards, Visibility, Inheritance, and Override Safety.

Scope note: reviewed direct source plus narrow inherited Yearn/TokenizedStrategy semantics needed to confirm hook invocation, ERC4626 limit enforcement, management guards, and main-vault hook parameter flow. Network/MCP was unavailable and not attempted.

## Chain Summary

| ID | Surface | Entry / Caller | Guard or Override Checked | Result |
|---|---|---|---|---|
| BSB-001 | Main-vault direct deposit gate | Any Yearn vault depositor choosing `receiver = controller` | `Hook.available_deposit_limit` receiver bypass for controller | **Medium issue**: direct main-vault deposits can bypass closed/allowlist gate and enter controller accounting as vault profit. |
| BSB-002 | Tranche hook rotation authority | Factory-provided immutable `GOVERNANCE` | `TrancheStrategy.setHook` ignores shared `Authorizer` governance role | **Low issue**: governance handoff in `Authorizer` does not move existing tranche hook-rotation authority. |
| SAFE-001 | Controller asset-routing hooks | Registered tranche strategy only | `onlyTranche` on deposit/withdraw/realize | Safe: external users cannot call controller routing directly unless their address was governance-registered as a tranche. |
| SAFE-002 | Settlement/report ordering guard | Keeper role via controller or Keeper helper | `isAuthorized(KEEPER_ROLE)` and sequential reports | Safe on visibility/authorization; economic ordering issues remain covered by inventory. |
| SAFE-003 | Locked cooldown lifecycle | User ERC4626 withdraw/redeem/transfer | inherited max withdraw/redeem plus `_preTransferHook` | Safe against uncooled withdrawal/transfer under normal non-shutdown cooldown mode. |
| SAFE-004 | Hook bucket keying | Main vault and tranche post hooks | `msg.sender` bucket identity | Safe against caller-supplied bucket injection; arbitrary callers can only consume their own bucket. |
| SAFE-005 | Yearn V3 withdraw-limit mirroring | Main vault withdraw hook | Yearn resolves queue before hook and passes same queue | Safe at the local integration boundary; exact mirror remains dependency-version risk, not local guard bypass. |
| SAFE-006 | Reserve ERC4626 guard path | Governance reserve config and internal draw | same-asset check, old reserve empty check, internal bypass flag | Safe against untrusted direct flag injection; reserve behavior remains an external compatibility constraint. |

### Finding [BSB-001]: Controller receiver bypass lets direct main-vault deposits skip closed/allowlist gating

**Severity**: Medium

**Affected locations**

- `src/Hook.sol:196-208`
- `src/Hook.sol:227-244`
- `src/TrancheController.sol:328-346`

**Issue**

The main-vault deposit gate treats `receiver == address(CONTROLLER)` as always admitted unless the special reserve-deposit branch is active. In `available_deposit_limit`, the closed-vault/allowlist check is only applied when `_receiver != address(CONTROLLER)` (`src/Hook.sol:202-205`), then the function returns the main-vault deposit headroom (`src/Hook.sol:208`). The stricter reserve-deposit bypass at `src/Hook.sol:196-199` only gates the unlimited bypass, not the general controller receiver admission.

During the actual post-deposit hook, the reserve-specific exemption requires `msg.sender == address(VAULT)`, `_sender == address(CONTROLLER)`, `_receiver == address(CONTROLLER)`, and `reserveDepositInProgress()` (`src/Hook.sol:235-240`). But non-reserve direct deposits with `receiver = controller` still pass the earlier `available_deposit_limit` gate and only consume the main-vault deposit bucket through `_consume(depositRateLimit[msg.sender], _assets)` (`src/Hook.sol:243`).

The controller accounts main-vault backing by `VAULT.convertToAssets(VAULT.balanceOf(address(this)))` (`src/TrancheController.sol:328-330`), then includes that in `backingAssets()` (`src/TrancheController.sol:344-346`). Therefore a third party that deposits directly to the Yearn main vault with receiver set to the controller can add vault shares to controller backing without going through a tranche deposit.

**Impact**

This is not a direct theft path because the depositor donates value to the controller, but it bypasses the intended direct-deposit closed/allowlist semantics, consumes the main-vault ingress bucket, and can perturb settlement PnL by increasing controller-held vault shares. This matches the existing inventory issue INV-004 and remains live under the guard review.

**Evidence**

- Direct main-vault gate skips closed/allowlist enforcement for the controller receiver: `src/Hook.sol:202-205`.
- The function still returns main-vault headroom for that receiver: `src/Hook.sol:208`.
- Only the post-deposit rate-limit exemption is reserve-specific: `src/Hook.sol:235-240`.
- Controller vault assets are balance-based, so newly received vault shares are counted: `src/TrancheController.sol:328-330`.

**Recommended fix**

Restrict the controller receiver bypass to controller-originated deposits, not only controller receiver deposits. For example, require the reserve/internal path conditions for any gated bypass, and otherwise apply `open || allowed[...]` to direct deposits even when `_receiver == address(CONTROLLER)`. If Yearn's `available_deposit_limit` does not expose sender, move the policy to a hook surface that can validate sender or prevent direct receiver-to-controller deposits operationally at the vault level.

### Finding [BSB-002]: Existing tranches keep hook-rotation power with immutable factory governance after Authorizer handoff

**Severity**: Low

**Affected locations**

- `src/TrancheStrategy.sol:46-80`
- `src/periphery/Authorized.sol:27-36`
- `src/periphery/Authorizer.sol:75-78`
- `src/TrancheFactory.sol:23-28`
- `src/TrancheFactory.sol:50-60`
- `src/TrancheFactory.sol:64-86`

**Issue**

Most protocol governance and management gates use the shared `Authorized` modifier, which queries the current `AUTHORIZER.isAuthorized(role, msg.sender)` (`src/periphery/Authorized.sol:27-30`). The `Authorizer` treats the current `GOVERNANCE_ROLE` holder as a superuser for all `isAuthorized` checks (`src/periphery/Authorizer.sol:75-78`) and supports governance handoff through its role system.

Tranche hook rotation is different. Each tranche stores an immutable `GOVERNANCE` address (`src/TrancheStrategy.sol:46-47`) and `setHook` only checks `msg.sender == GOVERNANCE` (`src/TrancheStrategy.sol:77-80`). The factory has its own immutable `GOVERNANCE` (`src/TrancheFactory.sol:23-28`) and passes it into every newly deployed base or locked tranche (`src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-86`).

As a result, an `Authorizer` governance transfer updates controller, hook, keeper, and emergency-admin `isAuthorized` callers, but it does not update `setHook` authority on existing tranches. The old immutable governance address can retain hook-rotation power, while the new `Authorizer` governance holder may be unable to rotate hooks unless it is also the immutable tranche governance address.

**Impact**

This is an authority-boundary drift rather than an untrusted-user exploit. If governance rotation is used for normal operations or incident response, existing tranches can be left with stale hook authority. Since the hook controls deposit caps, withdrawal caps, and post-flow metering (`src/TrancheStrategy.sol:136-158`, `src/TrancheStrategy.sol:111-124`), stale authority can cause loss of operational control or allow a retired governance address to block or weaken tranche policy by rotating to a different hook.

**Evidence**

- Shared guarded contracts defer to `AUTHORIZER.isAuthorized`: `src/periphery/Authorized.sol:27-30`.
- `Authorizer.isAuthorized` follows current role membership: `src/periphery/Authorizer.sol:75-78`.
- `TrancheStrategy.setHook` uses immutable direct-address governance: `src/TrancheStrategy.sol:46-80`.
- Factory deployment fixes that governance address into each tranche at construction: `src/TrancheFactory.sol:50-60`, `src/TrancheFactory.sol:64-86`.

**Recommended fix**

Make tranche hook rotation use the same Authorizer-backed governance boundary as the controller and hook, or add a controlled migration path for tranche hook authority during governance handoff. If immutable authority is intentional, document that `GOVERNANCE` must be a durable timelock/executor whose address will not be replaced by `Authorizer` governance handoffs.

## SAFE Coverage Reviews

### SAFE-001: Controller routing functions are protected by registered-tranche identity

`depositFromTranche`, `withdrawFromTranche`, and `realizeExcess` are all `external onlyTranche` (`src/TrancheController.sol:391`, `src/TrancheController.sol:413`, `src/TrancheController.sol:447`). `onlyTranche` requires `tranches[msg.sender].registered` (`src/TrancheController.sol:86-88`), and registration is governance-gated (`src/TrancheController.sol:164-167`, `src/TrancheController.sol:181-184`) with a one-time `!registered` check (`src/TrancheController.sol:188-192`). This blocks untrusted users from directly injecting `_amount` into controller baseline changes or calling `realizeExcess` for arbitrary tranches.

The guard does not solve registered-tranche compromise or governance misregistration, but those are inside the trusted tranche/governance boundary described by the design context.

### SAFE-002: Settlement visibility is keeper-gated; report batching is ordered but standalone settle remains intentional surface

`TrancheController.settle()` is `external isAuthorized(KEEPER_ROLE)` (`src/TrancheController.sol:482`), so untrusted users cannot directly choose settlement timing unless they hold keeper authority or governance superuser status through `Authorizer.isAuthorized` (`src/periphery/Authorizer.sol:75-78`). The `Keeper` helper is also keeper-gated (`src/periphery/Keeper.sol:19`) and calls `CONTROLLER.settle()` before iterating all tranches and calling `report()` (`src/periphery/Keeper.sol:20-26`).

From a visibility/guard standpoint, this is safe. The economic gap where authorized standalone `settle()` can precede reports is already captured in the inventory as a share-pricing/order issue, not a missing access modifier.

### SAFE-003: Normal locked-cooldown withdraw and transfer paths enforce matured cooled shares

Locked tranches override `availableWithdrawLimit` and return only the min of the hook cap and matured cooled-share asset value (`src/LockedTrancheStrategy.sol:130-145`). It returns zero when cooldown is not started, not matured, or past the withdrawal window (`src/LockedTrancheStrategy.sol:137-143`). TokenizedStrategy enforces `availableWithdrawLimit(owner)` before `withdraw` and `redeem` by checking `_maxWithdraw` / `_maxRedeem` (`lib/tokenized-strategy/src/TokenizedStrategy.sol:598-619`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:650-672`, `lib/tokenized-strategy/src/TokenizedStrategy.sol:1032-1081`).

Transfers are also bounded: `_preTransferHook` permits mint/burn, skips only when cooldown is disabled or the strategy is shutdown, and otherwise requires the transfer amount to fit in non-cooled shares (`src/LockedTrancheStrategy.sol:214-231`). `BaseHooks` calls `_preTransferHook` before both `transferFrom` and `transfer` delegate to TokenizedStrategy (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:79-90`).

The reviewed path supports the existing safe conclusion: active cooled shares cannot be transferred or withdrawn before maturity in normal cooldown mode. Existing low-severity lifecycle/event issues around stale records and partial consumption remain separate monitoring issues.

### SAFE-004: Hook bucket keys cannot be injected through hook parameters

The hook's stateful metering uses `msg.sender`, not caller-supplied `_sender`, `_receiver`, or `_owner`, for both deposit and withdrawal buckets (`src/Hook.sol:222-244`, `src/Hook.sol:246-259`). For tranche deposits and withdrawals, BaseHooks calls the strategy's post hooks after the TokenizedStrategy delegatecall (`lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:18-34`, `lib/tokenized-strategy-periphery/src/Bases/Hooks/BaseHooks.sol:36-77`), and `TrancheStrategy` then calls `hook.post_deposit` / `hook.post_withdraw` from the tranche contract (`src/TrancheStrategy.sol:111-124`). For direct main-vault flows, Yearn calls `post_deposit` and `post_withdraw` from the vault itself (`lib/yearn-vaults-v3/contracts/VaultV3.vy:687-689`, `lib/yearn-vaults-v3/contracts/VaultV3.vy:928-929`).

An arbitrary external caller can call `Hook.post_deposit` or `Hook.post_withdraw`, but the consumed bucket is that caller's own `msg.sender` bucket. They cannot pass parameters that consume the main vault bucket or another tranche's bucket.

### SAFE-005: Local Yearn withdraw-limit hook receives the resolved queue from the vault

`Hook.available_withdraw_limit` receives `_owner`, `_maxLoss`, and `_strategies` from the Yearn vault and returns the min of the main-vault withdrawal bucket and `VaultV3WithdrawLimit.maxWithdraw` (`src/Hook.sol:211-219`). Yearn resolves the queue before hook calls: `_withdraw_queue` uses a custom queue only when allowed, otherwise default queue (`lib/yearn-vaults-v3/contracts/VaultV3.vy:546-556`), `_max_withdraw` passes the resolved queue to the hook (`lib/yearn-vaults-v3/contracts/VaultV3.vy:586-596`), and the actual withdraw path reuses the resolved queue for the pre-withdraw hook limit check (`lib/yearn-vaults-v3/contracts/VaultV3.vy:768-773`).

This refutes untrusted queue injection at the local integration boundary. Exact math parity with the deployed Yearn V3 version remains an external dependency risk, but I did not find a local visibility or guard bypass in the mirror call path.

### SAFE-006: Reserve draw bypass flag is internal and cannot be set by untrusted callers

The reserve-to-main-vault deposit bypass depends on `CONTROLLER.reserveDepositInProgress()` and controller receiver checks in the hook (`src/Hook.sol:196-199`, `src/Hook.sol:235-240`). The flag is only written inside `_drawReserveToMain`, immediately around `VAULT.deposit(received, address(this))` (`src/TrancheController.sol:574-585`), and `_drawReserveToMain` is internal, reached from keeper-gated `settle()` loss handling (`src/TrancheController.sol:482`, `src/TrancheController.sol:523-529`).

Reserve vault configuration is governance-gated, checks same underlying asset for nonzero vaults, and requires old reserve shares to be swept before rotation (`src/TrancheController.sol:220-229`). Anyone can fund the current reserve vault (`src/TrancheController.sol:270-277`), but they cannot set the bypass flag or choose an arbitrary reserve vault. Remaining reserve issues are ERC4626 compatibility/migration preconditions, not an untrusted guard-parameter injection path.

## Notes on Previously Inventoried Issues Relevant to This Pass

- INV-009, INV-012, INV-013, and INV-014 event-coverage issues are supported by this guard review: cooldown consumption mutates records without event emission (`src/LockedTrancheStrategy.sol:196-210`), bucket consumption is silent (`src/Hook.sol:276-285`), profit-path auto-unfreeze emits no `TrancheFrozenSet(false)` (`src/TrancheController.sol:505-508`), and reserve draws emit no reserve attribution event (`src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-585`).
- The semantic-invariant concern that profit-path auto-unfreeze might accrue the frozen interval appears refuted locally: every `settle()` first calls `_accrue` for all tranches (`src/TrancheController.sol:485-491`), and `_accrue` sets `lastAccrual = block.timestamp` even when `_liveAssetsView` returns the frozen baseline (`src/TrancheController.sol:593-603`) before the profit branch clears `frozen` (`src/TrancheController.sol:505-508`).
