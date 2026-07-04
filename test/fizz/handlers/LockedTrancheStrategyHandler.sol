// SPDX-License-Identifier: MIT
pragma solidity >=0.8.18;

import "../Base.sol";
import {Properties} from "../Properties.sol";

/// @notice Handles locked tranche interactions through the repo's revert-safe invariant handler.
abstract contract LockedTrancheStrategyHandler is Properties {
    function lockedTrancheStrategy_cancelCooldown_clamped() public {
        lockedTrancheStrategy_cancelCooldown();
    }

    function lockedTrancheStrategy_deposit_clamped(uint256 assets, address receiver) public {
        lockedTrancheStrategy_deposit(assets, receiver);
    }

    function lockedTrancheStrategy_mint_clamped(uint256 shares, address receiver) public {
        lockedTrancheStrategy_mint(shares, receiver);
    }

    function lockedTrancheStrategy_redeem_clamped(uint256 shares, address receiver, address owner, uint256) public {
        lockedTrancheStrategy_redeem(shares, receiver, owner);
    }

    function lockedTrancheStrategy_redeem_clamped(uint256 shares, address receiver, address owner) public {
        lockedTrancheStrategy_redeem(shares, receiver, owner);
    }

    function lockedTrancheStrategy_startCooldown_clamped(uint256 shares) public {
        lockedTrancheStrategy_startCooldown(shares);
    }

    function lockedTrancheStrategy_transfer_clamped(address to, uint256 amount) public {
        lockedTrancheStrategy_transfer(to, amount);
    }

    function lockedTrancheStrategy_transferFrom_clamped(address from, address to, uint256 amount) public {
        lockedTrancheStrategy_transferFrom(from, to, amount);
    }

    function lockedTrancheStrategy_withdraw_clamped(uint256 assets, address receiver, address owner, uint256) public {
        lockedTrancheStrategy_withdraw(assets, receiver, owner);
    }

    function lockedTrancheStrategy_withdraw_clamped(uint256 assets, address receiver, address owner) public {
        lockedTrancheStrategy_withdraw(assets, receiver, owner);
    }

    function lockedTrancheStrategy_secondary(uint8 selector, uint256) public {
        selector = uint8(selector % 7);
        if (selector == 0) _lockedTrancheStrategy_report();
        else if (selector == 1) _lockedTrancheStrategy_setCooldownDuration(0);
        else if (selector == 2) _lockedTrancheStrategy_setDoHealthCheck(true);
        else if (selector == 3) _lockedTrancheStrategy_setLossLimitRatio(0);
        else if (selector == 4) _lockedTrancheStrategy_setOpen(true);
        else if (selector == 5) _lockedTrancheStrategy_setProfitLimitRatio(0);
        else _lockedTrancheStrategy_setWithdrawalWindow(0);
    }

    function lockedTrancheStrategy_cancelCooldown() public {
        uint256 seed = uint256(uint160(actor));
        legacyHandler.cancelCooldownB(seed);
        legacyHandler.cancelCooldownE(seed);
    }

    function lockedTrancheStrategy_deposit(uint256 assets, address receiver) public {
        if (uint256(uint160(receiver)) % 2 == 0) {
            legacyHandler.depositB(uint256(uint160(receiver)), assets);
        } else {
            legacyHandler.depositE(uint256(uint160(receiver)), assets);
        }
        ghosts.totalDeposited += assets;
    }

    function lockedTrancheStrategy_mint(uint256 shares, address receiver) public {
        lockedTrancheStrategy_deposit(shares, receiver);
    }

    function lockedTrancheStrategy_redeem(uint256 shares, address, address owner, uint256) public {
        lockedTrancheStrategy_redeem(shares, address(0), owner);
    }

    function lockedTrancheStrategy_redeem(uint256 shares, address, address owner) public {
        if (uint256(uint160(owner)) % 2 == 0) {
            legacyHandler.redeemIfMatureB(uint256(uint160(owner)), shares);
        } else {
            legacyHandler.redeemIfMatureE(uint256(uint160(owner)), shares);
        }
        ghosts.totalRedeemed += shares;
    }

    function lockedTrancheStrategy_startCooldown(uint256 shares) public {
        uint256 seed = uint256(uint160(actor));
        legacyHandler.startCooldownB(seed, shares);
        legacyHandler.startCooldownE(seed, shares);
    }

    function lockedTrancheStrategy_transfer(address to, uint256 amount) public {
        uint256 seed = uint256(uint160(actor));
        legacyHandler.transferAttemptB(seed, uint256(uint160(to)), amount);
        legacyHandler.transferAttemptE(seed, uint256(uint160(to)), amount);
    }

    function lockedTrancheStrategy_transferFrom(address from, address to, uint256 amount) public {
        legacyHandler.transferAttemptB(uint256(uint160(from)), uint256(uint160(to)), amount);
        legacyHandler.transferAttemptE(uint256(uint160(from)), uint256(uint160(to)), amount);
    }

    function lockedTrancheStrategy_withdraw(uint256 assets, address, address owner, uint256) public {
        lockedTrancheStrategy_withdraw(assets, address(0), owner);
    }

    function lockedTrancheStrategy_withdraw(uint256 assets, address, address owner) public {
        lockedTrancheStrategy_redeem(assets, address(0), owner);
    }

    function _lockedTrancheStrategy_report() internal {
        legacyHandler.reportTranches();
    }

    function _lockedTrancheStrategy_setCooldownDuration(uint256) internal {
        // Kept stable: random cooldown window changes mostly erase meaningful withdrawal-window coverage.
    }

    function _lockedTrancheStrategy_setDoHealthCheck(bool) internal {
        // Strategy management is intentionally held by legacyHandler.
    }

    function _lockedTrancheStrategy_setLossLimitRatio(uint256) internal {
        // Kept stable so reports focus on tranche accounting rather than config bounds.
    }

    function _lockedTrancheStrategy_setOpen(bool) internal {
        // The fixture starts tranches open; HookHandler covers gating pressure.
    }

    function _lockedTrancheStrategy_setProfitLimitRatio(uint256) internal {
        // Kept stable so reports remain useful during settlement fuzzing.
    }

    function _lockedTrancheStrategy_setWithdrawalWindow(uint256) internal {
        // Kept stable for the same reason as cooldownDuration.
    }
}
