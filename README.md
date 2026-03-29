# ReChain - E-Waste Traceability on Ethereum

Blockchain-based system for tracking electronic waste from disposal to recycling. Built with Solidity smart contracts and a Vue 3 frontend.

**Course:** Advanced Cryptographic and Security Technologies

## Architecture

A single Solidity contract (`src/EWasteTracker.sol`) handles all logic: user registration, device registration, and the full device lifecycle. The contract deployer becomes the first Admin.

**Six roles:** Admin, User (citizen), Green Point (collection), Transporter, Recycling Unit, Environmental Controller (auditor).

**Device lifecycle:** `REGISTERED -> COLLECTED -> IN_TRANSIT -> PROCESSED`

Each state transition enforces the correct caller role and the correct current device state. All transitions are recorded as events on-chain for a permanent audit trail.

See [`docs/rechain-system-design.md`](docs/rechain-system-design.md) for the full design document.

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) (forge, cast, anvil)
- [Node.js](https://nodejs.org/) >= 20
- [MetaMask](https://metamask.io/) browser extension

## Quick Start

### 1. Build and test the contract

```bash
forge build
forge test
```

### 2. Start a local Ethereum node

```bash
anvil
```

Anvil prints 10 test accounts with private keys. Account #0 becomes the contract Admin.

### 3. Deploy the contract

```bash
forge script script/Deploy.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

Note the deployed contract address from the output.

### 4. Configure and start the frontend

```bash
cd frontend
cp .env.example .env
# Edit .env and set VITE_CONTRACT_ADDRESS to the deployed address
npm install
npm run dev
```

The app runs at `http://localhost:5173`.

### 5. Connect MetaMask

- Import Anvil test accounts using the private keys printed by `anvil`
- Account #0 is the Admin -- use it to register other accounts with their roles
- Switch between accounts in MetaMask to test different roles

## Commands

| Command | Purpose |
|---|---|
| `forge build` | Compile the contract |
| `forge test` | Run all tests |
| `forge test -vvv` | Run tests with full trace output |
| `forge fmt` | Format Solidity code |
| `cast call <addr> "getUser(address)" <user> --rpc-url http://localhost:8545` | Query a user |
| `cast call <addr> "getDevice(string)" "SN123" --rpc-url http://localhost:8545` | Query a device |

## Project Structure

```
src/
  EWasteTracker.sol    # Main contract
  DataTypes.sol        # Enums and structs
test/
  EWasteTracker.t.sol  # Forge tests
script/
  Deploy.s.sol         # Deployment script
frontend/
  src/
    App.vue            # Main app with role-based navigation
    stores/wallet.js   # MetaMask + ethers.js integration
    composables/       # useUserRole composable
    views/             # Role-specific views
docs/
  rechain-system-design.md  # Full system design document
```
