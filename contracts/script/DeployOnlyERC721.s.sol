// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";

contract DeployScript is Script {
    EncryptedERC721 public encryptedERC721;

    // Environment variables can be loaded with vm.envString, vm.envUint, vm.envAddress, etc.
    function setUp() public {
        console.log("heloooo");
    }

    function logTofile(
        string memory contractName,
        address contractAddress
    ) public {
        string memory deploymentInfo = string(
            abi.encodePacked(
                "Deployment Info:\n",
                "Network: ",
                vm.toString(block.chainid),
                "\n",
                "YourContract: ",
                vm.toString(contractAddress),
                "\n",
                "Contract Name: ",
                contractName,
                "\n"
                // Add more information as needed
            )
        );

        // Save to a file, named by the chain ID
        string memory filename = string(
            abi.encodePacked(
                "./deploymentLogs/",
                contractName,
                "-deployment-",
                vm.toString(block.chainid),
                ".txt"
            )
        );
        vm.writeFile(filename, deploymentInfo);
    }

    function run() public {
        // Get private key from environment variable for deployment
        uint256 deployerPrivateKey = vm.envUint("SEP_TEST_KEY");

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        console.log("add real address in deploy script");

        encryptedERC721 = new EncryptedERC721(
            vm.envAddress("ECDH_VERIFIER_ADDRESS"),
            vm.envAddress("ADD_DATA_VERIFIER_ADDRESS"),
            address(0)
        );

        logTofile("encryptedERC721", address(encryptedERC721));

        vm.stopBroadcast();
    }
}
