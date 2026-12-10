// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {VRFConsumerBaseV2Plus} from
    "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from
    "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import {AutomationCompatibleInterface} from
    "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";

import {IERC20} from
    "@openzeppelin/contracts@5.1.0/token/ERC20/IERC20.sol";
import {SafeERC20} from
    "@openzeppelin/contracts@5.1.0/token/ERC20/utils/SafeERC20.sol";

contract RaffleUSDC is VRFConsumerBaseV2Plus, AutomationCompatibleInterface {
    using SafeERC20 for IERC20;

    error RaffleUSDC__UpkeepNotNeeded(
        uint256 currentBalance,
        uint256 numPlayers,
        uint256 raffleState
    );
    error RaffleUSDC__SendMoreUSDC();
    error RaffleUSDC__RaffleNotOpen();

    enum RaffleState {
        OPEN,
        CALCULATING
    }
        // Chainlink VRF settings
    uint256 private immutable i_subscriptionId;
    bytes32 private immutable i_gasLane;
    uint32 private immutable i_callbackGasLimit;

    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;

    // Raffle settings
    IERC20 private immutable i_usdc;
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_interval;

    // Values that change during the raffle
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    address[] private s_players;
    RaffleState private s_raffleState;

    // Events that let apps watch raffle activity
    event RaffleEnter(address indexed player);
    event RequestedRaffleWinner(uint256 indexed requestId);
    event WinnerPicked(address indexed player);

        constructor(
        address vrfCoordinator,
        uint256 subscriptionId,
        bytes32 gasLane,
        uint256 interval,
        uint256 entranceFee,
        uint32 callbackGasLimit,
        address usdcAddress
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_subscriptionId = subscriptionId;
        i_gasLane = gasLane;
        i_callbackGasLimit = callbackGasLimit;

        i_interval = interval;
        i_entranceFee = entranceFee;
        i_usdc = IERC20(usdcAddress);

        s_raffleState = RaffleState.OPEN;
        s_lastTimeStamp = block.timestamp;
    }

    function enterRaffle() external {
        if (s_raffleState != RaffleState.OPEN) {
            revert RaffleUSDC__RaffleNotOpen();
        }

        if (i_usdc.balanceOf(msg.sender) < i_entranceFee) {
            revert RaffleUSDC__SendMoreUSDC();
        }

        i_usdc.safeTransferFrom(
            msg.sender,
            address(this),
            i_entranceFee
        );

        s_players.push(msg.sender);
        emit RaffleEnter(msg.sender);
    }

    function checkUpkeep(bytes memory)
        public
        view
        override
        returns (bool upkeepNeeded, bytes memory)
    {
        bool isOpen = s_raffleState == RaffleState.OPEN;
        bool timePassed = block.timestamp - s_lastTimeStamp > i_interval;
        bool hasPlayers = s_players.length > 0;
        bool hasUSDC = i_usdc.balanceOf(address(this)) > 0;

        upkeepNeeded = isOpen && timePassed && hasPlayers && hasUSDC;
        return (upkeepNeeded, "");
    }

    function performUpkeep(bytes calldata) external override {
        (bool upkeepNeeded,) = checkUpkeep("");

        if (!upkeepNeeded) {
            revert RaffleUSDC__UpkeepNotNeeded(
                i_usdc.balanceOf(address(this)),
                s_players.length,
                uint256(s_raffleState)
            );
        }

        s_raffleState = RaffleState.CALCULATING;

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: i_gasLane,
                subId: i_subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: i_callbackGasLimit,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(
                    VRFV2PlusClient.ExtraArgsV1({
                        nativePayment: false
                    })
                )
            })
        );

        emit RequestedRaffleWinner(requestId);
    }

    function fulfillRandomWords(
        uint256, // requestId
        uint256[] calldata randomWords
    ) internal override {
        uint256 winnerIndex = randomWords[0] % s_players.length;
        address winner = s_players[winnerIndex];

        s_recentWinner = winner;
        s_players = new address[](0);
        s_raffleState = RaffleState.OPEN;
        s_lastTimeStamp = block.timestamp;

        uint256 prize = i_usdc.balanceOf(address(this));
        i_usdc.safeTransfer(winner, prize);

        emit WinnerPicked(winner);
    }

    function getRaffleState() external view returns (RaffleState) {
        return s_raffleState;
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }

    function getPlayer(uint256 index) external view returns (address) {
        return s_players[index];
    }

    function getLastTimeStamp() external view returns (uint256) {
        return s_lastTimeStamp;
    }

    function getInterval() external view returns (uint256) {
        return i_interval;
    }

    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getNumberOfPlayers() external view returns (uint256) {
        return s_players.length;
    }

    function getUSDCAddress() external view returns (address) {
        return address(i_usdc);
    }

    function getPrizePool() external view returns (uint256) {
        return i_usdc.balanceOf(address(this));
    }

    function getNumWords() external pure returns (uint256) {
        return NUM_WORDS;
    }

    function getRequestConfirmations() external pure returns (uint256) {
        return REQUEST_CONFIRMATIONS;
    }
}
