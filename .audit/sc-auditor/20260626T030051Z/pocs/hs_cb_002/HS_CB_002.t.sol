// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/ERC20Mock.sol";

import {TrancheController} from "project/src/TrancheController.sol";

contract MockAuthorizer {
    mapping(address => bool) public authorized;

    function setAuthorized(address account, bool value) external {
        authorized[account] = value;
    }

    function isAuthorized(bytes32, address account) external view returns (bool) {
        return authorized[account];
    }

    function hasRole(bytes32, address account) external view returns (bool) {
        return authorized[account];
    }
}

contract MockMainVault {
    ERC20Mock public immutable token;
    mapping(address => uint256) public shares;
    bool public revertDeposit;

    constructor(address asset_) {
        token = ERC20Mock(asset_);
    }

    function setShares(address owner, uint256 amount) external {
        shares[owner] = amount;
    }

    function setRevertDeposit(bool value) external {
        revertDeposit = value;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256) {
        require(!revertDeposit, "main deposit blocked");
        token.transferFrom(msg.sender, address(this), assets);
        shares[receiver] += assets;
        return assets;
    }

    function balanceOf(address owner) external view returns (uint256) {
        return shares[owner];
    }

    function convertToAssets(uint256 amount) external pure returns (uint256) {
        return amount;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return shares[owner];
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function redeem(uint256 shareAmount, address receiver, address owner) external returns (uint256) {
        require(shares[owner] >= shareAmount, "shares");
        shares[owner] -= shareAmount;
        token.transfer(receiver, shareAmount);
        return shareAmount;
    }
}

contract MockReserveVault {
    ERC20Mock public immutable token;
    mapping(address => uint256) public shares;
    bool public revertRedeem;

    constructor(address asset_) {
        token = ERC20Mock(asset_);
    }

    function setShares(address owner, uint256 amount) external {
        shares[owner] = amount;
    }

    function setRevertRedeem(bool value) external {
        revertRedeem = value;
    }

    function asset() external view returns (address) {
        return address(token);
    }

    function deposit(uint256 assets, address receiver) external returns (uint256) {
        token.transferFrom(msg.sender, address(this), assets);
        shares[receiver] += assets;
        return assets;
    }

    function redeem(uint256 shareAmount, address receiver, address owner) external returns (uint256) {
        require(!revertRedeem, "reserve redeem blocked");
        require(shares[owner] >= shareAmount, "shares");
        shares[owner] -= shareAmount;
        token.transfer(receiver, shareAmount);
        return shareAmount;
    }

    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256) {
        require(!revertRedeem, "reserve redeem blocked");
        require(shares[owner] >= assets, "shares");
        shares[owner] -= assets;
        token.transfer(receiver, assets);
        return assets;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return shares[owner];
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function convertToAssets(uint256 shareAmount) external pure returns (uint256) {
        return shareAmount;
    }

    function balanceOf(address owner) external view returns (uint256) {
        return shares[owner];
    }
}

contract HS_CB_002_Test is Test {
    ERC20Mock internal asset;
    MockAuthorizer internal authorizer;
    MockMainVault internal mainVault;
    MockReserveVault internal reserveVault;
    TrancheController internal controller;

    address internal keeper = address(0xB0B);
    address internal tranche = address(0xA11CE);

    function setUp() public {
        asset = new ERC20Mock();
        authorizer = new MockAuthorizer();
        mainVault = new MockMainVault(address(asset));
        reserveVault = new MockReserveVault(address(asset));

        controller = new TrancheController(address(asset), address(mainVault), address(authorizer));
        authorizer.setAuthorized(address(this), true);
        authorizer.setAuthorized(keeper, true);

        controller.registerTranche(tranche, 0, 0);
        controller.setReserveVault(address(reserveVault));

        asset.mint(tranche, 100 ether);
        vm.startPrank(tranche);
        asset.approve(address(controller), 100 ether);
        controller.depositFromTranche(100 ether);
        vm.stopPrank();

        mainVault.setShares(address(controller), 80 ether);
        reserveVault.setShares(address(controller), 10 ether);
        asset.mint(address(reserveVault), 10 ether);
    }

    function test_exploit_HS_CB_002_reserve_redeem_revert_blocks_loss_accounting() public {
        reserveVault.setRevertRedeem(true);

        vm.expectRevert("reserve redeem blocked");
        vm.prank(keeper);
        controller.settle();

        assertUnsettledLossState();

        reserveVault.setRevertRedeem(false);
        vm.prank(keeper);
        controller.settle();

        (, bool frozen,,, uint256 baselineAssets,,) = controller.tranches(tranche);
        assertTrue(frozen, "successful settlement freezes tranche after loss");
        assertEq(baselineAssets, 90 ether, "reserve absorbs 10 and tranche absorbs residual 10");
    }

    function test_exploit_HS_CB_002_main_deposit_revert_blocks_loss_accounting() public {
        mainVault.setRevertDeposit(true);

        vm.expectRevert("main deposit blocked");
        vm.prank(keeper);
        controller.settle();

        assertUnsettledLossState();
    }

    function assertUnsettledLossState() internal view {
        (, bool frozen,,, uint256 baselineAssets,, uint256 pendingExcess) = controller.tranches(tranche);
        assertFalse(frozen, "loss freeze was not committed");
        assertEq(baselineAssets, 100 ether, "baseline loss was not committed");
        assertEq(pendingExcess, 0, "pending loss state unchanged");
    }
}
