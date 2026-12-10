// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {VRFCoordinatorV2_5Mock} from
    "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

import {RaffleUSDC} from "../src/RaffleUSDC.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract RaffleUSDCTest is Test {
    VRFCoordinatorV2_5Mock private s_vrfCoordinator;
    MockUSDC private s_usdc;
    RaffleUSDC private s_raffle;

    uint256 private s_subscriptionId;

    uint256 private constant ENTRANCE_FEE = 1_000_000; // 1 USDC (6 decimals)
    uint256 private constant INTERVAL = 30; // 30 seconds

    function setUp() public {
        // Deploy a local imitation of Chainlink VRF.
        s_vrfCoordinator = new VRFCoordinatorV2_5Mock(
            0.25 ether,
            1e9,
            4e15
        );

        // Create and fund a subscription for the raffle.
        s_subscriptionId = s_vrfCoordinator.createSubscription();
        s_vrfCoordinator.fundSubscription(s_subscriptionId, 10 ether);

        // Deploy our test USDC token.
        s_usdc = new MockUSDC();

        // Deploy the raffle, connecting it to the mock coordinator and token.
        s_raffle = new RaffleUSDC(
            address(s_vrfCoordinator),
            s_subscriptionId,
            bytes32(0),
            INTERVAL,
            ENTRANCE_FEE,
            500_000,
            address(s_usdc)
        );

        // Allow the raffle to request randomness from this subscription.
        s_vrfCoordinator.addConsumer(
            s_subscriptionId,
            address(s_raffle)
        );
    }

    function testPlayerCanEnterByPayingUSDC() public {
        address player = makeAddr("player");

        // Give the player 1 MockUSDC.
        s_usdc.mint(player, ENTRANCE_FEE);

        // The raffle needs approval before it can collect the player's USDC.
        vm.startPrank(player);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        // Confirm the raffle received the entry fee.
        assertEq(s_usdc.balanceOf(address(s_raffle)), ENTRANCE_FEE);
    }

    function testRaffleDrawPaysUSDCToItsOnlyPlayer() public {
        address player = makeAddr("player");

        s_usdc.mint(player, ENTRANCE_FEE);

        vm.startPrank(player);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        // The raffle interval is 30 seconds; move time forward by 31.
        vm.warp(block.timestamp + INTERVAL + 1);

        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");
        assertTrue(upkeepNeeded);

        // Start the draw. The mock assigns request ID 1 on this fresh setup.
        s_raffle.performUpkeep("");

        // Simulate Chainlink returning randomness for that request.
        s_vrfCoordinator.fulfillRandomWords(1, address(s_raffle));

        // With only one player, that player must win and receive the prize.
        assertEq(s_usdc.balanceOf(player), ENTRANCE_FEE);
        assertEq(s_usdc.balanceOf(address(s_raffle)), 0);
    }

    function testPlayersCannotEnterWhileRaffleIsCalculating() public {
        address firstPlayer = makeAddr("firstPlayer");
        address secondPlayer = makeAddr("secondPlayer");

        s_usdc.mint(firstPlayer, ENTRANCE_FEE);

        vm.startPrank(firstPlayer);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        vm.warp(block.timestamp + INTERVAL + 1);

        // Starts the draw and changes the raffle state to CALCULATING.
        s_raffle.performUpkeep("");

        // A new entry should fail until VRF returns the random number.
        vm.expectRevert(RaffleUSDC.RaffleUSDC__RaffleNotOpen.selector);
        vm.prank(secondPlayer);
        s_raffle.enterRaffle();
    }

    function testExactlyOneOfTwoPlayersGetsThePrize() public {
        address player1 = makeAddr("player1");
        address player2 = makeAddr("player2");

        s_usdc.mint(player1, ENTRANCE_FEE);
        s_usdc.mint(player2, ENTRANCE_FEE);

        vm.startPrank(player1);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        vm.startPrank(player2);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        vm.warp(block.timestamp + INTERVAL + 1);
        s_raffle.performUpkeep("");
        s_vrfCoordinator.fulfillRandomWords(1, address(s_raffle));

        uint256 player1Balance = s_usdc.balanceOf(player1);
        uint256 player2Balance = s_usdc.balanceOf(player2);

        bool player1Won = player1Balance == 2 * ENTRANCE_FEE
            && player2Balance == 0;
        bool player2Won = player2Balance == 2 * ENTRANCE_FEE
            && player1Balance == 0;

        assertTrue(player1Won || player2Won);
        assertEq(s_usdc.balanceOf(address(s_raffle)), 0);
    }

    function testUpkeepIsNotNeededWhenThereAreNoPlayers() public {
        vm.warp(block.timestamp + INTERVAL + 1);

        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");

        assertFalse(upkeepNeeded);
    }

    function testUpkeepIsNotNeededBeforeIntervalPasses() public {
        address player = makeAddr("player");

        s_usdc.mint(player, ENTRANCE_FEE);

        vm.startPrank(player);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        // We have not advanced time, so the 30-second interval has not passed.
        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");

        assertFalse(upkeepNeeded);
    }

    function testRaffleAcceptsEntriesForNextRoundAfterPayout() public {
        address firstPlayer = makeAddr("firstPlayer");
        address nextPlayer = makeAddr("nextPlayer");

        s_usdc.mint(firstPlayer, ENTRANCE_FEE);

        vm.startPrank(firstPlayer);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        vm.warp(block.timestamp + INTERVAL + 1);
        s_raffle.performUpkeep("");
        s_vrfCoordinator.fulfillRandomWords(1, address(s_raffle));

        // After VRF pays the winner, the raffle should be OPEN again.
        s_usdc.mint(nextPlayer, ENTRANCE_FEE);

        vm.startPrank(nextPlayer);
        s_usdc.approve(address(s_raffle), ENTRANCE_FEE);
        s_raffle.enterRaffle();
        vm.stopPrank();

        // The new round has collected its first entry fee.
        assertEq(s_usdc.balanceOf(address(s_raffle)), ENTRANCE_FEE);
    }
}
