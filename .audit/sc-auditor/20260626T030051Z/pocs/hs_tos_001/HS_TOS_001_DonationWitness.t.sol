// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {TrancheController} from "../../../src/TrancheController.sol";

contract MintableERC20 is ERC20 {
    constructor() ERC20("Mock USD", "mUSD") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

contract PermissiveAuthorizer {
    function isAuthorized(bytes32, address) external pure returns (bool) {
        return true;
    }
}

contract MockMainVault is ERC20 {
    IERC20 public immutable assetToken;

    constructor(address asset_) ERC20("Mock Main Vault", "mmv") {
        assetToken = IERC20(asset_);
    }

    function asset() external view returns (address) {
        return address(assetToken);
    }

    function totalAssets() external view returns (uint256) {
        return assetToken.balanceOf(address(this));
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        uint256 supply = totalSupply();
        uint256 assetsBefore = assetToken.balanceOf(address(this));
        shares = supply == 0 || assetsBefore == 0 ? assets : (assets * supply) / assetsBefore;
        require(shares > 0, "zero shares");

        require(assetToken.transferFrom(msg.sender, address(this), assets), "transfer failed");
        _mint(receiver, shares);
    }

    function convertToAssets(uint256 shares) public view returns (uint256) {
        uint256 supply = totalSupply();
        if (supply == 0) return shares;
        return (shares * assetToken.balanceOf(address(this))) / supply;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return balanceOf(owner);
    }

    function previewWithdraw(uint256 assets) external view returns (uint256 shares) {
        uint256 backing = assetToken.balanceOf(address(this));
        uint256 supply = totalSupply();
        if (backing == 0 || supply == 0) return assets;
        return (assets * supply + backing - 1) / backing;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        if (owner != msg.sender) {
            _spendAllowance(owner, msg.sender, shares);
        }

        assets = convertToAssets(shares);
        _burn(owner, shares);
        require(assetToken.transfer(receiver, assets), "transfer failed");
    }
}

contract MockTranche {
    MintableERC20 public immutable asset;
    TrancheController public immutable controller;

    constructor(address asset_, address controller_) {
        asset = MintableERC20(asset_);
        controller = TrancheController(controller_);
    }

    function routeDeposit(uint256 amount) external {
        asset.approve(address(controller), amount);
        controller.depositFromTranche(amount);
    }
}

contract HS_TOS_001_DonationWitness is Test {
    MintableERC20 internal asset;
    MockMainVault internal vault;
    TrancheController internal controller;
    MockTranche internal bTranche;
    MockTranche internal eTranche;

    function setUp() public {
        asset = new MintableERC20();
        vault = new MockMainVault(address(asset));
        controller = new TrancheController(address(asset), address(vault), address(new PermissiveAuthorizer()));

        bTranche = new MockTranche(address(asset), address(controller));
        eTranche = new MockTranche(address(asset), address(controller));

        controller.registerTranche(address(bTranche), 0, 4_000);
        controller.registerTranche(address(eTranche), 0, 6_000);
    }

    function test_exploit_HS_TOS_001_donationDoesNotCreateNetProfit() public {
        uint256 bDeposit = 40e18;
        uint256 eDeposit = 60e18;
        uint256 donation = 10e18;
        address attacker = address(0xBEEF);

        asset.mint(address(bTranche), bDeposit);
        asset.mint(address(eTranche), eDeposit);
        bTranche.routeDeposit(bDeposit);
        eTranche.routeDeposit(eDeposit);

        assertEq(controller.vaultAssets(), bDeposit + eDeposit, "initial controller NAV");

        asset.mint(attacker, donation);
        vm.prank(attacker);
        asset.transfer(address(vault), donation);

        assertEq(asset.balanceOf(attacker), 0, "attacker spent donation");
        assertEq(controller.vaultAssets(), bDeposit + eDeposit + donation, "share price reflects donation");

        controller.settle();

        uint256 bPendingDelta = controller.pendingExcess(address(bTranche));
        uint256 ePendingDelta = controller.pendingExcess(address(eTranche));

        assertEq(bPendingDelta, (donation * 4_000) / 10_000, "B receives configured share only");
        assertEq(ePendingDelta, (donation * 6_000) / 10_000, "E receives configured share only");
        assertEq(bPendingDelta + ePendingDelta, donation, "settlement does not amplify donated value");
    }
}
