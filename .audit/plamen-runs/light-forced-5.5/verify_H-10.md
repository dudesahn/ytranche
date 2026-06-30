# H-10 Verification

Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONFIRMED

### PoC Attempt
- PoC Required: NO
- PoC Class: structural
- Attempted: NO
- PoC Not Attempted Because: STRUCTURAL_NO_EXECUTABLE_HARM_ASSERTION
- Test File: N/A
- Command: N/A

### Execution Result
- Compiled: NO (attempts: 0)
- Result: NOT_EXECUTED
- Output: Structural event/replay issue. A local unit test could show storage mutation, but the queued harm is absence of a replayable lifecycle signal for off-chain observers, which is established by the event and hook code paths.

### Verification Notes
The claimed harm is that event-only observers cannot reconstruct locked cooldown-share lifecycle after withdrawals because cooldown consumption is silent.

`startCooldown()` writes `cooldowns[msg.sender]` and emits `CooldownStarted` with shares and window data at `src/LockedTrancheStrategy.sol:156-170`. `cancelCooldown()` deletes the bucket and emits `CooldownCancelled` at `src/LockedTrancheStrategy.sol:173-176`. The withdrawal hook at `src/LockedTrancheStrategy.sol:196-210` then mutates the same bucket after `super._postWithdrawHook(...)`: if burned `_shares` cover the bucket it deletes `cooldowns[_owner]`; otherwise it subtracts `uint128(_shares)`. That branch emits no event.

The inherited tranche hook at `src/TrancheStrategy.sol:118-124` only calls `hook.post_withdraw(...)`; it does not emit a locked-cooldown consumption event either. The primary artifact `RE-2` describes the same lifecycle gap: start/cancel are observable, while partial or full cooldown consumption after a burn is not distinguishable from logs alone.

Result: the code supports the finding. Storage reads can recover current state, but historical event replay loses whether and how many cooldown shares were consumed.

**Preferred Tag**: [CODE-TRACE]
