// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract MipsToken is ERC20, Ownable {

    uint256 public constant BURN_TAX = 2; // 2%
    uint256 public constant TAX_DENOMINATOR = 100;

    /// @notice Addresses excluded from burn tax (e.g., AMM, staking contracts)
    mapping(address => bool) public isExcludedFromTax;

    /// @notice Emitted when tokens are burned as tax
    event BurnTax(address indexed from, uint256 amount);

    /// @notice Emitted when an address is added/removed from tax exclusion
    event ExclusionUpdated(address indexed account, bool excluded);

    constructor(uint256 initialSupply)
        ERC20("MipsToken", "MIPS")
        Ownable(msg.sender)
    {
        _mint(msg.sender, initialSupply);
    }

    /// @notice Add or remove an address from burn tax exclusion
    /// @param account The address to update
    /// @param excluded True to exclude from tax, false to include
    function setExcludedFromTax(address account, bool excluded) external onlyOwner {
        isExcludedFromTax[account] = excluded;
        emit ExclusionUpdated(account, excluded);
    }

    function _update(
        address from,
        address to,
        uint256 amount
    ) internal override {
        // Skip tax for mints, burns, or excluded addresses
        if (from == address(0) || to == address(0) || isExcludedFromTax[from] || isExcludedFromTax[to]) {
            super._update(from, to, amount);
            return;
        }

        uint256 burnAmount = (amount * BURN_TAX) / TAX_DENOMINATOR;
        uint256 sendAmount = amount - burnAmount;

        super._update(from, address(0), burnAmount); // burn
        super._update(from, to, sendAmount);         // transfer

        emit BurnTax(from, burnAmount);
    }
}