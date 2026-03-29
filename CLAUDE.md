# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Solidity smart contract + Vue 3 frontend for tracking e-waste lifecycle on Ethereum.
Full architecture and design decisions: `docs/rechain-system-design.md`.

## Commands

```bash
# Build and test
forge build
forge test
forge test -vvv                          # full trace output
forge test --match-test testFunctionName # run a single test
forge fmt                                # format Solidity code
forge fmt --check                        # check formatting without changing (CI uses this)

# Local node
anvil                                    # starts on port 8545, prints 10 test accounts

# Deploy (anvil must be running)
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast

# Interact from CLI
cast call <address> "fn()" --rpc-url http://localhost:8545
cast send <address> "fn(arg)" --value <wei> --rpc-url http://localhost:8545

# Frontend
cd frontend && npm install && npm run dev   # starts on port 5173
```

## Architecture

Single contract (`src/EWasteTracker.sol`) handles all logic: user registration, device registration, and the full device lifecycle. The contract deployer becomes the first Admin in the constructor.

**Role system:** six roles defined as an enum (`ADMIN`, `USER`, `GREEN_POINT`, `TRANSPORTER`, `RECYCLING_UNIT`, `ENV_CONTROLLER`). All users share one `User` struct — the role field distinguishes them. Stored in `mapping(address => User)`.

**Device lifecycle state machine:** `REGISTERED → COLLECTED → IN_TRANSIT → PROCESSED`. Every state-changing function enforces two things via `modifier`s: correct caller role and correct current device state. A device can only be removed by its `originalOwner` and only while in `REGISTERED` state.

**Audit trail:** state transitions emit events (not stored in contract state). Events are the permanent, gas-efficient history log. The contract stores only current state.

**Off-chain boundary:** only `address`, `role`, `registeredAt`, `isActive` live on-chain. Personal data (name, email, etc.) stays in the Vue frontend's local store, keyed by Ethereum address.

## Rules

- `forge test` must pass before touching the Vue frontend
- `forge fmt` before every commit — CI runs `forge fmt --check` and will fail if unformatted
- Every state-changing function must use `onlyRole` modifier; lifecycle transitions use `_requireState()` internally
- Never add personal data fields to on-chain structs
