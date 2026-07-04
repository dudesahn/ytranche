// SPDX-License-Identifier: MIT
pragma solidity >=0.8.18;

import "../Base.sol";
import {Properties} from "../Properties.sol";

/// @notice Handles bounded hook configuration changes.
abstract contract HookHandler is Properties {
    function hook_secondary(uint8 selector, uint256 arg0, address arg1) public {
        selector = uint8(selector % 6);
        if (selector == 0) _hook_setAllowed(arg1, arg0 > 0);
        else if (selector == 1) _hook_setDepositLimit(arg1, arg0);
        else if (selector == 2) _hook_setDepositRateLimit(arg1, uint128(arg0));
        else if (selector == 3) _hook_setOpen(arg0 > 0);
        else if (selector == 4) _hook_setRateLimitWindow(arg0);
        else _hook_setWithdrawRateLimit(arg1, uint128(arg0));
    }

    function _hook_setAllowed(address alloweeSeed, bool isAllowed) internal {
        vm.prank(management);
        hook.setAllowed(toActor(alloweeSeed), isAllowed);
    }

    function _hook_setDepositLimit(address targetSeed, uint256 newLimit) internal {
        vm.prank(management);
        hook.setDepositLimit(toLimitTarget(targetSeed), clampBetween(newLimit, 1e18, 1_000_000e18));
    }

    function _hook_setDepositRateLimit(address targetSeed, uint128 newRateLimit) internal {
        vm.prank(management);
        hook.setDepositRateLimit(toLimitTarget(targetSeed), uint128(clampBetween(uint256(newRateLimit), 1e18, 1_000_000e18)));
    }

    function _hook_setOpen(bool open) internal {
        vm.prank(management);
        hook.setOpen(open);
    }

    function _hook_setRateLimitWindow(uint256 newRateLimitWindow) internal {
        vm.prank(management);
        hook.setRateLimitWindow(clampBetween(newRateLimitWindow, 1, 30 days));
    }

    function _hook_setWithdrawRateLimit(address targetSeed, uint128 newRateLimit) internal {
        vm.prank(management);
        hook.setWithdrawRateLimit(toLimitTarget(targetSeed), uint128(clampBetween(uint256(newRateLimit), 1e18, 1_000_000e18)));
    }
}
