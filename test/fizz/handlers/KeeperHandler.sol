// SPDX-License-Identifier: MIT
pragma solidity >=0.8.18;

import "../Base.sol";
import {Properties} from "../Properties.sol";

/// @notice Handles the keeper's settlement-and-report cadence.
abstract contract KeeperHandler is Properties {
    function keeper_settleAndReport_clamped() public {
        keeper_settleAndReport();
    }

    function keeper_settleAndReport() public {
        legacyHandler.settle();
        legacyHandler.reportTranches();
    }
}
