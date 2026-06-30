// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";

import {Authorizer} from "../../../src/periphery/Authorizer.sol";
import {TrancheController} from "../../../src/TrancheController.sol";

contract MockAsset {
    mapping(address => mapping(address => uint256)) public allowance;

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }
}

contract MockVault {
    mapping(address => uint256) public balanceOf;

    function setBalance(address account, uint256 shares) external {
        balanceOf[account] = shares;
    }

    function convertToAssets(uint256 shares) external pure returns (uint256) {
        return shares;
    }
}

contract RepeatedSettlementVerifyTest is Test {
    function test_verifyRepeatedSettlementReallocatesResidual() external {
        Authorizer authorizer = new Authorizer(address(this), address(this));
        MockAsset asset = new MockAsset();
        MockVault vault = new MockVault();
        TrancheController controller = new TrancheController(address(asset), address(vault), address(authorizer));

        address tranche = address(0xBEEF);
        controller.registerTranche(tranche, 0, 5_000);
        vault.setBalance(address(controller), 100);

        controller.settle();
        assertEq(controller.pendingExcess(tranche), 50);
        assertEq(controller.totalClaims(), 50);

        vm.prank(tranche);
        controller.realizeExcess();
        assertEq(controller.pendingExcess(tranche), 0);
        assertEq(controller.totalClaims(), 50);

        controller.settle();
        assertEq(controller.pendingExcess(tranche), 25);
        assertEq(controller.totalClaims(), 75);
        assertEq(controller.vaultAssets(), 100);
    }

    function test_verifyUnauthorizedSettlementBlocked() external {
        Authorizer authorizer = new Authorizer(address(this), address(this));
        MockAsset asset = new MockAsset();
        MockVault vault = new MockVault();
        TrancheController controller = new TrancheController(address(asset), address(vault), address(authorizer));

        vm.prank(address(0xA11CE));
        vm.expectRevert(bytes("!authorized"));
        controller.settle();
    }
}
