[
  {
    target_function: "trancheStrategy_deposit_clamped / lockedTrancheStrategy_deposit_clamped",
    type: "max",
    value: "min(MAX_ACTION_AMOUNT, IStrategy(tranche).maxDeposit(receiver))",
    access: "actor; receiver mapped through toActor(receiver)",
    rationale: "The handlers currently mint/approve and clamp to 1_000_000e18, but Hook deposit caps/rate limits can be lowered by hook_secondary. Using the live maxDeposit preserves protocol gating while avoiding deposits that only exercise cap reverts."
  },
  {
    target_function: "trancheStrategy_mint_clamped / lockedTrancheStrategy_mint_clamped",
    type: "max",
    value: "min(MAX_ACTION_AMOUNT, IStrategy(tranche).maxMint(receiver))",
    access: "actor; receiver mapped through toActor(receiver)",
    rationale: "Mint uses _boundActionAmount on shares and then previewMint for assets. A live maxMint clamp keeps the call inside the strategy/Hook deposit surface after caps are changed, improving reachability without bypassing limits."
  },
  {
    target_function: "trancheStrategy_redeem_clamped(uint256,address,address,uint256) / lockedTrancheStrategy_redeem_clamped(uint256,address,address,uint256)",
    type: "exact",
    value: "10000",
    access: "actor-owned shares; receiver mapped through toActor(receiver)",
    rationale: "maxLoss == MAX_BPS is the Yearn loss-tolerant path. Random maxLoss modulo 10001 often selects stricter loss tolerances, so this exact value reaches redeem behavior when vault/controller accounting has any loss."
  },
  {
    target_function: "trancheStrategy_withdraw_clamped(uint256,address,address,uint256) / lockedTrancheStrategy_withdraw_clamped(uint256,address,address,uint256)",
    type: "exact",
    value: "10000",
    access: "actor-owned shares; receiver mapped through toActor(receiver)",
    rationale: "maxLoss == MAX_BPS avoids loss-tolerance reverts in the 4-argument Yearn withdraw path and lets the existing maxWithdraw clamp drive the reachable amount."
  },
  {
    target_function: "lockedTrancheStrategy_transfer_clamped / lockedTrancheStrategy_transferFrom_clamped",
    type: "max",
    value: "cooldownDuration == 0 || block.timestamp > windowEnd ? balanceOf(from) : balanceOf(from) - cooldown.shares",
    access: "actor for transfer; approved actor for transferFrom",
    rationale: "LockedTrancheStrategy blocks transfer of shares that are still in an active cooldown. The current balance clamp can select cooled shares and revert; clamping to transferable non-cooldown shares reaches the ERC20 transfer path while preserving cooldown semantics."
  },
  {
    target_function: "hook_secondary(selector=1 -> Hook.setDepositLimit)",
    type: "exact",
    value: "type(uint256).max",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "This is the setup default used to keep Fizz flows open. Re-seeding it after Hook mutations restores deposit reachability for tranche and main-vault targets."
  },
  {
    target_function: "hook_secondary(selector=1 -> Hook.setDepositLimit)",
    type: "exact",
    value: "1_000_000e18",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "Matches MAX_ACTION_AMOUNT, so all handler-sized deposits remain possible while still exercising a finite aggregate cap instead of the unlimited setup value."
  },
  {
    target_function: "hook_secondary(selector=2 -> Hook.setDepositRateLimit)",
    type: "exact",
    value: "type(uint128).max",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "This is the setup default. Because post_deposit consumes the bucket and a zero/small rate limit blocks deposits, this exact value recovers broad deposit reachability."
  },
  {
    target_function: "hook_secondary(selector=2 -> Hook.setDepositRateLimit)",
    type: "exact",
    value: "1_000_000e18",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "Allows any single handler deposit/mint amount within MAX_ACTION_AMOUNT to pass the rolling bucket, while keeping the rate limit finite and semantically active."
  },
  {
    target_function: "hook_secondary(selector=5 -> Hook.setWithdrawRateLimit)",
    type: "exact",
    value: "type(uint128).max",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "This is the setup default for withdraw caps. Restoring it helps withdraw/redeem reach controller and TokenizedStrategy logic instead of stopping at Hook bucket exhaustion."
  },
  {
    target_function: "hook_secondary(selector=5 -> Hook.setWithdrawRateLimit)",
    type: "exact",
    value: "1_000_000e18",
    access: "management; target mapped through toLimitTarget(arg1)",
    rationale: "Matches the action-size ceiling and keeps full-sized handler withdraws reachable under a finite per-window cap."
  },
  {
    target_function: "hook_secondary(selector=4 -> Hook.setRateLimitWindow)",
    type: "exact",
    value: "3600",
    access: "management",
    rationale: "One hour is the Hook constructor default and the unit used in focused Hook tests. It gives bucket-reset behavior without turning the window into near-zero churn or long-lived blockage."
  },
  {
    target_function: "hook_secondary(selector=4 -> Hook.setRateLimitWindow)",
    type: "max",
    value: "30 days",
    access: "management",
    rationale: "The existing handler already clamps to 30 days. Keeping this as the max avoids the zero-window revert and covers the intended long-window boundary."
  },
  {
    target_function: "trancheStrategy_secondary(selector=4 -> setProfitLimitRatio) / lockedTrancheStrategy_secondary(selector=5 -> setProfitLimitRatio)",
    type: "max",
    value: "65535",
    access: "strategy management",
    rationale: "BaseHealthCheck requires profitLimitRatio > 0 and <= type(uint16).max. The current unbounded arg0 mostly reverts; clamping to 65535 preserves all valid values and reaches the setter."
  },
  {
    target_function: "trancheStrategy_secondary(selector=4 -> setProfitLimitRatio) / lockedTrancheStrategy_secondary(selector=5 -> setProfitLimitRatio)",
    type: "exact",
    value: "10000",
    access: "strategy management",
    rationale: "10000 is the BaseHealthCheck default 100% profit limit and a useful normal operating value distinct from the widened Fizz setup value."
  },
  {
    target_function: "trancheStrategy_secondary(selector=2 -> setLossLimitRatio) / lockedTrancheStrategy_secondary(selector=3 -> setLossLimitRatio)",
    type: "max",
    value: "9999",
    access: "strategy management",
    rationale: "BaseHealthCheck requires lossLimitRatio < MAX_BPS. The current modulo already enforces this; recording 9999 as the max keeps the intended no-revert boundary explicit."
  },
  {
    target_function: "lockedTrancheStrategy_secondary(selector=1 -> setCooldownDuration)",
    type: "exact",
    value: "1209600",
    access: "locked-strategy management",
    rationale: "Fourteen days is the deployment default for B/E tranches. It keeps cooldown behavior active and aligns with setup-state reachability."
  },
  {
    target_function: "lockedTrancheStrategy_secondary(selector=1 -> setCooldownDuration)",
    type: "exact",
    value: "0",
    access: "locked-strategy management",
    rationale: "Zero is an intentional protocol mode that disables cooldown gating and makes the locked tranche behave like the base tranche for withdrawals/transfers."
  },
  {
    target_function: "lockedTrancheStrategy_secondary(selector=1 -> setCooldownDuration)",
    type: "max",
    value: "2592000",
    access: "locked-strategy management",
    rationale: "Thirty days is MAX_COOLDOWN_DURATION. The existing modulo targets this bound; keeping it explicit avoids cooldown-too-long reverts."
  },
  {
    target_function: "lockedTrancheStrategy_secondary(selector=6 -> setWithdrawalWindow)",
    type: "exact",
    value: "604800",
    access: "locked-strategy management",
    rationale: "Seven days is the deployment default withdrawal window and gives the cooldown helper a realistic window for redeem/withdraw reachability."
  },
  {
    target_function: "lockedTrancheStrategy_secondary(selector=6 -> setWithdrawalWindow)",
    type: "max",
    value: "2592000",
    access: "locked-strategy management",
    rationale: "Thirty days is the handler's current upper clamp. It keeps the window in a broad valid range while preserving the protocol's minimum-window check."
  },
  {
    target_function: "trancheController_secondary(selector=1 -> setTrancheExcessShareBps)",
    type: "max",
    value: "MAX_BPS - sum(excessShareBps of all registered tranches except selected tranche)",
    access: "governance; tranche mapped through toRegisteredTranche(arg1)",
    rationale: "The three default tranches start with total excess share equal to MAX_BPS, so arbitrary newBps values frequently revert. A dynamic max preserves the global <=10000 invariant while reaching valid reconfiguration states."
  },
  {
    target_function: "trancheController_secondary(selector=1 -> setTrancheExcessShareBps)",
    type: "exact",
    value: "0",
    access: "governance; tranche mapped through toRegisteredTranche(arg1)",
    rationale: "Zero always satisfies the aggregate excess-share invariant for any registered tranche and creates headroom for later excess-share mutations."
  },
  {
    target_function: "trancheController_secondary(selector=2 -> setTrancheTargetBps)",
    type: "max",
    value: "9999",
    access: "governance; tranche mapped through toRegisteredTranche(arg1)",
    rationale: "Controller requires targetBps < MAX_BPS. The existing modulo already enforces this; the max captures the valid boundary."
  },
  {
    target_function: "trancheController_secondary(selector=2 -> setTrancheTargetBps)",
    type: "exact",
    value: "425",
    access: "governance; tranche mapped through toRegisteredTranche(arg1)",
    rationale: "425 bps is the default A/B annual target in setup, so it is a meaningful operating value for restoring normal accrual behavior after mutations."
  },
  {
    target_function: "trancheController_fundReserve_clamped",
    type: "exact",
    value: "10e18",
    access: "any actor; handler mints and approves assets before calling fundReserve",
    rationale: "10e18 is the dominant focused-test reserve size and gives settlement loss absorption enough material to exercise reserve drawdown without pushing the suite into huge-number accounting noise."
  },
  {
    target_function: "trancheController_fundReserve_clamped",
    type: "max",
    value: "1_000_000e18",
    access: "any actor; handler mints and approves assets before calling fundReserve",
    rationale: "Matches MAX_ACTION_AMOUNT and the existing amount clamp, keeping reserve funding aligned with deposit/mint action sizes."
  }
]
