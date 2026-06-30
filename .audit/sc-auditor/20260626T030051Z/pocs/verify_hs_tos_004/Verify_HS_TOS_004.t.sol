// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";

import {TrancheController} from "src/TrancheController.sol";

contract VerifyHSTOS004Asset {
    string public name = "Verify Asset";
    string public symbol = "VFY";
    uint8 public decimals = 18;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= amount, "ERC20: insufficient allowance");
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(balanceOf[from] >= amount, "ERC20: insufficient balance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
    }
}

contract VerifyHSTOS004Test is Test {
    VerifyHSTOS004Asset internal asset;
    TrancheController internal controller;

    address internal constant ATTACKER = address(0xA77A);
    address internal constant MAIN_VAULT = address(0xBEEF);
    address internal constant AUTHORIZER = address(0xA11CE);

    function setUp() public {
        asset = new VerifyHSTOS004Asset();
        controller = new TrancheController(address(asset), MAIN_VAULT, AUTHORIZER);
        asset.mint(address(controller), 100 ether);
    }

    function test_VERIFY_HS_TOS_004_unapprovedAttackerCannotUseControllerVaultAllowance() public {
        assertEq(asset.allowance(address(controller), MAIN_VAULT), type(uint256).max);
        assertEq(asset.allowance(address(controller), ATTACKER), 0);

        vm.prank(ATTACKER);
        vm.expectRevert("ERC20: insufficient allowance");
        asset.transferFrom(address(controller), ATTACKER, 1 ether);
    }

    function test_VERIFY_HS_TOS_004_unregisteredAttackerCannotRouteThroughController() public {
        vm.prank(ATTACKER);
        vm.expectRevert(bytes("!tranche"));
        controller.depositFromTranche(1 ether);
    }
}
