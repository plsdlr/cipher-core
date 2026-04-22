// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";
import {MockEncryptedERC721} from "../src/MockEncryptedERC721.sol";
import {renderMetadata} from "../src/Metadata.sol";
import {Groth16Verifier as EcdhPoseidonVerifier} from "../src/groth16_verifier_ecdh_poseidon_transfer_key_derivation.sol";
import {Groth16Verifier as AddDataVerifier} from "../src/groth16_verifier_addDataWithCheck.sol";

contract EncryptedERC721Test is Test {
    event VerifiedTransfer(
        uint256[2] indexed pubSignals1,
        uint256[2] indexed pubSignals2,
        uint256 indexed id
    );

    event MetadataUpdated(
        address indexed oldMetadata,
        address indexed newMetadata
    );
    event ArtistAddressUpdated(
        address indexed oldArtist,
        address indexed newArtist
    );
    event VerifiersUpdated(
        address indexed ecdhVerifier,
        address indexed addDataVerifier,
        uint256 newVersion
    );

    MockEncryptedERC721 public encryptedERC721;
    uint tokenId = 1;
    uint newTimestamp = 1232;
    address alice;
    address bob;
    address carol;

    EcdhPoseidonVerifier public ecdhVerifier;
    AddDataVerifier public addDataVerifier;
    renderMetadata public metadata;

    function setUp() public {
        ecdhVerifier = new EcdhPoseidonVerifier();
        addDataVerifier = new AddDataVerifier();
        metadata = new renderMetadata();

        encryptedERC721 = new MockEncryptedERC721(
            address(ecdhVerifier),
            address(addDataVerifier),
            address(metadata)
        );
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        carol = makeAddr("carol");
    }

    // function getMintProof()
    //     internal
    //     pure
    //     returns (
    //         uint[2] memory pA,
    //         uint[2][2] memory pB,
    //         uint[2] memory pC,
    //         uint[14] memory pubSignals
    //     )
    // {

    // }

    function getTransferProof()
        internal
        pure
        returns (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[13] memory pubSignals
        )
    {
        pA = [
            0x09607b5e4aaf09176ac2d52316e1b0e6a9adf1f5f2f0437c43d1349ca0c5cf90,
            0x0146d76a8c7d3b351bdc215e25a876996be1c1e1a63baf6843b8b9f9e30b48a0
        ];
        pB = [
            [
                0x2352e0d77acb142b2d7742cae9fd369f718c41765c19a8bf9d01713810bf4172,
                0x1939119b1ea8a298bfb1348659c321caccc0f137a69e655582d114527a314155
            ],
            [
                0x1df3f5b4c4330084e8dafd4609fa2ae177108445b127afc8b44f080b74bf39fc,
                0x1144cecb811f2128097733207eb0b1a6b26952f7cc8ed118b3810c49e562cbe9
            ]
        ];
        pC = [
            0x02cc35dad43be04f003d018a9a2c5f32e4650af8f4cac0119cc44946fc24929f,
            0x2b2ddbe12a4b6ec55104f1c42321b1f8fe7b14ffb5431a39a944297ff331cc14
        ];
        pubSignals = [
            // Public signals
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c,
            0x0000000000000000000000000000000000000000000000000000000000000006,
            0x1303c4eb98fbd5b9687d4cb2d4d6312f19460da6312058009a30b62fac0f44b5,
            0x243069c625da3aae1a562e336f748ef0f57ebad92a3a53444dc00490c5975299,
            0x0ac17080a08a20036b17fdb4b8aa5636cd46bbe7ddc3bfbc8dcc77988898aa47,
            0x299051cb11e4d0b1ff2e64a71fcd2c95684090f0f537e31ed73536b063c496b4,
            0x1733ad0d4682ce00f252ecb7e4a09936871d632317c9532b6f4d39368d441309,
            0x132f8bc1c853f6e29c4340f96d913da7edf1cc88ab9fceac05a97156f0102125,
            0x1309fc6a8c0bb6a9bb5ec403dda4bd53dad0d4456b05adac282759167f8599fe,
            0x0733de7e7ca37f73ed40a66cc826080e0bf9a33ccbf6c8c39617c5910d9cb96d,
            0x0725224b8e65c4e86ef8c2ecce7a42d38849e8f8a6701cc94a5375f21e02f71c,
            0x09ed0fdc2cc8bc5d75f3e604f89a113d80d4e965398d8189cc2a177c4446f274
        ];
    }

    function getTransferProof2()
        internal
        pure
        returns (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[13] memory pubSignals
        )
    {
        pA = [
            0x2adb313e5a00b7d5f2f86467af9865ebbbf05416d8405b17a22511c33f151c44,
            0x0294086114190f282c8b7fadb8c78785401253de158ab06c18b7cbc89f8ed75a
        ];
        pB = [
            [
                0x10721c64adad320cb5102ebe42f192434c07ec5a3a9a1f47245b06655e6d64b9,
                0x2edc50862c58302759e9ca80228b0f50f52eb13bc1743082e2ca24b09c1840d7
            ],
            [
                0x256b19de6ea5f6192952ec57851f173c324296781277d029fbff37aa65c9a881,
                0x21cdca74ac0fd389f834dee4bd8c1861aace7296ec5073443797d0734d6bc926
            ]
        ];
        pC = [
            0x001133b142b5144b90d5c1cbd735c718af0f49ed8ddf13be596e9a3f174d657a,
            0x0bcb32edeb03d46d44bb6849c6d264ddbf311b77dd3fbf58746aa57d0de2505f
        ];
        pubSignals = [
            // Public signals
            0x24dd44629fd70e1e74c7c6b079ac0df91debb7c8a0e0ca9265759f9b3de0e131,
            0x09c99980ae1e04b5a8e9b3e25740c33d984760d76ed343016166838022cec9d3,
            0x0000000000000000000000000000000000000000000000000000000000000007,
            0x20149608da566b087d2b335601ebbb71708f637371f97fa02587d18a1da1776e,
            0x230032c53dd9f9de51ad1c1bdcad0b9a2e6b6d9ce067e5ff73949a6c4ed9407d,
            0x14724ab521145079632a00e316918ccbbab71d1e77f12d418b7f0b48aa197181,
            0x249c1a2ddb86ea5ce8b06a37310b8249203a9298c671f9940c5af34f4220530a,
            0x1303c4eb98fbd5b9687d4cb2d4d6312f19460da6312058009a30b62fac0f44b5,
            0x243069c625da3aae1a562e336f748ef0f57ebad92a3a53444dc00490c5975299,
            0x0ac17080a08a20036b17fdb4b8aa5636cd46bbe7ddc3bfbc8dcc77988898aa47,
            0x299051cb11e4d0b1ff2e64a71fcd2c95684090f0f537e31ed73536b063c496b4,
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c
        ];
    }

    // Helper function to get valid mint proof data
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
            // Public signals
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

    // Helper function to get valid reCipher proof data
    function getReCipherProof()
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
            0x11af2ae15d8b0b6a98139d898e1941791169cb2a67210f97d3ed442117c9f29b,
            0x22a3ad743aed469180241fe20daeeccedf531ebaf55a7e5e4f82a863322d872a
        ];
        pB = [
            [
                0x2cbda3515dc33ec4286b47875e1ecb9b091d2d1370cbb541fabfbc2ecaa3231e,
                0x07105c7d2056e55cacc5ce94f753cf95f3b8e5a6518c1615707b80bb7ae3dda4
            ],
            [
                0x24908042484b6e12e77b8f5f6c9bd695a9e862e9d8e3daf0f948ed73e6c89270,
                0x13a8ce2dd17a12302c8922768f169968fd5d9f5e16f5c9aeaba02dacf50b21e3
            ]
        ];
        pC = [
            0x2fe2984cadafffcf5728c8ad16570842532ebac8b03285710b903c50c46d768a,
            0x2435ac9a4c5e4fffc6bb38be87f080cf9d27c047107df5f50267556d7b7c24eb
        ];
        pubSignals = [
            // Public signals
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c,
            0x0000000000000000000000000000000000000000000000000000000000000007,
            0x071052b0424d3dc338f6e97d1f5dfeae0cb45af288de52f07a5cbc496c5dde3a,
            0x14961e246afb8f05923c092553fb42977265e00a932e74439b5d264a126278ed,
            0x198cde7d16324aef087dd459e1cf6411ed895c5c77ecac1287c06e37ea8dc04c,
            0x117e693956e1e36b025e06a99490f21f5e15756dfea06a3b1876c6494b14a17e,
            0x1303c4eb98fbd5b9687d4cb2d4d6312f19460da6312058009a30b62fac0f44b5,
            0x243069c625da3aae1a562e336f748ef0f57ebad92a3a53444dc00490c5975299,
            0x0ac17080a08a20036b17fdb4b8aa5636cd46bbe7ddc3bfbc8dcc77988898aa47,
            0x299051cb11e4d0b1ff2e64a71fcd2c95684090f0f537e31ed73536b063c496b4,
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c,
            0x0000000000000000000000000000000000000000000000000000000000000001
        ];
    }

    // Assuming the struct 'note' has fields that we want to set
    function WriteToNoteMapping() public {
        // Calculate the slot for tokenId in the mapping
        bytes32 mappingSlot = bytes32(uint256(4)); // Slot 4 (slot 3 + 1 because Owned adds owner at slot 0)
        bytes32 tokenIdSlot = keccak256(abi.encode(tokenId, mappingSlot));

        // Now we can write to each field of the struct
        // Assuming the struct has fields at sequential slots

        // For the first field of the struct (offset 0)

        vm.store(
            address(encryptedERC721),
            tokenIdSlot,
            bytes32(
                uint256(
                    0x0af54d4008773855fd4c92a9bc5b62115a83f37be1ba90f340d722095c6efed4
                )
            ) // Value for first field
        );

        // For the second field (offset 1)
        vm.store(
            address(encryptedERC721),
            bytes32(uint256(tokenIdSlot) + 1),
            bytes32(
                uint256(
                    0x2ce40528a688a126f85fc0a9ea15116eb9ebb784334451c1e7a2be251e5f79d5
                )
            )
        );

        // For the second field (offset 2)
        vm.store(
            address(encryptedERC721),
            bytes32(uint256(tokenIdSlot) + 2),
            bytes32(
                uint256(
                    0x1f1dc39f24fe624c0438e945a5ab01357baeea2941adcc2bb944711d7340c224
                )
            )
        );

        // For the third field (offset 3)
        vm.store(
            address(encryptedERC721),
            bytes32(uint256(tokenIdSlot) + 3),
            bytes32(
                uint256(
                    0x1ab22d6b6798be197e21eb7513f96865251639b99af6b267712120579e438f23
                )
            )
        );
    }

    // this should fail currently because it uses old proof
    function test_verifiyMint_wrong_Data() public {
        // Format proof components correctly with invalid data
        uint[2] memory pA = [
            0x243245c5df05d656fb1e51af48d507faa9348415e2a2c051d9f68b7e5c72d827,
            0x2d6d11e2551114ebd9dce8dfcd1b20ed53c50ab58558a4d0e154ce8aa22a079f
        ];
        uint[2][2] memory pB = [
            [
                0x04b72ae85ee31637e920892762233b4e5ca5ccc78a68b414bef6316c4073008f,
                0x26775c5903ab0ee188e8197c979816a7b50bbc82b9c81fffbcd06c3078e577d7
            ],
            [
                0x08658f6eac54d9af1e2a887dbb6ee5f4b18597e0f133cd4655695f71fbfa2cba,
                0x0040f4a6c81d5f223fb8d07af6fb3be23669506f411d9055060891275b64df81
            ]
        ];
        uint[2] memory pC = [
            0x03ae8973987b9df3a1f117313c3fc51e25ee8b08b755c47c9fa4992dbaca0e3e,
            0x1271814039d734e2157aa9fb4564b3293421184a930865340d39c488ed9e4c6b
        ];
        uint[14] memory pubSignals = [
            // Invalid public signals that should fail verification
            0x0000000000000000000000000000000000000000000000000000000000000005, //0
            0x163e0c1760d838e38009e4c5ac3d5fdf65e0f62f74f8c4b03b2a46dbba79a04f, //1
            0x120b645f98ed37c03afae3238bb2e29845bd542a94cbaf984a13ad8636c2de81, //2
            0x20bce288824dea872a112019f1931053a296cdc55a63847fc5eccc3b1fb2f4d6, //3
            0x14504447ad5cc80fd94daf7d2c9d92d87c37a2883fc0169553b601513905c639, //4
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0x0000000000000000000000000000000000000000000000000000000000000000,
            0
        ];
        vm.expectRevert("Invalid Proof");
        encryptedERC721.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice);
    }

    function test_verifiyMint() public {
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getMintProof();

        uint256 tokenIds = encryptedERC721.tokenIds();
        assertEq(tokenIds, 0);
        // console.log(pA[0]);
        encryptedERC721.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice);
        uint256 tokenIds2 = encryptedERC721.tokenIds();
        assertEq(tokenIds2, 1);
    }

    function test_recipherWithoutTransferBefore() public {
        // First mint a token
        (
            uint[2] memory pA_mint,
            uint[2][2] memory pB_mint,
            uint[2] memory pC_mint,
            uint[14] memory pubSignals_mint
        ) = getMintProof();
        encryptedERC721.mint{value: 0.1 ether}(
            pA_mint,
            pB_mint,
            pC_mint,
            pubSignals_mint,
            alice
        );

        uint256 tokenIds = encryptedERC721.tokenIds();
        console.log(tokenIds);
        assertEq(tokenIds, 1);
        // console.log(pA[0]);

        //Now test reCipher with mode 1
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getReCipherProof();

        vm.startPrank(alice);
        vm.expectRevert("CAN ONLY RECIPHER ONCE AFTER TRANSFER");
        encryptedERC721.reCipher(pA, pB, pC, pubSignals, 1);
    }

    function test_recipherWithTransferBefore() public {
        // First mint a token
        (
            uint[2] memory pA_mint,
            uint[2][2] memory pB_mint,
            uint[2] memory pC_mint,
            uint[14] memory pubSignals_mint
        ) = getMintProof();
        encryptedERC721.mint{value: 0.1 ether}(
            pA_mint,
            pB_mint,
            pC_mint,
            pubSignals_mint,
            alice
        );

        uint256 tokenIds = encryptedERC721.tokenIds();
        console.log(tokenIds);
        assertEq(tokenIds, 1);
        // console.log(pA[0]);

        (
            uint[2] memory pA_transfer,
            uint[2][2] memory pB_transfer,
            uint[2] memory pC_transfer,
            uint[13] memory pubSignals_transfer
        ) = getTransferProof();

        vm.prank(bob);
        encryptedERC721.registerPublicKey(
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c
        );

        vm.prank(alice);
        encryptedERC721.verifiedTransferFrom(
            alice,
            bob,
            tokenId,
            pA_transfer,
            pB_transfer,
            pC_transfer,
            pubSignals_transfer
        );

        //Now test reCipher with mode 1
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getReCipherProof();

        vm.startPrank(bob);
        encryptedERC721.reCipher(pA, pB, pC, pubSignals, 1);

        assertTrue(encryptedERC721.getFlag(tokenId) == true, "Flag set failed");
        assertTrue(
            encryptedERC721.getTimestamp(tokenId) == 7,
            "timestamp set failed"
        );
    }

    function test_TransferWithTransferBefore() public {
        // First mint a token
        (
            uint[2] memory pA_mint,
            uint[2][2] memory pB_mint,
            uint[2] memory pC_mint,
            uint[14] memory pubSignals_mint
        ) = getMintProof();
        encryptedERC721.mint{value: 0.1 ether}(
            pA_mint,
            pB_mint,
            pC_mint,
            pubSignals_mint,
            alice
        );

        uint256 tokenIds = encryptedERC721.tokenIds();
        console.log(tokenIds);
        assertEq(tokenIds, 1);
        // console.log(pA[0]);

        (
            uint[2] memory pA_transfer,
            uint[2][2] memory pB_transfer,
            uint[2] memory pC_transfer,
            uint[13] memory pubSignals_transfer
        ) = getTransferProof();

        vm.prank(bob);
        encryptedERC721.registerPublicKey(
            0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48,
            0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c
        );

        vm.prank(alice);
        encryptedERC721.verifiedTransferFrom(
            alice,
            bob,
            tokenId,
            pA_transfer,
            pB_transfer,
            pC_transfer,
            pubSignals_transfer
        );
        (
            uint[2] memory pA_transfer2,
            uint[2][2] memory pB_transfer2,
            uint[2] memory pC_transfer2,
            uint[13] memory pubSignals_transfer2
        ) = getTransferProof2();

        vm.prank(carol);
        encryptedERC721.registerPublicKey(
            0x24dd44629fd70e1e74c7c6b079ac0df91debb7c8a0e0ca9265759f9b3de0e131,
            0x09c99980ae1e04b5a8e9b3e25740c33d984760d76ed343016166838022cec9d3
        );

        vm.prank(bob);
        encryptedERC721.verifiedTransferFrom(
            bob,
            carol,
            tokenId,
            pA_transfer2,
            pB_transfer2,
            pC_transfer2,
            pubSignals_transfer2
        );

        assertTrue(
            encryptedERC721.getFlag(tokenId) == false,
            "Flag set failed"
        );
        assertTrue(
            encryptedERC721.getTimestamp(tokenId) == 7,
            "timestamp set failed"
        );
    }

    function test_mintWithInsufficientValue() public {
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getMintProof();

        vm.expectRevert("Value doesn't match price");
        encryptedERC721.mint{value: 0.05 ether}(pA, pB, pC, pubSignals, alice);
    }

    function test_mintWithExcessiveValue() public {
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getMintProof();

        vm.expectRevert("Value doesn't match price");
        encryptedERC721.mint{value: 0.2 ether}(pA, pB, pC, pubSignals, alice);
    }

    function test_mintPaymentToArtist() public {
        (
            uint[2] memory pA,
            uint[2][2] memory pB,
            uint[2] memory pC,
            uint[14] memory pubSignals
        ) = getMintProof();

        address artist = encryptedERC721.artist();
        uint256 artistBalanceBefore = artist.balance;

        encryptedERC721.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice);

        uint256 artistBalanceAfter = artist.balance;
        assertEq(artistBalanceAfter - artistBalanceBefore, 0.1 ether);
    }

    function test_verifyEncryption() public {
        encryptedERC721.MockMint(tokenId, alice);
        assertTrue(
            encryptedERC721.ownerOf(tokenId) == alice,
            "Mock Minting Failed lol"
        );

        WriteToNoteMapping();
        vm.startPrank(bob);
        encryptedERC721.registerPublicKey(
            0x2e95bec4621b7e0b4b13b01d1b553910e32677cbffb2db820a99049773918784,
            0x15d69efb02d63d5548194e7e1b8c1066c870a67b716e4d6b764fd884111c66bf
        );
        vm.stopPrank();

        // Format proof components correctly
        uint[2] memory pA = [
            0x0bf58dbfb0838a897b4bba859c76b838f28f3864ad4a86838fd683078d19998c,
            0x18e35e83b04f6ffc6b6e4a4ea058abc25242d23cd36e4f11a42c2f8aacbb660d
        ];
        uint[2][2] memory pB = [
            [
                0x24af6e20e0f86f9d0dafe6aa205c666fac19305f92261d31538073ce3f31bbf2,
                0x26cf7eb1aa24dd5ba8d864984f8c4f67d0fad4bd276984c30957c2ccc2dab50e
            ],
            [
                0x2bf60d5fd7038aa8c60a0c72820e8d4a59e142eb73cea8fc502fc93040bef1fe,
                0x0d7b0f05d6b686c14f99d5173352b19941e0234f5835dcaa0c49862054051e89
            ]
        ];
        uint[2] memory pC = [
            0x045bc8789b04d69e923687615d86cad9dded0bdd0ada26278626b15595a14e17,
            0x279a1996f857967f134a73fd253f6b07f5cd808f5241e0b9f3169cd3ec8493db
        ];
        uint[13] memory pubSignals = [
            // Public signals
            0x2e95bec4621b7e0b4b13b01d1b553910e32677cbffb2db820a99049773918784,
            0x15d69efb02d63d5548194e7e1b8c1066c870a67b716e4d6b764fd884111c66bf,
            0x0000000000000000000000000000000000000000000000000000000000000006,
            0x2dc259d65570f213e0d7cb01ed9db3be19d69bf8df5e28b05a49173aaaf3d86f,
            0x260e208647c75f5af303f2de3a8845dd81a615e7f7c2e391e8b007e281e95f8b,
            0x2981b66753ea6b3be09e0900c8fde4164507d763b6a45ecdd8a1d8ab247f9b53,
            0x2a3a8d63bb609cc12b281bd1b7b7d7312b80c091aae0c54ba6ced6702b874a62,
            0x0af54d4008773855fd4c92a9bc5b62115a83f37be1ba90f340d722095c6efed4,
            0x2ce40528a688a126f85fc0a9ea15116eb9ebb784334451c1e7a2be251e5f79d5,
            0x1f1dc39f24fe624c0438e945a5ab01357baeea2941adcc2bb944711d7340c224,
            0x1ab22d6b6798be197e21eb7513f96865251639b99af6b267712120579e438f23,
            0x1f96c0b6161d176478377a1d4efa43685a67144a24665c43228641f7a0b5e446,
            0x0f83f8815a86676162450a258246c703b1407aa838b6fedea828d3f07411229f
        ];

        vm.startPrank(alice);
        // Call the verification function
        uint256[2] memory expectedFirstArray = [pubSignals[11], pubSignals[12]];
        uint256[2] memory expectedSecondArray = [pubSignals[0], pubSignals[1]];

        // Expect the VerifiedTransfer event to be emitted
        vm.expectEmit(true, true, true, true);
        emit VerifiedTransfer(expectedFirstArray, expectedSecondArray, tokenId);

        encryptedERC721.verifiedTransferFrom(
            alice,
            bob,
            tokenId,
            pA,
            pB,
            pC,
            pubSignals
        );

        vm.stopPrank();
        assertTrue(encryptedERC721.ownerOf(tokenId) == bob, "Transfer Failed");

        assertTrue(
            encryptedERC721.getFlag(tokenId) == false,
            "Flag set failed"
        );
        assertTrue(
            encryptedERC721.getTimestamp(tokenId) == 6,
            "timestamp set failed"
        );

        (uint256[] memory ciphertext, , ) = encryptedERC721.getEncryptedNote(
            tokenId
        );

        assertEq(
            ciphertext[0],
            0x2dc259d65570f213e0d7cb01ed9db3be19d69bf8df5e28b05a49173aaaf3d86f
        );

        assertEq(
            ciphertext[2],
            0x2981b66753ea6b3be09e0900c8fde4164507d763b6a45ecdd8a1d8ab247f9b53
        );
    }

    function test_safeTransferFromIsBlocked() public {
        encryptedERC721.MockMint(1, alice);

        vm.prank(alice);
        vm.expectRevert("Use verifiedTransferFrom instead");
        encryptedERC721.safeTransferFrom(alice, bob, 1);
    }

    function test_safeTransferFromWithDataIsBlocked() public {
        encryptedERC721.MockMint(1, alice);

        vm.prank(alice);
        vm.expectRevert("Use verifiedTransferFrom instead");
        encryptedERC721.safeTransferFrom(alice, bob, 1, "");
    }

    function test_transferFromIsBlocked() public {
        encryptedERC721.MockMint(1, alice);

        vm.prank(alice);
        vm.expectRevert("Use verifiedTransferFrom instead");
        encryptedERC721.transferFrom(alice, bob, 1);
    }

    function test_setMetadata() public {
        address newMetadata = address(0x123);
        address oldMetadata = encryptedERC721.metadata();

        vm.expectEmit(true, true, false, true);
        emit MetadataUpdated(oldMetadata, newMetadata);

        encryptedERC721.setMetadata(newMetadata);

        assertEq(encryptedERC721.metadata(), newMetadata);
    }

    function test_setMetadataRevertsForNonOwner() public {
        address newMetadata = address(0x123);

        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        encryptedERC721.setMetadata(newMetadata);
    }

    function test_setMetadataRevertsForZeroAddress() public {
        vm.expectRevert("Invalid metadata address");
        encryptedERC721.setMetadata(address(0));
    }

    function test_updateArtistAddress() public {
        address newArtist = address(0x456);
        address oldArtist = encryptedERC721.artist();

        vm.expectEmit(true, true, false, true);
        emit ArtistAddressUpdated(oldArtist, newArtist);

        encryptedERC721.updateArtistAddress(newArtist);

        assertEq(encryptedERC721.artist(), newArtist);
    }

    function test_updateArtistAddressRevertsForNonOwner() public {
        address newArtist = address(0x456);

        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        encryptedERC721.updateArtistAddress(newArtist);
    }

    function test_updateArtistAddressRevertsForZeroAddress() public {
        vm.expectRevert("Invalid artist address");
        encryptedERC721.updateArtistAddress(address(0));
    }

    function test_updateVerifiers() public {
        address newEcdhVerifier = address(0x789);
        address newAddDataVerifier = address(0xabc);
        uint256 oldVersion = encryptedERC721.verifierVersion();

        vm.expectEmit(true, true, false, true);
        emit VerifiersUpdated(
            newEcdhVerifier,
            newAddDataVerifier,
            oldVersion + 1
        );

        encryptedERC721.updateVerifiers(newEcdhVerifier, newAddDataVerifier);

        assertEq(encryptedERC721.verifierVersion(), oldVersion + 1);
    }

    function test_updateVerifiersRevertsForNonOwner() public {
        address newEcdhVerifier = address(0x789);
        address newAddDataVerifier = address(0xabc);

        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        encryptedERC721.updateVerifiers(newEcdhVerifier, newAddDataVerifier);
    }

    function test_updateVerifiersRevertsForZeroEcdhAddress() public {
        address newAddDataVerifier = address(0xabc);

        vm.expectRevert("Invalid ECDH verifier address");
        encryptedERC721.updateVerifiers(address(0), newAddDataVerifier);
    }

    function test_updateVerifiersRevertsForZeroAddDataAddress() public {
        address newEcdhVerifier = address(0x789);

        vm.expectRevert("Invalid add data verifier address");
        encryptedERC721.updateVerifiers(newEcdhVerifier, address(0));
    }

    // ============================================================
    //              registerPublicKey — Baby Jubjub validation
    // ============================================================

    // Known-good Baby Jubjub point used throughout the existing transfer tests
    uint256 constant VALID_X =
        0x231240e4d9bd59f6000f2e75cab60058d50dfbe592b1cbbc3bf45909ee510c48;
    uint256 constant VALID_Y =
        0x2e94872ce2bdc3417ab053072668f1b32ccc498b8a9881a91f35c4bf13c6f83c;

    // BN254 scalar field prime (= Baby Jubjub field prime)
    uint256 constant FIELD_PRIME =
        0x30644e72e131a029b85045b68181585d2833e84879b9709143e1f593f0000001;

    function test_registerPublicKey_valid() public {
        vm.prank(alice);
        encryptedERC721.registerPublicKey(VALID_X, VALID_Y);
        assertEq(encryptedERC721.userPublicKeys(alice, 0), VALID_X);
        assertEq(encryptedERC721.userPublicKeys(alice, 1), VALID_Y);
    }

    function test_registerPublicKey_identity_reverts() public {
        // (0, 1) is the neutral element — rejected explicitly
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(0, 1);
    }

    function test_registerPublicKey_zeroZero_reverts() public {
        // (0, 0) does not satisfy the curve equation: 0 + 0 ≠ 1
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(0, 0);
    }

    function test_registerPublicKey_arbitraryPoint_reverts() public {
        // (1, 1) does not lie on the Baby Jubjub curve
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(1, 1);
    }

    function test_registerPublicKey_xOutOfField_reverts() public {
        // x == FIELD_PRIME is out of range
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(FIELD_PRIME, VALID_Y);
    }

    function test_registerPublicKey_yOutOfField_reverts() public {
        // y == FIELD_PRIME is out of range
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(VALID_X, FIELD_PRIME);
    }

    function test_registerPublicKey_bothMaxUint_reverts() public {
        // Both coordinates are type(uint256).max — way beyond field prime
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(type(uint256).max, type(uint256).max);
    }

    function test_registerPublicKey_validXBadY_reverts() public {
        // Valid x from a real keypair, but y flipped by 1 — not on curve
        vm.prank(alice);
        vm.expectRevert("Invalid Baby Jubjub point");
        encryptedERC721.registerPublicKey(VALID_X, VALID_Y + 1);
    }
}
