// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

import {TrancheController} from "../../../src/TrancheController.sol";
import {Authorizer} from "../../../src/periphery/Authorizer.sol";

contract VerifyToken is ERC20 {
    constructor() ERC20("Verify Token", "VFY") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract VerifyMainVault {
    VerifyToken public immutable assetToken;
    uint256 public pricePerShare = 1e18;
    mapping(address => uint256) public balanceOf;

    constructor(VerifyToken asset_) {
        assetToken = asset_;
    }

    function asset() external view returns (address) {
        return address(assetToken);
    }

    function setPricePerShare(uint256 pricePerShare_) external {
        pricePerShare = pricePerShare_;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        shares = (assets * 1e18) / pricePerShare;
        assetToken.transferFrom(msg.sender, address(this), assets);
        balanceOf[receiver] += shares;
    }

    function convertToAssets(uint256 shares) external view returns (uint256) {
        return (shares * pricePerShare) / 1e18;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return balanceOf[owner];
    }

    function previewWithdraw(uint256 assets) external view returns (uint256) {
        return (assets * 1e18 + pricePerShare - 1) / pricePerShare;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        require(owner == msg.sender, "owner");
        balanceOf[owner] -= shares;
        assets = (shares * pricePerShare) / 1e18;
        assetToken.transfer(receiver, assets);
    }
}

contract VerifyIlliquidReserveVault {
    VerifyToken public immutable assetToken;
    uint256 public redeemLimit;
    mapping(address => uint256) public balanceOf;

    constructor(VerifyToken asset_) {
        assetToken = asset_;
    }

    function asset() external view returns (address) {
        return address(assetToken);
    }

    function setRedeemLimit(uint256 redeemLimit_) external {
        redeemLimit = redeemLimit_;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        shares = assets;
        assetToken.transferFrom(msg.sender, address(this), assets);
        balanceOf[receiver] += shares;
    }

    function convertToAssets(uint256 shares) external pure returns (uint256) {
        return shares;
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        uint256 shares = balanceOf[owner];
        return shares < redeemLimit ? shares : redeemLimit;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        require(owner == msg.sender, "owner");
        require(shares <= redeemLimit, "illiquid");
        balanceOf[owner] -= shares;
        assets = shares;
        assetToken.transfer(receiver, assets);
    }

    function transfer(address to, uint256 shares) external returns (bool) {
        balanceOf[msg.sender] -= shares;
        balanceOf[to] += shares;
        return true;
    }
}

contract Verify_HS_TOS_002_Test is Test {
    function test_verify_attack_path_survives_reserve_underdraw() public {
        address tranche = address(0xBEEF);
        VerifyToken asset = new VerifyToken();
        VerifyMainVault mainVault = new VerifyMainVault(asset);
        VerifyIlliquidReserveVault reserveVault = new VerifyIlliquidReserveVault(asset);
        Authorizer authorizer = new Authorizer(address(this), address(this));
        TrancheController controller = new TrancheController(address(asset), address(mainVault), address(authorizer));

        controller.setReserveVault(address(reserveVault));
        controller.registerTranche(tranche, 0, 0);

        asset.mint(tranche, 100e18);
        vm.startPrank(tranche);
        asset.approve(address(controller), 100e18);
        controller.depositFromTranche(100e18);
        vm.stopPrank();

        asset.mint(address(this), 10e18);
        asset.approve(address(controller), 10e18);
        controller.fundReserve(10e18);

        assertEq(controller.reserveAssets(), 10e18, "reserve counted before loss");
        assertEq(controller.liveAssets(tranche), 100e18, "claim before loss");

        mainVault.setPricePerShare(0.9e18);
        reserveVault.setRedeemLimit(0);
        controller.settle();

        assertEq(controller.reserveAssets(), 10e18, "illiquid reserve remains counted");
        assertEq(controller.liveAssets(tranche), 90e18, "tranche absorbs loss");
        assertTrue(controller.isFrozen(tranche), "loss freezes tranche");
        assertEq(controller.backingAssets(), 100e18, "backing still includes reserve");
    }
}
