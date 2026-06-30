// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {ERC4626Mock} from "@openzeppelin/contracts/mocks/ERC4626Mock.sol";

import {Setup} from "../../../src/test/utils/Setup.sol";
import {IHook} from "../../../src/interfaces/IHook.sol";
import {ITrancheStrategy} from "../../../src/interfaces/ITrancheStrategy.sol";
import {TrancheFactory} from "../../../src/TrancheFactory.sol";

contract BlockingHook is IHook {
    function depositCap(address) external pure returns (uint256) {
        return type(uint256).max;
    }

    function withdrawCap(address) external pure returns (uint256) {
        return 0;
    }

    function available_deposit_limit(address) external pure returns (uint256) {
        return type(uint256).max;
    }

    function available_withdraw_limit(address, uint256, address[] calldata) external pure returns (uint256) {
        return 0;
    }

    function post_deposit(address, address, uint256, uint256) external pure {}
    function post_withdraw(address, address, address, uint256, uint256) external pure {}
}

contract RedeemRevertingReserveVault is ERC4626Mock {
    bool public revertRedeem;

    constructor(address asset_) ERC4626Mock(asset_) {}

    function setRevertRedeem(bool value) external {
        revertRedeem = value;
    }

    function redeem(uint256 shares, address receiver, address owner) public override returns (uint256 assets) {
        require(!revertRedeem, "redeem disabled");
        return super.redeem(shares, receiver, owner);
    }
}

contract HumanPagesCleanPoCs is Setup {
    uint256 internal constant YEAR = 31_556_952;

    function test_HP_SAC_01_pendingGovernanceCanInstallThirdPartyAndRetainPending() public {
        bytes32 govRole = authorizer.GOVERNANCE_ROLE();
        bytes32 pendingRole = authorizer.PENDING_GOVERNANCE_ROLE();

        vm.prank(governance);
        authorizer.grantRole(pendingRole, alice);

        vm.prank(alice);
        authorizer.grantRole(govRole, eve);

        assertEq(authorizer.governance(), eve, "third party became live governance");
        assertEq(authorizer.pendingGovernance(), alice, "pending holder was not cleared");
        assertFalse(authorizer.hasRole(govRole, governance), "old governance was revoked");

        vm.prank(alice);
        authorizer.grantRole(govRole, bob);

        assertEq(authorizer.governance(), bob, "retained pending holder can overwrite governance again");
        assertEq(authorizer.pendingGovernance(), alice, "pending holder still retained");
        assertFalse(authorizer.hasRole(govRole, eve), "first third-party governor was revoked");
    }

    function test_TS_GOV_01_oldImmutableGovernanceCanRotateHookAfterAuthorizerHandoff() public {
        _depositA(alice, 10e18);

        bytes32 govRole = authorizer.GOVERNANCE_ROLE();
        bytes32 pendingRole = authorizer.PENDING_GOVERNANCE_ROLE();
        vm.prank(governance);
        authorizer.grantRole(pendingRole, carol);
        vm.prank(carol);
        authorizer.grantRole(govRole, carol);

        assertEq(authorizer.governance(), carol, "authorizer governance moved");
        assertFalse(authorizer.isAuthorized(govRole, governance), "old authorizer governance no longer authorized");

        BlockingHook blockingHook = new BlockingHook();

        vm.prank(carol);
        vm.expectRevert(bytes("!governance"));
        aTranche.setHook(address(blockingHook));

        vm.prank(governance);
        aTranche.setHook(address(blockingHook));
        assertEq(address(aTranche.hook()), address(blockingHook), "old immutable governance rotated hook");

        vm.prank(alice);
        vm.expectRevert(bytes("ERC4626: redeem more than max"));
        ITrancheStrategy(address(aTranche)).redeem(10e18, alice, alice);
    }

    function test_EF_01_juniorExitBeforeSettlementAvoidsWaterfallLoss() public {
        _depositA(alice, 70e18);
        _depositB(bob, 20e18);
        uint256 attackerShares = _depositE(eve, 5e18);
        _depositE(carol, 5e18);

        vm.prank(eve);
        eTranche.startCooldown(attackerShares);
        skip(15 days);

        _simulateRiskyPnL(-int256(10e18));

        uint256 snapshotId = vm.snapshotState();

        uint256 balanceBefore = asset.balanceOf(eve);
        vm.prank(eve);
        uint256 receivedBeforeSettle = ITrancheStrategy(address(eTranche)).redeem(attackerShares, eve, eve);

        assertEq(asset.balanceOf(eve) - balanceBefore, receivedBeforeSettle, "redeem returned assets");
        assertGt(receivedBeforeSettle, 4.9e18, "attacker exited with near-principal before waterfall");

        assertTrue(vm.revertToState(snapshotId), "snapshot revert");

        _settle();

        uint256 balanceBeforeAfterSettle = asset.balanceOf(eve);
        vm.prank(eve);
        uint256 receivedAfterSettle = ITrancheStrategy(address(eTranche)).redeem(attackerShares, eve, eve);

        assertEq(receivedAfterSettle, 0, "waterfall-first path returns no assets");
        assertEq(asset.balanceOf(eve) - balanceBeforeAfterSettle, 0, "waterfall-first path transfers no assets");
        assertGt(receivedBeforeSettle, receivedAfterSettle, "pre-settle exit avoided loss");
    }

    function test_EF_02_depositAfterSettleBeforeReportCapturesPendingExcess() public {
        vm.startPrank(governance);
        controller.setTrancheExcessShareBps(address(bTranche), 0);
        controller.setTrancheExcessShareBps(address(eTranche), 0);
        controller.setTrancheExcessShareBps(address(aTranche), 10_000);
        vm.stopPrank();

        _depositA(alice, 70e18);

        skip(YEAR);
        _simulateRiskyPnL(int256(54e17));
        _settle();

        uint256 pendingBefore = controller.pendingExcess(address(aTranche));
        assertGt(pendingBefore, 2e18, "A has pending historical excess");

        uint256 attackerDeposit = 70e18;
        uint256 attackerShares = _depositA(eve, attackerDeposit);
        uint256 claimBeforeReport = ITrancheStrategy(address(aTranche)).convertToAssets(attackerShares);

        _reportOne(ITrancheStrategy(address(aTranche)));

        uint256 claimAfterReport = ITrancheStrategy(address(aTranche)).convertToAssets(attackerShares);
        assertGt(claimAfterReport, claimBeforeReport, "report moved historical pending into attacker-owned NAV");
        assertGt(claimAfterReport, attackerDeposit + 1e18, "attacker captured historical excess");

        uint256 balanceBefore = asset.balanceOf(eve);
        vm.prank(eve);
        ITrancheStrategy(address(aTranche)).redeem(attackerShares, eve, eve);
        uint256 received = asset.balanceOf(eve) - balanceBefore;

        assertGt(received, attackerDeposit + 1e18, "captured excess was withdrawable");
    }

    function test_EF_03_emptyTrancheFirstDepositorCapturesPriorExcess() public {
        _depositA(alice, 70e18);
        _depositB(bob, 20e18);

        skip(YEAR);
        _simulateRiskyPnL(int256(54e17));
        _settle();

        uint256 pendingE = controller.pendingExcess(address(eTranche));
        assertGt(pendingE, 0.9e18, "empty E tranche received historical pending excess");
        assertEq(ITrancheStrategy(address(eTranche)).totalSupply(), 0, "E supply is empty");

        _reportOne(ITrancheStrategy(address(eTranche)));
        assertEq(controller.pendingExcess(address(eTranche)), 0, "E pending realized");

        uint256 attackerDeposit = 1e18;
        uint256 attackerShares = _depositE(eve, attackerDeposit);
        uint256 claimAfterDeposit = ITrancheStrategy(address(eTranche)).convertToAssets(attackerShares);

        assertGt(claimAfterDeposit, attackerDeposit + pendingE - 1e15, "first depositor owns prior excess");

        vm.prank(eve);
        eTranche.startCooldown(attackerShares);
        skip(15 days);

        uint256 balanceBefore = asset.balanceOf(eve);
        vm.prank(eve);
        ITrancheStrategy(address(eTranche)).redeem(attackerShares, eve, eve);
        uint256 received = asset.balanceOf(eve) - balanceBefore;

        assertGt(received, 1.9e18, "first depositor withdrew prior excess");
    }

    function test_TF_01_factoryTrancheRetainsFeeUnlockDefaultsAndPaysFactory() public {
        TrancheFactory trancheFactory =
            new TrancheFactory(management, treasury, keeper, address(emergencyAdmin), governance);

        address deployed =
            trancheFactory.newTrancheStrategy(address(asset), "Factory Tranche", address(controller), address(hook));
        ITrancheStrategy tranche = ITrancheStrategy(deployed);

        assertEq(tranche.performanceFee(), 1_000, "factory-created tranche keeps 10 percent fee");
        assertEq(tranche.profitMaxUnlockTime(), 10 days, "factory-created tranche keeps 10 day unlock");
        assertEq(tranche.performanceFeeRecipient(), address(trancheFactory), "fee recipient remains deployer factory");
        assertNotEq(tranche.performanceFeeRecipient(), treasury, "stored treasury is not applied to strategy");

        vm.prank(management);
        tranche.acceptManagement();
        vm.prank(management);
        tranche.setOpen(true);

        _configureVault(deployed);

        vm.startPrank(governance);
        controller.setTrancheExcessShareBps(address(bTranche), 0);
        controller.setTrancheExcessShareBps(address(eTranche), 0);
        controller.registerTranche(deployed, 0, 10_000);
        vm.stopPrank();

        uint256 depositAmount = 10e18;
        _airdrop(alice, depositAmount);
        vm.startPrank(alice);
        asset.approve(deployed, depositAmount);
        tranche.deposit(depositAmount, alice);
        vm.stopPrank();

        _simulateRiskyPnL(int256(1e18));
        _settle();

        vm.prank(keeper);
        tranche.report();

        assertGt(tranche.balanceOf(address(trancheFactory)), 0, "default fee minted shares to factory");
        assertEq(tranche.balanceOf(treasury), 0, "configured treasury received no fee shares");
    }

    function test_DG_01_revertingReserveRedeemBlocksLossSettlement() public {
        RedeemRevertingReserveVault badReserve = new RedeemRevertingReserveVault(address(asset));

        vm.prank(governance);
        controller.setReserveVault(address(badReserve));

        _fundReserve(5e18);
        _depositA(alice, 100e18);

        badReserve.setRevertRedeem(true);
        _simulateRiskyPnL(-int256(1e18));

        vm.prank(keeper);
        vm.expectRevert(bytes("redeem disabled"));
        controller.settle();
    }

    function _reportOne(ITrancheStrategy tranche) internal {
        tranche.setDoHealthCheck(false);
        vm.prank(keeper);
        tranche.report();
    }
}
