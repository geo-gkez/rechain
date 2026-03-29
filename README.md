# ReChain - E-Waste Traceability on Ethereum

Blockchain-based system for tracking electronic waste from disposal to recycling. Built with Solidity smart contracts and a Vue 3 frontend.

**Course:** Advanced Cryptographic and Security Technologies

## Architecture

A single Solidity contract (`src/EWasteTracker.sol`) handles all logic: user registration, device registration, and the full device lifecycle. The contract deployer becomes the first Admin.

**Six roles:** Admin, User (citizen), Green Point (collection), Transporter, Recycling Unit, Environmental Controller (auditor).

**Device lifecycle:** `REGISTERED -> COLLECTED -> IN_TRANSIT -> PROCESSED`

Each state transition enforces the correct caller role and the correct current device state. All transitions are recorded as events on-chain for a permanent audit trail.

See [`docs/rechain-system-design.md`](docs/rechain-system-design.md) for the full design document.

## Setup Options

### Option A: Dev Container (recommended)

The easiest way to get started. Requires [Docker](https://www.docker.com/) and [VS Code](https://code.visualstudio.com/) with the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension.

1. Open this repository in VS Code
2. When prompted, click **"Reopen in Container"** (or run `Dev Containers: Reopen in Container` from the command palette)
3. Wait for the container to build — it installs Node.js 22 and Foundry automatically
4. Ports `8545` (Anvil) and `5173` (Vue dev server) are forwarded automatically

The devcontainer includes all recommended VS Code extensions pre-installed.

### Option B: Local Setup

#### Prerequisites

| Tool | Version | Install |
|---|---|---|
| [Foundry](https://book.getfoundry.sh/getting-started/installation) | latest | `curl -L https://foundry.paradigm.xyz \| bash && foundryup` |
| [Node.js](https://nodejs.org/) | >= 20 | `nvm install 22` or download from nodejs.org |
| Browser wallet | -- | [MetaMask](https://metamask.io/), Brave Wallet, or any EIP-1193 wallet |

#### VS Code Extensions

Open the project in VS Code and accept the recommended extensions, or install manually:

| Extension | Purpose |
|---|---|
| [Hardhat Solidity](https://marketplace.visualstudio.com/items?itemName=nomicfoundation.hardhat-solidity) | Solidity language support, go-to-definition, diagnostics |
| [Solidity Visual Auditor](https://marketplace.visualstudio.com/items?itemName=tintinweb.solidity-visual-auditor) | Security audit view, call graphs, access control visualization |
| [Volar](https://marketplace.visualstudio.com/items?itemName=Vue.volar) | Vue 3 language support |
| [ESLint](https://marketplace.visualstudio.com/items?itemName=dbaeumer.vscode-eslint) | JavaScript/Vue linting |
| [Prettier](https://marketplace.visualstudio.com/items?itemName=esbenp.prettier-vscode) | Code formatting |
| [Vitest Explorer](https://marketplace.visualstudio.com/items?itemName=vitest.explorer) | Run frontend tests from the sidebar |

## Quick Start

### 1. Install dependencies

```bash
# Install frontend dependencies
cd frontend && npm install && cd ..
```

### 2. Build and test the contract

```bash
forge build
forge test
```

### 3. Start a local Ethereum node

Open a terminal and run:

```bash
anvil
```

Anvil prints 10 test accounts with private keys. Account #0 becomes the contract Admin. Keep this terminal running.

### 4. Deploy the contract

Open a second terminal:

```bash
forge script script/Deploy.s.sol \
  --rpc-url http://localhost:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

Copy the deployed contract address from the output (the line after `== Return ==`).

### 5. Configure and start the frontend

```bash
cd frontend
cp .env.example .env
```

Edit `.env` and set `VITE_CONTRACT_ADDRESS` to the deployed address:

```env
VITE_CONTRACT_ADDRESS=0x5FbDB2315678afecb367f032d93F642f64180aa3
```

Start the dev server:

```bash
npm run dev
```

The app runs at http://localhost:5173.

### 6. Set up your browser wallet

1. Open MetaMask (or your browser wallet)
2. Import Anvil test accounts using the private keys printed by `anvil`
3. The app will automatically prompt to add the "Anvil Local" network
4. **Account #0** is the Admin -- use it to register other accounts with their roles
5. Switch between accounts to test different roles

### 7. Demo walkthrough

1. **Admin (Account #0):** Register one account per role in the Admin Panel
2. **User:** Register a device (e.g. serial "SN001", category "Mobile")
3. **Green Point:** Collect the device by serial number
4. **Transporter:** Pick up the device and designate a Recycling Unit address
5. **Recycling Unit:** Process the device with outcome "Recycled" or "Destroyed"
6. **Env. Controller:** Search and audit all devices

## Commands

| Command | Purpose |
|---|---|
| `forge build` | Compile the contract |
| `forge test` | Run all tests |
| `forge test -vvv` | Run tests with full trace output |
| `forge test --match-test testFunctionName` | Run a single test |
| `forge fmt` | Format Solidity code |
| `forge fmt --check` | Check formatting (CI uses this) |
| `cd frontend && npm run dev` | Start Vue dev server |
| `cd frontend && npm run build` | Production build |
| `cast call <addr> "getUser(address)" <user> --rpc-url http://localhost:8545` | Query a user |
| `cast call <addr> "getDevice(string)" "SN123" --rpc-url http://localhost:8545` | Query a device |

## Network Configuration

The frontend defaults to Anvil (local). To use a testnet, set these in `frontend/.env`:

| Variable | Default (Anvil) | Sepolia example |
|---|---|---|
| `VITE_CHAIN_ID` | `0x7A69` | `0xaa36a7` |
| `VITE_CHAIN_NAME` | `Anvil Local` | `Sepolia` |
| `VITE_RPC_URL` | `http://localhost:8545` | `https://rpc.sepolia.org` |

## Project Structure

```
.devcontainer/
  devcontainer.json      # Dev Container config (Node 22 + Foundry)
.vscode/
  extensions.json        # Recommended VS Code extensions
  settings.json          # Editor settings (format on save, Solidity formatter)
src/
  EWasteTracker.sol      # Main contract — all logic in one file
  DataTypes.sol          # Enums and structs (Role, Device, LifecycleState, etc.)
test/
  EWasteTracker.t.sol    # Forge tests
script/
  Deploy.s.sol           # Deployment script
frontend/
  .env.example           # Environment template
  src/
    main.js              # App entry — Vue + Vuetify + Pinia setup
    App.vue              # Shell with role-based navigation
    stores/wallet.js     # Wallet connection + ethers.js contract instance
    composables/         # useUserRole — fetches role from contract
    views/
      HomeView.vue       # Landing page + wallet connect
      AdminView.vue      # Register/activate/deactivate/lookup users
      RegisterDeviceView.vue
      MyDevicesView.vue  # Role-aware — each role sees their devices
      CollectDeviceView.vue
      PickupDeviceView.vue
      ProcessDeviceView.vue
      DeviceSearchView.vue   # Audit view — all devices + search by serial
docs/
  rechain-system-design.md  # Full system design document
```
