# Receipt Token Surfaces Analysis

[RT-1] Reserve-vault shares are treated as fully realizable backing even though the controller only enforces same-asset, not synchronous/full redeemability

Severity: Medium

Relevant code:
- `TrancheController.setReserveVault()` only validates `asset()` equality and that the old reserve share balance is zero before rotation (`src/TrancheController.sol:220-227`).
- Reserve solvency views price the controller's reserve position as `convertToAssets(balanceOf(controller))` (`src/TrancheController.sol:339-346`).
- Coverage also consumes that asset-denominated reserve view as if it were current backing (`src/TrancheController.sol:363-380`).
- Loss settlement first subtracts `min(loss, reserveAssets())`, then tries to realize that amount through `maxRedeem` and `previewWithdraw` in `_drawReserveToMain()` (`src/TrancheController.sol:525-529`, `src/TrancheController.sol:574-585`).
- The interface comment says async or delayed redemption is not allowed, but this is documentation only; it is not enforced by `setReserveVault()` (`src/interfaces/IReserveVault.sol:4-13`).

Why this matters:
The reserve layer is modeled as “same-asset, low-risk, synchronously redeemable,” but the only hard gate is `asset() == ASSET`. If governance points `reserveVault` at any ERC4626 whose shares are only partially redeemable, delayed, gated, or temporarily rate-limited, the controller will still:
- count all reserve shares as immediate backing in `reserveAssets()` and `backingAssets()`,
- report higher `trancheCoverage()` than the system can actually realize right now,
- and enter `settle()` assuming reserve can absorb `fromReserve = min(loss, reserveAssets())`.

The realization step is weaker than the accounting step. `_drawReserveToMain()` redeems only
`min(maxRedeem(controller), previewWithdraw(_amount))` shares and books only the measured post-redeem asset delta. If the reserve vault is partially redeemable, the controller silently realizes less than the amount already assumed in the prior `reserveAssets()`-based accounting path, then pushes the remainder of the loss into tranches. That means reserve ERC4626 shares are not just “parked capital”; they are used as if they were an immediately cash-settleable first-loss buffer even though the code does not verify that property.

Impact:
- Senior/junior coverage can be overstated.
- Reserve-backed solvency can appear stronger than executable reality.
- Governance can accidentally or deliberately install a reserve vault whose shares are economically valid but operationally illiquid, changing waterfall outcomes without violating any on-chain guard.

Recommendation:
Either harden reserve-vault admission to the exact assumptions the controller relies on, or downgrade every reserve-facing view/accounting path to executable liquidity. At minimum, reserve onboarding should validate more than `asset()`, and reserve-facing documentation should stop presenting reserve shares as an unconditional synchronous backstop unless that property is enforced.

[RT-2] Main-vault shares are valued as liquid NAV in controller solvency/coverage, but user exits and hook caps are governed by deliverability, not that NAV

Severity: Medium

Relevant code:
- The controller values its Yearn position as `VAULT.convertToAssets(VAULT.balanceOf(controller))` in `vaultAssets()` (`src/TrancheController.sol:328-331`).
- `settle()` computes PnL against that nominal Yearn share valuation (`src/TrancheController.sol:482-519`).
- `backingAssets()` and `trancheCoverage()` also consume `vaultAssets()` (`src/TrancheController.sol:344-380`).
- User-facing liquidity caps instead use `vaultMaxWithdraw() = convertToAssets(maxRedeem(controller))` (`src/TrancheController.sol:333-336`), which the hook propagates to tranche `availableWithdrawLimit()` (`src/Hook.sol:183-190`, `src/TrancheStrategy.sol:148-156`).
- The actual withdrawal path is weaker still: the controller redeems `min(maxRedeem(controller), previewWithdraw(_amount))` shares and transfers only the measured `received` assets back to the tranche (`src/TrancheController.sol:413-437`).
- Tests explicitly encode this separation: coverage can include reserve while redemptions remain capped by main-vault deliverability and do not touch the reserve (`src/test/Hook.t.sol:9-35`, `src/test/Hook.t.sol:350-370`, `src/test/Tranche.t.sol:67-108`).

Why this matters:
The protocol has two different notions of “how much the controller has”:
- valuation: `convertToAssets(balanceOf(controller))`,
- executable exit capacity: `convertToAssets(maxRedeem(controller))`, then finally “whatever redeem actually returned.”

That difference is not a small rounding detail. It is structural. `settle()` and `trancheCoverage()` reason over the valuation view, but the hook and redemption path reason over deliverability. Under Yearn queue throttling, shutdown, unrealized losses, or other conditions where controller-held Yearn shares remain priced but are not immediately realizable at par, tranche claims can look covered or profitable while holder exits are materially smaller or slower than those views suggest.

This is especially important because the reserve is documented as “not a redemption source,” so a user cannot rely on `backingAssets()` or `trancheCoverage()` to infer current exitability. The codebase acknowledges this in tests and docs, but the share-valued controller views still look like solvency/liquidity surfaces to integrators.

Impact:
- Integrators can mistake controller NAV for callable liquidity.
- Solvency/coverage telemetry can remain healthy while redemptions are sharply throttled.
- Profit/loss recognition in `settle()` is based on receipt-token NAV, not current realizability, so tranche accounting can lag operational stress.

Recommendation:
Keep the current NAV-based accounting if that is the intended economics, but treat it as a pure mark-to-model surface. Separate it clearly from executable-liquidity views, and avoid exposing `backingAssets()` / `trancheCoverage()` as if they described current redeemability.

[RT-3] Locked tranche cooldown accounting snapshots share counts, but the matured bucket is exposed in asset terms through a nominal `convertToAssets` path that is not a guaranteed withdrawal amount

Severity: Low

Relevant code:
- `startCooldown()` records only a tranche-share count after checking `TokenizedStrategy.balanceOf(msg.sender)` (`src/LockedTrancheStrategy.sol:156-167`).
- Once matured, `availableWithdrawLimit()` converts those cooled shares to assets with `TokenizedStrategy.convertToAssets(cooldown.shares)` and mins that with the hook cap (`src/LockedTrancheStrategy.sol:130-145`).
- The hook cap itself is derived from controller `vaultMaxWithdraw()` and ignores reserve support (`src/Hook.sol:183-190`).
- Final redemption still routes through the controller, which debits tranche baseline by the requested claim amount and returns only the measured assets realized from the main vault (`src/TrancheController.sol:413-437`).

Why this matters:
For locked tranches, the user-visible readiness condition is a cooled share bucket, but the surfaced asset amount is derived from `convertToAssets(cooldown.shares)`. That is a nominal share-value conversion, not a promise that the cooled bucket can be cashed out for that many underlying tokens. The actual cash path remains bounded by:
- hook-level main-vault deliverability,
- Yearn `maxRedeem`,
- `previewWithdraw` rounding,
- and actual realized proceeds on redeem.

The code partially acknowledges this by min-ing with the hook cap, but the cooled-bucket half of the calculation still presents a share-value approximation as an asset entitlement. In stress, the user can have a matured cooldown and a positive `availableWithdrawLimit()` yet still receive materially less than the nominal cooled-share asset value because redemption is loss-bearing and reserve assets are not directly withdrawable.

Impact:
- Frontends or off-chain workflows can overread cooled tranche shares as immediately cash-equivalent assets.
- The cooldown surface communicates temporal eligibility, not guaranteed proceeds.

Recommendation:
Document the cooled bucket as a share-eligibility gate rather than an asset guarantee. If the protocol wants stronger semantics, the surfaced value should be described as estimated assets subject to Yearn realizability and loss, not exact proceeds.
