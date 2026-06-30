# Temporal Parameter Staleness Analysis

## Scope And Method

Focus area: temporal parameter staleness in in-scope EVM production contracts. Reviewed `TrancheController`, `TrancheStrategy`, `LockedTrancheStrategy`, `Hook`, `VaultV3WithdrawLimit`, `Keeper`, scope notes, docs summary, inventory, function list, setter list, and design context. Excluded `lib/`, `out/`, `cache/`, and other `analysis_*.md` files.

The key review question was whether a multi-step operation reads or caches a time-sensitive parameter at initiation and then later completes under changed policy, stale reports, stale conversions, bucket epochs, or changed settlement/report ordering.

## Multi-Step Operations

| Operation | Step 1 | Wait / Temporal State | Completion | Parameters Involved |
|---|---|---|---|---|
| Locked tranche exit | `LockedTrancheStrategy.startCooldown(shares)` | `cooldowns[user] = (cooldownEnd, windowEnd, shares)` | inherited `withdraw` / `redeem` through `availableWithdrawLimit` and `_postWithdrawHook` | `cooldownDuration`, `withdrawalWindow`, `block.timestamp`, current share-to-asset conversion |
| Hook rolling deposit / withdraw limit | `Hook.post_deposit` / `post_withdraw` | bucket `windowStart` and `used` persist until current window expires | next hook call or view via `depositCap`, `withdrawCap`, `available_*_limit` | global `rateLimitWindow`, per-bucket `rateLimit`, `windowStart`, `used`, `block.timestamp` |
| Settlement to report | `TrancheController.settle()` | `pendingExcess` waits outside live NAV | strategy `report()` calls `realizeExcess()` | `excessShareBps`, `targetRatePerSecondWad`, `lastAccrual`, `pendingExcess` |
| Target accrual update | governance calls `setTrancheTargetBps` | existing target accrual since `lastAccrual` must be checkpointed | future `liveAssets`, `settle`, deposit, withdraw, or report | target BPS converted to per-second WAD |
| Main vault withdrawal cap | view hook computes current cap | Yearn queue / strategy liquidity may change between preview and execution | inherited withdraw/redeem plus controller `withdrawFromTranche` | `maxRedeem`, `convertToAssets`, `previewWithdraw`, strategy losses |

## Cached Parameters

| Parameter | Read At Step | Cached? | Changeable? | Re-Validated At Completion? | Assessment |
|---|---:|---|---|---|---|
| `cooldownDuration` | `startCooldown`, `LockedTrancheStrategy.sol:163` | Yes, as absolute `cooldownEnd` | Yes, management, `LockedTrancheStrategy.sol:107-111` | No; completion checks stored timestamp, `LockedTrancheStrategy.sol:140` | Finding [TPS-1] |
| `withdrawalWindow` | `startCooldown`, `LockedTrancheStrategy.sol:164` | Yes, as absolute `windowEnd` | Yes, management, `LockedTrancheStrategy.sol:114-118` | No; completion checks stored timestamp, `LockedTrancheStrategy.sol:142` | Finding [TPS-1] |
| `rateLimitWindow` | hook views/consume, `Hook.sol:267-280` | No per bucket, but old `windowStart`/`used` are interpreted against new global window | Yes, management, `Hook.sol:125-129` | Not normalized on update | Finding [TPS-2] |
| `targetRatePerSecondWad` | live accrual | Stored state | Yes, governance, `TrancheController.sol:234-241` | Yes; old rate accrued first, `TrancheController.sol:238` | No issue found |
| `excessShareBps` | settlement profit split | Stored state | Yes, governance, `TrancheController.sol:245-252` | Current value intentionally applies at settlement only | No issue found |
| Yearn `convertToAssets` / `maxRedeem` | hook/controller views and withdraw path | Not cached across protocol state | External dependency changes continuously | Re-read on each view/withdraw, `TrancheController.sol:430`, `Hook.sol:216-219`, `VaultV3WithdrawLimit.sol:24-70` | Residual dependency risk only |

## Findings

### [TPS-1] Existing cooldowns keep stale duration/window policy after management changes

**Verdict:** Needs review  
**Severity:** Low  
**Affected:** `src/LockedTrancheStrategy.sol`

`startCooldown` snapshots the then-current `cooldownDuration` and `withdrawalWindow` into absolute timestamps:

- `cooldownEnd = block.timestamp + cooldownDuration` at `LockedTrancheStrategy.sol:163`
- `windowEnd = cooldownEnd + withdrawalWindow` at `LockedTrancheStrategy.sol:164`
- stored into `cooldowns[msg.sender]` at `LockedTrancheStrategy.sol:166-167`

Completion does not re-read the current duration/window policy. `availableWithdrawLimit` only compares `block.timestamp` against the stored timestamps (`LockedTrancheStrategy.sol:140-142`) and then prices the stored cooled shares at current share value (`LockedTrancheStrategy.sol:144`). Management can later change `cooldownDuration` and `withdrawalWindow` at `LockedTrancheStrategy.sol:107-118`, but those updates only affect new cooldowns.

**Increase scenario:** A user starts a cooldown with `cooldownDuration = 7 days`. Management raises the duration to `14 days` before the user redeems. The user can still redeem after the original 7-day `cooldownEnd`, bypassing the newly tightened delay for that pending exit.

**Decrease scenario:** A user starts a cooldown with `cooldownDuration = 14 days`. Management lowers the duration to `7 days`. The user remains locked until the old absolute timestamp unless they cancel and restart, which may be operationally surprising and can keep users locked longer than current policy.

**Window scenario:** If management shortens `withdrawalWindow`, old cooldowns retain the longer `windowEnd`, allowing later exits than the new policy would allow. If management lengthens it, old users still expire at the old earlier `windowEnd` and must restart.

**Impact and bounds:** The direct impact is stale application of management-set exit policy to already-started cooldowns. It is bounded by `MAX_COOLDOWN_DURATION = 30 days` for delay increases, but `withdrawalWindow` has no maximum bound, only `MIN_WITHDRAWAL_WINDOW = 1 days` (`LockedTrancheStrategy.sol:47-50`, `LockedTrancheStrategy.sol:114-116`). Users can cancel and restart (`LockedTrancheStrategy.sol:173-176`), reducing harm for decreased durations, but that does not help if management is trying to tighten policy during an incident.

**Recommendation:** Decide and document whether cooldown terms are meant to be fixed at initiation. If current policy should govern pending cooldowns, store `startTime` and compute eligibility from current `cooldownDuration` / `withdrawalWindow`, or version cooldown parameters and explicitly migrate/expire old records on updates. If fixed terms are intended, emit/update documentation that existing cooldowns are grandfathered across parameter changes.

### [TPS-2] Changing the global rate-limit window reinterprets existing bucket state

**Verdict:** Needs review  
**Severity:** Low  
**Affected:** `src/Hook.sol`

`Hook` stores each bucket's `windowStart`, `used`, and `rateLimit`, but stores `rateLimitWindow` once globally for all buckets. Management can update the global window at `Hook.sol:125-129` without touching existing buckets. Both `_rateLimitAvailable` and `_consume` later compare each bucket's historical `windowStart` against the new global `rateLimitWindow`:

- view reset: `block.timestamp >= bucket.windowStart + rateLimitWindow` at `Hook.sol:269`
- stateful reset: same predicate at `Hook.sol:278`
- then `next <= bucket.rateLimit` at `Hook.sol:282-283`

This means a policy update retroactively changes the meaning of every in-progress bucket.

**Decrease scenario:** A bucket used its full limit at time `T` under a 24-hour window. Management changes `rateLimitWindow` to 1 hour at `T + 2 hours`. The next view or consume call treats the old bucket as expired and resets `used`, allowing another full bucket long before the original 24-hour period ended.

**Increase scenario:** A bucket partially consumed under a 1-hour window can be extended to a 24-hour lockout if management increases `rateLimitWindow` before expiry. Users may remain capped for much longer than the policy they encountered when the bucket was consumed.

**Impact and bounds:** Impact is stale/retroactive throughput policy rather than accounting loss. It affects all deposit and withdrawal buckets keyed by tranche or main vault (`Hook.sol:93-96`, `Hook.sol:243`, `Hook.sol:258`). Because management is trusted, severity is Low, but incident-response changes can be counterintuitive: shrinking the window can accidentally grant an early refill, and enlarging it can unexpectedly prolong exhaustion. `rateLimitWindow` only has a non-zero lower bound (`Hook.sol:126`) and no upper bound.

**Recommendation:** On `setRateLimitWindow`, either reset all relevant bucket epochs as part of an explicit migration, store a per-bucket `windowLength` captured when the window starts, or document that window updates apply retroactively to active buckets. If retroactive changes are intended, consider an operator runbook warning that shortening the window can immediately refresh exhausted buckets.

## No-Finding Rationale For Other Temporal Surfaces

**Target accrual updates:** `setTrancheTargetBps` calls `_accrue(tranche)` before writing the new rate (`TrancheController.sol:234-241`). `_accrue` computes live NAV using the old rate and current `block.timestamp`, then updates `lastAccrual` (`TrancheController.sol:600-603`). This avoids retroactively applying the new target rate to the prior accrual period.

**Settlement/report ordering:** `settle` accrues every tranche first, computes PnL against `baselineAssets + pendingExcess`, and records profit as `pendingExcess` (`TrancheController.sol:482-514`). `report` later calls `realizeExcess`, which accrues again and moves pending excess into baseline (`TrancheStrategy.sol:101-106`, `TrancheController.sol:447-457`). The value is deliberately delayed until report and not cached from a stale prior report. Keeper helper calls `settle()` then reports every tranche in priority order (`Keeper.sol:19-26`), matching the documented lifecycle.

**Excess-share updates:** `excessShareBps` changes are not applied retroactively to already-recorded `pendingExcess`; they apply at the next settlement. This is consistent with `pendingExcess` being a realized settlement allocation and with the aggregate cap enforced at write time (`TrancheController.sol:245-252`, `TrancheController.sol:608-614`).

**Yearn withdraw-limit mirror:** `Hook.available_withdraw_limit` and tranche `withdrawCap` re-read current vault / strategy values rather than caching them (`Hook.sol:183-189`, `Hook.sol:211-219`). `VaultV3WithdrawLimit.maxWithdraw` computes from current paused state, owner vault shares, total idle, strategy debt, strategy `maxRedeem`, and current `convertToAssets` (`VaultV3WithdrawLimit.sol:22-70`). There is still residual external dependency risk if deployed Yearn V3 semantics diverge from the mirror, but no protocol-local stale cached parameter was found in this path.

## Step Execution Checklist

| Step | Completed? | Notes |
|---|---|---|
| 1. Enumerate multi-step operations | Yes | Cooldown exit, hook rolling buckets, settle/report, target update, withdrawal cap |
| 2. Identify cached parameters | Yes | Cooldown timestamps and hook bucket epochs are the material stale surfaces |
| 3. Model staleness impact | Yes | Both increase and decrease modeled for cooldown and rate window changes |
| 3b. Update source audit | Yes | External source reads for Yearn conversion/caps are re-read at use; no local cache |
| 4. Retroactive application analysis | Yes | Target rate is checkpointed; excess share applies prospectively; hook window applies retroactively |
| 5. Assess severity | Yes | Both findings Low due trusted management/governance and bounded/direct policy impact |

## Residual Risk Notes

- `block.timestamp` drives accrual, cooldown maturity, cooldown expiry, and rate-limit windows. Miner/validator timestamp latitude is small relative to hour/day windows and did not produce a standalone issue.
- Direct inherited Yearn `report`, `deposit`, `withdraw`, and `redeem` behavior was not re-audited from `lib/`; this pass only assessed local code assumptions and call ordering.
- Emergency operations can change external Yearn pause/shutdown/max-debt state between hook previews and execution. Local code generally re-reads caps at call time, but external Yearn behavior remains a dependency assumption.
