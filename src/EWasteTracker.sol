// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {User, Device, Role, Category, RiskLevel, Condition, LifecycleState, ProcessingOutcome} from "./DataTypes.sol";

contract EWasteTracker {
    // -------------------------------------------------------------------------
    // State variables
    // -------------------------------------------------------------------------

    mapping(address => User) public users;
    mapping(uint256 => Device) public devices;
    mapping(bytes32 => uint256) public serialNumberToDeviceId;

    uint256 private _nextDeviceId;

    // -------------------------------------------------------------------------
    // Events
    // -------------------------------------------------------------------------

    event UserRegistered(address indexed userAddress, Role role);

    event DeviceRegistered(
        uint256 indexed deviceId,
        address indexed originalOwner
    );
    event DeviceCollected(uint256 indexed deviceId, address indexed greenPoint);
    event DevicePickedUp(
        uint256 indexed deviceId,
        address indexed transporter,
        address indexed recycler
    );
    event DeviceProcessed(
        uint256 indexed deviceId,
        address indexed recycler,
        ProcessingOutcome outcome
    );
    event DeviceRemoved(uint256 indexed deviceId, address indexed owner);

    // -------------------------------------------------------------------------
    // Errors
    // -------------------------------------------------------------------------

    error ZeroAddress();
    error AlreadyRegistered(address userAddress);
    error NotRegistered(address userAddress);
    error Unauthorized(address caller, Role required);
    error DeviceNotFound(string serialNumber);
    error DuplicateDevice(string serialNumber);
    error InvalidSerialNumber(string serialNumber);
    error InvalidState(LifecycleState current, LifecycleState expected);
    error InvalidProcessingOutcome(ProcessingOutcome outcome);
    error NotDesignatedRecycler(address caller, address designatedRecycler);
    error NotOriginalOwner(address caller);

    // -------------------------------------------------------------------------
    // Modifiers + backing internal functions
    // -------------------------------------------------------------------------

    modifier onlyRole(Role required) {
        _onlyRole(required);
        _;
    }

    function _onlyRole(Role required) internal view {
        if (!users[msg.sender].isActive || users[msg.sender].role != required) {
            revert Unauthorized(msg.sender, required);
        }
    }

    /// @dev Point check used directly (not via a modifier) when validating a third-party address.
    function _requireRole(address userAddress, Role required) internal view {
        if (
            !users[userAddress].isActive || users[userAddress].role != required
        ) {
            revert Unauthorized(userAddress, required);
        }
    }

    modifier uniqueDevice(string memory serialNumber) {
        _uniqueDevice(serialNumber);
        _;
    }

    function _uniqueDevice(string memory serialNumber) internal view {
        bytes32 hash = _serialHash(serialNumber);
        if (serialNumberToDeviceId[hash] != 0) {
            revert DuplicateDevice(serialNumber);
        }
    }

    function _serialHash(
        string memory serialNumber
    ) internal pure returns (bytes32 hash) {
        assembly {
            hash := keccak256(add(serialNumber, 0x20), mload(serialNumber))
        }
    }

    modifier nonEmptySerial(string memory serialNumber) {
        _nonEmptySerial(serialNumber);
        _;
    }

    function _nonEmptySerial(string memory serialNumber) internal pure {
        if (bytes(serialNumber).length == 0) {
            revert InvalidSerialNumber(serialNumber);
        }
    }

    modifier nonEmptyAddress(address checkAddress) {
        _nonEmptyAddress(checkAddress);
        _;
    }

    function _nonEmptyAddress(address checkAddress) internal pure {
        if (checkAddress == address(0)) {
            revert ZeroAddress();
        }
    }

    modifier registeredUser(address userAddress) {
        _registeredUser(userAddress);
        _;
    }

    function _registeredUser(address userAddress) internal view {
        if (users[userAddress].ethAddress == address(0)) {
            revert NotRegistered(userAddress);
        }
    }

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------

    constructor() {
        _registerUser(msg.sender, Role.ADMIN);
    }

    // -------------------------------------------------------------------------
    // User domain
    // -------------------------------------------------------------------------

    /// @notice Register a new user. Only callable by an Admin.
    function registerUser(
        address userAddress,
        Role role
    ) external onlyRole(Role.ADMIN) {
        _registerUser(userAddress, role);
    }

    /// @dev Creates the User record and emits UserRegistered. Called by the constructor (no
    /// access control) and by registerUser (access-controlled). Checks that live here are
    /// invariants that must hold on every path; checks that only apply to external callers
    /// stay in the public function or its modifier.
    function _registerUser(
        address userAddress,
        Role role
    ) internal nonEmptyAddress(userAddress) {
        // ethAddress is set to userAddress on every registration and never cleared,
        // so address(0) means "no record exists here". Safer than isActive (which can
        // be toggled) and clearer than registeredAt != 0 (which answers a time question
        // to express an existence check).
        if (users[userAddress].ethAddress != address(0)) {
            revert AlreadyRegistered(userAddress);
        }

        uint256 registeredAt = block.timestamp;
        users[userAddress] = User({
            ethAddress: userAddress,
            role: role,
            registeredAt: registeredAt,
            isActive: true
        });

        emit UserRegistered(userAddress, role);
    }

    function getUser(address userAddress) external view returns (User memory) {
        return users[userAddress];
    }

    function deactivateUser(
        address userAddress
    ) external onlyRole(Role.ADMIN) registeredUser(userAddress) {
        users[userAddress].isActive = false;
    }

    // -------------------------------------------------------------------------
    // Device domain
    // -------------------------------------------------------------------------

    function registerDevice(
        string memory serialNumber,
        Category category,
        RiskLevel riskLevel,
        Condition condition
    )
        external
        onlyRole(Role.USER)
        nonEmptySerial(serialNumber)
        uniqueDevice(serialNumber)
    {
        uint256 deviceId = ++_nextDeviceId;

        devices[deviceId] = Device({
            deviceId: deviceId,
            serialNumber: serialNumber,
            registeredAt: block.timestamp,
            category: category,
            risk: riskLevel,
            lifecycleState: LifecycleState.REGISTERED,
            originalOwner: msg.sender,
            currentCustodian: msg.sender,
            designatedRecycler: address(0),
            condition: condition,
            disposalAt: 0,
            processing: ProcessingOutcome.NONE
        });

        serialNumberToDeviceId[_serialHash(serialNumber)] = deviceId;

        emit DeviceRegistered(deviceId, msg.sender);
    }

    function removeDevice(
        string memory serialNumber
    ) external onlyRole(Role.USER) nonEmptySerial(serialNumber) {
        Device storage device = _getDeviceBy(serialNumber);
        if (msg.sender != device.originalOwner) {
            revert NotOriginalOwner(msg.sender);
        }

        if (device.lifecycleState != LifecycleState.REGISTERED) {
            revert InvalidState(
                device.lifecycleState,
                LifecycleState.REGISTERED
            );
        }

        delete serialNumberToDeviceId[_serialHash(serialNumber)];
        delete devices[device.deviceId];

        emit DeviceRemoved(device.deviceId, msg.sender);
    }

    function getDevice(
        string memory serialNumber
    ) external view returns (Device memory) {
        return _getDeviceBy(serialNumber);
    }

    function _getDeviceBy(
        string memory serialNumber
    ) internal view nonEmptySerial(serialNumber) returns (Device storage) {
        uint256 deviceId = serialNumberToDeviceId[_serialHash(serialNumber)];
        if (deviceId == 0) {
            revert DeviceNotFound(serialNumber);
        }
        return devices[deviceId];
    }

    // -------------------------------------------------------------------------
    // Lifecycle domain
    // -------------------------------------------------------------------------

    function collectDevice(
        string memory serialNumber
    ) external onlyRole(Role.GREEN_POINT) {
        Device storage device = _getDeviceBy(serialNumber);
        LifecycleState nextState = LifecycleState.COLLECTED;

        _requireState(device.lifecycleState, nextState);

        device.currentCustodian = msg.sender;
        device.lifecycleState = nextState;

        emit DeviceCollected(device.deviceId, msg.sender);
    }

    function pickupDevice(
        string memory serialNumber,
        address designatedRecycler
    )
        external
        onlyRole(Role.TRANSPORTER)
        nonEmptyAddress(designatedRecycler)
        registeredUser(designatedRecycler)
    {
        Device storage device = _getDeviceBy(serialNumber);
        LifecycleState nextState = LifecycleState.IN_TRANSIT;

        _requireState(device.lifecycleState, nextState);
        _requireRole(designatedRecycler, Role.RECYCLING_UNIT);

        device.currentCustodian = msg.sender;
        device.lifecycleState = nextState;
        device.designatedRecycler = designatedRecycler;

        emit DevicePickedUp(device.deviceId, msg.sender, designatedRecycler);
    }

    function processDevice(
        string memory serialNumber,
        ProcessingOutcome processingOutcome
    ) external onlyRole(Role.RECYCLING_UNIT) {
        if (processingOutcome == ProcessingOutcome.NONE) {
            revert InvalidProcessingOutcome(processingOutcome);
        }

        Device storage device = _getDeviceBy(serialNumber);
        if (msg.sender != device.designatedRecycler) {
            revert NotDesignatedRecycler(msg.sender, device.designatedRecycler);
        }

        LifecycleState nextState = LifecycleState.PROCESSED;

        _requireState(device.lifecycleState, nextState);

        device.currentCustodian = msg.sender;
        device.lifecycleState = nextState;
        device.processing = processingOutcome;
        device.disposalAt = block.timestamp;

        emit DeviceProcessed(device.deviceId, msg.sender, device.processing);
    }

    function _requireState(
        LifecycleState currentState,
        LifecycleState nextState
    ) private pure {
        if (uint256(nextState) != uint256(currentState) + 1) {
            revert InvalidState(currentState, nextState);
        }
    }
}
