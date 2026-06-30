# Reentrancy And External Calls

External calls are concentrated in `TrancheController`: ERC20 transfers, reserve ERC4626 deposit/redeem, and Yearn V3 vault deposit/redeem. Standard ERC777-style callback reentrancy is not a direct validated issue in this repo because the critical controller asset-routing methods are caller-gated to registered tranches and most dangerous economic mutations happen before external calls.

The important external-call risks are timing and accounting, not callback reentrancy:

- `withdrawFromTranche` accrues and debits baseline before redeeming from the main Yearn vault. If the main vault can still deliver assets before controller settlement applies a known loss, the lower-priority user can exit first and leave the waterfall loss to remaining holders. PoC `HP05` validates this.
- `_drawReserveToMain` toggles `reserveDepositInProgress` around `VAULT.deposit`. The flag is cleared after a normal deposit, and the bypass is intentionally scoped to reserve replenishment. No reentrant path was validated that leaves the flag stuck or lets arbitrary users consume the bypass.
- `fundReserve` calls `reserveVault.deposit` after force-approving the exact amount. A malicious same-asset reserve vault would be governance-selected and could revert or behave oddly, but that is an external integration trust assumption rather than a permissionless exploit.

Conclusion: no standalone reentrancy finding. External-call analysis supports the stale loss settlement finding and the reserve/asset assumption notes.
