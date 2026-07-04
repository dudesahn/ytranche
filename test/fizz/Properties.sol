// SPDX-License-Identifier: MIT
pragma solidity >=0.6.2 <0.9.0;

import {Snapshots} from "./Snapshots.sol";
import {PropertiesAsserts} from "./utils/PropertiesAsserts.sol";
import {ILockedTrancheStrategy} from "../../src/interfaces/ITrancheStrategy.sol";

/// @notice Contains the functions that check the properties (invariants)
abstract contract Properties is PropertiesAsserts, Snapshots {
    uint256 internal constant PROPERTY_TOL = 1e13;

    // ―――――――――――――――――――― Global properties ―――――――――――――――――――――
    // These properties must always hold after any function call.
    // They MUST BE PUBLIC so that fuzzers can find and call them.
    function property_backingAccountingConsistent() public returns (bool) {
        _approxEq(
            controller.backingAssets(),
            controller.vaultAssets() + controller.reserveAssets(),
            PROPERTY_TOL,
            "backing != vault + reserve"
        );
        return true;
    }

    function property_claimsAccountingConsistent() public returns (bool) {
        address[] memory tranches = controller.getTranchesByPriority();
        uint256 sum;
        for (uint256 i; i < tranches.length; ++i) {
            sum += controller.liveAssets(tranches[i]) + controller.pendingExcess(tranches[i]);
        }

        _approxEq(controller.totalClaims(), sum, PROPERTY_TOL, "totalClaims != sum(live + pending)");
        return true;
    }

    function property_reserveNeverExceedsFunded() public returns (bool) {
        lte(controller.reserveAssets(), legacyHandler.ghost_reserveFunded() + PROPERTY_TOL, "reserve exceeds funded");
        return true;
    }

    function property_accrualPausedTrancheDoesNotAccrue() public returns (bool) {
        address[] memory tranches = controller.getTranchesByPriority();
        for (uint256 i; i < tranches.length; ++i) {
            if (!controller.isAccrualPaused(tranches[i])) continue;
            (,,,, uint256 baseline,,) = controller.tranches(tranches[i]);
            eq(controller.liveAssets(tranches[i]), baseline, "accrual-paused tranche accrued");
        }
        return true;
    }

    function property_liveAssetsGteBaseline() public returns (bool) {
        address[] memory tranches = controller.getTranchesByPriority();
        for (uint256 i; i < tranches.length; ++i) {
            (,,,, uint256 baseline,,) = controller.tranches(tranches[i]);
            gte(controller.liveAssets(tranches[i]), baseline, "liveAssets < baseline");
        }
        return true;
    }

    function property_excessShareBpsBounded() public returns (bool) {
        address[] memory tranches = controller.getTranchesByPriority();
        uint256 sum;
        for (uint256 i; i < tranches.length; ++i) {
            (,, uint16 excessShareBps,,,,) = controller.tranches(tranches[i]);
            sum += excessShareBps;
        }

        lte(sum, MAX_BPS, "sum excessShareBps > MAX_BPS");
        return true;
    }

    function property_coreRolesSingleHolder() public returns (bool) {
        eq(authorizer.getRoleMemberCount(authorizer.GOVERNANCE_ROLE()), 1, "governance not single");
        eq(authorizer.getRoleMemberCount(authorizer.DEFAULT_ADMIN_ROLE()), 1, "default admin not single");
        return true;
    }

    function property_cooledSharesNeverExceedSupply() public returns (bool) {
        _assertCooledWithinSupply(address(bTranche));
        _assertCooledWithinSupply(address(eTranche));
        return true;
    }

    // ――――――――――――――――――― Specific properties ――――――――――――――――――――
    // These properties must hold after specific function calls.
    // They MUST BE INTERNAL and called at the end of the relevant handlers.

    function _assertCooledWithinSupply(address tranche) internal {
        for (uint256 i; i < actors.length; ++i) {
            (,, uint256 shares) = ILockedTrancheStrategy(tranche).getCooldownStatus(actors[i]);
            if (shares == 0) continue;

            (bool success, bytes memory data) =
                tranche.staticcall(abi.encodeWithSignature("balanceOf(address)", actors[i]));
            if (!success || data.length < 32) continue;

            lte(shares, abi.decode(data, (uint256)), "cooled shares exceed actor balance");
        }
    }

    function _approxEq(uint256 a, uint256 b, uint256 tolerance, string memory reason) internal {
        if (a >= b) {
            lte(a - b, tolerance, reason);
        } else {
            lte(b - a, tolerance, reason);
        }
    }
}
