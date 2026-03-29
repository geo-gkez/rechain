// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

enum Role {
    USER,
    GREEN_POINT,
    TRANSPORTER,
    RECYCLING_UNIT,
    ENV_CONTROLLER,
    ADMIN
}

/// @dev On-chain identity record — only the fields needed for access control and auditing. Personal data
/// (name, email, etc.) is stored off-chain in the frontend, keyed by ethAddress.
struct User {
    address ethAddress;
    Role role;
    uint256 registeredAt;
    bool isActive;
}

enum Category {
    MOBILE,
    LAPTOP,
    TABLET,
    MONITOR,
    OTHER
}

enum RiskLevel {
    LOW,
    MEDIUM,
    HIGH
}

/// @dev Physical state of the hardware — recorded once at registration and never updated afterwards.
enum Condition {
    FUNCTIONAL,
    DAMAGED,
    HAZARDOUS
}

/// @dev Where the device is in its e-waste journey — advances with every custody transfer and is updated on each state transition.
enum LifecycleState {
    REGISTERED,
    COLLECTED,
    IN_TRANSIT,
    PROCESSED
}

enum ProcessingOutcome {
    NONE,
    RECYCLED,
    DESTROYED
}

struct Device {
    uint256 deviceId;
    string serialNumber;
    uint256 registeredAt;
    Category category;
    RiskLevel risk;
    Condition condition;
    LifecycleState lifecycleState;
    /// @dev Set once the device is registered, never changes
    address originalOwner;
    address currentCustodian;
    /// @dev Set by Transporter at pickup — which Recycling Unit receives it for processing, may be zero address if not yet assigned
    address designatedRecycler;
    uint256 disposalAt;
    /// @dev Set by Recycling Unit after processing. Defaults to NONE (the zero value) when the device is first registered.
    ProcessingOutcome processing;
}

