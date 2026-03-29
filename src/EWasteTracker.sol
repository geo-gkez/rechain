// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {User, Role} from "./DataTypes.sol";

contract EWasteTracker {
    mapping(address => User) public users;

    event UserRegistered(address indexed userAddress, Role role, uint256 registeredAt);

    error ZeroAddress();
    error AlreadyRegistered(address userAddress);
    error NotRegistered(address userAddress);
    error Unauthorized(address caller, Role required);

    modifier onlyRole(Role required) {
        _onlyRole(required);
        _;
    }

    function _onlyRole(Role required) internal view {
        if (!users[msg.sender].isActive || users[msg.sender].role != required) {
            revert Unauthorized(msg.sender, required);
        }
    }

    constructor() {
        _registerUser(msg.sender, Role.ADMIN);
    }

    /// @notice Register a new user. Only callable by an Admin.
    function registerUser(address userAddress, Role role) external onlyRole(Role.ADMIN) {
        _registerUser(userAddress, role);
    }

    /// @dev Creates the User record and emits UserRegistered. Called by the constructor (no
    /// access control) and by registerUser (access-controlled). Checks that live here are
    /// invariants that must hold on every path; checks that only apply to external callers
    /// stay in the public function or its modifier.
    function _registerUser(address userAddress, Role role) internal {
        if (userAddress == address(0)) revert ZeroAddress();
        // ethAddress is set to userAddress on every registration and never cleared,
        // so address(0) means "no record exists here". Safer than isActive (which can
        // be toggled) and clearer than registeredAt != 0 (which answers a time question
        // to express an existence check).
        if (users[userAddress].ethAddress != address(0)) {
            revert AlreadyRegistered(userAddress);
        }

        uint256 registeredAt = block.timestamp;
        users[userAddress] = User({ethAddress: userAddress, role: role, registeredAt: registeredAt, isActive: true});

        emit UserRegistered(userAddress, role, registeredAt);
    }

    function getUser(address userAddress) external view returns (User memory) {
        return users[userAddress];
    }

    function deactivateUser(address userAddress) external onlyRole(Role.ADMIN) {
        if (users[userAddress].ethAddress == address(0)) {
            revert NotRegistered(userAddress);
        }

        users[userAddress].isActive = false;
    }
}
