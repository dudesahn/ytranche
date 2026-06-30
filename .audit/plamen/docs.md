# ytranche Plamen Run Notes

Use the repository README and x-ray packet as orientation:

- `README.md`
- `x-ray/x-ray.md`
- `x-ray/entry-points.md`
- `x-ray/invariants.md`

Audit focus:

- tranche waterfall accounting across `settle`, `report`, and `realizeExcess`
- pending excess, baseline assets, freeze/unfreeze, and reserve draw ordering
- Yearn V3 vault assumptions around `convertToAssets`, `maxRedeem`, withdraw queue losses, shutdown, and loss rounding
- ERC4626 reserve behavior, including conversion, redeemability, rounding, and same-asset assumptions
- cooldown share lifecycle in `LockedTrancheStrategy`
- hook deposit and withdraw cap bucket keying
- governance, management, keeper, emergency, and default-admin boundaries
- factory deployment and registry/canonicality assumptions

Out of scope unless needed for direct dependency semantics:

- `lib/`
- `out/`
- `cache/`
- `src/test/`
