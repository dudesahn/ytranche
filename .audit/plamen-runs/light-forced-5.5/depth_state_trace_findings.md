# Phase 4b Depth - State Trace Findings

Agent: State Trace Depth Agent  
Scope: cross-function state mutation correctness, settle/report ordering, Yearn V3 withdraw-limit mirroring, reserve ERC4626 behavior, cooldown lifecycle, hook bucket keying, and authority boundaries.  
Network/MCP: `[MCP: TIMEOUT]` - network and MCP unavailable by instruction; direct code and local artifact analysis only.

## Graph Artifact Consumption

- `[GRAPH-ARTIFACT: UNAVAILABLE:caller_map.md]` - file absent at `.scratchpad/caller_map.md`; fallback used direct grep/source call-site reads for `settle`, `realizeExcess`, `post_deposit`, `post_withdraw`, cooldown hooks, and authority setters.
- `[GRAPH-ARTIFACT: UNAVAILABLE:callee_map.md]` - file absent at `.scratchpad/callee_map.md`; fallback used direct source reads for controller -> vault/reserve/tranche calls and strategy -> controller/hook calls.
- `[GRAPH-ARTIFACT: UNAVAILABLE:state_write_map.md]` - file absent at `.scratchpad/state_write_map.md`; fallback used direct source reads and `rg` for writes to `baselineAssets`, `pendingExcess`, `frozen`, `reserveDepositInProgress`, hook buckets, cooldowns, and authority state.
- `[GRAPH-ARTIFACT: UNAVAILABLE:function_summary.md]` - file absent at `.scratchpad/function_summary.md`; fallback used direct function summaries from local source with line-number evidence.

## New Findings

No new independently reportable state-trace vulnerability beyond the Phase 4 inventory was confirmed. The depth pass strengthens and combines existing reportable candidates, especially `INV-007` / `INV-008` around stale NAV and pending excess, and `INV-001` / `INV-003` / `INV-010` around split authority migration. All severity fields below use canonical values.

## Refined State-Trace Findings

### [DEPTH-STATE-1] Pending excess is assigned by settle but excluded from both share pricing and deposit-cap current assets until report

**Severity**: Medium  
**Maps to**: `INV-007`, related to `INV-008`  
**Location**: `src/TrancheController.sol:447-457`, `src/TrancheController.sol:497-518`, `src/TrancheStrategy.sol:97-106`, `src/Hook.sol:176-180`, `src/Hook.sol:298-302`  
**Verdict**: CONFIRMED refinement of existing finding

**State trace**:

1. `settle()` accrues claims and computes `pnl = vaultAssets() - totalClaim` at `TrancheController.sol:482-495`.
2. In the profit branch, each tranche gets `pendingExcess += share` at `TrancheController.sol:497-514`; `baselineAssets` is not updated.
3. Strategy `totalAssets()` reads `CONTROLLER.liveAssets(address(this))` at `TrancheStrategy.sol:97-99`; `liveAssets()` returns `_liveAssetsView(tranche)` and excludes `pendingExcess` at `TrancheController.sol:316-320`.
4. `report()` realizes pending only through `_harvestAndReport()` -> `CONTROLLER.realizeExcess()` at `TrancheStrategy.sol:101-106`, which clears `pendingExcess` and adds it to `baselineAssets` at `TrancheController.sol:447-457`.
5. Hook deposit capacity uses `_vaultDepositLimit(_tranche)`, which subtracts `IVault(_target).totalAssets()` from `depositLimits[_target]` at `Hook.sol:298-302`. For a tranche target, that `totalAssets()` is the strategy surface above, so the cap also excludes pending excess until report.

**Depth evidence**:

- `[TRACE:settle profit -> pendingExcess += share at L511-L514 -> totalAssets reads liveAssets at TrancheStrategy L97-L99 -> pending omitted until realizeExcess L447-L457]`
- `[BOUNDARY:pnl=0 -> no pending write; pnl=1 wei with excessShareBps>0 may round share to 0; pnl large with configured B/E shares writes pending while share price remains old until report]`
- `[VARIATION:excessShareBps sum 0 -> all profit remains in main vault; sum 10000 -> all excess assigned pending; sum partial -> unassigned remainder resurfaces on next settle per L517-L518]`
- `[TRACE:deposit cap -> Hook.depositCap L176-L180 -> _vaultDepositLimit(tranche) L298-L302 -> tranche.totalAssets excludes pending -> extra maxDeposit headroom equals pendingExcess until report]`

**Intent evidence / contradiction check**:

README says pending excess is profit assigned at settlement but not yet realized (`README.md:45`) and that both strategies realize it during `report()` so profit unlocks through normal Yearn accounting (`README.md:66-68`). The code comment repeats this design (`TrancheController.sol:30-33`). However, README also states tranche deposit limits "count live assets plus pending excess" (`README.md:96-97`), while `Hook._vaultDepositLimit` reads tranche `totalAssets()` only (`Hook.sol:298-302`), and the local test demonstrates `maxDeposit` drops from about `0.65e18` before report to `0.02e18` after report (`src/test/Hook.t.sol:82-102`). That is concrete intent evidence for the report lag plus concrete contradiction for cap accounting.

**Impact trace**:

Existing holders own the profit before report. A new depositor can deposit during the settle/report gap at stale PPS, receiving shares priced without assigned pending excess. When report runs, `pendingExcess` is moved into baseline and becomes part of strategy profit accounting, so the new shares participate pro rata in value that was assigned before they entered. The same stale `totalAssets()` admits additional deposits beyond the README-stated cap basis by up to pending excess. This remains Medium because it depends on an operator/keeper sequencing gap, but the gap is reachable: `settle()` is externally exposed to keeper-role callers and `Keeper.settleAndReport()` is only an optional helper (`src/periphery/Keeper.sol:19-28`).

### [DEPTH-STATE-2] Authority handoff state is split across Authorizer, tranche immutable governance, factory local defaults, and Yearn-local strategy admins

**Severity**: Medium  
**Maps to**: `INV-001`, `INV-003`, `INV-010`  
**Location**: `src/TrancheStrategy.sol:46-80`, `src/TrancheFactory.sol:23-101`, `src/periphery/Authorizer.sol:52-78`, `src/periphery/Authorized.sol:27-35`
**Verdict**: CONFIRMED combination; `INV-001` remains High independently, this combination is Medium operational migration risk

**State trace**:

1. `Authorizer` governance is a two-step single-holder role and satisfies all `isAuthorized` checks through `isAuthorized(role, account)` at `Authorizer.sol:75-78`; the handoff path revokes the previous governor at `Authorizer.sol:121-126`.
2. Controller and Hook use `isAuthorized(...)` modifiers through `Authorized.sol:27-30`, so their governance/management/keeper authority follows the shared Authorizer.
3. Tranche hook rotation does not consult Authorizer; it requires `msg.sender == GOVERNANCE`, an immutable constructor value, at `TrancheStrategy.sol:46-80`.
4. Factory deployments pass factory immutable `GOVERNANCE` into new tranche strategies at `TrancheFactory.sol:50-55` and `TrancheFactory.sol:64-78`; factory `management`, `performanceFeeRecipient`, and `keeper` are separate mutable local defaults updated only by current factory `management` at `TrancheFactory.sol:89-101`.
5. Factory also sets Yearn-local `keeper`, `emergencyAdmin`, and pending management once at deployment at `TrancheFactory.sol:97-101`; accepted strategy management can later mutate Yearn-local emergency/admin surfaces outside shared Authorizer, per the inventory locations in TokenizedStrategy.

**Depth evidence**:

- `[TRACE:Authorizer.governance handoff -> old gov revoked at Authorizer L121-L126 -> TrancheStrategy.setHook still accepts immutable old GOVERNANCE at TrancheStrategy L77-L80]`
- `[TRACE:factory.newLockedTrancheStrategy -> constructor receives factory GOVERNANCE L72-L76 -> later Authorizer governance changes do not update factory immutable or existing tranche immutable]`
- `[BOUNDARY:handoff not started -> shared and immutable authorities match; handoff completed -> shared Authorizer moves, immutable tranche governance does not; factory setAddresses only local management can repair defaults L89-L95]`
- `[VARIATION:controller/hook setters use isAuthorized -> new governance works; strategy setHook uses equality -> new governance fails unless it is the immutable address]`

**Intent evidence / contradiction check**:

README presents `Authorizer` as the shared role authority for controller, hook, and emergency flows (`README.md:31-33`, `README.md:110-124`). It separately says governance/default admin move through two-step handoffs and may diverge (`README.md:122-124`). Local tests assert that `setHook` is gated to the original `governance` address (`src/test/TrancheFactory.t.sol:19-40`), which proves the code behavior but does not prove intended migration semantics after Authorizer handoff. The mismatch is therefore not a speculative missing guard; it is a persistent state split between two authority ledgers.

**Impact trace**:

After a governance rotation, the new governor can update controller and hook policy through `isAuthorized`, but cannot rotate hooks for existing tranches unless it also controls the old immutable governance key. The old key, though revoked from shared governance, can still set an arbitrary nonzero hook on each tranche. That hook is consumed by deposit and withdraw post hooks (`TrancheStrategy.sol:111-124`) and by limit reads (`TrancheStrategy.sol:136-158`), so stale hook authority can freeze or weaken tranche flow policy.

### [DEPTH-STATE-3] Locked cooldown on-chain accounting is internally coherent, but event-only lifecycle is lossy

**Severity**: Medium  
**Maps to**: `INV-005`  
**Location**: `src/LockedTrancheStrategy.sol:156-176`, `src/LockedTrancheStrategy.sol:196-210`, `src/LockedTrancheStrategy.sol:214-232`
**Verdict**: CONFIRMED observational/state-reconstruction issue; no direct double-withdraw found

**State trace**:

1. `startCooldown(_shares)` requires nonzero shares, nonzero cooldown duration, and `_shares <= balanceOf(msg.sender)` at `LockedTrancheStrategy.sol:156-162`; it overwrites one user bucket at `LockedTrancheStrategy.sol:163-169`.
2. `availableWithdrawLimit(owner)` returns hook cap directly when cooldown is disabled or shutdown, otherwise requires shares present, timestamp >= `cooldownEnd`, and timestamp <= `windowEnd`, then converts cooled shares to assets at `LockedTrancheStrategy.sol:130-145`.
3. `_preTransferHook` blocks transfers that would move active cooled shares by allowing only `balance - cooldown.shares` to transfer at `LockedTrancheStrategy.sol:214-232`.
4. `_postWithdrawHook` calls the base hook, then reduces or deletes `cooldowns[_owner].shares` after burns at `LockedTrancheStrategy.sol:196-210`; no event distinguishes partial consumption from full deletion.

**Depth evidence**:

- `[TRACE:startCooldown -> overwrite record L166-L169 -> redeem burns shares -> _postWithdrawHook deletes/subtracts L206-L210 -> future availableWithdrawLimit sees reduced bucket]`
- `[BOUNDARY:shares=0 reverts L157; shares=balance accepted L160-L167; transfer amount=nonCooldownShares accepted, nonCooldownShares+1 reverts L228-L231]`
- `[VARIATION:cooldownDuration=0 -> availableWithdrawLimit bypasses bucket L133-L135; shutdown=true -> same bypass; active cooldown with timestamp=end accepted, timestamp=windowEnd accepted, timestamp=windowEnd+1 returns 0 L140-L145]`

**Intent evidence / contradiction check**:

README states one bucket per user, cancellable/overwriteable, with cooled shares economically active (`README.md:61-64`). X-ray invariants derive burned-share bucket reduction at `x-ray/invariants.md:225-233`. Tests cover partial cooldown redemption and post-redeem blocking (`src/test/Cooldown.t.sol:29-42`), cancel (`src/test/Cooldown.t.sol:44-53`), overwrite (`src/test/Cooldown.t.sol:56-67`), and stale windows (`src/test/Cooldown.t.sol:76-85`). That is sufficient intent proof that the on-chain state lifecycle is by design. The remaining reportable issue is event reconstruction: explicit `CooldownStarted`/`CooldownCancelled` events exist, but burn consumption writes the same bucket state silently.

### [DEPTH-STATE-4] Reserve draw flag is transactionally cleared on success; reserve ERC4626 assumptions remain external

**Severity**: Informational  
**Maps to**: `INV-009`, reserve ERC4626 focus  
**Location**: `src/TrancheController.sol:220-288`, `src/TrancheController.sol:338-346`, `src/TrancheController.sol:523-585`, `src/Hook.sol:196-209`, `src/Hook.sol:227-244`
**Verdict**: SAFE for sticky-flag state corruption; observational share/unit issue remains as `INV-009`

**State trace**:

1. `setReserveVault` validates same underlying asset for nonzero reserve and requires the old reserve share balance to be zero before rotation at `TrancheController.sol:220-227`.
2. `fundReserve` transfers underlying into the controller, approves reserve vault, and deposits to the reserve vault at `TrancheController.sol:270-277`.
3. Loss settlement computes `fromReserve = min(loss, reserveAssets())`, then calls `_drawReserveToMain` at `TrancheController.sol:523-528`.
4. `_drawReserveToMain` computes redeem shares using `min(maxRedeem, previewWithdraw(_amount))`, measures actual received underlying by balance delta, and only if `received > 0` sets `reserveDepositInProgress = true`, deposits into main vault, and clears it at `TrancheController.sol:574-585`.
5. Hook reserve bypass is narrowly keyed to `receiver == CONTROLLER` and `reserveDepositInProgress` for view limit and to `msg.sender == VAULT`, `_sender == CONTROLLER`, `_receiver == CONTROLLER`, and flag true for post-deposit metering at `Hook.sol:196-200` and `Hook.sol:235-244`.

**Depth evidence**:

- `[TRACE:_drawReserveToMain received=0 -> no flag write; received>0 -> flag true before VAULT.deposit L581-L584 -> flag false after deposit L584]`
- `[BOUNDARY:reserveVault=0 and pnl<0 -> reserveAssets()=0 L338-L342, no draw; maxRedeem=0 -> received likely 0, no bypass; deposit revert while flag=true reverts whole tx and reverts flag write]`
- `[VARIATION:reserve share price != 1 -> reserveAssets uses convertToAssets L338-L341; withdrawReserve transfers shares and emits share count L284-L288]`

**Intent evidence / contradiction check**:

Design context says reserve is a settlement backstop, not redemption liquidity, and external ERC4626 behavior/rounding/redeemability remains an assumption. X-ray invariant X-5 specifically expects the reserve settlement deposit to bypass normal main-vault deposit limits via the flag. The flag cannot remain stuck true after a reverting `VAULT.deposit` because EVM reverts the whole state frame. The still-valid issue is unit ambiguity in `ReserveSwept`: the event emits reserve shares, while reserve views are asset-denominated.

## Combination Chains

| Chain | Analysis | Outcome |
|---|---|---|
| `INV-007 + INV-008` | Pre-settlement profit lets late entrants deposit against stale tranche NAV; post-settlement/pre-report pending excess keeps already-assigned profit outside share price and deposit-cap current assets. | CONFIRMED temporal accounting chain; strengthens Medium severity because both windows are reachable around keeper cadence. |
| `INV-011 + INV-007` | Direct main-vault deposit with receiver `CONTROLLER` can inject donated value into `vaultAssets()`, then `settle()` can assign it as pending excess while report lag excludes it from share price/caps. | PARTIAL/non-profitable by itself; attacker must donate assets, but it can perturb cap/settlement timing and combine with operational griefing. |
| `INV-001 + INV-003 + INV-010` | Shared Authorizer handoff can complete while existing tranche hook authority, factory deployment defaults, and Yearn-local emergency admin state remain under old/stale local domains. | CONFIRMED migration-safety chain; `INV-001` remains the strongest live authority finding. |
| `INV-005 + INV-012` | Cooldown consumption and profit-path unfreeze both mutate user/protocol lifecycle state without the same event shape as explicit user/admin transitions. | CONFIRMED observability class; no direct asset theft found, but event-only indexers cannot reconstruct lifecycle safely. |

## Callback Selective Revert Analysis

No ERC721/ERC1155/ERC777/ERC1363/flash-loan/custom receiver callbacks were found in scoped production source. External calls that can transfer execution are ERC20/ERC4626/Yearn interactions: `ASSET.safeTransferFrom`, `ASSET.safeTransfer`, `VAULT.deposit`, `VAULT.redeem`, `reserveVault.deposit`, and `reserveVault.redeem`.

- `[TRACE:depositFromTranche -> baselineAssets += amount before ASSET.safeTransferFrom/VAULT.deposit -> revert resets=YES -> retry=NO value outcome is caller-supplied amount, not randomized]`
- `[TRACE:withdrawFromTranche -> baselineAssets -= amount before VAULT.redeem/ASSET.safeTransfer -> revert resets=YES -> retry=NO deterministic cap/value path, no recipient callback in supported ERC20 assumption]`
- `[TRACE:_drawReserveToMain -> reserveDepositInProgress true before VAULT.deposit -> revert resets=YES -> retry=NO deterministic reserve draw amount from external ERC4626 state]`
- `[TRACE:TrancheStrategy._postDepositHook/_postWithdrawHook -> hook external call after Yearn share mint/burn -> revert resets=YES -> retry=NO user cannot sample a variable outcome; hook address is governance-controlled policy]`

## Semantic Proof Checks

### Candidate: pending excess settle/report lag (`DEPTH-STATE-1`)

**Invariant challenged**: Profit assigned by settlement should not be claimable twice and should be included wherever readers expect total tranche economic claim. Code-level intended split: `pendingExcess` is included in `totalClaims()` and `trancheCoverage()` but excluded from strategy `totalAssets()` until `realizeExcess()`.

**Write paths**: `settle()` writes `pendingExcess += share` in the profit path (`TrancheController.sol:511-514`); loss path decrements `pendingExcess` before baseline (`TrancheController.sol:540-543`); `realizeExcess()` zeros pending and adds it to baseline (`TrancheController.sol:451-455`).

**Read-site expectations**:

- `totalClaims()` adds `_liveAssetsView + pendingExcess` (`TrancheController.sol:352-357`): writer semantics match reader.
- `trancheCoverage()` adds `_liveAssetsView + pendingExcess` (`TrancheController.sol:360-380`): writer semantics match reader.
- Strategy `totalAssets()` reads `liveAssets()` only (`TrancheStrategy.sol:97-99`, `TrancheController.sol:316-320`): intentionally excludes pending until report.
- Hook tranche deposit cap reads `IVault(_target).totalAssets()` (`Hook.sol:298-302`) while README says caps count live assets plus pending (`README.md:96-97`): writer semantics do not meet stated reader expectation.

**Branch-formula matrix**:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `pnl > 0` | `share = pnl * excessShareBps / 10000`; `pendingExcess += share`; frozen cleared | `pnl=1`, `excessShareBps=0/1/10000`; frozen true/false | No double count on second settle because `totalClaim` includes pending; share rounding can leave dust in vault. |
| `pnl == 0` | No profit/loss branch | exact equality after prior pending | Pending unchanged; frozen remains unchanged. |
| `pnl < 0` | Reserve draw, then pending debit, then baseline debit | loss < reserve, loss = reserve, loss > reserve + pending | Pending consumed before baseline; any absorbed amount freezes tranche. |
| `realized == 0` | `realizeExcess()` returns 0 without writes | pending=0 | No baseline mutation. |
| `realized > 0` | `pendingExcess=0; baselineAssets+=realized` | pending=1/max practical | Pending cannot be realized twice by same tranche. |

**Intent evidence/gap**: Intent exists for pending exclusion from NAV until report (`README.md:66-68`, `src/test/Invariants.t.sol:164-182`). Intent conflicts for deposit-cap accounting (`README.md:96-97` versus `Hook.sol:298-302` and `src/test/Hook.t.sol:82-102`). This is not SAFE.

### Candidate: stale governance/factory/local authority state (`DEPTH-STATE-2`)

**Invariant challenged**: A governance handoff should move the authority that controls protocol policy state. Code-level reality: Authorizer-governed contracts move; tranche hook rotation and factory immutable governance do not.

**Write paths**: `Authorizer.grantRole(GOVERNANCE_ROLE, account)` finalizes shared governance by revoking previous (`Authorizer.sol:93-127`); `TrancheStrategy.setHook()` writes `hook` only if `msg.sender == GOVERNANCE` immutable (`TrancheStrategy.sol:77-82`); `TrancheFactory.setAddresses()` writes local deployment defaults only by factory-local `management` (`TrancheFactory.sol:89-95`).

**Read-site expectations**:

- Controller/Hook modifiers read `AUTHORIZER.isAuthorized` through `Authorized.sol:27-30`, so shared governance changes are consumed.
- Strategy deposit/withdraw limit paths read `hook` (`TrancheStrategy.sol:111-158`), so immutable stale governance can affect live user flows.
- Factory deployment reads local defaults in `_configureStrategy()` (`TrancheFactory.sol:97-101`), so stale defaults are consumed by future tranches.

**Branch-formula matrix**:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| Authorizer handoff pending only | Old governance remains live | pending role set, live role unchanged | Shared and immutable governance may still match. |
| Authorizer handoff finalized | New governance live, old revoked | account != previous | Controller/Hook move; existing tranche immutable `GOVERNANCE` unchanged. |
| `setHook` by new shared governor | `msg.sender == GOVERNANCE` fails unless same address | new != immutable old | New governor cannot rotate tranche hook. |
| `setHook` by old immutable governor | equality passes | old revoked from Authorizer | Old key can still rotate hook. |

**Intent evidence/gap**: README intent supports shared Authorizer authority. Tests prove current `setHook` equality behavior but do not prove it is intended after Authorizer migration. Missing intent proof for split authority keeps this reportable.

### Candidate: locked cooldown lifecycle (`DEPTH-STATE-3`)

**Invariant challenged**: A user cannot withdraw more than matured cooled shares, and cooldown state must reflect burned shares.

**Write paths**: `startCooldown()` overwrites `cooldowns[msg.sender]`; `cancelCooldown()` deletes; `_postWithdrawHook()` deletes/subtracts after burns.

**Read-site expectations**:

- `availableWithdrawLimit(owner)` reads cooldown bucket and timestamps to cap withdrawals.
- `_preTransferHook(from, to, amount)` reads cooldown bucket to prevent transfer of active cooled shares.
- Event consumers read `CooldownStarted` and `CooldownCancelled`, but no read-site event exists for burn consumption; evidence gap is off-chain only.

**Branch-formula matrix**:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| `_shares == 0` in start | revert | 0 | No empty bucket. |
| `_shares == balance` | record full balance | exact balance | All shares protected from transfer. |
| `block.timestamp < cooldownEnd` | available withdraw 0 | end-1 | Cannot withdraw early. |
| `block.timestamp == cooldownEnd` | convert cooled shares | exact end | Withdrawal allowed. |
| `block.timestamp == windowEnd` | convert cooled shares | exact end of window | Withdrawal still allowed because guard is `> windowEnd`. |
| `block.timestamp > windowEnd` | available withdraw 0 | windowEnd+1 | Stale bucket cannot redeem. |
| `_shares burned >= cooldown.shares` | delete bucket | exact equal and greater | No stale capacity remains. |
| `_shares burned < cooldown.shares` | subtract | 1 less than bucket | Remaining cooled shares stay locked. |

**Intent evidence/gap**: README, x-ray invariants, and cooldown tests prove on-chain lifecycle intent. Event-only consumption gap remains because no event is emitted at `_postWithdrawHook()`.

### Candidate: hook bucket keying and direct-call bucket pollution

**Invariant challenged**: A caller can only fill its own bucket, never another tranche or the main vault.

**Write paths**: `post_deposit()` and `post_withdraw()` call `_consume(depositRateLimit[msg.sender], assets)` / `_consume(withdrawRateLimit[msg.sender], assets)` at `Hook.sol:227-259`; `_consume()` resets expired windows and writes `used = next` at `Hook.sol:277-285`.

**Read-site expectations**:

- `depositCap(tranche)` reads `depositRateLimit[tranche]` and `depositRateLimit[VAULT]` through `_vaultDepositLimit()` (`Hook.sol:176-180`, `Hook.sol:298-302`).
- `withdrawCap(tranche)` reads `withdrawRateLimit[tranche]` and controller deliverability (`Hook.sol:183-190`).
- Direct attacker calls consume `depositRateLimit[attacker]` or `withdrawRateLimit[attacker]`, not a tranche or vault bucket.

**Branch-formula matrix**:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| window expired | reset `windowStart`, `used=0` | timestamp = start+window | New window headroom restored. |
| `next <= rateLimit` | write `used=next` | next=rateLimit | Exact cap allowed. |
| `next > rateLimit` | revert | rateLimit+1 | No bucket overrun. |
| direct caller not tranche/vault | key is caller address | attacker calls directly | Only attacker bucket changes; no protocol DoS unless management configured attacker's own bucket as meaningful. |

**Intent evidence/gap**: Hook comments and design context explicitly define bucket keying by `msg.sender`; direct source confirms no caller can select another bucket. No live direct-call bucket pollution finding.

### Candidate: reserve ERC4626 and flag lifecycle (`DEPTH-STATE-4`)

**Invariant challenged**: Reserve draw should bypass main-vault deposit limits only during controller reserve support and must not leave bypass state set.

**Write paths**: `_drawReserveToMain()` writes `reserveDepositInProgress = true`, calls `VAULT.deposit`, then writes false only when `received > 0`.

**Read-site expectations**:

- Hook `available_deposit_limit` reads the flag and receiver to return max only for controller reserve deposit (`Hook.sol:196-200`).
- Hook `post_deposit` also requires `msg.sender == VAULT`, sender/receiver controller, and flag true to skip consumption (`Hook.sol:235-244`).

**Branch-formula matrix**:

| Condition | Formula/effect | Boundary inputs | Expected postcondition |
|---|---|---|---|
| reserve vault unset | `reserveAssets()=0` | address(0) | Loss path skips draw. |
| `fromReserve=0` | no draw | reserve=0 or loss=0 | No flag write. |
| `received=0` | no main vault deposit | maxRedeem=0 or redeem returns zero | No flag write. |
| `received>0`, deposit succeeds | flag true for call then false | normal reserve support | Flag cleared. |
| `received>0`, deposit reverts | whole tx reverts | hook/vault failure | No sticky true state persists. |

**Intent evidence/gap**: X-ray X-5 documents the bypass invariant. External ERC4626 redeemability and rounding remain assumptions; event unit ambiguity remains reportable as `INV-009`.

## Chain Summary

| Finding ID | Location | Root Cause (1-line) | Verdict | Severity | Precondition Type | Postcondition Type |
|------------|----------|--------------------|---------|----------|-------------------|-------------------|
| DEPTH-STATE-1 / INV-007 | `TrancheController.sol:447-457`, `497-518`; `Hook.sol:298-302` | `pendingExcess` assigned by settle is omitted from strategy NAV and cap current-assets until report | CONFIRMED | Medium | Keeper calls settle without immediate report; deposits remain open | Existing holders diluted; cap admits extra deposits |
| INV-008 | `TrancheStrategy.sol:97-106`; `TrancheController.sol:482-563` | External vault profit is not assigned to tranche accounting until settle | CONFIRMED | Medium | Vault profit observable before settlement | Late depositor captures pre-earned profit |
| DEPTH-STATE-2 / INV-001 | `TrancheStrategy.sol:46-80`; `Authorizer.sol:93-127` | Tranche hook authority uses immutable governance instead of shared Authorizer role | CONFIRMED | High | Shared governance handoff completed | Old governor can rotate live tranche hooks |
| INV-003 | `TrancheFactory.sol:23-101`; `Authorizer.sol:52-72` | Factory deployment defaults are local state, not Authorizer-sourced | CONFIRMED | Medium | Operational role/default migration | New deployments inherit stale config |
| INV-010 | `TrancheFactory.sol:97-101`; Yearn-local strategy admin surface | Emergency admin set once and mutable in Yearn-local management domain | CONFIRMED | Medium | Strategy manager accepts management | Shared emergency response can be severed |
| DEPTH-STATE-3 / INV-005 | `LockedTrancheStrategy.sol:156-176`, `196-210` | Cooldown consumption mutates bucket without lifecycle event | CONFIRMED | Medium | User withdraws/redeems cooled shares | Event-only cooldown reconstruction is lossy |
| INV-006 | `Hook.sol:183-190`; Yearn withdraw semantics | Tranche cap uses redeem-oriented deliverability while inherited withdraw may use zero max loss | CONFIRMED | Medium | Yearn loss semantics on standard withdraw | Integrators see overstated maxWithdraw |
| DEPTH-STATE-4 / INV-009 | `TrancheController.sol:280-288`, `338-345` | Reserve sweep transfers shares but event amount is generic | CONFIRMED | Medium | Reserve share price not 1:1 | Off-chain reserve movement misread |
| INV-004 | `TrancheController.sol:413-437`, `482-563` | Withdrawals can occur before loss waterfall settlement updates claims | CONFIRMED | Medium | Loss known before keeper settlement | Fast redeemers avoid junior loss allocation |
| INV-011 | `Hook.sol:196-208`, `227-244` | Direct main-vault receiver=controller bypasses open/allowed gate | CONFIRMED | Low | Caller donates into main vault for controller | Forced accounting injection / policy bypass |
| INV-012 | `TrancheController.sol:255-263`, `497-515` | Profit-path unfreeze omits matching event emitted by manual unfreeze | CONFIRMED | Low | Frozen tranche later settles profitably | Event-only frozen state stale |
| Hook bucket direct-call check | `Hook.sol:222-259`, `277-285` | Buckets keyed by `msg.sender`, not user-supplied target | REFUTED as live vuln | Informational | Attacker calls hook directly | Only attacker's own bucket consumed |

## Coverage Gaps and Refuted Updates

- Coverage gap: mandatory graph artifacts were unavailable, so caller/callee/write evidence was reconstructed from source and grep. This weakens confidence on exhaustive call graph coverage but not on the traced core functions.
- Coverage gap: `semantic_invariants.md` was absent; `state_variables.md`, `x-ray/invariants.md`, README, tests, and source were used instead.
- Coverage gap: no Forge test execution in this sub-agent because scope requires writing only the assigned output file and tests may write cache/build artifacts.
- Refuted update: direct calls to `Hook.post_deposit` / `post_withdraw` do not let an attacker consume another tranche or main-vault bucket because `_consume` is keyed by `msg.sender`.
- Refuted update: reserve `reserveDepositInProgress` sticky-state corruption was not found; a revert during `VAULT.deposit` reverts the flag write, and successful path clears it.
- Contested/unresolved: Yearn-local inherited `withdraw` max-loss behavior and strategy admin mutation were not fully re-derived from vendored library internals in this state-trace pass; relied on inventory and local tests/references.

## Investigation Coverage

Coverage: 12/12 finding cards addressed.

- `INV-001`: confirmed and combined in `DEPTH-STATE-2`.
- `INV-002`: confirmed operational state ordering; no deeper accounting mutation beyond batch revert was found.
- `INV-003`: confirmed and combined in `DEPTH-STATE-2`.
- `INV-004`: confirmed stale loss-settlement state window; consistent with design implication that reserve is not redemption liquidity.
- `INV-005`: confirmed on event/state reconstruction, on-chain double-withdraw refuted.
- `INV-006`: confirmed as integration/read-site mismatch from maxWithdraw expectations; not expanded without vendored Yearn trace.
- `INV-007`: confirmed and refined in `DEPTH-STATE-1`.
- `INV-008`: confirmed as related pre-settle stale NAV window.
- `INV-009`: confirmed event unit issue; sticky reserve flag refuted.
- `INV-010`: confirmed as authority-state split.
- `INV-011`: confirmed as forced-donation/policy bypass; no direct profit path found.
- `INV-012`: confirmed event omission on profit-path unfreeze.

DONE: 0 new findings, 4 combinations, 3 coverage gaps, 2 REFUTED updates
