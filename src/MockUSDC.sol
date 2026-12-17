// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {ERC20} from "@openzeppelin/contracts@5.1.0/token/ERC20/ERC20.sol";

contract MockUSDC is ERC20 {

    uint8 private constant TOKEN_DECIMALS = 6;

    constructor() ERC20("Mock USDC", "mUSDC") {
        _mint(
            msg.sender,
            1_000_000 * 10 ** TOKEN_DECIMALS
        );
    }

    function decimals()
        public
        pure
        override
        returns (uint8)
    {
        return TOKEN_DECIMALS;
    }

    function mint(
        address recipient,
        uint256 amount
    ) external {
        _mint(recipient, amount);
    }
}
