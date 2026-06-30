# Critical and High Findings

### [H-01] Verification

**Severity**: High

**Location**: `src/TrancheController.sol:413-437; src/TrancheController.sol:482-562`

**Description**:
The verified code path shows that a tranche withdrawal updates only the caller's own accounting before the controller's settlement waterfall is applied. The withdrawal path accrues the caller, caps the requested amount to that tranche's baseline, subtracts it from `baselineAssets`, redeems from the shared vault, and transfers out whatever assets are received. It does not invoke settlement or otherwise run the reverse-priority loss allocation before the caller's baseline is reduced. Because this finding is report-blocked by the manifest for insufficient evidence, this section should be treated as a conservative structural observation rather than a fully executable exploit claim.

```solidity
function withdrawFromTranche(uint256 _amount) external onlyTranche {
    if (_amount == 0) return;

    Tranche storage tranche = tranches[msg.sender];
    _accrue(tranche);

    if (_amount > tranche.baselineAssets) {
        _amount = tranche.baselineAssets;
    }

    if (_amount == 0) return;
    tranche.baselineAssets -= _amount;

    uint256 sharesToRedeem = _min(VAULT.maxRedeem(address(this)), VAULT.previewWithdraw(_amount));

    uint256 balanceBefore = ASSET.balanceOf(address(this));
    VAULT.redeem(sharesToRedeem, address(this), address(this));
    uint256 received = ASSET.balanceOf(address(this)) - balanceBefore;

    ASSET.safeTransfer(msg.sender, received);
}
```

The settlement path performs the loss waterfall separately. It first computes system PnL from vault assets against total tranche claims, then draws reserve assets, and only then applies remaining losses from lower-priority tranches upward by reducing `pendingExcess` and `baselineAssets`. This split means a withdrawal can alter the accounting base before a later settlement decides where a reflected vault loss belongs.

**Impact**:
If a reflected vault loss exists before settlement and a lower-priority tranche exits first, that tranche's baseline can be reduced before the loss waterfall charges it. A later settlement may then allocate the remaining loss across the claims that still exist, shifting part of the unsettled loss away from the tranche that exited and toward remaining tranches. The verification artifact did not execute a PoC, so the impact is supported by code-trace reasoning and should be validated against deployment keeper timing and withdrawal controls before final triage.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Make withdrawals observe the same solvency ordering as settlement. A conservative fix is to require settlement before tranche withdrawals whenever the vault's live assets can differ from recorded claims, or to fold equivalent loss-accounting into `withdrawFromTranche()` before debiting the caller's baseline. The withdrawal cap should be based on the caller's post-waterfall claim, not solely the caller's pre-settlement `baselineAssets`; otherwise, accounting state can be changed before priority losses are allocated.

### [H-02] Verification

**Severity**: High

**Location**: `src/TrancheController.sol:447-457; src/TrancheController.sol:497-515; src/TrancheStrategy.sol:97-106; src/periphery/Keeper.sol:19-26`

**Description**:
The verified code path shows a split between profitable settlement and tranche report realization. During settlement, positive PnL is assigned to each tranche as `pendingExcess`, but the tranche strategy's live asset view continues to return controller live assets until a later report calls `realizeExcess()`. The keeper helper provides an atomic `settleAndReport()` sequence, but the controller's settlement function is independently callable by an authorized keeper, so the source permits an intermediate state where profit has been assigned but is not yet reflected in strategy pricing. Because this finding is report-blocked by the manifest for insufficient evidence, this section states the ordering risk conservatively and does not assume exploitability beyond the proved code sequence.

```solidity
if (pnl > 0) {
    uint256 excess = uint256(pnl);

    for (uint256 i = 0; i < numberOfTranches; ++i) {
        address trancheAddress = tranchesByPriority[i];
        Tranche storage tranche = tranches[trancheAddress];

        uint256 share = (excess * tranche.excessShareBps) / MAX_BPS;
        if (share > 0) {
            tranche.pendingExcess += share;
        }
    }
}
```

```solidity
function _strategyTotalAssets() internal view override returns (uint256) {
    return CONTROLLER.liveAssets(address(this));
}

function _harvestAndReport() internal override returns (uint256) {
    CONTROLLER.realizeExcess();
    return _strategyTotalAssets();
}
```

The realization function later moves all caller `pendingExcess` into `baselineAssets`. A deposit that prices shares after profitable settlement but before report can therefore be evaluated against live assets that omit already assigned pending profit, and a subsequent report can realize that profit into a share supply that now includes the later depositor.

**Impact**:
Pending profit can be transferred from pre-settlement share owners to accounts that deposit in the settlement-to-report window. In the zero-supply variant described by the verifier, stale pending profit can remain assigned while no shares exist, allowing a later first depositor to mint against live assets that exclude the pending profit and then receive the benefit when report realizes it. The verification artifact did not execute a PoC, so the impact remains a structural code-trace finding that should be validated against keeper permissions, report cadence, and Yearn V3 deposit/report ordering in deployment.

**Evidence Tag**: [CODE-TRACE]

**Recommendation**:
Eliminate the externally observable gap between profitable settlement and report realization. The controller can require the keeper path to settle and report all tranches atomically, make standalone settlement inaccessible when pending profit would be created, or include pending excess in share-pricing NAV until it is realized. For zero-supply cases, clear or explicitly assign pending excess before accepting the next first deposit so stale settled profit cannot be captured by new supply.
