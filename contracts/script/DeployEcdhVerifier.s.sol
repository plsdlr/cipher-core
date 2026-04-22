// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {Groth16Verifier as EcdhPoseidonVerifier} from "../src/groth16_verifier_ecdh_poseidon_transfer_key_derivation.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract DeployEcdhVerifierScript is DeploymentHelper {
    EcdhPoseidonVerifier public ecdhVerifier;

    function setUp() public {
        console.log("Deploying EcdhPoseidonVerifier contract...");
    }

    function run() public {
        uint256 deployerPrivateKey = getDeployerKey();

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy EcdhPoseidonVerifier contract
        ecdhVerifier = new EcdhPoseidonVerifier();

        console.log("EcdhPoseidonVerifier deployed at:", address(ecdhVerifier));
        logTofile("ecdhVerifier", address(ecdhVerifier));

        vm.stopBroadcast();
    }
}