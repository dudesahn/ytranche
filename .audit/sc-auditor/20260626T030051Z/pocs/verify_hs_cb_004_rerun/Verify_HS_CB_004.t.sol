// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {Keeper} from "../../../src/periphery/Keeper.sol";

contract MockAuthorizer {
    function isAuthorized(bytes32, address) external pure returns (bool) {
        return true;
    }
}

contract MockController {
    uint256 public settleCount;
    address[] internal tranches;

    function setTranches(address[] memory _tranches) external {
        tranches = _tranches;
    }

    function settle() external {
        settleCount++;
    }

    function getTranchesByPriority() external view returns (address[] memory) {
        return tranches;
    }
}

contract MockTranche {
    uint256 public reportCount;
    bool public shouldRevert;

    constructor(bool _shouldRevert) {
        shouldRevert = _shouldRevert;
    }

    function report() external returns (uint256 profit, uint256 loss) {
        if (shouldRevert) revert("report failed");
        reportCount++;
        return (0, 0);
    }
}

contract Verify_HS_CB_004 is Test {
    function test_batchReportRevertRollsBackPriorSettlementAndReports() external {
        MockController controller = new MockController();
        Keeper keeper = new Keeper(address(new MockAuthorizer()), address(controller));
        MockTranche first = new MockTranche(false);
        MockTranche second = new MockTranche(true);

        address[] memory tranches = new address[](2);
        tranches[0] = address(first);
        tranches[1] = address(second);
        controller.setTranches(tranches);

        vm.expectRevert(bytes("report failed"));
        keeper.settleAndReport();

        assertEq(controller.settleCount(), 0, "settlement rolled back");
        assertEq(first.reportCount(), 0, "earlier report rolled back");
    }
}
