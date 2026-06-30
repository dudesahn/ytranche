// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

import {Authorizer} from "../../../src/periphery/Authorizer.sol";
import {TrancheController} from "../../../src/TrancheController.sol";

contract HSTOS002Asset is ERC20 {
    constructor() ERC20("Asset", "ASSET") {}

    function mint(address receiver, uint256 amount) external {
        _mint(receiver, amount);
    }
}

contract HSTOS002MainVault {
    uint256 internal constant WAD = 1e18;

    HSTOS002Asset public immutable assetToken;
    uint256 public pricePerShare = WAD;
    mapping(address => uint256) public balanceOf;

    constructor(address asset_) {
        assetToken = HSTOS002Asset(asset_);
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        shares = (assets * WAD) / pricePerShare;
        assetToken.transferFrom(msg.sender, address(this), assets);
        balanceOf[receiver] += shares;
    }

    function convertToAssets(uint256 shares) external view returns (uint256) {
        return (shares * pricePerShare) / WAD;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return balanceOf[owner];
    }

    function previewWithdraw(uint256 assets) external view returns (uint256) {
        return (assets * WAD + pricePerShare - 1) / pricePerShare;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        assets = (shares * pricePerShare) / WAD;
        balanceOf[owner] -= shares;
        assetToken.transfer(receiver, assets);
    }

    function setPricePerShare(uint256 newPricePerShare) external {
        pricePerShare = newPricePerShare;
    }
}

contract HSTOS002IlliquidReserveVault {
    HSTOS002Asset public immutable assetToken;
    bool public liquid;
    mapping(address => uint256) public balanceOf;

    constructor(address asset_) {
        assetToken = HSTOS002Asset(asset_);
    }

    function asset() external view returns (address) {
        return address(assetToken);
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        shares = assets;
        assetToken.transferFrom(msg.sender, address(this), assets);
        balanceOf[receiver] += shares;
    }

    function convertToAssets(uint256 shares) external pure returns (uint256) {
        return shares;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return liquid ? balanceOf[owner] : 0;
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        assets = shares;
        balanceOf[owner] -= shares;
        assetToken.transfer(receiver, assets);
    }

    function setLiquid(bool liquid_) external {
        liquid = liquid_;
    }
}

contract HSTOS002ReserveLiquiditySemanticsTest is Test {
    address internal governance = address(0x1000);
    address internal management = address(0x2000);
    address internal tranche = address(0x3000);
    address internal funder = address(0x4000);

    HSTOS002Asset internal asset;
    HSTOS002MainVault internal mainVault;
    HSTOS002IlliquidReserveVault internal reserveVault;
    Authorizer internal authorizer;
    TrancheController internal controller;

    function setUp() public {
        asset = new HSTOS002Asset();
        mainVault = new HSTOS002MainVault(address(asset));
        reserveVault = new HSTOS002IlliquidReserveVault(address(asset));
        authorizer = new Authorizer(governance, management);
        controller = new TrancheController(address(asset), address(mainVault), address(authorizer));

        vm.startPrank(governance);
        controller.registerTranche(tranche, 0, 0);
        controller.setReserveVault(address(reserveVault));
        vm.stopPrank();

        asset.mint(tranche, 100e18);
        vm.startPrank(tranche);
        asset.approve(address(controller), 100e18);
        controller.depositFromTranche(100e18);
        vm.stopPrank();

        asset.mint(funder, 10e18);
        vm.startPrank(funder);
        asset.approve(address(controller), 10e18);
        controller.fundReserve(10e18);
        vm.stopPrank();

        mainVault.setPricePerShare(0.9e18);
        reserveVault.setLiquid(false);
    }

    function test_exploit_HS_TOS_002_reserveClaimCanRemainWhileTrancheAbsorbsLoss() public {
        assertEq(controller.reserveAssets(), 10e18, "reserve is counted as backing");
        assertEq(controller.liveAssets(tranche), 100e18, "tranche claim before settlement");

        vm.prank(governance);
        controller.settle();

        assertEq(controller.reserveAssets(), 10e18, "illiquid reserve remains counted after settlement");
        assertEq(controller.liveAssets(tranche), 90e18, "tranche absorbed loss before reserve was spendable");
        assertTrue(controller.isFrozen(tranche), "loss froze tranche");
    }
}
