// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract Raffle is VRFConsumerBaseV2Plus {
    using SafeERC20 for IERC20;
    IERC20 public immutable usdc;
    bytes32 public immutable keyHash;
    uint256 public immutable subscription;
    uint256 public immutable ticket;
    uint256 public immutable interval;
    uint256 public nextDraw;
    uint256 public pending;
    uint256 public pot;
    mapping(uint256 => address) public players;
    uint256 public playerCount;
    mapping(address => uint256) public prizes;
    event Drawn(uint256 indexed requestId, address indexed winner, uint256 amount);

    constructor(address coordinator, IERC20 token, bytes32 key, uint256 sub, uint256 price, uint256 secondsPerRound)
        VRFConsumerBaseV2Plus(coordinator) {
        require(price > 0 && secondsPerRound > 0, "Invalid round");
        usdc = token;
        keyHash = key;
        subscription = sub;
        ticket = price;
        interval = secondsPerRound;
        nextDraw = block.timestamp + secondsPerRound;
    }
    function enter() external {
        require(pending == 0, "Draw pending");
        usdc.safeTransferFrom(msg.sender, address(this), ticket);
        players[playerCount++] = msg.sender;
        pot += ticket;
    }
    function ready() public view returns (bool) {
        return pending == 0 && playerCount > 0 && block.timestamp >= nextDraw;
    }
    function checkUpkeep(bytes calldata) external view returns (bool, bytes memory) {
        return (ready(), bytes(""));
    }
    function performUpkeep(bytes calldata) external {
        require(ready(), "Draw unavailable");
        pending = s_vrfCoordinator.requestRandomWords(VRFV2PlusClient.RandomWordsRequest({
            keyHash: keyHash, subId: subscription, requestConfirmations: 3,
            callbackGasLimit: 200000, numWords: 1,
            extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({nativePayment: false}))
        }));
    }
    function fulfillRandomWords(uint256 id, uint256[] calldata words) internal override {
        require(id == pending, "Unexpected request");
        address winner = players[words[0] % playerCount];
        prizes[winner] += pot;
        emit Drawn(id, winner, pot);
        pot = 0;
        pending = 0;
        nextDraw = block.timestamp + interval;
        playerCount = 0;
    }
    function claim() external {
        uint256 amount = prizes[msg.sender];
        require(amount > 0, "No prize");
        prizes[msg.sender] = 0;
        usdc.safeTransfer(msg.sender, amount);
    }
}
