//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {MipsToken} from "./MipsToken.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract SimpleAMM is ReentrancyGuard {
    MipsToken public token;

    uint256 public ethReserve;
    uint256 public tokenReserve;

    mapping(address => uint256) public liquidity;
    uint public totalLiquidity;

    event LiquidityProvided(
        address indexed provider,
        uint256 ethAmount,
        uint256 tokenAmount
    );
    event LiquidityRemoved(
        address indexed provider,
        uint256 ethAmount,
        uint256 tokenAmount
    );
    event Swap(
        address indexed swapper,
        uint256 ethIn,
        uint256 tokenIn,
        uint256 ethOut,
        uint256 tokenOut
    );
    event Burn(address indexed burner, uint256 tokenAmount);

    constructor(address _token) {
        token = MipsToken(_token);
    }

    function addLiquidity(
        uint256 tokenAmount
    ) public payable returns (uint256 shares) {
        require(
            msg.value > 0 && tokenAmount > 0,
            "Must provide both ETH and tokens"
        );
        if (totalLiquidity == 0) {
            shares = msg.value;
        } else {
            uint256 ethShare = (msg.value * totalLiquidity) / ethReserve;
            uint256 tokenShare = (tokenAmount * totalLiquidity) / tokenReserve;
            shares = ethShare < tokenShare ? ethShare : tokenShare;
        }

        require(shares > 0, "Not enough liquidity provided");
        require(
            token.transferFrom(msg.sender, address(this), tokenAmount),
            "Token transfer failed"
        );

        ethReserve += msg.value;
        tokenReserve += tokenAmount;
        liquidity[msg.sender] += shares;
        totalLiquidity += shares;

        emit LiquidityProvided(msg.sender, msg.value, tokenAmount);
    }

    function removeLiquidity(uint256 shares) public nonReentrant returns (uint256 ethAmount, uint256 tokenAmount) {
        require(shares > 0 && shares <= liquidity[msg.sender], "Invalid shares");
        ethAmount = (shares * ethReserve) / totalLiquidity;
        tokenAmount = (shares * tokenReserve) / totalLiquidity;

        liquidity[msg.sender] -= shares;
        totalLiquidity -= shares;

        ethReserve -= ethAmount;
        tokenReserve -= tokenAmount;

        require(
            token.transfer(msg.sender, tokenAmount),
            "Token transfer failed"
        );

        (bool sent, ) = payable(msg.sender).call{value: ethAmount}("");
        require(sent, "ETH transfer failed");

        emit LiquidityRemoved(msg.sender, ethAmount, tokenAmount);
    }

    /// @notice Swap ETH for tokens with slippage protection
    /// @param minTokensOut Minimum tokens to receive (slippage protection)
    function swapEthForTokens(uint256 minTokensOut) public payable nonReentrant returns (uint256 tokensOut) {
        require(msg.value > 0, "Must send ETH to swap");
        uint256 ethInWithFee = msg.value * 997; // 0.3% fee
        uint256 numerator = ethInWithFee * tokenReserve;
        uint256 denominator = (ethReserve * 1000) + ethInWithFee;
        tokensOut = numerator / denominator;

        require(tokensOut > 0, "Not enough output tokens");
        require(tokensOut >= minTokensOut, "Slippage exceeded");
        
        ethReserve += msg.value;
        tokenReserve -= tokensOut;

        require(token.transfer(msg.sender, tokensOut), "Token transfer failed");
        emit Swap(msg.sender, msg.value, 0, 0, tokensOut);
    }

    /// @notice Swap tokens for ETH with slippage protection
    /// @param tokenAmount Amount of tokens to swap
    /// @param minEthOut Minimum ETH to receive (slippage protection)
    function swapTokensForEth(uint256 tokenAmount, uint256 minEthOut) public nonReentrant returns (uint256 ethOut) {
        require(tokenAmount > 0, "Must send tokens to swap");
        require(token.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");

        uint256 tokenInWithFee = tokenAmount * 997; // 0.3% fee
        uint256 numerator = tokenInWithFee * ethReserve;
        uint256 denominator = (tokenReserve * 1000) + tokenInWithFee;
        ethOut = numerator / denominator;

        require(ethOut > 0, "Not enough output ETH");
        require(ethOut >= minEthOut, "Slippage exceeded");
        
        tokenReserve += tokenAmount;
        ethReserve -= ethOut;

        (bool sent, ) = payable(msg.sender).call{value: ethOut}("");
        require(sent, "ETH transfer failed");
        emit Swap(msg.sender, 0, tokenAmount, ethOut, 0);
    }

    function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256 amountOut) {
        require(amountIn > 0, "Input amount must be greater than zero");
        require(reserveIn > 0 && reserveOut > 0, "Reserves must be greater than zero");

        uint256 amountInWithFee = amountIn * 997; // 0.3% fee
        uint256 numerator = amountInWithFee * reserveOut;
        uint256 denominator = (reserveIn * 1000) + amountInWithFee;
        amountOut = numerator / denominator;
    }

    function getReserves() public view returns (uint256 _ethReserve, uint256 _tokenReserve) {
        return (ethReserve, tokenReserve);
    }

    /// @notice Revert direct ETH transfers - use addLiquidity instead
    receive() external payable {
        revert("Use addLiquidity to provide ETH");
    }
}
