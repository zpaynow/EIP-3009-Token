// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {EIP3009Token} from "../src/EIP3009Token.sol";

contract DeployEIP3009Token is Script {
    // Default deployment parameters - can be overridden via environment variables
    string constant DEFAULT_NAME = "ZeroPay Stable Token";
    string constant DEFAULT_VERSION = "1";
    string constant DEFAULT_SYMBOL = "USDS";
    uint8 constant DEFAULT_DECIMALS = 6;
    uint256 constant DEFAULT_INITIAL_SUPPLY = 1000000000 * 10 ** DEFAULT_DECIMALS; // 1 billion tokens

    function run() external returns (EIP3009Token) {
        // Read from environment variables or use defaults
        string memory name = vm.envOr("TOKEN_NAME", DEFAULT_NAME);
        string memory version = vm.envOr("TOKEN_VERSION", DEFAULT_VERSION);
        string memory symbol = vm.envOr("TOKEN_SYMBOL", DEFAULT_SYMBOL);
        uint8 decimals = uint8(vm.envOr("TOKEN_DECIMALS", uint256(DEFAULT_DECIMALS)));
        uint256 initialSupply = vm.envOr("TOKEN_INITIAL_SUPPLY", DEFAULT_INITIAL_SUPPLY);

        console.log("Deploying EIP3009Token with parameters:");
        console.log("  Name:", name);
        console.log("  Version:", version);
        console.log("  Symbol:", symbol);
        console.log("  Decimals:", decimals);
        console.log("  Initial Supply:", initialSupply);

        vm.startBroadcast();

        EIP3009Token token = new EIP3009Token(
            name,
            version,
            symbol,
            decimals,
            initialSupply
        );

        vm.stopBroadcast();

        console.log("EIP3009Token deployed at:", address(token));
        console.log("DOMAIN_SEPARATOR:", vm.toString(token.DOMAIN_SEPARATOR()));
        console.log("Deployer balance:", token.balanceOf(msg.sender));

        return token;
    }
}
