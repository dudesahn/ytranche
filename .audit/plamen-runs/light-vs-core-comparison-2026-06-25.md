# Light vs Core Plamen Comparison - 2026-06-25

## Run Artifacts

- Light archive: `.audit/plamen-runs/light-forced-5.5/`
- Core archive: `.audit/plamen-runs/core-2026-06-25/`
- Shared run notes: `.audit/plamen-runs/plamen-run-notes.md`

## Headline Counts

| Run | Critical | High | Medium | Low | Informational | Verification Shape | Phase Cost |
|-----|----------|------|--------|-----|---------------|--------------------|------------|
| Light forced 5.5 parent phases | 0 | 1 | 9 | 3 | 0 | `CONFIRMED [CODE-TRACE]` for High/Medium in report index | `$35.8090` |
| Core default mixed model routing | 0 | 5 | 7 | 2 | 0 | `CONTESTED [CODE-TRACE]` for all verified High/Medium in `verify_core.md` | `$29.8154` |

Cost note: Core took longer by phase-duration sum (4501s vs 2823s), but cost less because the normal Core route uses mixed model tiers instead of forcing every parent phase to `gpt-5.5`.

## Main Finding Changes

Core promoted or reframed several issues:

- `H-01`: Empty / zero-supply tranches can inherit realized value and hand it to the first depositor. This absorbs stale pending-excess / post-settle pricing material that Light split across `M-01` and `M-02`.
- `H-02`: Pre-settlement redemptions bypass seniority and let faster junior exits outrun coverage. Light had the same basic branch as `M-03`.
- `H-03`: Governance handoff leaves tranche hook rotation under old governor. This is the same core authority issue as Light `H-01`.
- `H-04`: Tranche-local Yearn management stays outside central Authorizer control. Light had related management/emergency-control material as `M-06`, but Core broadened and promoted the independent Yearn local-management plane.
- `H-05`: Automatic reserve consumption during loss settlement is not emitted. Core merged settlement telemetry concerns, including reserve draw and tranche/pending-excess observability, into one High observability finding.

Core added or sharpened Medium findings:

- `M-01`: Excess-share updates and tranche insertion can retroactively reassign already-earned but unsettled profit.
- `M-02`: Reserve accounting assumes synchronous ERC4626 redeemability and main-vault redeposit liveness.
- `M-03`: Keeper `settleAndReport()` rollback on one tranche report failure. This corresponds closely to Light `M-04`.
- `M-04`: Controller solvency views expose nominal main-vault NAV as if it were executable liquidity.
- `M-05`: Factory performance fee recipient config is dead; new tranches default fees to the factory.
- `M-06`: Emergency wrapper executes critical actions without canonical protocol logs.
- `M-07`: Silent priority rewiring on tranche insertion breaks log-only seniority reconstruction.

Core dropped, absorbed, or demoted some Light body items:

- Light `M-08` (`ReserveSwept` ambiguous share amount) did not survive as an independent Core body finding; Core focused on automatic reserve draw observability and executable reserve deliverability.
- Light `M-09` (cooldown lifecycle events) did not survive as an independent Medium; Core reported the expired-cooldown transfer lock as `L-01`.
- Light `L-03` (uint128 cooldown truncation) moved to appendix-only as Core `H-10`.
- Light `L-01` (profit-path unfreeze event omission) was absorbed into Core `H-05` settlement telemetry.
- Light `L-02` was replaced by a broader Core `L-02`: open Yearn direct deposits can exhaust tranche ingress limits without increasing controller exposure.

## Verification Caveat

The severity comparison is not a pure "Core confirmed more" story. Core's mechanical aggregate marks all 13 verified rows as `CONTESTED [CODE-TRACE]` because no executable PoC was run; Light's report index labels High/Medium rows as `CONFIRMED [CODE-TRACE]`. Treat Core as stricter about evidence semantics, not weaker source analysis.

## Practical Interpretation

Core produced a more audit-shaped result: deeper consolidation, stronger chain/context handling, and more precise grouping around stale pricing, reserve deliverability, authority planes, and observability. It also changed the report taxonomy enough that report IDs cannot be compared one-to-one without the consolidation maps.
