# Low and Informational Findings

### [L-01] Expired cooldown records stop being withdrawable but continue to lock transfers [VERIFICATION NOT EXECUTED]

**Severity**: Low
**Location**: src/LockedTrancheStrategy.sol:137-145, src/LockedTrancheStrategy.sol:213-231
**Description**:
Phase 5 verification did not produce a PoC for this finding. Treat as UNVERIFIED. The cooldown accounting returns zero withdrawable assets once the withdrawal window has passed, but the transfer hook still treats the recorded shares as locked until the user clears the record manually. In `availableWithdrawLimit`, the strategy exits early after `windowEnd`, which means an expired record no longer grants withdrawal capacity:

```solidity
UserCooldown memory cooldown = cooldowns[_owner];
if (cooldown.shares == 0) return 0;
if (block.timestamp < cooldown.cooldownEnd) return 0;
if (block.timestamp > cooldown.windowEnd) return 0;
```

The transfer path does not apply the same expiry check. `_preTransferHook` only checks whether a cooldown record still holds shares, then subtracts those shares from the transferable balance and reverts when the user tries to move more than the remainder. As written, a cooldown that has already aged out can still freeze the same shares for transfers until `cancelCooldown()` or a later qualifying withdrawal deletes the record.

**Impact**:
This appears to be an operational lockup rather than a direct asset-loss issue. A holder who misses the withdrawal window can lose both immediate redeemability and transferability for the cooled shares, which can strand position management until the record is manually canceled. Because the affected user can clear the state themselves and the issue does not obviously let another actor seize funds, the practical harm is reduced, but it can still create unexpected liveness friction during stressed exits.

**Evidence Tag**: CODE-TRACE
**Recommendation**:
Make expiry handling consistent across withdrawal and transfer paths. The simplest fix is to treat records past `windowEnd` as inactive everywhere by deleting or ignoring them before transfer checks run. If the current UX is intentional, surface that behavior explicitly and consider auto-canceling expired cooldowns so stale records do not continue to restrict transfers after the withdraw window has closed.

### [L-02] Open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure [VERIFICATION NOT EXECUTED]

**Severity**: Low
**Location**: src/Hook.sol:176-180, src/Hook.sol:298-302
**Description**:
Phase 5 verification did not produce a PoC for this finding. Treat as UNVERIFIED. The tranche deposit cap is explicitly bounded by the main vault's current deposit headroom, not just by tranche-local state. `depositCap()` returns the minimum of the tranche bucket and `_vaultDepositLimit(address(VAULT))`, while `_vaultDepositLimit()` itself depends on the main vault's shared rolling limit and aggregate assets:

```solidity
function depositCap(address _tranche) external view returns (uint256) {
    return _min(_vaultDepositLimit(_tranche), _vaultDepositLimit(address(VAULT)));
}

function _vaultDepositLimit(address _target) internal view returns (uint256) {
    return _min(
        _rateLimitAvailable(depositRateLimit[_target]),
        _depositLimitAvailable(depositLimits[_target], IVault(_target).totalAssets())
    );
}
```

Because that second term is shared, direct deposits into the main Yearn vault can reduce the remaining headroom that tranche users observe even when those deposits do not correspond to additional controller-managed tranche exposure. The code therefore appears to couple tranche ingress availability to unrelated main-vault activity, which can crowd out tranche deposits through a shared accounting gate rather than through tranche-specific risk growth.

**Impact**:
The apparent consequence is capacity interference, not immediate fund theft. If direct vault deposits consume the same vault-level limit that tranche deposits reference, tranche deposits can be delayed or denied earlier than operators or users expect, even though tranche-local limits may still have room. That can create denial-of-service style friction around ingress and allocation planning, especially if the system assumes tranche capacity tracks controller exposure more closely than the shared vault bucket actually does.

**Evidence Tag**: CODE-TRACE
**Recommendation**:
Separate direct-vault ingress accounting from tranche-routed ingress if those flows are meant to represent different risk surfaces. In practice, that can mean using distinct rate-limit buckets or excluding approved direct-deposit paths from the tranche-facing capacity calculation. If the shared cap is intentional, document clearly that tranche deposit availability can be reduced by unrelated main-vault deposits so integrators do not rely on tranche-local headroom alone.
