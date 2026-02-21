//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {MipsToken} from "../src/MipsToken.sol";
import {SimpleAMM} from "../src/SimpleAMM.sol";

contract Deploy is Script {
    MipsToken public mipsToken;
    SimpleAMM public simpleAMM;

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerKey);

        // Deploy MipsToken with 1,000,000 initial supply
        uint256 initialSupply = 1_000_000 * 10 ** 18;
        mipsToken = new MipsToken(initialSupply);
        
        // Deploy SimpleAMM with MipsToken address
        simpleAMM = new SimpleAMM(address(mipsToken));

        // Exclude AMM from burn tax to prevent liquidity issues
        mipsToken.setExcludedFromTax(address(simpleAMM), true);

        vm.stopBroadcast();

        // Log deployed addresses
        string memory deploymentLog = string(abi.encodePacked(
            "=== Deployment Complete ===\n",
            "MipsToken: ", addressToString(address(mipsToken)), "\n",
            "SimpleAMM: ", addressToString(address(simpleAMM))
        ));
        console.log(deploymentLog);
    }

    function addressToString(address addr) internal pure returns (string memory) {
        bytes memory data = abi.encodePacked(addr);
        bytes memory hexChars = "0123456789abcdef";
        bytes memory result = new bytes(42);
        
        result[0] = '0';
        result[1] = 'x';
        
        for (uint256 i = 0; i < 20; i++) {
            uint8 value = uint8(data[i]);
            result[2 + i * 2] = hexChars[value >> 4];
            result[3 + i * 2] = hexChars[value & 0x0f];
        }
        
        return string(result);
    }
}
