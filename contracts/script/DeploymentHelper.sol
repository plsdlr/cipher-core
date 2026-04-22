// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";

contract DeploymentHelper is Script {
    uint256 constant MAINNET_CHAIN_ID = 1;

    function getDeployerKey() internal view returns (uint256) {
        if (block.chainid == MAINNET_CHAIN_ID) {
            return vm.envUint("MAINNET_KEY");
        }
        return vm.envUint("SEP_TEST_KEY");
    }

    function readAddressFromLog(string memory contractName) internal view returns (address) {
        string memory filename = string(
            abi.encodePacked(
                "./deploymentLogs/",
                contractName,
                "-deployment-",
                vm.toString(block.chainid),
                ".txt"
            )
        );

        try vm.readFile(filename) returns (string memory content) {
            // Parse the file to extract the address
            // Format: "Contract Address: 0x..."
            bytes memory contentBytes = bytes(content);
            bytes memory addressPrefix = bytes("Contract Address: 0x");

            for (uint i = 0; i < contentBytes.length - addressPrefix.length; i++) {
                bool found = true;
                for (uint j = 0; j < addressPrefix.length; j++) {
                    if (contentBytes[i + j] != addressPrefix[j]) {
                        found = false;
                        break;
                    }
                }

                if (found) {
                    // Extract the 40 character hex address (without 0x)
                    bytes memory addressBytes = new bytes(40);
                    for (uint k = 0; k < 40; k++) {
                        addressBytes[k] = contentBytes[i + addressPrefix.length + k];
                    }

                    // Convert to address
                    return vm.parseAddress(string(abi.encodePacked("0x", addressBytes)));
                }
            }

            revert(string(abi.encodePacked("Could not parse address from ", filename)));
        } catch {
            revert(string(abi.encodePacked("Could not read file: ", filename, ". Make sure the contract is deployed first.")));
        }
    }

    function logTofile(
        string memory contractName,
        address contractAddress
    ) internal {
        string memory deploymentInfo = string(
            abi.encodePacked(
                "Deployment Info:\n",
                "Network: ",
                vm.toString(block.chainid),
                "\n",
                "Contract Address: ",
                vm.toString(contractAddress),
                "\n",
                "Contract Name: ",
                contractName,
                "\n"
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
}
