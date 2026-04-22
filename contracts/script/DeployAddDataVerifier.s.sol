// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {Groth16Verifier as AddDataVerifier} from "../src/groth16_verifier_addDataWithCheck.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract DeployAddDataVerifierScript is DeploymentHelper {
    AddDataVerifier public addDataVerifier;

    function setUp() public {
        console.log("Deploying AddDataVerifier contract...");
    }

    function run() public {
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy AddDataVerifier contract
        addDataVerifier = new AddDataVerifier();

        console.log("AddDataVerifier deployed at:", address(addDataVerifier));
        logTofile("addDataVerifier", address(addDataVerifier));

        vm.stopBroadcast();
    }
}