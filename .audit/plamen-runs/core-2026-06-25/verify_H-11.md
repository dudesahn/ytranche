Severity: Medium
Evidence Tag: [CODE-TRACE]
Verdict: CONTESTED

## Claim
Factory performance fee recipient configuration is dead and new tranches default fees to the factory.

## Impact Premise
Freshly deployed tranches can route performance fees to the factory contract instead of the configured treasury until some later tranche-local management action corrects it.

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
- Output: This row is structural. The factory stores a performance-fee-recipient variable, but the deployment path never forwards it into strategy initialization or post-deployment configuration.

## Primary Artifact Trace
The queued artifact body for `AC-3, CC-08` identifies the same issue: factory state advertises a configurable `performanceFeeRecipient`, yet the newly deployed strategy inherits the deployer as fee recipient and `_configureStrategy()` never fixes it.

## Code Trace
1. `TrancheFactory` stores `performanceFeeRecipient` in state and allows management to update it through `setAddresses()` at [src/TrancheFactory.sol:26](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:26) through [src/TrancheFactory.sol:28](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:28) and [src/TrancheFactory.sol:89](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:89) through [src/TrancheFactory.sol:95](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:95).
2. New tranches are deployed by the factory itself via `new TrancheStrategy(...)` and `new LockedTrancheStrategy(...)`, so the factory is the deployer for the underlying Yearn strategy initialization at [src/TrancheFactory.sol:50](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:50) through [src/TrancheFactory.sol:87](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:87).
3. Yearn `BaseStrategy` initializes the strategy with `msg.sender` as management, keeper, and performance-fee recipient at [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:138](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:138) through [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:149](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/BaseStrategy.sol:149) and records that recipient in strategy storage at [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:453](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:453) through [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:470](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:470).
4. `_configureStrategy()` rewires only keeper, emergency admin, and pending management; it never calls `setPerformanceFeeRecipient(...)`, even though that setter exists and is management-gated at [src/TrancheFactory.sol:97](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:97) through [src/TrancheFactory.sol:100](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/src/TrancheFactory.sol:100) and [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1572](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1572) through [lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1579](/Users/dudesahn/Documents/GitHub/codex/review/ytranche/lib/tokenized-strategy-periphery/lib/yearn-vaults-v3/lib/tokenized-strategy/src/TokenizedStrategy.sol:1579).

## Assessment
The deployment path directly supports the queued finding: the factory's `performanceFeeRecipient` configuration is dead code for new tranche creation, and freshly deployed tranches inherit the factory as fee recipient until later local intervention. Without an executed fee-accrual PoC, the result remains `CONTESTED`.

**Preferred Tag**: [CODE-TRACE]
