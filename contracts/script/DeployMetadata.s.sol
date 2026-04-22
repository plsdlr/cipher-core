// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

//   Deploy in order of dependencies:
//   1. forge script script/DeployMetadata.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   2. forge script script/DeployEcdhVerifier.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   3. forge script script/DeployAddDataVerifier.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   4. forge script script/DeployEncryptedERC721.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   5. forge script script/DeployCipherMinter.s.sol --rpc-url $SEP_RPC_URL --broadcast
//        (deploys CipherMinter and calls setMinter on EncryptedERC721)
//   6. forge script script/DeployNightmarket.s.sol --rpc-url $SEP_RPC_URL --broadcast

// forge script script/DeployMetadata.s.sol --rpc-url $SEP_RPC_URL  -vvvv --slow

import {console} from "forge-std/Script.sol";
import {renderMetadata} from "../src/Metadata.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract DeployMetadataScript is DeploymentHelper {
    renderMetadata public metadata;

    function setUp() public {
        console.log("Deploying renderMetadata contract...");
    }

    function run() public {
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy renderMetadata contract
        metadata = new renderMetadata();

        console.log("renderMetadata deployed at:", address(metadata));
        logTofile("renderMetadata", address(metadata));

        vm.stopBroadcast();
    }
}
