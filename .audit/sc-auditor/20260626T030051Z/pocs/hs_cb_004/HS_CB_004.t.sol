// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import "forge-std/Test.sol";
import {Keeper as PeripheryKeeper} from "../../../src/periphery/Keeper.sol";

contract OpenAuthorizer {
    function isAuthorized(bytes32, address) external pure returns (bool) {
        return true;
    }

    function hasRole(bytes32, address) external pure returns (bool) {
        return true;
    }

    function setRoleAdmin(bytes32, bytes32) external pure {}
}

contract MockController {
    bool public settled;
    uint256 public settleCount;
    address[] internal tranches;

    function setTranches(address[] memory _tranches) external {
        tranches = _tranches;
    }

    function settle() external {
        settled = true;
        settleCount += 1;
    }

    function getTranchesByPriority() external view returns (address[] memory) {
        return tranches;
    }
}

contract MockReportTranche {
    bool public shouldRevert;
    uint256 public reportCount;

    constructor(bool _shouldRevert) {
        shouldRevert = _shouldRevert;
    }

    function report() external returns (uint256 profit, uint256 loss) {
        if (shouldRevert) revert("report failed");
        reportCount += 1;
        return (0, 0);
    }
}

contract HS_CB_004_PoC is Test {
    OpenAuthorizer internal authorizer;
    MockController internal controller;
    MockReportTranche internal okTranche;
    MockReportTranche internal revertingTranche;
    PeripheryKeeper internal keeper;

    function setUp() public {
        authorizer = new OpenAuthorizer();
        controller = new MockController();
        okTranche = new MockReportTranche(false);
        revertingTranche = new MockReportTranche(true);

        address[] memory tranches = new address[](2);
        tranches[0] = address(okTranche);
        tranches[1] = address(revertingTranche);
        controller.setTranches(tranches);

        keeper = new PeripheryKeeper(address(authorizer), address(controller));
    }

    function test_exploit_HS_CB_004_batchReportRevertRollsBackSettle() public {
        vm.expectRevert(bytes("report failed"));
        keeper.settleAndReport();

        assertFalse(controller.settled(), "settle rolled back");
        assertEq(controller.settleCount(), 0, "settle count rolled back");
        assertEq(okTranche.reportCount(), 0, "earlier successful report rolled back");

        controller.settle();

        assertTrue(controller.settled(), "direct settle can still make progress");
        assertEq(controller.settleCount(), 1, "direct settle persisted");
    }
}
