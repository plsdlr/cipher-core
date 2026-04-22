// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {CipherMinter} from "../src/CipherMinter.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

// Allowlist mint via CipherMinter (discounted price, ECDSA sig generated on-the-fly)
//
// forge script script/MintAllowlist.s.sol --rpc-url $SEP_RPC_URL --broadcast
//
// Required env vars:
//   SEP_TEST_KEY          -- broadcaster private key (must match the wallet being allowlisted)
//   SIGNER_PRIVATE_KEY    -- allowlist signer private key

contract MintAllowlistScript is DeploymentHelper {
    CipherMinter public cipherMinter;
    EncryptedERC721 public encryptedERC721;
    uint256 public deployerKey;
    address public recipient = vm.envAddress("RECIPIENT");

    function setUp() public {
        cipherMinter = CipherMinter(readAddressFromLog("cipherMinter"));
        encryptedERC721 = EncryptedERC721(
            readAddressFromLog("encryptedERC721")
        );
        deployerKey = getDeployerKey();
    }

    function getSigniture() internal returns (bytes memory) {
        // Build EIP-712 digest matching CipherMinter._hashTypedData:
        //  domain  = { name: "CipherMinter", version: "1", chainId, verifyingContract }
        //  message = Allowlist(address wallet=minterWallet)
        uint256 signerKey = vm.envUint("SIGNER_PRIVATE_KEY");
        address minterWallet = vm.addr(deployerKey);

        bytes32 domainSeparator = keccak256(
            abi.encode(
                keccak256(
                    "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
                ),
                keccak256("CipherMinter"),
                keccak256("1"),
                block.chainid,
                address(cipherMinter)
            )
        );
        bytes32 structHash = keccak256(
            abi.encode(keccak256("Allowlist(address wallet)"), minterWallet)
        );
        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", domainSeparator, structHash)
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, digest);
        return abi.encodePacked(r, s, v);
    }

    function getMintProof()
        internal
        pure
        returns (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        )
    {
        pA = [
            0x281ccb3b09db2ad94122dc256fe0d5716ec7e97e0bbea1999402970239415f9a,
            0x09f4de0d26519facb12e5795473556392efb4cda3b3a7a3a1e13d739b7c1dc39
        ];
        pB = [
            [
                0x26f7875ae382d169df76e8b767141c5fcd312064652111b6dacfcc4e12b7d0d0,
                0x1c12c150ff35cb3a618d96ca152e1aea4b2b685051517ecba3fa991f89437f11
            ],
            [
                0x21d8dd49743b2cbdc89e2075259ac1cbf3d8708e7e5d24b205368c5d0ed2604f,
                0x149f59738ad7bfcfe676fde020c0697653a0aff2346a04b7131ba0dc798e8523
            ]
        ];
        pC = [
            0x110cc09e02502c70ddb568353ed5c5f195ba724e563dcbfaecbf669e2752fb67,
            0x24d529ade758f19c0a54005e88c42b0972fd7316e543b504a0dbfc9771b55344
        ];
        pubSignals = [
            0x0725224b8e65c4e86ef8c2ecce7a42d38849e8f8a6701cc94a5375f21e02f71c,
            0x09ed0fdc2cc8bc5d75f3e604f89a113d80d4e965398d8189cc2a177c4446f274,
            0x0000000000000000000000000000000000000000000000000000000000000005,
            0x1733ad0d4682ce00f252ecb7e4a09936871d632317c9532b6f4d39368d441309,
            0x132f8bc1c853f6e29c4340f96d913da7edf1cc88ab9fceac05a97156f0102125,
            0x1309fc6a8c0bb6a9bb5ec403dda4bd53dad0d4456b05adac282759167f8599fe,
            0x0733de7e7ca37f73ed40a66cc826080e0bf9a33ccbf6c8c39617c5910d9cb96d,
            0x1733ad0d4682ce00f252ecb7e4a09936871d632317c9532b6f4d39368d441309,
            0x132f8bc1c853f6e29c4340f96d913da7edf1cc88ab9fceac05a97156f0102125,
            0x1309fc6a8c0bb6a9bb5ec403dda4bd53dad0d4456b05adac282759167f8599fe,
            0x0733de7e7ca37f73ed40a66cc826080e0bf9a33ccbf6c8c39617c5910d9cb96d,
            0x0725224b8e65c4e86ef8c2ecce7a42d38849e8f8a6701cc94a5375f21e02f71c,
            0x09ed0fdc2cc8bc5d75f3e604f89a113d80d4e965398d8189cc2a177c4446f274,
            0x0000000000000000000000000000000000000000000000000000000000000000
        ];
    }

    function run() public {
        address minterWallet = vm.addr(deployerKey);
        uint256 allowlistPrice = cipherMinter.ALLOWLIST_PRICE();

        console.log("Wallet being approved:", minterWallet);
        console.log("Allowlist price (wei):", allowlistPrice);

        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getMintProof();

        //bytes memory sig = getSigniture();
        bytes
            memory sig = hex"23b0615567501f1369b75ddfcc312bb314ba8eebbf7cb5e05b8d2776ad91e0d518e08f32318971f017539316888b4df14a0cdd82bd4af93e34db248ff88d85ab1c";
        vm.startBroadcast(deployerKey);
        cipherMinter.mintAllowlist{value: allowlistPrice}(
            pA,
            pB,
            pC,
            pubSignals,
            recipient,
            sig
        );
        vm.stopBroadcast();

        console.log(
            "mintAllowlist done -- tokenIds now:",
            encryptedERC721.tokenIds()
        );
    }
}
