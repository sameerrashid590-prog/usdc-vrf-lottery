// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";
import {RaffleUSDC} from "../src/RaffleUSDC.sol";

contract DeployRaffleUSDCSepolia is Script {
    uint256 private constant SUBSCRIPTION_ID =
        87438891568939578301085254738352692287562946459592251165802215219480675386125;

    address private constant VRF_COORDINATOR =
        0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B;

    bytes32 private constant GAS_LANE =
        0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae;

    // Circle USDC on Ethereum Sepolia
    address private constant USDC =
        0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238;

    uint256 private constant INTERVAL = 30;
    uint256 private constant ENTRANCE_FEE = 1_000_000; // 1 USDC; USDC has 6 decimals
    uint32 private constant CALLBACK_GAS_LIMIT = 500_000;

    function run() external returns (RaffleUSDC raffle) {
        vm.startBroadcast();

        raffle = new RaffleUSDC(
            VRF_COORDINATOR,
            SUBSCRIPTION_ID,
            GAS_LANE,
            INTERVAL,
            ENTRANCE_FEE,
            CALLBACK_GAS_LIMIT,
            USDC
        );

        vm.stopBroadcast();
    }
}
