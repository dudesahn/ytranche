# ERC20 Edge Cases

The underlying asset is arbitrary ERC20 at construction time. Production docs do not pin USDC/USDT/DAI/etc., so fee-on-transfer, rebasing, blacklist, pause, and upgrade behavior remain integration assumptions.

Important observations:

- Deposits record `_amount` in controller baseline and then call `ASSET.safeTransferFrom` followed by `VAULT.deposit(_amount)`. If a fee-on-transfer token is used directly, the controller may not receive `_amount` and the vault deposit is expected to revert or underfund. This is not exploitable if deployment constrains the asset to standard non-fee tokens, but the code itself does not normalize balance deltas on deposit.
- Withdrawals measure `balanceBefore`/`received` around Yearn vault and reserve redeems. This is more robust for loss/redeem-delivery paths.
- `SafeERC20` is used for direct asset and reserve-share transfers, including no-return tokens.
- Reserve vault is checked for same `asset()` on rotation, and old reserve shares must be swept before replacement.
- USDC-style pause/blacklist would make transfers or vault operations revert. Emergency paths can pause/shutdown but do not create a separate asset escape hatch.

No ERC20-specific concrete exploit was validated in this lane. The high-risk issues do not require non-standard token behavior.
