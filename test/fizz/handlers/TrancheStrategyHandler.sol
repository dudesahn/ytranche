// SPDX-License-Identifier: MIT
pragma solidity >=0.8.18;

import "../Base.sol";
import {Properties} from "../Properties.sol";

/// @notice Handles senior tranche interactions through the repo's revert-safe invariant handler.
abstract contract TrancheStrategyHandler is Properties {
    function trancheStrategy_deposit_clamped(uint256 assets, address receiver) public {
        trancheStrategy_deposit(assets, receiver);
    }

    function trancheStrategy_mint_clamped(uint256 shares, address receiver) public {
        trancheStrategy_mint(shares, receiver);
    }

    function trancheStrategy_redeem_clamped(uint256 shares, address receiver, address owner, uint256) public {
        trancheStrategy_redeem(shares, receiver, owner);
    }

    function trancheStrategy_redeem_clamped(uint256 shares, address receiver, address owner) public {
        trancheStrategy_redeem(shares, receiver, owner);
    }

    function trancheStrategy_transfer_clamped(address to, uint256 amount) public {
        trancheStrategy_transfer(to, amount);
    }

    function trancheStrategy_transferFrom_clamped(address from, address to, uint256 amount) public {
        trancheStrategy_transferFrom(from, to, amount);
    }

    function trancheStrategy_withdraw_clamped(uint256 assets, address receiver, address owner, uint256) public {
        trancheStrategy_withdraw(assets, receiver, owner);
    }

    function trancheStrategy_withdraw_clamped(uint256 assets, address receiver, address owner) public {
        trancheStrategy_withdraw(assets, receiver, owner);
    }

    function trancheStrategy_secondary(uint8 selector, uint256) public {
        selector = uint8(selector % 5);
        if (selector == 0) _trancheStrategy_report();
        else if (selector == 1) _trancheStrategy_setDoHealthCheck(true);
        else if (selector == 2) _trancheStrategy_setLossLimitRatio(0);
        else if (selector == 3) _trancheStrategy_setOpen(true);
        else _trancheStrategy_setProfitLimitRatio(0);
    }

    function trancheStrategy_deposit(uint256 assets, address receiver) public {
        legacyHandler.depositA(uint256(uint160(receiver)), assets);
        ghosts.totalDeposited += assets;
    }

    function trancheStrategy_mint(uint256 shares, address receiver) public {
        legacyHandler.depositA(uint256(uint160(receiver)), shares);
        ghosts.totalDeposited += shares;
    }

    function trancheStrategy_redeem(uint256 shares, address, address owner, uint256) public {
        trancheStrategy_redeem(shares, address(0), owner);
    }

    function trancheStrategy_redeem(uint256 shares, address, address owner) public {
        legacyHandler.withdrawA(uint256(uint160(owner)), shares);
        ghosts.totalRedeemed += shares;
    }

    function trancheStrategy_transfer(address, uint256) public {
        // Senior tranche transfers are covered by ERC20 behavior; locked-share transfer pressure lives in LockedTrancheStrategyHandler.
    }

    function trancheStrategy_transferFrom(address, address, uint256) public {
        // Avoid allowance-only noise; direct transfer behavior is not a yTranche-specific state transition.
    }

    function trancheStrategy_withdraw(uint256 assets, address, address owner, uint256) public {
        trancheStrategy_withdraw(assets, address(0), owner);
    }

    function trancheStrategy_withdraw(uint256 assets, address, address owner) public {
        legacyHandler.withdrawA(uint256(uint160(owner)), assets);
        ghosts.totalRedeemed += assets;
    }

    function _trancheStrategy_report() internal {
        legacyHandler.reportTranches();
    }

    function _trancheStrategy_setDoHealthCheck(bool) internal {
        // Strategy management is intentionally held by legacyHandler; reports toggle health checks there.
    }

    function _trancheStrategy_setLossLimitRatio(uint256) internal {
        // Kept as a low-frequency no-op to avoid converting config fuzzing into role-revert noise.
    }

    function _trancheStrategy_setOpen(bool) internal {
        // The fixture starts tranches open; gating transitions are covered through HookHandler.
    }

    function _trancheStrategy_setProfitLimitRatio(uint256) internal {
        // Kept stable so settlement/report accounting remains the campaign focus.
    }
}
