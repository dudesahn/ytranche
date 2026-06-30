// SPDX-License-Identifier: AGPL-3.0
pragma solidity ^0.8.18;

import "forge-std/Test.sol";
import "../../../src/test/utils/Setup.sol";
import {ITrancheStrategy} from "../../../src/interfaces/ITrancheStrategy.sol";

contract GovernanceHookAuthorityPoC is Setup {
    function test_PoC_OldGovernanceRetainsHookAuthorityAfterAuthorizerHandoff() public {
        bytes32 pendingGovernanceRole = authorizer.PENDING_GOVERNANCE_ROLE();
        bytes32 governanceRole = authorizer.GOVERNANCE_ROLE();

        vm.prank(governance);
        authorizer.grantRole(pendingGovernanceRole, carol);
        vm.prank(carol);
        authorizer.grantRole(governanceRole, carol);

        assertEq(authorizer.governance(), carol, "authorizer governance transferred");

        address oldHook = address(hook);
        address brickingHook = address(0xBEEF);

        vm.prank(carol);
        vm.expectRevert(bytes("!governance"));
        aTranche.setHook(brickingHook);

        vm.prank(governance);
        aTranche.setHook(brickingHook);
        assertEq(address(aTranche.hook()), brickingHook, "old governance retained hook authority");

        _airdrop(alice, 1e18);
        vm.startPrank(alice);
        asset.approve(address(aTranche), 1e18);
        vm.expectRevert();
        ITrancheStrategy(address(aTranche)).deposit(1e18, alice);
        vm.stopPrank();

        vm.prank(carol);
        vm.expectRevert(bytes("!governance"));
        aTranche.setHook(oldHook);
    }
}
