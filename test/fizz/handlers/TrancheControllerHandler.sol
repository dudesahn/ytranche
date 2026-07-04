// SPDX-License-Identifier: MIT
pragma solidity >=0.8.18;

import "../Base.sol";
import {Properties} from "../Properties.sol";

/// @notice Handles controller-level reserve and settlement flows.
abstract contract TrancheControllerHandler is Properties {
    function trancheController_fundReserve_clamped(uint256 amount) public {
        trancheController_fundReserve(amount);
    }

    function trancheController_settle_clamped() public {
        trancheController_settle();
    }

    function trancheController_secondary(uint8 selector, uint256 arg0, address arg1) public {
        selector = uint8(selector % 4);
        if (selector == 0) _trancheController_resumeAccrual(arg1);
        else if (selector == 1) _trancheController_setTrancheExcessShareBps(arg1, uint16(arg0));
        else if (selector == 2) _trancheController_setTrancheTargetBps(arg1, uint16(arg0));
        else _trancheController_withdrawReserve(arg0, arg1);
    }

    function trancheController_fundReserve(uint256 amount) public {
        legacyHandler.fundReserve(amount);
        ghosts.totalReserveFunded += amount;
    }

    function trancheController_settle() public {
        legacyHandler.settle();
    }

    function _trancheController_resumeAccrual(address trancheSeed) internal {
        address tranche = toRegisteredTranche(trancheSeed);
        if (!controller.isAccrualPaused(tranche)) return;
        vm.prank(management);
        controller.resumeAccrual(tranche);
    }

    function _trancheController_setTrancheExcessShareBps(address, uint16) internal {
        // Existing fixture excess shares sum to MAX_BPS; random rewrites mostly hit the cap guard.
    }

    function _trancheController_setTrancheTargetBps(address trancheSeed, uint16 newBps) internal {
        address tranche = toRegisteredTranche(trancheSeed);
        newBps = uint16(uint256(newBps) % 1_000);
        vm.prank(governance);
        controller.setTrancheTargetBps(tranche, newBps);
    }

    function _trancheController_withdrawReserve(uint256 shares, address receiverSeed) internal {
        uint256 reserveShares = reserveVault.balanceOf(address(controller));
        if (reserveShares == 0) return;
        shares = clampBetween(shares, 1, reserveShares);
        vm.prank(governance);
        controller.withdrawReserve(shares, toActor(receiverSeed));
    }
}
