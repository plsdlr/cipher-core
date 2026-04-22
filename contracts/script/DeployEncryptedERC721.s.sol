// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract DeployEncryptedERC721Script is DeploymentHelper {
    EncryptedERC721 public encryptedERC721;

    address public ecdhVerifierAddress;
    address public addDataVerifierAddress;
    address public metadataAddress;

    function setUp() public {
        console.log("Deploying EncryptedERC721 contract...");

        // Read addresses from deployment logs
        ecdhVerifierAddress = readAddressFromLog("ecdhVerifier");
        addDataVerifierAddress = readAddressFromLog("addDataVerifier");
        metadataAddress = readAddressFromLog("renderMetadata");

        console.log("Loaded ecdhVerifierAddress:", ecdhVerifierAddress);
        console.log("Loaded addDataVerifierAddress:", addDataVerifierAddress);
        console.log("Loaded metadataAddress:", metadataAddress);
    }

    function run() public {
        // Get private key from environment variable for deployment
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy EncryptedERC721 contract
        encryptedERC721 = new EncryptedERC721(
            ecdhVerifierAddress,
            addDataVerifierAddress,
            metadataAddress
        );

        console.log("EncryptedERC721 deployed at:", address(encryptedERC721));
        console.log("  with ecdhVerifierAddress:", ecdhVerifierAddress);
        console.log("  with addDataVerifierAddress:", addDataVerifierAddress);
        console.log("  with metadataAddress:", metadataAddress);

        logTofile("encryptedERC721", address(encryptedERC721));

        vm.stopBroadcast();
    }
}