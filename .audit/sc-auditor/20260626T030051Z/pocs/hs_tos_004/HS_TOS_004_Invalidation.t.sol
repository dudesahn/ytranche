// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {TrancheController} from "../../../src/TrancheController.sol";

contract MintableToken is ERC20 {
    constructor() ERC20("Mock Asset", "mASSET") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract ApprovedSpender {
    function pull(IERC20 token, address from, address to, uint256 amount) external {
        token.transferFrom(from, to, amount);
    }
}

contract HS_TOS_004_InvalidationTest is Test {
    address internal constant AUTHORIZER = address(0xA17A);
    address internal constant ATTACKER = address(0xA77A);

    function test_exploit_HS_TOS_004_unprivilegedCannotExerciseControllerVaultAllowance() external {
        MintableToken asset = new MintableToken();
        ApprovedSpender vault = new ApprovedSpender();
        TrancheController controller = new TrancheController(address(asset), address(vault), AUTHORIZER);

        asset.mint(address(controller), 1_000e18);

        assertEq(asset.allowance(address(controller), address(vault)), type(uint256).max);
        assertEq(asset.allowance(address(controller), ATTACKER), 0);

        vm.prank(ATTACKER);
        vm.expectRevert();
        asset.transferFrom(address(controller), ATTACKER, 1);

        assertEq(asset.balanceOf(ATTACKER), 0);
        assertEq(asset.balanceOf(address(controller)), 1_000e18);
    }

    function test_exploit_HS_TOS_004_onlyApprovedSpenderCanExerciseControllerVaultAllowance() external {
        MintableToken asset = new MintableToken();
        ApprovedSpender vault = new ApprovedSpender();
        TrancheController controller = new TrancheController(address(asset), address(vault), AUTHORIZER);

        asset.mint(address(controller), 1_000e18);

        vault.pull(asset, address(controller), ATTACKER, 1_000e18);

        assertEq(asset.balanceOf(ATTACKER), 1_000e18);
        assertEq(asset.balanceOf(address(controller)), 0);
    }

    function test_exploit_HS_TOS_004_unregisteredCallerCannotPullStrategyAllowanceThroughController() external {
        MintableToken asset = new MintableToken();
        ApprovedSpender vault = new ApprovedSpender();
        TrancheController controller = new TrancheController(address(asset), address(vault), AUTHORIZER);

        address strategy = address(0x57A7);
        asset.mint(strategy, 1_000e18);

        vm.prank(strategy);
        asset.approve(address(controller), type(uint256).max);

        vm.prank(ATTACKER);
        vm.expectRevert(bytes("!tranche"));
        controller.depositFromTranche(1_000e18);

        assertEq(asset.balanceOf(strategy), 1_000e18);
        assertEq(asset.balanceOf(address(controller)), 0);
        assertEq(asset.balanceOf(ATTACKER), 0);
    }
}
