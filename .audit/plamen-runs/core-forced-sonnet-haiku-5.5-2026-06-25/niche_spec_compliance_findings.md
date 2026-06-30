# Spec Compliance Niche Findings

Agent: Plamen Phase 4b Spec Compliance
Mode: core
Scope: direct source analysis only; network/MCP unavailable

## Processing Coverage

| Step | Enumerated | Processed | Status |
|---|---:|---:|---|
| Step 1: Extract spec claims | 18 | 18 | DONE |
| Step 2: Verify claims against code | 18 | 18 | DONE |
| Step 3: Classify divergences | 1 | 1 | DONE |
| Step 4: Code without spec | 7 | 7 | DONE |
| Step 5: Enforcement-gap check | 17 | 17 | DONE |
| Step 6: Implicit assumptions | 5 | 5 | DONE |

## Extracted Claim Matrix

| # | Claim | Source Section | Type | Verification |
|---:|---|---|---|---|
| 1 | A registered tranche has priority, target rate, excess share, baseline assets, pending excess, and frozen state. | `README.md:39-46` | INVARIANT | MATCH |
| 2 | Governance registers tranches in priority order or inserts at an index; no removal path, wind down by zeroing rates/shares. | `README.md:48-50` | FLOW | MATCH |
| 3 | Strategies ask the controller for `liveAssets()` and route assets through controller deposit/withdraw hooks. | `README.md:56-59` | FLOW | MATCH |
| 4 | Locked tranche cooldown is one bucket per user, cancellable or overwritten, and cooled shares remain economically active. | `README.md:61-64` | SEQUENCE | MATCH |
| 5 | Strategies realize controller-assigned `pendingExcess` during `report()`. | `README.md:66-68` | SEQUENCE | MATCH |
| 6 | `settle()` accrues all tranches, compares main-vault assets against claims, allocates profit to pending excess, and applies losses reserve-first then junior-to-senior. | `README.md:70-82` | FLOW | MATCH |
| 7 | Reserve is optional, same-asset ERC4626 when set, settlement backstop, not redemption source. | `README.md:84-85` | INVARIANT | MATCH |
| 8 | Hook controls aggregate deposit limits per tranche and main vault; tranche limits count live assets plus pending excess. | `README.md:94-97` | INVARIANT | MISMATCH: [SPEC-1] |
| 9 | Hook controls rolling deposit and withdrawal rate limits. | `README.md:98` | INVARIANT | MATCH |
| 10 | Hook controls main-vault direct-deposit gating through `open` and `allowed`. | `README.md:99` | PERMISSION | MATCH |
| 11 | Hook withdrawal caps are based on main-vault deliverable assets. | `README.md:100` | INVARIANT | MATCH |
| 12 | Insolvency by `trancheCoverage` does not block deposits/withdrawals; exits remain bounded by rate limits and deliverable liquidity. | `README.md:102-104` | FLOW | MATCH |
| 13 | Governance is a runtime superuser for `isAuthorized`; default admin controls membership/root; handoffs may diverge. | `README.md:110-127` | PERMISSION | MATCH |
| 14 | EmergencyAdmin pause/emergency/max-debt-zero are emergency-gated; shutdown is management-gated; target must hold external Yearn permissions. | `README.md:129-141` | PERMISSION | MATCH |
| 15 | Hook buckets are keyed by `msg.sender`; tranche flows should consume tranche buckets and main-vault flows consume vault buckets. | `.scratchpad/design_context.md:20`, `.scratchpad/design_context.md:31` | INVARIANT | MATCH |
| 16 | Yearn V3 withdraw-limit mirror estimates deliverable main-vault assets under queue, `maxRedeem`, loss rounding, pause, and max-loss semantics. | `.scratchpad/design_context.md:33` | INVARIANT | MATCH, external equivalence unproven locally |
| 17 | Only registered tranche addresses may call controller asset-routing and excess-realization hooks. | `.scratchpad/design_context.md:53` | PERMISSION | MATCH |
| 18 | Factory deployment only records factory-created instances; economic participation still requires controller registration. | `.scratchpad/design_context.md:41` | PERMISSION | MATCH |

## Chain Summary

| Chain ID | Finding IDs | Theme | Impact Path |
|---|---|---|---|
| SPEC-C1 | [SPEC-1] | Hook per-tranche deposit cap undercounts assigned but unrealized profit | Profitable settle assigns `pendingExcess` -> strategy `totalAssets()` still excludes pending excess before report -> `Hook.depositCap(tranche)` computes remaining aggregate capacity from `IVault(tranche).totalAssets()` -> users can deposit above the documented cap by up to unrealized pending excess. |

## Findings

### [SPEC-1] Per-tranche deposit caps exclude pending excess despite spec claiming they count it

**Verdict:** Confirmed

**Severity:** Low

**Divergence Type:** MISMATCH

**Location:**
- Spec: `README.md:94-97`
- Code: `src/Hook.sol:176-180`, `src/Hook.sol:298-302`, `src/TrancheStrategy.sol:97-106`, `src/TrancheController.sol:316-325`, `src/TrancheController.sol:447-455`

**Spec Claim:**
The README says the Hook controls "Aggregate deposit limits per Tranche and for the main vault" and that "Tranche limits count live assets plus pending excess" (`README.md:94-97`).

**Code Reality:**
`Hook.depositCap(_tranche)` returns `_vaultDepositLimit(_tranche)` minned with the main-vault ingress cap (`src/Hook.sol:176-180`). `_vaultDepositLimit(_target)` computes remaining aggregate capacity from `IVault(_target).totalAssets()` (`src/Hook.sol:298-302`). For a tranche strategy, `totalAssets()` is sourced from `_strategyTotalAssets()`, which returns only `CONTROLLER.liveAssets(address(this))` (`src/TrancheStrategy.sol:97-99`). The controller documents and implements `pendingExcess` as separate from live NAV: `pendingExcess()` returns a separate field (`src/TrancheController.sol:322-325`), and `realizeExcess()` is the later report-time transition from pending into baseline (`src/TrancheController.sol:447-455`).

**Impact:**
After a profitable `settle()` and before that tranche reports, the tranche can have nonzero `pendingExcess` that is part of its claim but not part of `totalAssets()`. During that interval, the aggregate tranche deposit cap allows additional deposits as though the pending excess did not exist. If management configured a tranche-level cap as a risk/exposure ceiling over total claim, users can exceed the documented ceiling by up to the tranche's unrealized pending excess. Main-vault aggregate caps and rate limits still apply, so this is a policy-limit bypass rather than a direct asset theft path.

**Evidence:**
- `settle()` adds profitable PnL slices into `tranche.pendingExcess` (`src/TrancheController.sol:497-515`).
- `pendingExcess` is intentionally excluded from live NAV until report (`src/TrancheController.sol:30-33`, `src/TrancheStrategy.sol:101-106`).
- Hook aggregate capacity uses `IVault(_target).totalAssets()`, not `CONTROLLER.liveAssets(_tranche) + CONTROLLER.pendingExcess(_tranche)` (`src/Hook.sol:298-302`).

**Root Cause:**
The Hook reuses the ERC4626/TokenizedStrategy `totalAssets()` surface for per-tranche deposit-limit accounting. That surface is intentionally pre-report live NAV, while the spec defines the cap base as live NAV plus pending excess.

**Recommended Fix:**
For registered tranche targets, compute aggregate-cap usage as `CONTROLLER.liveAssets(_target) + CONTROLLER.pendingExcess(_target)` instead of `IVault(_target).totalAssets()`. Keep `IVault(address(VAULT)).totalAssets()` for the main-vault target.

## SAFE / Spec-Match Coverage

### Waterfall Accounting: SAFE

The settlement flow matches the documented claim-ledger model. `settle()` accrues each tranche, totals `baselineAssets + pendingExcess`, and computes PnL as `vaultAssets() - totalClaim` (`src/TrancheController.sol:482-495`). Positive PnL allocates `excess * excessShareBps / 10_000` into `pendingExcess` (`src/TrancheController.sol:497-515`). Negative PnL draws reserve assets first (`src/TrancheController.sol:523-528`), then iterates reverse priority (`src/TrancheController.sol:534-538`) and debits `pendingExcess` before `baselineAssets` (`src/TrancheController.sol:540-549`). Any absorbed loss freezes the tranche and emits loss/freeze events (`src/TrancheController.sol:552-557`).

### Settle / Report Ordering: SAFE

The documentation says pending excess does not enter live NAV until report. Code matches: `settle()` only increments `pendingExcess` (`src/TrancheController.sol:511-514`), while strategy report calls `CONTROLLER.realizeExcess()` before returning `_strategyTotalAssets()` (`src/TrancheStrategy.sol:101-106`). `realizeExcess()` accrues, zeros pending excess, and adds it into baseline assets (`src/TrancheController.sol:447-455`). The keeper helper orders `CONTROLLER.settle()` before iterating every tranche `report()` (`src/periphery/Keeper.sol:19-26`).

### Yearn V3 Withdraw-Limit Mirror: SAFE with External-Equivalence Caveat

The hook's direct main-vault withdrawal limit forwards the owner, max-loss setting, and resolved strategy array to `VaultV3WithdrawLimit.maxWithdraw()` (`src/Hook.sol:211-219`). The library returns zero when paused, starts from owner shares converted to assets, consumes idle first, then walks the provided strategies over current debt, strategy `maxRedeem`, and unrealized-loss rounding (`src/libraries/VaultV3WithdrawLimit.sol:17-70`, `src/libraries/VaultV3WithdrawLimit.sol:77-98`). This matches the documented mirror design. Direct equivalence to the deployed VaultV3 revision was not re-proven here because network/MCP were unavailable and the task required direct source analysis.

### Reserve ERC4626 Behavior: SAFE

The same-asset reserve requirement is enforced when a nonzero reserve vault is set (`src/TrancheController.sol:220-227`). Reserve accounting is separate from normal PnL: `reserveAssets()` is reported separately (`src/TrancheController.sol:338-342`), `backingAssets()` includes reserve only for coverage views (`src/TrancheController.sol:344-347`), and settlement computes PnL from main-vault assets alone (`src/TrancheController.sol:494-495`). Withdrawals explicitly debit baseline and redeem from the main vault, with comments and code excluding reserve as a redemption source (`src/TrancheController.sol:404-436`). Reserve draws redeem reserve shares and deposit received assets into the main vault during loss settlement (`src/TrancheController.sol:574-586`).

### Locked Cooldown Share Lifecycle: SAFE

The locked strategy implements one cooldown record per user (`src/LockedTrancheStrategy.sol:65-75`). `startCooldown()` requires nonzero shares, enabled cooldown, and sufficient current balance, then overwrites the prior record (`src/LockedTrancheStrategy.sol:156-169`). `availableWithdrawLimit()` returns the min of Hook cap and matured cooled-share asset value, and returns zero before `cooldownEnd` or after `windowEnd` (`src/LockedTrancheStrategy.sol:130-145`). Burned shares reduce or delete the bucket (`src/LockedTrancheStrategy.sol:196-211`). Transfers cannot move shares reserved in an active cooldown bucket (`src/LockedTrancheStrategy.sol:213-232`). Shutdown or zero cooldown intentionally degenerates to base behavior (`src/LockedTrancheStrategy.sol:133-135`, `src/LockedTrancheStrategy.sol:219-220`).

### Hook Bucket Keying: SAFE

The spec says buckets are keyed by contract address, not end user. Code matches: strategy post-hooks call the external Hook from the strategy contract (`src/TrancheStrategy.sol:111-123`), and `Hook.post_deposit()` / `post_withdraw()` consume `depositRateLimit[msg.sender]` and `withdrawRateLimit[msg.sender]` (`src/Hook.sol:227-244`, `src/Hook.sol:249-259`). Main-vault hook calls naturally consume the vault bucket. Reserve settlement bypasses main-vault deposit limits only for controller self-deposits while `reserveDepositInProgress()` is true (`src/Hook.sol:196-200`, `src/Hook.sol:235-240`; flag set at `src/TrancheController.sol:581-584`).

### Authority Boundaries: SAFE

Controller configuration and reserve sweeping are governance-gated through `isAuthorized(GOVERNANCE_ROLE)` (`src/TrancheController.sol:164-185`, `src/TrancheController.sol:220-256`, `src/TrancheController.sol:284-286`). Settlement is keeper-gated (`src/TrancheController.sol:482`), and the keeper helper is also keeper-gated (`src/periphery/Keeper.sol:19`). Management controls Hook policy knobs and locked cooldown parameters (`src/Hook.sol:118-164`, `src/LockedTrancheStrategy.sol:107-119`). `Authorizer.isAuthorized()` intentionally grants governance superuser behavior (`src/periphery/Authorizer.sol:75-78`), while `setRoleAdmin()` is strict default-admin only and excludes core handoff roles (`src/periphery/Authorizer.sol:129-138`). EmergencyAdmin's target freedom is documented and role-gated (`src/periphery/EmergencyAdmin.sol:34-59`).

### Factory / Registry Canonicality: SAFE as Documented

The factory is permissionless and records created instances (`src/TrancheFactory.sol:50-86`), but economic controller access is still gated by `onlyTranche` (`src/TrancheController.sol:86-88`) and governance registration (`src/TrancheController.sol:164-203`). The documentation and design context already warn that factory deployment alone is not economic participation (`.scratchpad/design_context.md:41`).

## Code Without Spec Review

| Function / Behavior | Coverage | Assessment |
|---|---|---|
| `TrancheFactory.newTrancheStrategy()` / `newLockedTrancheStrategy()` | Covered in README/x-ray/design context | No finding; permissionless deployment plus governance registration boundary is documented. |
| `TrancheFactory.setAddresses()` | Covered by entry-point map; lightly covered by README current setup | Informational only; future deployment config is management-self-gated, no direct protocol funds. |
| `TrancheController.withdrawReserve()` transfers shares rather than redeeming | Covered by code comments/design context reserve trust model | No finding; governance-only and required for reserve migration. |
| `Hook.setRateLimitWindow()` globally changes all buckets' window duration | Covered by Hook policy descriptions and entry-point map | No finding; management-trusted policy knob. |
| `EmergencyAdmin` can target arbitrary vault/strategy addresses | Covered in x-ray/design context trust model | No finding; documented as external-permission-dependent target freedom. |
| `Authorizer.renounceRole()` always reverts | Covered in Authorizer comments/tests, not README detail | No reportable divergence; consistent with controlled role-removal design. |
| `LockedTrancheStrategy` bypasses cooldown after shutdown | Covered by inline comments but not README detail | No reportable issue; supports emergency exit posture and still bounded by Hook/main-vault deliverability. |

## Enforcement-Gap Check

No matched claim was promoted for lack of enforcement. The main enforcement sites are:

| Claim | Documented Obligation | Code Enforcement Site | Penalty on Violation |
|---|---|---|---|
| Registered-only controller hooks | Only registered tranches route assets/realize excess | `TrancheController.sol:86-88` | Revert |
| Excess-share bound | Total excess share must stay <= 10,000 bps | `TrancheController.sol:192`, `src/TrancheController.sol:248` | Revert |
| Same-asset reserve | Nonzero reserve vault must use system asset | `TrancheController.sol:220-227` | Revert |
| Reserve-first loss | Loss path draws reserve before tranche debits | `TrancheController.sol:523-549` | State transition order |
| Pending before baseline loss | Losses debit pending excess before baseline | `TrancheController.sol:540-549` | State transition order |
| Cooldown window | Exits only after cooldown and before window end | `LockedTrancheStrategy.sol:140-145` | Zero withdraw limit |
| Cooled-share transfer lock | Active cooled shares cannot be transferred | `LockedTrancheStrategy.sol:223-231` | Revert |
| Rolling rate limits | Per-bucket used amount cannot exceed configured cap | `Hook.sol:277-284` | Revert |
| Main-vault direct-deposit gate | Gated direct deposits require open or allow-list | `Hook.sol:196-208` | Zero deposit limit |
| Governance superuser | Governance satisfies `isAuthorized` checks | `Authorizer.sol:75-78` | Access allowed by design |

## Implicit Trust Assumptions

| Assumed Behavior | Who | Check in Code? | What Breaks if False |
|---|---|---|---|
| Governance correctly registers and orders tranches, sets reserve vault, and rotates hooks | Governance | Partially; access checks exist, correctness is trusted | Misordered priority, unsafe hook/reserve configuration, or mispriced waterfall |
| Management configures Hook limits, gates, and cooldowns in line with protocol intent | Management | Partially; role checks and parameter bounds exist | Operational caps may be too loose/tight; user UX or exposure policy changes |
| Keeper calls settlement/reporting at appropriate times | Keeper | Partially; role checks exist, liveness/timing not enforced | Delayed PnL realization or stale pending excess |
| Yearn V3 vault semantics match local mirror | External Yearn vault | Partially; code mirrors source assumptions, but external equivalence depends on deployed revision | Hook may over/understate deliverable withdraw capacity |
| Reserve ERC4626 remains redeemable and standard | External reserve vault | Partially; same asset checked, redeemability/conversion quality external | Loss settlement reserve draw may revert or deliver less than expected |

DONE: 1 spec divergence - 1 MISMATCH, 0 MISSING, 0 WEAKER, 0 undocumented behavior findings
