# Dedup Focus Inventory

This bounded file contains the full finding bodies for the IDs referenced by `dedup_candidate_pairs.md`. Use it for semantic review before falling back to the full inventory.

### Finding [INV-004]: Junior holders can exit against stale face-value claims before a loss is settled
**Severity**: Medium
**Location**: src/TrancheController.sol:413-437, src/Hook.sol:183-190, src/TrancheStrategy.sol:148-158, src/TrancheController.sol:482-563
**Preferred Tag**: temporal-accounting
**Source IDs**: TE-1, CC-11
**Verdict**: CONFIRMED
**Root Cause**: Losses are allocated through the tranche waterfall only during settle(), while pre-settlement withdraw limits are based on stale tranche live assets and controller vault withdraw capacity rather than current tranche coverage.
**Description**: If the Yearn vault has recognized a loss but the controller has not settled it, junior tranche holders still see face-value claims from liveAssets(). The withdrawal path debits the exiting tranche baseline and redeems whatever the main vault can deliver before the reverse-priority loss waterfall is applied.
**Impact**: Faster junior redeemers can avoid part of a loss that should be allocated to junior capital, leaving slower holders, senior tranches, or reserve coverage to absorb more of the eventual settlement. The issue creates a run incentive during observable vault stress.

### Finding [INV-006]: maxWithdraw() can overstate standard-withdraw success under Yearn loss semantics
**Severity**: Medium
**Location**: src/Hook.sol:183-190, src/TrancheController.sol:333-336, src/TrancheController.sol:428-436, lib/tokenized-strategy/src/TokenizedStrategy.sol:580-620
**Preferred Tag**: erc4626-integration
**Source IDs**: EX-1, CC-08
**Verdict**: CONFIRMED
**Root Cause**: The tranche withdraw cap converts the controller's lenient Yearn maxRedeem() capacity into assets, while the standard inherited withdraw(assets, receiver, owner) path uses Yearn loss semantics that default to maxLoss = 0.
**Description**: ITrancheStrategy.maxWithdraw(owner) can report positive withdraw capacity because the hook/controller checks redeem-oriented deliverability. The actual standard withdraw() call may still revert inside Yearn strategy logic if servicing that amount requires realizing loss beyond the zero-loss default.
**Impact**: Routers, frontends, and keepers relying on maxWithdraw() as an ERC4626-style truthful upper bound can attempt withdrawals that revert. This is an integration and availability hazard rather than direct theft.

### Finding [INV-007]: Pending excess is excluded from tranche NAV and caps between settle() and report()
**Severity**: Medium
**Location**: src/TrancheController.sol:447-457, src/TrancheController.sol:497-518, src/TrancheStrategy.sol:97-106, src/Hook.sol:176-180, src/Hook.sol:298-302
**Preferred Tag**: settle-report-ordering
**Source IDs**: AZ-1, AZ-2, EX-2, FL-2, TE-2, TF-1, CC-07
**Verdict**: CONFIRMED
**Root Cause**: Profitable settle() records tranche profit as pendingExcess, but tranche totalAssets() and hook deposit-cap calculations continue to use liveAssets() until the tranche later calls report() and realizeExcess().
**Description**: A standalone profitable settlement assigns excess to tranches but keeps that amount outside ERC4626 share pricing and deposit-cap metering. Deposits in the gap mint against a lower denominator and later participate pro rata when report() moves the already-assigned pendingExcess into baseline. The same lag means deposit ceilings are computed against a lower current-assets value than the tranche's full economic claim.
**Impact**: Existing holders can be diluted out of profit that was already assigned to them, and configured tranche exposure caps can admit additional deposits by up to the unrealized pending-excess amount. Atomic Keeper.settleAndReport() reduces the window, but the controller exposes standalone settle() and does not enforce same-transaction reports.

### Finding [INV-011]: Main-vault direct-deposit gating bypasses open and allowed when receiver is the controller
**Severity**: Low
**Location**: src/Hook.sol:196-208, src/Hook.sol:227-244
**Preferred Tag**: access-control
**Source IDs**: TF-2, CC-12
**Verdict**: CONFIRMED
**Root Cause**: The direct main-vault deposit gate only blocks unauthorized deposits when _receiver != address(CONTROLLER), while reserve top-up is separately tracked by reserveDepositInProgress.
**Description**: Outside reserve top-up, any caller can name the controller as the receiver and avoid the open / allowed check for direct main-vault deposits. This mints Yearn shares to the controller despite the intended direct-deposit gating model.
**Impact**: The path is a forced-donation and accounting-injection vector, not a free theft path, because the caller supplies real assets. It can still perturb settlement timing, cap usage, and waterfall accounting in ways the direct-deposit policy intended to prevent.
