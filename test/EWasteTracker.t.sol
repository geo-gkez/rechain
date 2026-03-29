// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {EWasteTracker} from "../src/EWasteTracker.sol";
import {
    User,
    Device,
    Role,
    Category,
    RiskLevel,
    Condition,
    LifecycleState,
    ProcessingOutcome
} from "../src/DataTypes.sol";

contract EWasteTrackerTest is Test {
    EWasteTracker tracker;

    function setUp() public {
        // runs before every test
        tracker = new EWasteTracker();
        tracker.registerUser(makeAddr("mary_from_set_up"), Role.GREEN_POINT);
        tracker.registerUser(makeAddr("laura_from_set_up"), Role.USER);
        tracker.registerUser(makeAddr("tom_from_set_up"), Role.TRANSPORTER);
        tracker.registerUser(makeAddr("rachel_from_set_up"), Role.RECYCLING_UNIT);
        tracker.registerUser(makeAddr("emma_from_set_up"), Role.ENV_CONTROLLER);
    }

    // -------------------------------------------------------------------------
    // User domain
    // -------------------------------------------------------------------------

    function test_DeployerIsAdmin() public view {
        User memory admin = tracker.getUser(address(this));
        assertEq(admin.ethAddress, address(this));
        assertEq(uint256(admin.role), uint256(Role.ADMIN));
        assertTrue(admin.isActive);
    }

    function test_EnvController_IsRegistered() public {
        address emma = makeAddr("emma_from_set_up");
        User memory user = tracker.getUser(emma);
        assertEq(user.ethAddress, emma);
        assertEq(uint256(user.role), uint256(Role.ENV_CONTROLLER));
        assertTrue(user.isActive);
    }

    function test_RegisterNewUser() public {
        address newUser = makeAddr("alice");
        tracker.registerUser(newUser, Role.USER);

        User memory user = tracker.getUser(newUser);
        assertEq(user.ethAddress, newUser);
        assertEq(uint256(user.role), uint256(Role.USER));
        assertTrue(user.isActive);
    }

    function test_RegisterUser_ZeroAddress() public {
        vm.expectRevert(EWasteTracker.ZeroAddress.selector);
        tracker.registerUser(address(0), Role.USER);
    }

    function test_RegisterNewUser_NonAdmin() public {
        vm.prank(makeAddr("mary_from_set_up")); // simulate call from non-admin

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("mary_from_set_up"), Role.ADMIN)
        );

        tracker.registerUser(makeAddr("james"), Role.USER);
    }

    function test_DeactivateUser() public {
        address user = makeAddr("alice");
        tracker.registerUser(user, Role.USER);

        tracker.deactivateUser(user);

        User memory alice = tracker.getUser(user);
        assertFalse(alice.isActive);
    }

    function test_DeactivateNotRegisterUser() public {
        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.NotRegistered.selector, makeAddr("bob")));
        tracker.deactivateUser(makeAddr("bob"));
    }

    function test_ActivateUser() public {
        address user = makeAddr("alice");
        tracker.registerUser(user, Role.USER);
        tracker.deactivateUser(user);

        tracker.activateUser(user);

        User memory alice = tracker.getUser(user);
        assertTrue(alice.isActive);
    }

    // -------------------------------------------------------------------------
    // Device domain
    // -------------------------------------------------------------------------

    function test_RegisterDevice() public {
        string memory serialNumber = "SN123456";
        Device memory device = _registerDevice(serialNumber);

        assertEq(device.deviceId, 1);
        assertEq(device.serialNumber, serialNumber);
        assertEq(uint256(device.category), uint256(Category.MOBILE));
        assertEq(uint256(device.risk), uint256(RiskLevel.LOW));
        assertEq(uint256(device.condition), uint256(Condition.FUNCTIONAL));
        assertEq(device.originalOwner, makeAddr("laura_from_set_up"));
    }

    function test_RegisterDevice_DuplicateSerialNumber() public {
        string memory serialNumber = "SN123456789";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("laura_from_set_up"));
        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.DuplicateDevice.selector, serialNumber));
        tracker.registerDevice(serialNumber, Category.LAPTOP, RiskLevel.MEDIUM, Condition.DAMAGED);
    }

    function test_RegisterDevice_NonUser() public {
        vm.prank(makeAddr("mary_from_set_up")); // simulate call from non-user role

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("mary_from_set_up"), Role.USER)
        );

        tracker.registerDevice("SN654321", Category.TABLET, RiskLevel.HIGH, Condition.HAZARDOUS);
    }

    function test_RegisterDevice_NonRegisterUser() public {
        vm.prank(makeAddr("unregistered_user")); // simulate call from unregistered user

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("unregistered_user"), Role.USER)
        );

        tracker.registerDevice("SN654321", Category.TABLET, RiskLevel.HIGH, Condition.HAZARDOUS);
    }

    function test_RegisterDevice_EmptySerialNumber() public {
        vm.prank(makeAddr("laura_from_set_up")); // simulate call from user role

        string memory emptySerial = "";

        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.InvalidSerialNumber.selector, emptySerial));
        tracker.registerDevice(emptySerial, Category.OTHER, RiskLevel.MEDIUM, Condition.DAMAGED);
    }

    function test_DeviceNotFound() public {
        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.DeviceNotFound.selector, "SN000000"));
        tracker.getDevice("SN000000");
    }

    function test_RemoveDevice() public {
        string memory serialNumber = "SN123456";
        Device memory device = _registerDevice(serialNumber);

        vm.prank(device.originalOwner);
        tracker.removeDevice(serialNumber);

        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.DeviceNotFound.selector, serialNumber));
        tracker.getDevice(serialNumber);
    }

    function test_RemoveDevice_AfterCollection() public {
        string memory serialNumber = "SN123456";
        Device memory device = _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(device.originalOwner);
        vm.expectRevert(
            abi.encodeWithSelector(
                EWasteTracker.InvalidState.selector,
                uint256(LifecycleState.COLLECTED),
                uint256(LifecycleState.REGISTERED)
            )
        );
        tracker.removeDevice(serialNumber);
    }

    // -------------------------------------------------------------------------
    // Lifecycle domain
    // -------------------------------------------------------------------------

    function test_CollectDevice() public {
        string memory serialNumber = "SN123456";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);
        Device memory device = tracker.getDevice(serialNumber);
        assertEq(uint256(device.lifecycleState), uint256(LifecycleState.COLLECTED));
        assertEq(device.currentCustodian, makeAddr("mary_from_set_up"));
    }

    function test_CollectDevice_NotGreenPoint() public {
        string memory serialNumber = "SN6";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("laura_from_set_up")); // simulate call from non-green point role

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("laura_from_set_up"), Role.GREEN_POINT)
        );

        tracker.collectDevice(serialNumber);
    }

    function test_EnvController_CannotCollectDevice() public {
        string memory serialNumber = "ENV_SN1";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("emma_from_set_up"));
        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("emma_from_set_up"), Role.GREEN_POINT)
        );
        tracker.collectDevice(serialNumber);
    }

    function test_CollectDevice_WrongState() public {
        string memory serialNumber = "SN12345AA6";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber); // first collection - valid

        vm.prank(makeAddr("mary_from_set_up"));
        vm.expectRevert(
            abi.encodeWithSelector(
                EWasteTracker.InvalidState.selector,
                uint256(LifecycleState.COLLECTED),
                uint256(LifecycleState.COLLECTED)
            )
        );
        tracker.collectDevice(serialNumber); // second collection - invalid state transition
    }

    function test_PickupDevice() public {
        string memory serialNumber = "AAA3";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));
        tracker.pickupDevice(serialNumber, makeAddr("rachel_from_set_up"));

        Device memory device = tracker.getDevice(serialNumber);
        assertEq(uint256(device.lifecycleState), uint256(LifecycleState.IN_TRANSIT));
        assertEq(device.currentCustodian, makeAddr("tom_from_set_up"));
        assertEq(device.designatedRecycler, makeAddr("rachel_from_set_up"));
    }

    function test_PickupDevice_NotTransporter() public {
        string memory serialNumber = "AAA4";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("laura_from_set_up")); // simulate call from non-transporter role

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("laura_from_set_up"), Role.TRANSPORTER)
        );

        tracker.pickupDevice(serialNumber, makeAddr("rachel_from_set_up"));
    }

    function test_PickupDevice_EmptyAddress() public {
        string memory serialNumber = "AAA5";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));

        vm.expectRevert(EWasteTracker.ZeroAddress.selector);
        tracker.pickupDevice(serialNumber, address(0));
    }

    function test_PickupDevice_NonExistDesignatedRecycler() public {
        string memory serialNumber = "AAA6";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));

        vm.expectRevert(
            abi.encodeWithSelector(EWasteTracker.NotRegistered.selector, makeAddr("non_registered_recycler"))
        );

        tracker.pickupDevice(serialNumber, makeAddr("non_registered_recycler"));
    }

    function test_PickupDevice_InvalidDesignatedRecyclerRole() public {
        string memory serialNumber = "AAA6B";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));
        vm.expectRevert(
            abi.encodeWithSelector(
                EWasteTracker.Unauthorized.selector, makeAddr("emma_from_set_up"), Role.RECYCLING_UNIT
            )
        );

        tracker.pickupDevice(serialNumber, makeAddr("emma_from_set_up"));
    }

    function test_ProcessDevice() public {
        string memory serialNumber = "AAA7";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));
        tracker.pickupDevice(serialNumber, makeAddr("rachel_from_set_up"));

        vm.prank(makeAddr("rachel_from_set_up"));
        tracker.processDevice(serialNumber, ProcessingOutcome.RECYCLED);

        Device memory device = tracker.getDevice(serialNumber);
        assertEq(uint256(device.lifecycleState), uint256(LifecycleState.PROCESSED));
        assertEq(device.currentCustodian, makeAddr("rachel_from_set_up"));
        assertEq(uint256(device.processing), uint256(ProcessingOutcome.RECYCLED));
    }

    function test_ProcessDevice_NotDesignatedRecycler() public {
        string memory serialNumber = "AAA8";
        _registerDevice(serialNumber);
        tracker.registerUser(makeAddr("olivia"), Role.RECYCLING_UNIT);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));
        tracker.pickupDevice(serialNumber, makeAddr("rachel_from_set_up"));

        vm.prank(makeAddr("olivia"));
        vm.expectRevert(
            abi.encodeWithSelector(
                EWasteTracker.NotDesignatedRecycler.selector, makeAddr("olivia"), makeAddr("rachel_from_set_up")
            )
        );
        tracker.processDevice(serialNumber, ProcessingOutcome.RECYCLED);
    }

    function test_ProcessDevice_InvalidProcessingOutcome() public {
        string memory serialNumber = "AAA9";
        _registerDevice(serialNumber);

        vm.prank(makeAddr("mary_from_set_up"));
        tracker.collectDevice(serialNumber);

        vm.prank(makeAddr("tom_from_set_up"));
        tracker.pickupDevice(serialNumber, makeAddr("rachel_from_set_up"));

        vm.prank(makeAddr("rachel_from_set_up"));
        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.InvalidProcessingOutcome.selector, ProcessingOutcome.NONE));
        tracker.processDevice(serialNumber, ProcessingOutcome.NONE);
    }

    // -------------------------------------------------------------------------
    // Helpers
    // -------------------------------------------------------------------------

    function _registerDevice(string memory serialNumber) private returns (Device memory) {
        vm.prank(makeAddr("laura_from_set_up")); // simulate call from user role
        tracker.registerDevice(serialNumber, Category.MOBILE, RiskLevel.LOW, Condition.FUNCTIONAL);

        return tracker.getDevice(serialNumber);
    }
}
