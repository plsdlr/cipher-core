// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {CipherMinter} from "../src/CipherMinter.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

// Deployment order:
//   1. forge script script/DeployMetadata.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   2. forge script script/DeployEcdhVerifier.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   3. forge script script/DeployAddDataVerifier.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   4. forge script script/DeployEncryptedERC721.s.sol --rpc-url $SEP_RPC_URL --broadcast
//   5. forge script script/DeployCipherMinter.s.sol --rpc-url $SEP_RPC_URL --broadcast
//        (also calls setMinter on EncryptedERC721)
//   6. forge script script/DeployNightmarket.s.sol --rpc-url $SEP_RPC_URL --broadcast
//
// Required env vars:
//   SEP_TEST_KEY   - deployer private key
//   Attention!! This is hardcoded in the ERC721Cipher - ARTIST_ADDRESS make sure they are the same than in env - wallet that receives mint proceeds
//   SIGNER_ADDRESS - wallet that signs allowlist entries off-chain

contract DeployCipherMinterScript is DeploymentHelper {
    CipherMinter public cipherMinter;
    EncryptedERC721 public encryptedERC721;

    address public encryptedERC721Address;
    address public artist;
    address public signer;

    function setUp() public {
        console.log("Deploying CipherMinter contract...");

        encryptedERC721Address = readAddressFromLog("encryptedERC721");
        artist = vm.envAddress("ARTIST_ADDRESS");
        signer = vm.envAddress("SIGNER_ADDRESS");

        console.log("Loaded encryptedERC721Address:", encryptedERC721Address);
        console.log("Loaded artist:", artist);
        console.log("Loaded signer:", signer);
    }

    function run() public {
        uint256 deployerPrivateKey = getDeployerKey();

        vm.startBroadcast(deployerPrivateKey);

        // Deploy CipherMinter
        cipherMinter = new CipherMinter(encryptedERC721Address, artist, signer);
        console.log("CipherMinter deployed at:", address(cipherMinter));
        logTofile("cipherMinter", address(cipherMinter));

        // Wire CipherMinter into EncryptedERC721 — deployer must be owner
        encryptedERC721 = EncryptedERC721(encryptedERC721Address);
        encryptedERC721.setMinter(address(cipherMinter));
        console.log("setMinter called on EncryptedERC721");

        vm.stopBroadcast();
    }
}
