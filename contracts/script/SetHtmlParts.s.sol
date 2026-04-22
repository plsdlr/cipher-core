// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {renderMetadata} from "../src/Metadata.sol";
import {HtmlParts} from "../src/HtmlParts.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract SetHtmlPartsScript is DeploymentHelper, HtmlParts {
    renderMetadata public metadata;

    function setUp() public {
        console.log("Setting HTML parts in Metadata contract...");

        // Read metadata contract address from deployment logs
        address metadataAddress = readAddressFromLog("renderMetadata");
        metadata = renderMetadata(metadataAddress);

        console.log("Loaded metadata contract at:", metadataAddress);
    }

    function run() public {
        // Get private key from environment variable for deployment
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        console.log("Setting HTML parts...");

        // Set the HTML parts using the values from HtmlParts contract
        metadata.setHexStrings([PART1, PART2, PART3, PART4]);

        console.log("HTML parts set successfully!");
        console.log("PART1 length:", PART1.length);
        console.log("PART2 length:", PART2.length);
        console.log("PART3 length:", PART3.length);
        console.log("PART4 length:", PART4.length);

        vm.stopBroadcast();
    }
}
