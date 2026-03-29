# ReChain — E-Waste Traceability System: Design Document

**Course:** Advanced Cryptographic and Security Technologies
**Date:** 2026-03-28
**Status:** Approved — ready for implementation

---

## 1. System Overview

A blockchain-based system for tracking electronic waste (e-waste) from initial disposal by a citizen through collection, transport, and final processing at a certified recycling facility. Built on Ethereum using Solidity smart contracts.

**Core principle:** Accountability through immutability. The system does not prevent unauthorized actions solely through access restriction — it makes every action permanently attributable to a registered, identified actor. On a public ledger, you cannot hide.

---

## 2. Architecture Decision: One Contract

A single smart contract handles all logic: user registration, device registration, and the full lifecycle. Multiple contracts would add inter-contract call complexity with no benefit at this scope.

The deployer of the contract automatically becomes the first Admin (set in constructor).

---

## 3. Roles

Six roles defined as a Solidity `enum`. All users share one `User` struct — the role field distinguishes them.

| Role | Description |
|---|---|
| `ADMIN` | Registers and removes users. Deployer is first Admin. |
| `USER` | Citizen who registers e-waste devices for disposal. |
| `GREEN_POINT` | Certified collection point. Collects registered devices. |
| `TRANSPORTER` | Authorized carrier. Picks up from Green Points, delivers to Recycling Units. |
| `RECYCLING_UNIT` | Certified facility. Declares final processing outcome. |
| `ENV_CONTROLLER` | Environmental auditor (e.g. Ministry of Environment). Read-only, full access. |

---

## 4. Data Structures

### 4.1 User Struct (on-chain only)

```solidity
struct User {
    address ethAddress;    // Ethereum address — also the mapping key
    Role    role;          // enum: ADMIN, USER, GREEN_POINT, TRANSPORTER, RECYCLING_UNIT, ENV_CONTROLLER
    uint    registeredAt;  // block.timestamp at registration
    bool    isActive;      // Admin can deactivate without deleting
}

mapping(address => User) public users;
```

**Personal data (name, email, phone, home address) is stored off-chain.** The Vue frontend maps Ethereum addresses to display names locally. Storing personal data on a public blockchain violates GDPR — minimum viable on-chain identity is the address + role.

### 4.2 Device Struct (on-chain)

```solidity
struct Device {
    uint            deviceId;            // auto-increment counter (starts at 1)
    string          serialNumber;        // unique ID provided by the user
    uint            registeredAt;        // block.timestamp when the device entered the system
    Category        category;            // enum: MOBILE, LAPTOP, TABLET, MONITOR, OTHER
    RiskLevel       risk;                // enum: LOW, MEDIUM, HIGH
    Condition       condition;           // enum: FUNCTIONAL, DAMAGED, HAZARDOUS
    LifecycleState  lifecycleState;      // enum: REGISTERED, COLLECTED, IN_TRANSIT, PROCESSED
    address         originalOwner;       // User who registered the device — never changes
    address         currentCustodian;    // Changes at each transfer
    address         designatedRecycler;  // Set by Transporter at pickup — which Recycling Unit receives it
    uint            disposalAt;          // block.timestamp when device reaches PROCESSED — 0 until then
    ProcessingOutcome processing;        // enum: NONE, RECYCLED, DESTROYED — set at final step
}

mapping(uint => Device) public devices;
mapping(bytes32 => uint) public serialNumberToDeviceId;  // keccak256(serialNumber) → deviceId
uint private _nextDeviceId;
```

---

## 5. State Machine

Each function enforces: (a) correct caller role, (b) correct current lifecycle state.

### 5.1 Device Lifecycle

| Function | Caller Role | Required State | New State | Notes |
|---|---|---|---|---|
| `registerDevice()` | USER | — new device — | REGISTERED | Sets originalOwner, currentCustodian, registeredAt |
| `collectDevice()` | GREEN_POINT | REGISTERED | COLLECTED | Updates currentCustodian |
| `pickupDevice()` | TRANSPORTER | COLLECTED | IN_TRANSIT | Updates currentCustodian, sets designatedRecycler |
| `processDevice()` | RECYCLING_UNIT | IN_TRANSIT | PROCESSED | Must be designatedRecycler, sets processing outcome and disposalAt |
| `removeDevice()` | USER | REGISTERED only | — deleted — | Only originalOwner can remove. Blocked once collected. |

### 5.2 User Management

| Function | Caller Role | Notes |
|---|---|---|
| `registerUser()` | ADMIN | Creates new user with specified role |
| `deactivateUser()` | ADMIN | Sets isActive to false — user cannot perform role actions |
| `activateUser()` | ADMIN | Re-activates a previously deactivated user |
| `getUser()` | any | View function — returns User struct for an address |

---

## 6. Transfer Model

**Open model** — any registered actor with the correct role can perform the relevant action on any device in the correct state. No explicit handover approval required between parties.

**Security justification:** The system operates as a permissioned network. All participants are registered and approved by the Admin. Every action records the actor's Ethereum address permanently on-chain. A "rogue" Transporter who picks up a device they shouldn't have is permanently identified as the custodian and must deliver to a legitimate Recycling Unit — there is no exit from the chain of accountability.

**One exception — the Recycling Unit:** The Transporter must designate a specific Recycling Unit (`designatedRecycler`) at pickup. Only that address can call `processDevice()`. This implements the assignment requirement that the Transporter records a route to a specific recycling facility.

---

## 7. Audit Trail: Events

Every state transition emits an event. Events are written permanently to the blockchain log but not in contract storage — they are cheaper than storage and sufficient for off-chain history reconstruction.

```solidity
event UserRegistered(address indexed userAddress, Role role);
event DeviceRegistered(uint256 indexed deviceId, address indexed originalOwner);
event DeviceCollected(uint256 indexed deviceId, address indexed greenPoint);
event DevicePickedUp(uint256 indexed deviceId, address indexed transporter, address indexed recycler);
event DeviceProcessed(uint256 indexed deviceId, address indexed recycler, ProcessingOutcome outcome);
event DeviceRemoved(uint256 indexed deviceId, address indexed owner);
```

Timestamps are not included in events because `block.timestamp` is already part of every block header and can be retrieved from event logs off-chain. This keeps events lean and avoids redundant data.

---

## 8. Access Control Pattern

Every state-changing function uses two checks, implemented as `modifier`s backed by internal functions that revert with custom errors:

```solidity
modifier onlyRole(Role required) {
    _onlyRole(required);
    _;
}

function _onlyRole(Role required) internal view {
    if (!users[msg.sender].isActive || users[msg.sender].role != required) {
        revert Unauthorized(msg.sender, required);
    }
}
```

Lifecycle transitions are enforced by `_requireState()`, which checks that the next state is exactly one step ahead:

```solidity
function _requireState(LifecycleState currentState, LifecycleState nextState) private pure {
    if (uint256(nextState) != uint256(currentState) + 1) {
        revert InvalidState(currentState, nextState);
    }
}
```

Additional modifiers: `registeredUser(address)`, `nonEmptyAddress(address)`, `nonEmptySerial(string)`, `uniqueDevice(string)`. All use custom errors instead of `require()` strings for gas efficiency and better client-side error decoding.

---

## 9. Off-Chain / On-Chain Boundary

| Data | Where |
|---|---|
| Ethereum address, role, timestamps, isActive | On-chain (contract storage) |
| Device struct fields | On-chain (contract storage) |
| Lifecycle history (full audit trail) | On-chain (event logs) |
| Name, surname, email, phone, home address | Off-chain (Vue frontend local store) |
| Extended organization descriptions | Off-chain |

In production, off-chain personal data would be stored in a database or on IPFS with the content hash stored on-chain. For this assignment, the Vue app maintains a local profile store keyed by Ethereum address.

---

## 10. What This System Does NOT Do

- It does not prevent a registered Transporter from picking up any available device — accountability replaces strict gate-keeping
- It does not store personal data on-chain — by design (GDPR)
- It does not implement multi-signature handovers — out of scope for this assignment
- It does not connect to a real Ethereum network — development uses Anvil (local node)

---

## 11. Demo Requirements (from assignment)

- Minimum 10 unique devices registered
- Minimum 2 complete end-to-end lifecycles (REGISTERED → COLLECTED → IN_TRANSIT → PROCESSED)
- All 6 roles active and demonstrated
- UI search by unique device ID

---

## 12. Technology Stack

| Layer | Technology |
|---|---|
| Smart contract | Solidity 0.8.28 |
| Dev toolchain | Foundry (forge, cast, anvil) |
| Frontend | Vue 3 + Vuetify 4 + Pinia |
| Blockchain interaction | ethers.js v6 |
| Wallet | MetaMask |
| Local node | Anvil (chain ID 31337) |

## 13. Frontend Architecture

The Vue frontend provides role-based views:

| View | Role(s) | Purpose |
|---|---|---|
| Home | all | Connect wallet, see role, navigate to dashboard |
| Admin Panel | ADMIN | Register/activate/deactivate users, lookup user, list all users |
| Register Device | USER | Register a new e-waste device |
| My Devices | USER, GREEN_POINT, TRANSPORTER, RECYCLING_UNIT | See devices in own custody |
| Collect | GREEN_POINT | Collect a registered device from a citizen |
| Pickup | TRANSPORTER | Pick up a collected device, designate recycler |
| Process | RECYCLING_UNIT | Declare final processing outcome |
| Audit Search | ENV_CONTROLLER, ADMIN | Search devices by serial, list all devices |

The frontend uses event queries (`queryFilter`) to enumerate devices, since Solidity mappings cannot be iterated. Each role's "My Devices" view filters to show only devices currently in that role's custody.
