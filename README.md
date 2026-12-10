# USDC lottery with VRF

## Earlier Foundry exercise

The original RaffleUSDC exercise used Chainlink VRF and Automation. Its seven reported passing tests covered entry, a single winner, entry restrictions during calculation, entry into the next round, payout to the only player, and upkeep eligibility before the interval or with no players.

## Separate practice implementation

The later Raffle.sol implementation credits a winner and requires a separate claim transaction. This repository does not contain the original seven-test suite. Its instructions follow.

Players approve a USDC ticket price in the token’s smallest units. enter() collects one ticket. After the interval anyone can call performUpkeep. The VRF callback credits the entire pot to one winner, who calls claim(). Register the contract as a consumer on a funded testnet VRF v2.5 LINK subscription and configure the coordinator, key hash and upkeep for that network.

## Origin

Reconstructed practice assignment prepared from the bootcamp topic list. This version has no recorded testnet deployment.

## Build

From this folder run `npm install` and `forge build` with Node.js and Foundry installed. Use a local chain for practice.
