# Migration Analysis

## Scope and Method

Focus area: reserve vault migration, tranche onboarding/offboarding, hook rotation, locked cooldown state continuity, Yearn V3 vault/strategy replacement assumptions, and settlement/report continuity.

Reviewed production contracts only:

- `src/TrancheController.sol`
- `src/TrancheStrategy.sol`
- `src/LockedTrancheStrategy.sol`
- `src/Hook.sol`
- `src/TrancheFactory.sol`
- `src/libraries/VaultV3WithdrawLimit.sol`
- scoped interfaces and prior non-analysis artifacts

No network, HTTP, MCP, deployed-bytecode, or production external-contract checks were used.

## Migration Inventory

| Migration / Transition | Old State | New State | Migration Function | Bidirectional? | Notes |
|---|---:|---:|---|---|---|
| Reserve vault rotation | `reserveVault = old` with old vault shares | `reserveVault = new` or zero | `withdrawReserve()` then `setReserveVault()` | Operationally yes, but only one active pointer | Old reserve must have zero controller share balance before rotation. |
| Tranche onboarding | Existing `tranchesByPriority` order | New tranche inserted/appended | `registerTranche()` / `registerTrancheAt()` | No removal; deprecate via zero rates | Existing balances stay with their tranche; priority can shift by trusted governance. |
| Tranche wind-down | Active target/excess share | Zero target and zero excess share | `setTrancheTargetBps()` / `setTrancheExcessShareBps()` | Yes for config, no unregister | Holders retain exit path while tranche remains registered. |
| Hook rotation | Strategy-local `hook` pointer | New hook pointer | `TrancheStrategy.setHook()` | Yes | New hook state is not migrated; must be preconfigured operationally. |
| Cooldown parameter migration | Existing user cooldown records | New duration/window for future starts | `setCooldownDuration()` / `setWithdrawalWindow()` | Yes for parameters only | Existing records keep stored `cooldownEnd`, `windowEnd`, and `shares`. |
| Yearn main vault replacement | Immutable `VAULT` | None in same controller | No function | No | Main-vault migration requires external Yearn-side action or redeploy/wind-down. |

## Finding [MIG-1]: Dust reserve-share transfers can repeatedly block reserve-vault migration

**Verdict**: PARTIAL
**Step Execution**: checkmark1,2,3,3b,3c,4a,4b,4c,4d,4e,4f,5,6
**Severity**: Medium
**Location**: `src/TrancheController.sol:220`

**Token Transition**:

- Old: old reserve ERC4626 share token
- New: new reserve ERC4626 share token or `address(0)`
- Mismatch Point: migration precondition checks the old reserve share balance in a separate transaction from the share sweep.

**Description**:

Reserve migration requires governance to first sweep all old reserve shares out of the controller, then call `setReserveVault()`. The rotation guard checks `reserveVault.balanceOf(address(this)) == 0` for the current old reserve before updating the pointer:

```solidity
if (address(reserveVault) != address(0)) {
    require(reserveVault.balanceOf(address(this)) == 0, "reserve not empty");
}
reserveVault = IERC4626(_newReserveVault);
```

The sweep function transfers old reserve shares out, but it does not update the reserve pointer or reserve an atomic migration state:

```solidity
IERC20(address(reserveVault)).safeTransfer(_receiver, _shares);
```

Because the reserve is a generic ERC4626 share token, any holder of old reserve shares can transfer dust shares directly to the controller between the sweep and `setReserveVault()`. That makes the old reserve non-empty again and reverts rotation with `reserve not empty`.

**Impact**:

An untrusted holder of the old reserve share token can repeatedly grief reserve-vault migration, reserve offboarding, or emergency replacement by donating dust shares to the controller. The direct cost is the donated share dust, but the effect is to keep the controller pointed at the old reserve vault until governance sweeps again and completes the pointer update without an intervening transfer. This is most relevant if the old reserve vault is paused, being deprecated, has changed risk profile, or must be removed quickly.

The impact is a migration/operations DoS, not direct theft. If governance can execute `withdrawReserve()` and `setReserveVault()` atomically through a batching governor or multisig module, the exploit window is closed. If governance executes the two calls as separate public transactions, the blocking action is repeatable.

**Evidence**:

- `setReserveVault()` validates the new vault asset, then requires the old vault balance to be exactly zero before changing `reserveVault` (`src/TrancheController.sol:220-227`).
- `withdrawReserve()` moves reserve shares to a receiver but leaves `reserveVault` unchanged until a later call (`src/TrancheController.sol:280-288`).
- The contract treats reserve shares as transferable ERC20 tokens by calling `IERC20(address(reserveVault)).safeTransfer(...)` (`src/TrancheController.sol:286`).
- `reserveAssets()` and settlement reserve draw both depend on the currently stored `reserveVault` pointer (`src/TrancheController.sol:339-342`, `src/TrancheController.sol:523-529`, `src/TrancheController.sol:574-584`).

### Precondition Analysis

**Missing Precondition**: The attacker must hold or cheaply acquire transferable shares of the old reserve vault, and the governance migration must expose a mempool/orderable gap between the sweep and pointer update.

**Precondition Type**: STATE / TIMING / EXTERNAL

### Postcondition Analysis

**Postconditions Created**:

- Old reserve vault remains the active controller reserve.
- `setReserveVault(newVault)` reverts until old reserve shares are swept again.
- The same dust-donation action can be repeated after each sweep unless migration is batched.

**Postcondition Types**: DENIAL_OF_SERVICE / MIGRATION_BLOCK / RESERVE_CONTINUITY

### Migration Trace

| Step | Actor | Call / State | Result |
|---|---|---|---|
| 1 | Governance | `withdrawReserve(oldShares, receiver)` | Controller old reserve share balance becomes zero. |
| 2 | Attacker | direct ERC20 transfer of 1 old reserve share wei to controller | Old reserve `balanceOf(controller) > 0`. |
| 3 | Governance | `setReserveVault(newReserve)` | Reverts with `reserve not empty`. |
| 4 | Governance | sweep dust again | Recovers, but attacker can repeat if calls are not atomic. |

### Cross-Era Path Matrix

| Asset Era | State Condition | Available Exit Paths | Works? | Reason |
|---|---|---|---|---|
| Old reserve shares | Before sweep | `withdrawReserve()` | YES | Governance can transfer shares out. |
| Old reserve shares | After sweep, before pointer update | Direct dust transfer back to controller | ATTACKER CAN BLOCK | Zero-balance precondition becomes false again. |
| Old reserve shares | After successful pointer update | No active old-vault pointer | MOSTLY N/A | Protocol no longer accounts old shares; unsolicited old shares would be donation/stranding noise unless pointer is restored. |
| New reserve shares | After pointer update | `fundReserve()`, settlement draw, `withdrawReserve()` | YES | Current pointer handles new shares. |

### Recovery Function Inventory

| Function | Who Can Call | What Assets Can Recover | Limitations |
|---|---|---|---|
| `withdrawReserve(uint256,address)` | Governance | Current `reserveVault` shares | Must be called again for each dust refill before migration. |
| `setReserveVault(address)` | Governance | Pointer migration only | Reverts while current old reserve balance is nonzero. |
| `fundReserve(uint256)` | Anyone | Adds underlying to current reserve | Not a recovery path for old-vault pointer migration. |

### Worst-Case Scenarios

**Scenario 1: V1 Reserve + V2 Reserve Logic**

State: controller holds old reserve shares and governance wants a new reserve.
Event: governance sweeps old shares, then submits `setReserveVault(newReserve)`.
Question: Can the system migrate?
Trace: `withdrawReserve()` transfers old shares out; attacker transfers dust old shares back; `setReserveVault()` checks old `balanceOf(controller)` and reverts.
Result: migration blocked until another sweep; repeatable if calls remain separate.

**Scenario 2: In-Flight During Upgrade**

State: old reserve shares are swept, but `reserveVault` still points to old vault.
Event: attacker front-runs or back-runs the intended pointer update with a direct old-share transfer.
Question: Can governance complete at block N+1?
Trace: old-share balance becomes nonzero before `setReserveVault()` executes.
Result: pointer update reverts.

**Scenario 3: External Token Type Mismatch**

State: old and new reserves are separate ERC4626 share tokens over the same asset.
Event: old reserve share token remains transferable while migration is pending.
Question: Can post-migration logic process old reserve shares?
Trace: before pointer update, old shares block migration; after pointer update, old shares sent to the controller are no longer counted by `reserveAssets()` because the controller only reads current `reserveVault`.
Result: no double count, but old-share dust can block pre-update migration and can become stranded donation noise post-update.

### Recommended Fix

Add an atomic migration function that sweeps the current reserve shares and updates the pointer in the same call, or allow `setReserveVault()` to sweep any residual old shares to a configured receiver before writing the new pointer. A minimal pattern:

```solidity
function migrateReserveVault(address newReserveVault, address receiver) external isAuthorized(GOVERNANCE_ROLE) {
    IERC4626 old = reserveVault;
    if (newReserveVault != address(0)) {
        require(IERC4626(newReserveVault).asset() == address(ASSET), "asset mismatch");
    }
    if (address(old) != address(0)) {
        uint256 shares = old.balanceOf(address(this));
        if (shares > 0) IERC20(address(old)).safeTransfer(receiver, shares);
    }
    reserveVault = IERC4626(newReserveVault);
    emit ReserveVaultSet(newReserveVault);
}
```

If governance is guaranteed to execute both existing calls atomically through a batch executor, document that operational requirement and test the batched path.

## No-Finding Rationale for Other Migration Surfaces

### Tranche Onboarding / Offboarding

`registerTrancheAt()` can insert a new tranche and shift existing priorities, but it initializes the new tranche with zero `baselineAssets` and zero `pendingExcess` (`src/TrancheController.sol:195-203`). Existing users retain their registered tranche address and exit through `withdrawFromTranche()` while the tranche remains registered. There is no unregister path; retirement is explicitly via setting target and excess shares to zero, so old tranche claims are not removed from `totalClaims()` or settlement loops.

Residual risk: priority changes are economically powerful and trusted-governance controlled. A priority insertion before or after a large unsettled loss changes future waterfall exposure, but this is an authorized governance action rather than an untrusted migration exploit.

### Pending Excess / Report Continuity

`settle()` keeps profit in `pendingExcess`; `TrancheStrategy._harvestAndReport()` calls `realizeExcess()` and then returns controller `liveAssets()` (`src/TrancheStrategy.sol:101-106`, `src/TrancheController.sol:447-457`). Loss settlement debits pending excess before baseline (`src/TrancheController.sol:540-549`). I did not find a cross-era path where a report after settlement can double-count old pending excess; `realizeExcess()` zeroes it before adding to baseline.

Residual risk: operational ordering still matters for when profit becomes strategy NAV and profit-lock accounting, but the storage transition is single-use.

### Locked Cooldown State

Cooldown records store explicit `cooldownEnd`, `windowEnd`, and `shares`; management parameter changes do not rewrite existing records (`src/LockedTrancheStrategy.sol:107-118`, `src/LockedTrancheStrategy.sol:156-169`). Withdrawals reduce or delete the stored cooled shares after the inherited burn (`src/LockedTrancheStrategy.sol:196-210`), and transfers of active cooled shares are blocked unless cooldowns are disabled or the strategy is shutdown (`src/LockedTrancheStrategy.sol:214-231`).

Residual risk: changing cooldown duration or withdrawal window is not retroactive. Existing records keep their old timestamps, so parameter migrations need operational communication, but I did not find a concrete path that strands user shares or double counts cooldown capacity.

### Hook Rotation

The hook pointer can be changed by governance (`src/TrancheStrategy.sol:77-82`). Old hook rate buckets are not migrated, and a fresh hook starts with default zero limits. That can halt deposits/withdrawals if the new hook is not preconfigured, but management can configure the hook before rotation. I did not classify this as a vulnerability because it is a trusted operational sequencing requirement.

### Yearn V3 Main Vault / Strategy Replacement

`VAULT` is immutable in `TrancheController` and there is no same-controller main-vault replacement function (`src/TrancheController.sol:103-150`). Strategy replacement occurs inside the external Yearn V3 vault; local code only mirrors the queue through `VaultV3WithdrawLimit` and emergency pass-through contracts. If the main vault itself must be replaced, this system must wind down/redeploy or rely on Yearn-side migration, not a controller migration.

Residual risk: this is a design limitation rather than a direct code bug. Emergency planning should document the wind-down path for old tranches, including locked-tranche cooldown/shutdown handling and reserve migration batching.

## Step Completion Checklist

- Step 1 token transitions identified: reserve share old/new, tranche strategy shares across onboarding/offboarding, hook pointer, cooldown records, immutable Yearn vault.
- Step 2 interface compatibility checked: reserve uses same underlying asset check only; hook and Yearn external behavior local-only; no production deployed contracts inspected by instruction.
- Step 3 token flows traced: reserve funding/sweep/draw, tranche deposit/withdraw/report, cooldown burns, hook rate buckets.
- Step 3b external side effects checked: old reserve shares can be transferred directly to the controller; Yearn and reserve production behavior remain unverified.
- Step 3c pre-upgrade balance inventory completed: controller can hold main-vault shares, current reserve shares, underlying transiently, and unsolicited old reserve shares.
- Step 4 stranded/blocking scenarios enumerated: reserve migration dust-block finding created; no confirmed old tranche/cooldown claim stranding.
- Step 4f user-blocks-admin scenarios checked: dust reserve-share transfer blocks `setReserveVault()`.
- Step 5 external contracts verified against local interfaces only: network and production reads prohibited.
- Step 6 downstream integration compatibility assessed: hook rotation and immutable main-vault replacement are operational compatibility risks without confirmed exploit paths.
