//SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {MipsToken} from "../src/MipsToken.sol";
import {SimpleAMM} from "../src/SimpleAMM.sol";

contract DeploySimpleAMM is Script {
  uint256 public constant INITIAL_SUPPLY = 1_000_000 * 10 ** 18;
  uint256 public constant INITIAL_ETH_LIQUIDITY = 10 ether;
  uint256 public constant INITIAL_LIQUIDITY_TOKENS = 500_000 * 10 ** 18;

  function run() external returns (MipsToken, SimpleAMM) {
    uint256 deployerKey = vm.envUint("PRIVATE_KEY");
    vm.startBroadcast(deployerKey);

    // Deploy MipsToken
    MipsToken token = new MipsToken(INITIAL_SUPPLY);

    // Deploy SimpleAMM with the address of the MipsToken
    SimpleAMM amm = new SimpleAMM(address(token));

    // Exclude AMM from burn tax so liquidity is added without losing tokens
    token.setExcludedFromTax(address(amm), true);

    // Approve the AMM to spend tokens on behalf of the deployer
    token.approve(address(amm), INITIAL_LIQUIDITY_TOKENS);

    // Add initial liquidity to the AMM
    amm.addLiquidity{value: INITIAL_ETH_LIQUIDITY}(INITIAL_LIQUIDITY_TOKENS);

    vm.stopBroadcast();

    return (token, amm);
  }
}
