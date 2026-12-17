# Decentralized USDC Lottery

**Assignment 9 | Blockchain & Smart Contract Development**

## Overview

A decentralized lottery smart contract that accepts USDC entry fees, uses Chainlink Automation to initiate lottery draws, and integrates Chainlink VRF v2.5 to select a random winner.

The winner receives the USDC prize pool, and the lottery automatically opens for the next round after a successful payout.

## Technologies

- Solidity
- Foundry
- OpenZeppelin
- Chainlink VRF v2.5
- Chainlink Automation
- Ethereum Sepolia

## Configuration

| Parameter | Value |
|---|---|
| Entry fee | 1 USDC |
| Upkeep time threshold | More than 30 seconds |
| Prize currency | USDC |
| Randomness source | Chainlink VRF v2.5 |
| Winners per round | 1 |

## Core Functions

| Function | Description |
|---|---|
| `enterRaffle()` | Collects USDC and registers a player |
| `checkUpkeep()` | Checks whether the lottery is ready for a draw |
| `performUpkeep()` | Starts the draw and requests randomness |
| `fulfillRandomWords()` | Selects the winner, distributes the prize and resets the lottery |

## Project Structure

```text
src/
    RaffleUSDC.sol
    MockUSDC.sol
test/
    RaffleUSDC.t.sol
script/
    DeployRaffleUSDC.s.sol
    DeployRaffleUSDCSepolia.s.sol
foundry.toml
.env.example
.gitignore
README.md
```

## Build and Testing

Install Foundry, Forge Std, compatible Chainlink contracts and the OpenZeppelin dependencies referenced in `foundry.toml`.

Compile the project:

```bash
forge build
```

Run the automated tests:

```bash
forge test -vv
```

The project includes seven test scenarios covering player entry, prize distribution, winner selection, entry restrictions, upkeep conditions and subsequent lottery rounds.

## Deployment

Separate deployment scripts are provided for local Anvil development and Ethereum Sepolia.

The local deployment uses MockUSDC and a mock VRF coordinator.

Sepolia deployment requires an existing VRF subscription, consumer registration and funded Automation upkeep.

Configure environment variables locally using `.env.example`. Private credentials must not be committed to the repository.

## Verification Status

The revised source requires compilation and test verification with compatible dependency versions. Local mock tests do not establish successful live Chainlink integration.

This project is intended for educational and testnet use.

## Author

**Muhammad Sameer**

Blockchain & Smart Contract Development
