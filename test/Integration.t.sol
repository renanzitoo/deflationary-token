//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {MipsToken} from "../src/MipsToken.sol";
import {SimpleAMM} from "../src/SimpleAMM.sol";

contract MipsTokenTest is Test {
    MipsToken public mipsToken;
    SimpleAMM public simpleAMM;

    address public owner = address(0x1);
    address public user1 = address(0x2);
    address public user2 = address(0x3);

    function setUp() public {
        // Owner faz deploy e setup inicial
        vm.startPrank(owner);
        mipsToken = new MipsToken(1_000_000 * 10 ** 18);
        simpleAMM = new SimpleAMM(address(mipsToken));
        mipsToken.setExcludedFromTax(address(simpleAMM), true);
        mipsToken.transfer(user1, 100_000 * 10 ** 18);
        mipsToken.transfer(user2, 100_000 * 10 ** 18);
        vm.stopPrank();

        // ETH para usuários
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);
    }

    function test_MipsTokenBurnTax() public {
        vm.startPrank(user1);

        uint256 balanceBefore = mipsToken.balanceOf(user2);
        mipsToken.transfer(user2, 1000 * 10 ** 18); // Transfer 1000 tokens

        uint256 balanceAfter = mipsToken.balanceOf(user2);
        uint256 received = balanceAfter - balanceBefore;

        // 2% burn tax = 20 tokens burned, 980 tokens received
        uint256 expectedReceived = 980 * 10 ** 18;
        assertEq(received, expectedReceived, "Burn tax not applied correctly");

        vm.stopPrank();
    }

    function test_AMExcludedFromTax() public {
        vm.startPrank(owner);

        uint256 ammBalanceBefore = mipsToken.balanceOf(address(simpleAMM));
        mipsToken.transfer(address(simpleAMM), 1000 * 10 ** 18);

        uint256 ammBalanceAfter = mipsToken.balanceOf(address(simpleAMM));
        uint256 received = ammBalanceAfter - ammBalanceBefore;

        // Should receive full amount (no tax)
        uint256 expectedReceived = 1000 * 10 ** 18;
        assertEq(received, expectedReceived, "AMM should be excluded from tax");

        vm.stopPrank();
    }

    function test_AddLiquidity() public {
        vm.startPrank(user1);

        uint256 tokenAmount = 50_000 * 10 ** 18;
        uint256 ethAmount = 10 ether;

        // Approve AMM to transfer tokens
        mipsToken.approve(address(simpleAMM), tokenAmount);

        // Add liquidity
        uint256 shares = simpleAMM.addLiquidity{value: ethAmount}(tokenAmount);

        assertGt(shares, 0, "Should receive LP shares");
        assertEq(simpleAMM.ethReserve(), ethAmount, "ETH reserve should match");

        vm.stopPrank();
    }

    function test_RemoveLiquidity() public {
        // Setup liquidity
        vm.startPrank(user1);
        uint256 tokenAmount = 50_000 * 10 ** 18;
        uint256 ethAmount = 10 ether;

        mipsToken.approve(address(simpleAMM), tokenAmount);
        uint256 shares = simpleAMM.addLiquidity{value: ethAmount}(tokenAmount);

        // Remove liquidity
        uint256 ethBalanceBefore = user1.balance;
        uint256 tokenBalanceBefore = mipsToken.balanceOf(user1);

        simpleAMM.removeLiquidity(shares);

        uint256 ethBalanceAfter = user1.balance;
        uint256 tokenBalanceAfter = mipsToken.balanceOf(user1);

        assertGt(ethBalanceAfter, ethBalanceBefore, "Should receive ETH");
        assertGt(
            tokenBalanceAfter,
            tokenBalanceBefore,
            "Should receive tokens"
        );

        vm.stopPrank();
    }

    function test_SwapEthForTokensWithSlippage() public {
        // Setup liquidity
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        // Test swap with slippage protection
        vm.startPrank(user2);
        uint256 minTokensOut = 1000 * 10 ** 18;

        uint256 tokensReceived = simpleAMM.swapEthForTokens{value: 1 ether}(
            minTokensOut
        );

        assertGe(
            tokensReceived,
            minTokensOut,
            "Should receive at least minTokensOut"
        );

        vm.stopPrank();
    }

    function test_MinimumLiquidity() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        vm.startPrank(user2);
        uint256 minTokensOut = 1000 * 10 ** 18;

        // Attempt swap with too high minTokensOut to trigger revert
        vm.expectRevert("Slippage exceeded");
        simpleAMM.swapEthForTokens{value: 1 ether}(minTokensOut * 10); // Unrealistically high

        vm.stopPrank();
    }

    function test_HighSlippage() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 1 ether}(10_000 * 10 ** 18);
        vm.stopPrank();

        vm.startPrank(user2);
        uint256 minTokensOut = 1000 * 10 ** 18;

        // Attempt swap with minTokensOut really high to force slippage revert
        vm.expectRevert("Slippage exceeded");
        simpleAMM.swapEthForTokens{value: 0.2 ether}(minTokensOut * 5);
        vm.stopPrank();
    }

    // ─── MipsToken ────────────────────────────────────────────────────────────

    function test_OnlyOwnerCanExcludeFromTax() public {
        vm.startPrank(user1);
        vm.expectRevert();
        mipsToken.setExcludedFromTax(user2, true);
        vm.stopPrank();
    }

    function test_BurnTax_ReducesTotalSupply() public {
        uint256 supplyBefore = mipsToken.totalSupply();

        vm.startPrank(user1);
        mipsToken.transfer(user2, 1000 * 10 ** 18);
        vm.stopPrank();

        uint256 supplyAfter = mipsToken.totalSupply();
        uint256 burned = supplyBefore - supplyAfter;
        assertEq(burned, 20 * 10 ** 18, "Total supply should decrease by burn amount");
    }

    function test_ZeroTransfer_NoTax() public {
        uint256 supplyBefore = mipsToken.totalSupply();

        vm.startPrank(user1);
        mipsToken.transfer(user2, 0);
        vm.stopPrank();

        assertEq(mipsToken.totalSupply(), supplyBefore, "Zero transfer should not burn anything");
    }

    // ─── swapTokensForEth ─────────────────────────────────────────────────────

    function test_SwapTokensForEth() public {
        // Setup liquidity
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        // user2 aprova e troca tokens por ETH
        vm.startPrank(user2);
        uint256 tokenAmount = 1000 * 10 ** 18;
        mipsToken.approve(address(simpleAMM), tokenAmount);

        uint256 ethBalanceBefore = user2.balance;
        uint256 ethOut = simpleAMM.swapTokensForEth(tokenAmount, 0);

        assertGt(ethOut, 0, "Should receive ETH");
        assertGt(user2.balance, ethBalanceBefore, "ETH balance should increase");
        vm.stopPrank();
    }

    function test_SwapTokensForEth_SlippageExceeded() public {
        // Setup liquidity
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        vm.startPrank(user2);
        uint256 tokenAmount = 1000 * 10 ** 18;
        mipsToken.approve(address(simpleAMM), tokenAmount);

        // minEthOut irrealisticamente alto
        vm.expectRevert("Slippage exceeded");
        simpleAMM.swapTokensForEth(tokenAmount, 100 ether);
        vm.stopPrank();
    }

    // ─── Invariants ───────────────────────────────────────────────────────────

    function test_ConstantProductInvariant() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        (uint256 ethBefore, uint256 tokenBefore) = simpleAMM.getReserves();
        uint256 kBefore = ethBefore * tokenBefore;

        vm.startPrank(user2);
        simpleAMM.swapEthForTokens{value: 1 ether}(0);
        vm.stopPrank();

        (uint256 ethAfter, uint256 tokenAfter) = simpleAMM.getReserves();
        uint256 kAfter = ethAfter * tokenAfter;

        // k deve crescer levemente devido à taxa de 0.3%
        assertGe(kAfter, kBefore, "Constant product k should not decrease after swap");
    }

    function test_LiquidityShares_Proportional() public {
        // user1 adiciona liquidez inicial
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        uint256 sharesUser1 = simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        // user2 adiciona mesma proporção de liquidez
        vm.startPrank(user2);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        uint256 sharesUser2 = simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        assertEq(sharesUser1, sharesUser2, "Equal liquidity should yield equal shares");
    }

    // ─── Reverts ─────────────────────────────────────────────────────────────

    function test_AddLiquidity_RevertZeroETH() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        vm.expectRevert("Must provide both ETH and tokens");
        simpleAMM.addLiquidity{value: 0}(50_000 * 10 ** 18);
        vm.stopPrank();
    }

    function test_RemoveLiquidity_RevertExceedShares() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        uint256 shares = simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);

        vm.expectRevert("Invalid shares");
        simpleAMM.removeLiquidity(shares + 1);
        vm.stopPrank();
    }

    function test_SwapEthForTokens_RevertZeroETH() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.expectRevert("Must send ETH to swap");
        simpleAMM.swapEthForTokens{value: 0}(0);
        vm.stopPrank();
    }

    function test_DirectEthTransfer_Reverts() public {
        vm.startPrank(user1);
        (bool success, ) = address(simpleAMM).call{value: 1 ether}("");
        assertFalse(success, "Direct ETH transfer should revert");
        vm.stopPrank();
    }

    // ─── getAmountOut ─────────────────────────────────────────────────────────

    function test_GetAmountOut_MatchesSwap() public {
        vm.startPrank(user1);
        mipsToken.approve(address(simpleAMM), 50_000 * 10 ** 18);
        simpleAMM.addLiquidity{value: 10 ether}(50_000 * 10 ** 18);
        vm.stopPrank();

        uint256 ethIn = 1 ether;
        (uint256 ethReserve, uint256 tokenReserve) = simpleAMM.getReserves();
        uint256 expected = simpleAMM.getAmountOut(ethIn, ethReserve, tokenReserve);

        vm.startPrank(user2);
        uint256 actual = simpleAMM.swapEthForTokens{value: ethIn}(0);
        vm.stopPrank();

        assertEq(actual, expected, "getAmountOut should match actual swap output");
    }
}
