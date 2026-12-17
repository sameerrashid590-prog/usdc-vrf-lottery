// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

import {RaffleUSDC} from "../src/RaffleUSDC.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract RaffleUSDCTest is Test {

    VRFCoordinatorV2_5Mock private s_vrfCoordinator;
    MockUSDC private s_usdc;
    RaffleUSDC private s_raffle;

    uint256 private constant ENTRANCE_FEE = 1_000_000;
    uint256 private constant INTERVAL = 30;

    function setUp() public {

        s_vrfCoordinator =
            new VRFCoordinatorV2_5Mock(
                0.25 ether,
                1e9,
                4e15
            );

        uint256 subscriptionId =
            s_vrfCoordinator.createSubscription();

        s_vrfCoordinator.fundSubscription(
            subscriptionId,
            10 ether
        );

        s_usdc = new MockUSDC();

        s_raffle = new RaffleUSDC(
            address(s_vrfCoordinator),
            subscriptionId,
            bytes32(0),
            INTERVAL,
            ENTRANCE_FEE,
            500_000,
            address(s_usdc)
        );

        s_vrfCoordinator.addConsumer(
            subscriptionId,
            address(s_raffle)
        );
    }

    function _enter(address player) internal {

        s_usdc.mint(player, ENTRANCE_FEE);

        vm.startPrank(player);

        s_usdc.approve(
            address(s_raffle),
            ENTRANCE_FEE
        );

        s_raffle.enterRaffle();

        vm.stopPrank();
    }

    function testPlayerCanEnterByPayingUSDC() public {

        address player = makeAddr("player");

        _enter(player);

        assertEq(
            s_usdc.balanceOf(address(s_raffle)),
            ENTRANCE_FEE
        );
    }

    function testRaffleDrawPaysUSDCToItsOnlyPlayer()
        public
    {
        address player = makeAddr("player");

        _enter(player);

        vm.warp(block.timestamp + INTERVAL + 1);

        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");

        assertTrue(upkeepNeeded);

        s_raffle.performUpkeep("");

        s_vrfCoordinator.fulfillRandomWords(
            1,
            address(s_raffle)
        );

        assertEq(
            s_usdc.balanceOf(player),
            ENTRANCE_FEE
        );

        assertEq(
            s_usdc.balanceOf(address(s_raffle)),
            0
        );
    }

    function testPlayersCannotEnterWhileRaffleIsCalculating()
        public
    {
        address firstPlayer = makeAddr("firstPlayer");
        address secondPlayer = makeAddr("secondPlayer");

        _enter(firstPlayer);

        vm.warp(block.timestamp + INTERVAL + 1);

        s_raffle.performUpkeep("");

        vm.expectRevert(
            RaffleUSDC.RaffleUSDC__RaffleNotOpen.selector
        );

        vm.prank(secondPlayer);

        s_raffle.enterRaffle();
    }

    function testExactlyOneOfTwoPlayersGetsThePrize()
        public
    {
        address player1 = makeAddr("player1");
        address player2 = makeAddr("player2");

        _enter(player1);
        _enter(player2);

        vm.warp(block.timestamp + INTERVAL + 1);

        s_raffle.performUpkeep("");

        s_vrfCoordinator.fulfillRandomWords(
            1,
            address(s_raffle)
        );

        uint256 player1Balance =
            s_usdc.balanceOf(player1);

        uint256 player2Balance =
            s_usdc.balanceOf(player2);

        bool player1Won =
            player1Balance == 2 * ENTRANCE_FEE
            && player2Balance == 0;

        bool player2Won =
            player2Balance == 2 * ENTRANCE_FEE
            && player1Balance == 0;

        assertTrue(player1Won || player2Won);

        assertEq(
            s_usdc.balanceOf(address(s_raffle)),
            0
        );
    }

    function testUpkeepIsNotNeededWhenThereAreNoPlayers()
        public
    {
        vm.warp(block.timestamp + INTERVAL + 1);

        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");

        assertFalse(upkeepNeeded);
    }

    function testUpkeepIsNotNeededBeforeIntervalPasses()
        public
    {
        address player = makeAddr("player");

        _enter(player);

        (bool upkeepNeeded,) = s_raffle.checkUpkeep("");

        assertFalse(upkeepNeeded);
    }

    function testRaffleAcceptsEntriesForNextRoundAfterPayout()
        public
    {
        address firstPlayer = makeAddr("firstPlayer");
        address nextPlayer = makeAddr("nextPlayer");

        _enter(firstPlayer);

        vm.warp(block.timestamp + INTERVAL + 1);

        s_raffle.performUpkeep("");

        s_vrfCoordinator.fulfillRandomWords(
            1,
            address(s_raffle)
        );

        _enter(nextPlayer);

        assertEq(
            s_usdc.balanceOf(address(s_raffle)),
            ENTRANCE_FEE
        );
    }
}
