// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {EWasteTracker} from "../src/EWasteTracker.sol";
import {User, Role} from "../src/DataTypes.sol";

contract EWasteTrackerTest is Test {
    EWasteTracker tracker;

    function setUp() public {
        // runs before every test
        tracker = new EWasteTracker();
        tracker.registerUser(makeAddr("mary"), Role.GREEN_POINT);
    }

    function test_DeployerIsAdmin() public view {
        User memory admin = tracker.getUser(address(this));
        assertEq(admin.ethAddress, address(this));
        assertEq(uint256(admin.role), uint256(Role.ADMIN));
        assertTrue(admin.isActive);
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
        vm.prank(makeAddr("mary")); // simulate call from non-admin

        vm.expectRevert(abi.encodeWithSelector(EWasteTracker.Unauthorized.selector, makeAddr("mary"), Role.ADMIN));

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
}
