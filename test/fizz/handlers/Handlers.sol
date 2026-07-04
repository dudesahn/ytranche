// SPDX-License-Identifier: MIT
pragma solidity >=0.6.2 <0.9.0;

import "../Base.sol";
import {HookHandler} from "./HookHandler.sol";
import {LockedTrancheStrategyHandler} from "./LockedTrancheStrategyHandler.sol";
import {TrancheControllerHandler} from "./TrancheControllerHandler.sol";
import {TrancheStrategyHandler} from "./TrancheStrategyHandler.sol";
import {KeeperHandler} from "./KeeperHandler.sol";

/// @notice Inherits from all the handlers to expose all entry points in a single contract.
///         Manages environment changes (e.g. current actor, current token, mocks setup, etc.).
abstract contract Handlers is
    HookHandler,
    LockedTrancheStrategyHandler,
    TrancheControllerHandler,
    TrancheStrategyHandler,
    KeeperHandler
{
    function setCurrentActor(uint256 entropy) public {
        actor = actors[entropy % actors.length];
    }
}
