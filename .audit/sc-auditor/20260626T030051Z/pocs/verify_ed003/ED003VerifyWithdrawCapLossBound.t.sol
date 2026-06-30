// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {IVault} from "@yearn-vaults/interfaces/IVault.sol";

import {Authorizer} from "../../../src/periphery/Authorizer.sol";
import {Hook} from "../../../src/Hook.sol";
import {TrancheController} from "../../../src/TrancheController.sol";

contract VerifyMockAsset {
    string public constant name = "Verify Asset";
    string public constant symbol = "VAST";
    uint8 public constant decimals = 18;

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
        require(allowed >= amount, "allowance");
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(balanceOf[from] >= amount, "balance");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
    }
}

contract VerifyMockStrategy {
    uint256 public vaultShares;
    uint256 public assetsForVaultShares;

    function setPosition(uint256 shares, uint256 assets) external {
        vaultShares = shares;
        assetsForVaultShares = assets;
    }

    function balanceOf(address) external view returns (uint256) {
        return vaultShares;
    }

    function maxRedeem(address) external view returns (uint256) {
        return vaultShares;
    }

    function convertToAssets(uint256 shares) external view returns (uint256) {
        if (vaultShares == 0) return shares;
        return (shares * assetsForVaultShares) / vaultShares;
    }
}

contract VerifyMockVault {
    VerifyMockAsset public immutable asset;
    address public strategy;
    uint256 public currentDebt;
    uint256 public redeemBps = 10_000;
    uint256 public totalIdle;
    bool public paused;

    mapping(address => uint256) public balanceOf;

    constructor(address asset_) {
        asset = VerifyMockAsset(asset_);
    }

    function setLossyStrategy(address strategy_, uint256 debt_, uint256 redeemBps_) external {
        strategy = strategy_;
        currentDebt = debt_;
        redeemBps = redeemBps_;
        VerifyMockStrategy(strategy_).setPosition(debt_, (debt_ * redeemBps_) / 10_000);
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        asset.transferFrom(msg.sender, address(this), assets);
        shares = assets;
        balanceOf[receiver] += shares;
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        require(balanceOf[owner] >= shares, "shares");
        balanceOf[owner] -= shares;
        assets = (shares * redeemBps) / 10_000;
        asset.transfer(receiver, assets);
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return balanceOf[owner];
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function convertToAssets(uint256 shares) external pure returns (uint256) {
        return shares;
    }

    function totalAssets() external view returns (uint256) {
        return asset.balanceOf(address(this));
    }

    function isPaused() external view returns (bool) {
        return paused;
    }

    function strategies(address strategy_) external view returns (IVault.StrategyParams memory params) {
        if (strategy_ == strategy) {
            params.activation = 1;
            params.current_debt = currentDebt;
        }
    }
}

contract ED003VerifyWithdrawCapLossBound is Test {
    uint256 internal constant WAD = 1e18;

    VerifyMockAsset internal asset;
    VerifyMockVault internal vault;
    VerifyMockStrategy internal strategy;
    Authorizer internal authorizer;
    TrancheController internal controller;
    Hook internal hook;

    function setUp() public {
        asset = new VerifyMockAsset();
        vault = new VerifyMockVault(address(asset));
        strategy = new VerifyMockStrategy();
        authorizer = new Authorizer(address(this), address(this));
        controller = new TrancheController(address(asset), address(vault), address(authorizer));
        hook = new Hook(address(authorizer), address(controller));

        controller.registerTranche(address(this), 0, 0);
        hook.setWithdrawRateLimit(address(this), uint128(100 * WAD));
        hook.setWithdrawRateLimit(address(vault), uint128(100 * WAD));

        asset.mint(address(this), 100 * WAD);
        asset.approve(address(controller), type(uint256).max);
        controller.depositFromTranche(100 * WAD);
        vault.setLossyStrategy(address(strategy), 100 * WAD, 9_000);
    }

    function test_verifyED003_trancheCapIgnoresZeroLossVaultLimit() public {
        address[] memory queue = new address[](1);
        queue[0] = address(strategy);

        assertEq(hook.available_withdraw_limit(address(controller), 0, queue), 0);
        assertEq(hook.available_withdraw_limit(address(controller), 10_000, queue), 100 * WAD);
        assertEq(controller.vaultMaxWithdraw(), 100 * WAD);
        assertEq(hook.withdrawCap(address(this)), 100 * WAD);

        controller.withdrawFromTranche(100 * WAD);
        assertEq(asset.balanceOf(address(this)), 90 * WAD);
    }
}
