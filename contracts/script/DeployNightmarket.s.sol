// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {NFTMarketplace} from "../src/Nightmarket.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract DeployNightmarketScript is DeploymentHelper {
    NFTMarketplace public marketplace;

    address public encryptedERC721Address;

    function setUp() public {
        console.log("Deploying NFTMarketplace contract...");

        // Read address from deployment logs
        encryptedERC721Address = readAddressFromLog("encryptedERC721");

        console.log("Loaded encryptedERC721Address:", encryptedERC721Address);
    }

    function run() public {
        // Get private key from environment variable for deployment
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy NFTMarketplace contract
        marketplace = new NFTMarketplace(encryptedERC721Address);

        console.log("NFTMarketplace deployed at:", address(marketplace));
        console.log("  with encryptedERC721Address:", encryptedERC721Address);

        logTofile("nftMarketplace", address(marketplace));

        vm.stopBroadcast();
    }
}
