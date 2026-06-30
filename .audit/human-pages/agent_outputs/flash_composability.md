# Flash Loans And Composability

No finding requires flash-loan capital, price-oracle manipulation, or AMM sandwich mechanics. The protocol's main external dependency is a Yearn V3 vault, not a spot-price oracle.

Single-transaction composability matters only insofar as users can sequence normal calls around keeper timing. The validated loss-exit finding does not need a flash loan: it needs a lower-priority holder with shares, a matured cooldown for locked tranches, an external vault loss already reflected in the main vault, and no controller settlement yet. The validated profit-dilution finding likewise needs an ordinary deposit after settlement and before report.

Potential flash-adjacent checks:

- Deposit and immediate withdrawal through the same tranche is bounded by hook rate limits and Yearn deliverability.
- Direct main-vault deposits to the controller receiver remain a lead because `Hook.available_deposit_limit` gives the controller receiver special treatment; economic recoverability and exact Yearn hook behavior need deeper target-vault validation.
- No in-repo price feed can be manipulated atomically.

Conclusion: no standalone flash-loan finding.
