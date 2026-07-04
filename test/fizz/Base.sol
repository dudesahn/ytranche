// SPDX-License-Identifier: MIT
pragma solidity >=0.6.2 <0.9.0;

import {Clamp} from "./utils/Clamp.sol";
import {DecimalPrinter} from "./utils/DecimalPrinter.sol";
import {Deployer} from "./utils/Deployer.sol";
import {Logger} from "./utils/Logger.sol";
import {Math} from "./utils/Math.sol";
import {StringUtils} from "./utils/StringUtils.sol";
import {EnumerableSet} from "./utils/EnumerableSet.sol";
import {Setup} from "../../src/test/utils/Setup.sol";
import {TrancheHandler} from "../../src/test/invariant/handlers/TrancheHandler.sol";
import {MockMainVault} from "../../src/test/mocks/MockMainVault.sol";
import {MockReserveVault} from "../../src/test/mocks/MockReserveVault.sol";
import {MockStrategy} from "../../src/test/mocks/MockStrategy.sol";
import {TrancheStrategy} from "../../src/TrancheStrategy.sol";
import {LockedTrancheStrategy} from "../../src/LockedTrancheStrategy.sol";
import {TrancheController} from "../../src/TrancheController.sol";
import {Hook} from "../../src/Hook.sol";
import {Authorizer} from "../../src/periphery/Authorizer.sol";
import {EmergencyAdmin} from "../../src/periphery/EmergencyAdmin.sol";
import {ITrancheStrategy} from "../../src/interfaces/ITrancheStrategy.sol";
import {TokenizedStrategy} from "@tokenized-strategy/TokenizedStrategy.sol";
import {IStrategy} from "@tokenized-strategy/interfaces/IStrategy.sol";
import {IVault} from "@yearn-vaults/interfaces/IVault.sol";
import {Roles} from "@yearn-vaults/interfaces/Roles.sol";

/// @notice Base contract with state variables and setup functions
abstract contract Base is Setup, StringUtils, Clamp, Deployer, Math {
    using DecimalPrinter for uint256;

    uint256 internal constant BLOCK_INTERVAL = 12 seconds;

    // ―――――――――――――――――――――――――― Ghosts ――――――――――――――――――――――――――

    struct Ghosts {
        uint256 totalDeposited;
        uint256 totalRedeemed;
        uint256 totalReserveFunded;
    }

    Ghosts internal ghosts;

    // ―――――――――――――――――――――――――― Actors ――――――――――――――――――――――――――

    address[] internal actors;
    address internal actor;
    address internal admin;
    TrancheHandler internal legacyHandler;

    modifier asActor() virtual {
        vm.startPrank(actor);
        _;
        vm.stopPrank();
    }

    modifier asAdmin() virtual {
        vm.startPrank(admin);
        _;
        vm.stopPrank();
    }

    // ―――――――――――――――――――――――― Contracts ―――――――――――――――――――――――――

    // Contract instances are inherited from src/test/utils/Setup.sol.

    // ―――――――――――――――――――――――――― Setup ―――――――――――――――――――――――――――

    function setup() internal {
        _setupFixtureForFizz();

        setupActors();
        legacyHandler = new TrancheHandler(
            TrancheHandler.Refs({
                controller: controller,
                hook: hook,
                asset: asset,
                riskyStrategy: IStrategy(address(riskyStrategy)),
                mainVault: mainVault,
                keeper: keeper,
                management: management,
                aTranche: address(aTranche),
                bTranche: address(bTranche),
                eTranche: address(eTranche)
            }),
            actors
        );

        _giveManagementToHandler(address(aTranche));
        _giveManagementToHandler(address(bTranche));
        _giveManagementToHandler(address(eTranche));
    }

    function _setupFixtureForFizz() internal {
        _selectFork();

        asset = _deployAsset();

        mainVault = _deployMainVault();
        mainVault.set_role(address(this), Roles.ALL);
        mainVault.set_role(keeper, Roles.REPORTING_MANAGER | Roles.DEBT_MANAGER);
        mainVault.set_deposit_limit(type(uint256).max);

        riskyStrategy = new MockStrategy(address(asset));
        IStrategy(address(riskyStrategy)).setProfitMaxUnlockTime(0);
        IStrategy(address(riskyStrategy)).setKeeper(keeper);

        mainVault.add_strategy(address(riskyStrategy));
        mainVault.update_max_debt_for_strategy(address(riskyStrategy), type(uint256).max);
        address[] memory queue = new address[](1);
        queue[0] = address(riskyStrategy);
        mainVault.set_default_queue(queue);
        mainVault.set_auto_allocate(true);
        mainVault.set_minimum_total_idle(0);
        mainVault.setProfitMaxUnlockTime(0);

        reserveVault = new MockReserveVault(address(asset));

        authorizer = new Authorizer(governance, management);
        controller = new TrancheController(address(asset), address(mainVault), address(authorizer));

        hook = new Hook(address(authorizer), address(controller));
        mainVault.set_deposit_hook(address(hook));
        mainVault.set_withdraw_hook(address(hook));

        emergencyAdmin = new EmergencyAdmin(address(authorizer));
        mainVault.set_role(address(emergencyAdmin), Roles.EMERGENCY_MANAGER | Roles.MAX_DEBT_MANAGER);

        vm.prank(governance);
        controller.setReserveVault(address(reserveVault));
        vm.startPrank(management);
        authorizer.grantRole(authorizer.KEEPER_ROLE(), keeper);
        vm.stopPrank();

        aTranche = new TrancheStrategy(
            address(asset), "Tranche A", "trA", address(controller), address(hook), address(authorizer)
        );
        bTranche = new LockedTrancheStrategy(
            address(asset), "Tranche B", "trB", address(controller), address(hook), address(authorizer), 14 days, 7 days
        );
        eTranche = new LockedTrancheStrategy(
            address(asset), "Tranche E", "trE", address(controller), address(hook), address(authorizer), 14 days, 7 days
        );

        vm.startPrank(governance);
        controller.registerTranche(address(aTranche), DEFAULT_A_TARGET_BPS, DEFAULT_A_EXCESS_BPS);
        controller.registerTranche(address(bTranche), DEFAULT_B_TARGET_BPS, DEFAULT_B_EXCESS_BPS);
        controller.registerTranche(address(eTranche), DEFAULT_E_TARGET_BPS, DEFAULT_E_EXCESS_BPS);
        vm.stopPrank();

        _configureVault(address(aTranche));
        _configureVault(address(bTranche));
        _configureVault(address(eTranche));
        _configureVault(address(mainVault));

        vm.prank(management);
        hook.setOpen(true);

        _configureTrancheForFizz(address(aTranche));
        _configureTrancheForFizz(address(bTranche));
        _configureTrancheForFizz(address(eTranche));

        vm.label(address(asset), "asset");
        vm.label(address(mainVault), "mainVault");
        vm.label(address(reserveVault), "reserveVault");
        vm.label(address(controller), "controller");
        vm.label(management, "management");
        vm.label(address(aTranche), "aTranche");
        vm.label(address(bTranche), "bTranche");
        vm.label(address(eTranche), "eTranche");
        vm.label(address(riskyStrategy), "riskyStrategy");
        vm.label(address(hook), "hook");
        vm.label(address(emergencyAdmin), "emergencyAdmin");
        vm.label(TOKENIZED_STRATEGY_ADDRESS, "tokenizedStrategy");
    }

    function _configureTrancheForFizz(address _tranche) internal {
        ITrancheStrategy t = ITrancheStrategy(_tranche);
        t.setProfitMaxUnlockTime(0);
        t.setKeeper(keeper);
        t.setEmergencyAdmin(address(emergencyAdmin));

        // Medusa deploys this harness in a context where BaseHealthCheck's
        // management-gated setters can reject even though the Foundry invariant
        // fixture accepts them. Slot 0 packs doHealthCheck at byte 0 and open at
        // byte 1; keep health checks enabled while opening fuzz deposits.
        vm.store(_tranche, bytes32(uint256(0)), bytes32(uint256(0x0101)));
    }

    function setupActors() internal {
        admin = management;
        vm.label(admin, "Admin");

        actors.push(alice);
        actors.push(bob);
        actors.push(carol);
        actors.push(eve);

        actor = actors[0];
    }

    function _selectFork() internal override {
        if (TOKENIZED_STRATEGY_ADDRESS.code.length == 0) {
            TokenizedStrategy tokenizedStrategy = new TokenizedStrategy(address(0));
            vm.etch(TOKENIZED_STRATEGY_ADDRESS, address(tokenizedStrategy).code);
        }

        require(
            keccak256(bytes(IStrategy(TOKENIZED_STRATEGY_ADDRESS).apiVersion())) == keccak256(bytes("3.1.0")),
            "BAD_TOKENIZED_VERSION"
        );
    }

    function _deployMainVault() internal override returns (IVault) {
        return IVault(address(new MockMainVault(address(asset))));
    }

    function _giveManagementToHandler(address tranche) internal {
        IStrategy(tranche).setPendingManagement(address(legacyHandler));
        vm.prank(address(legacyHandler));
        IStrategy(tranche).acceptManagement();
    }

    // ――――――――――――――――――――――――― Helpers ――――――――――――――――――――――――――

    // Maps an arbitrary address to an actor address
    function toActor(address addy) internal view returns (address) {
        return actors[uint256(uint160(addy)) % actors.length];
    }

    // Maps an arbitrary address to an actor address that is different from the current actor
    function toActorNotCurrent(address addy) internal view returns (address) {
        address _actor = actors[uint256(uint160(addy)) % actors.length];
        if (_actor == actor) {
            _actor = actors[(uint256(uint160(addy)) + 1) % actors.length];
        }
        return _actor;
    }

    function toRegisteredTranche(address seed) internal view returns (address) {
        uint256 index = uint256(uint160(seed)) % 3;
        if (index == 0) return address(aTranche);
        if (index == 1) return address(bTranche);
        return address(eTranche);
    }

    function toLimitTarget(address seed) internal view returns (address) {
        uint256 index = uint256(uint160(seed)) % 4;
        if (index == 0) return address(aTranche);
        if (index == 1) return address(bTranche);
        if (index == 2) return address(eTranche);
        return address(mainVault);
    }

    // Sums the native token balances of all actors
    function sumActorsBalances() internal view returns (uint256 sumOfBalances) {
        for (uint256 i; i < actors.length; i++) {
            sumOfBalances += actors[i].balance;
        }
    }

    // Sums the ERC-20 token balances of all actors for a given token
    function sumActorsERC20Balances(address _token) internal view returns (uint256 sumOfBalances) {
        for (uint256 i; i < actors.length; i++) {
            bytes memory data = abi.encodeWithSignature("balanceOf(address)", actors[i]);
            (bool success, bytes memory result) = _token.staticcall(data);
            require(success, "sumActorsERC20Balances: failed to get balance");
            sumOfBalances += abi.decode(result, (uint256));
        }
    }

    function skipBlocks(uint256 blocks) internal {
        vm.roll(block.number + blocks);
        vm.warp(block.timestamp + blocks * BLOCK_INTERVAL);
    }

    function skipTime(uint256 time) internal {
        uint256 blocks = (time + BLOCK_INTERVAL - 1) / BLOCK_INTERVAL;
        vm.roll(block.number + blocks);
        vm.warp(block.timestamp + time);
    }
}
