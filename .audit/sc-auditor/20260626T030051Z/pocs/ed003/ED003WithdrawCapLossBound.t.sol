// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {TokenizedStrategy} from "@tokenized-strategy/TokenizedStrategy.sol";
import {ITokenizedStrategy} from "@tokenized-strategy/interfaces/ITokenizedStrategy.sol";
import {MockERC20} from "../../../src/test/mocks/MockERC20.sol";
import {MockFactory} from "../../../src/test/mocks/MockFactory.sol";
import {Authorizer} from "../../../src/periphery/Authorizer.sol";
import {Hook} from "../../../src/Hook.sol";
import {TrancheController} from "../../../src/TrancheController.sol";
import {TrancheStrategy} from "../../../src/TrancheStrategy.sol";

contract LossyMainVaultMock {
    using SafeERC20 for IERC20;

    IERC20 public immutable assetToken;
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;
    uint256 public lossBps;

    constructor(address _asset) {
        assetToken = IERC20(_asset);
    }

    function setLossBps(uint256 _lossBps) external {
        lossBps = _lossBps;
    }

    function isPaused() external pure returns (bool) {
        return false;
    }

    function totalAssets() external view returns (uint256) {
        return assetToken.balanceOf(address(this));
    }

    function totalIdle() external pure returns (uint256) {
        return 0;
    }

    function convertToAssets(uint256 shares) external pure returns (uint256) {
        return shares;
    }

    function previewWithdraw(uint256 assets) external pure returns (uint256) {
        return assets;
    }

    function deposit(uint256 assets, address receiver) external returns (uint256 shares) {
        assetToken.safeTransferFrom(msg.sender, address(this), assets);
        balanceOf[receiver] += assets;
        totalSupply += assets;
        return assets;
    }

    function maxRedeem(address owner) external view returns (uint256) {
        return balanceOf[owner];
    }

    function maxWithdraw(address owner) external view returns (uint256) {
        return balanceOf[owner];
    }

    function maxWithdraw(address owner, uint256 maxLoss) external view returns (uint256) {
        if (lossBps != 0 && maxLoss < lossBps) return 0;
        return balanceOf[owner];
    }

    function redeem(uint256 shares, address receiver, address owner) external returns (uint256 assets) {
        require(balanceOf[owner] >= shares, "insufficient shares");
        balanceOf[owner] -= shares;
        totalSupply -= shares;

        assets = shares - ((shares * lossBps) / 10_000);
        assetToken.safeTransfer(receiver, assets);
    }
}

contract ED003WithdrawCapLossBoundPoC is Test {
    address internal constant TOKENIZED_STRATEGY_ADDRESS = 0x2e234DAe75C793f67A35089C9d99245E1C58470b;

    address internal governance = address(0xA1);
    address internal management = address(0xA3);
    address internal alice = address(0xB1);

    MockERC20 internal asset;
    LossyMainVaultMock internal mainVault;
    Authorizer internal authorizer;
    TrancheController internal controller;
    Hook internal hook;
    TrancheStrategy internal aTranche;

    event Witness(uint256 directVaultZeroLossLimit, uint256 trancheAdvertisedLimit, uint256 receivedWithFullLoss);

    function setUp() public {
        new MockFactory();
        MockFactory factory = new MockFactory();
        TokenizedStrategy tokenizedStrategyImplementation = new TokenizedStrategy(address(factory));
        vm.etch(TOKENIZED_STRATEGY_ADDRESS, address(tokenizedStrategyImplementation).code);

        asset = new MockERC20("Mock USD", "mUSD");
        mainVault = new LossyMainVaultMock(address(asset));

        authorizer = new Authorizer(governance, management);
        controller = new TrancheController(address(asset), address(mainVault), address(authorizer));
        hook = new Hook(address(authorizer), address(controller));
        aTranche = new TrancheStrategy(address(asset), "Tranche A", address(controller), address(hook), governance);

        vm.prank(governance);
        controller.registerTranche(address(aTranche), 0, 0);

        vm.startPrank(management);
        hook.setDepositLimit(address(aTranche), type(uint256).max);
        hook.setDepositLimit(address(mainVault), type(uint256).max);
        hook.setDepositRateLimit(address(aTranche), type(uint128).max);
        hook.setDepositRateLimit(address(mainVault), type(uint128).max);
        hook.setWithdrawRateLimit(address(aTranche), type(uint128).max);
        vm.stopPrank();

        aTranche.setOpen(true);
    }

    function test_exploit_ED003_trancheCapIgnoresCallerLossBound() public {
        asset.mint(alice, 100e18);
        vm.startPrank(alice);
        asset.approve(address(aTranche), 100e18);
        ITokenizedStrategy(address(aTranche)).deposit(100e18, alice);
        vm.stopPrank();

        mainVault.setLossBps(1_000);

        uint256 directVaultZeroLossLimit = mainVault.maxWithdraw(address(controller), 0);
        uint256 trancheAdvertisedLimit = ITokenizedStrategy(address(aTranche)).maxWithdraw(alice, 0);

        assertEq(directVaultZeroLossLimit, 0, "direct vault zero-loss limit rejects latent loss");
        assertEq(controller.vaultMaxWithdraw(), 100e18, "controller uses loss-tolerant maxRedeem");
        assertEq(trancheAdvertisedLimit, 100e18, "tranche maxWithdraw overstates zero-loss exit");

        vm.prank(alice);
        vm.expectRevert("too much loss");
        ITokenizedStrategy(address(aTranche)).withdraw(trancheAdvertisedLimit, alice, alice, 0);

        vm.prank(alice);
        uint256 sharesBurned = ITokenizedStrategy(address(aTranche)).withdraw(trancheAdvertisedLimit, alice, alice, 10_000);

        assertEq(sharesBurned, 100e18, "full advertised amount burns full shares");
        assertEq(asset.balanceOf(alice), 90e18, "loss-tolerant path under-delivers assets");

        emit Witness(directVaultZeroLossLimit, trancheAdvertisedLimit, asset.balanceOf(alice));
    }
}
