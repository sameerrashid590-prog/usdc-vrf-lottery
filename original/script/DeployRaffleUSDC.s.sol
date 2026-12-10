// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";

import {VRFCoordinatorV2_5Mock} from
    "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

import {MockUSDC} from "../src/MockUSDC.sol";
import {RaffleUSDC} from "../src/RaffleUSDC.sol";

contract DeployRaffleUSDC is Script {
    function run() external returns (RaffleUSDC raffle) {
        vm.startBroadcast();

        // Create the local Chainlink VRF imitation.
        VRFCoordinatorV2_5Mock vrfCoordinator =
            new VRFCoordinatorV2_5Mock(0.25 ether, 1e9, 4e15);

        // Create and fund its subscription.
        uint256 subscriptionId = vrfCoordinator.createSubscription();
        vrfCoordinator.fundSubscription(subscriptionId, 100 ether);

        // Deploy the test token and the raffle.
        MockUSDC usdc = new MockUSDC();

        raffle = new RaffleUSDC(
            address(vrfCoordinator),
            subscriptionId,
            bytes32(0),
            30,        // interval in seconds
            1_000_000, // entry fee: 1 USDC (6 decimals)
            500_000,   // callback gas limit
            address(usdc)
        );

        // Let the raffle use this VRF subscription.
        vrfCoordinator.addConsumer(subscriptionId, address(raffle));

        vm.stopBroadcast();
    }
}
