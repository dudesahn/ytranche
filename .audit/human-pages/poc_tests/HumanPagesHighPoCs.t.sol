// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import {Setup} from "../../../src/test/utils/Setup.sol";
import {ITrancheStrategy} from "../../../src/interfaces/ITrancheStrategy.sol";

contract HumanPagesHighPoCs is Setup {
    function test_HP01_PendingGovernanceCanRedirectClaimAndRetainPendingRole() public {
        bytes32 govRole = authorizer.GOVERNANCE_ROLE();
        bytes32 pendingRole = authorizer.PENDING_GOVERNANCE_ROLE();

        vm.prank(governance);
        authorizer.grantRole(pendingRole, carol);

        vm.prank(carol);
        authorizer.grantRole(govRole, eve);

        assertEq(authorizer.governance(), eve, "pending nominee redirected governance");
        assertEq(authorizer.pendingGovernance(), carol, "pending nominee retained latent authority");

        vm.prank(carol);
        authorizer.grantRole(govRole, bob);

        assertEq(authorizer.governance(), bob, "retained pending role rotated governance again");
        assertEq(authorizer.pendingGovernance(), carol, "pending role still retained");
    }

    function test_HP02_PendingGovernanceCanRevokeSoleLiveGovernanceAndBrickClaimPath() public {
        bytes32 govRole = authorizer.GOVERNANCE_ROLE();
        bytes32 pendingRole = authorizer.PENDING_GOVERNANCE_ROLE();

        vm.prank(governance);
        authorizer.grantRole(pendingRole, carol);

        vm.prank(carol);
        authorizer.revokeRole(govRole, governance);

        assertEq(authorizer.getRoleMemberCount(govRole), 0, "live governance was fully removed");

        vm.prank(carol);
        vm.expectRevert(bytes("bad core role count"));
        authorizer.grantRole(govRole, carol);
    }

    function test_HP03_OldGovernanceCanRotateTrancheHookAfterAuthorizerHandoff() public {
        bytes32 govRole = authorizer.GOVERNANCE_ROLE();
        bytes32 pendingRole = authorizer.PENDING_GOVERNANCE_ROLE();
        address newHook = address(0xF00);

        vm.prank(governance);
        authorizer.grantRole(pendingRole, carol);
        vm.prank(carol);
        authorizer.grantRole(govRole, carol);

        assertEq(authorizer.governance(), carol, "shared governance moved");

        vm.prank(carol);
        vm.expectRevert(bytes("!governance"));
        ITrancheStrategy(address(aTranche)).setHook(newHook);

        vm.prank(governance);
        ITrancheStrategy(address(aTranche)).setHook(newHook);

        assertEq(ITrancheStrategy(address(aTranche)).hook(), newHook, "old immutable governance still controls hook");
    }

    function test_HP04_PostSettlePreReportDepositCapturesAssignedPendingExcess() public {
        _depositB(bob, 20e18);
        skip(SECONDS_PER_YEAR);
        _simulateRiskyPnL(int256(54e17));
        _settle();

        uint256 pendingBefore = controller.pendingExcess(address(bTranche));
        assertGt(pendingBefore, 0, "B has assigned but unrealized excess");

        uint256 carolShares = _depositB(carol, 10e18);
        uint256 carolAssetsBeforeReport = ITrancheStrategy(address(bTranche)).convertToAssets(carolShares);
        assertApproxEqAbs(carolAssetsBeforeReport, 10e18, 1e12, "deposit priced before pending excess");

        _reportTranches();

        uint256 carolAssetsAfterReport = ITrancheStrategy(address(bTranche)).convertToAssets(carolShares);
        assertGt(carolAssetsAfterReport, 10e18, "new depositor captured pending excess");
    }

    function test_HP05_JuniorCanExitBeforeSettlementAndLeaveLossForSenior() public {
        _depositA(alice, 100e18);
        uint256 bobShares = _depositB(bob, 100e18);

        vm.prank(bob);
        bTranche.startCooldown(bobShares);
        skip(15 days);

        _simulateRiskyPnL(-int256(50e18));

        (uint256 bClaimBefore, uint256 bCoveredBefore) = controller.trancheCoverage(address(bTranche));
        assertLt(bCoveredBefore, bClaimBefore, "B is under-covered before settlement");

        vm.prank(bob);
        uint256 got = ITrancheStrategy(address(bTranche)).redeem(bobShares, bob, bob);
        assertGt(got, 99e18, "junior exited near face value before waterfall loss");

        _settle();

        assertLt(controller.liveAssets(address(aTranche)), 51e18, "senior absorbed the remaining unsettled loss");
        assertEq(controller.liveAssets(address(bTranche)), 0, "junior exited before taking baseline loss");
    }
}
