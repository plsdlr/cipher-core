pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {NFTMarketplace} from "../src/Nightmarket.sol";

import {EncryptedERC721} from "../src/EncryptedERC721.sol";
import {MockEncryptedERC721} from "../src/MockEncryptedERC721.sol";
import {renderMetadata} from "../src/Metadata.sol";
import {Groth16Verifier as EcdhPoseidonVerifier} from "../src/groth16_verifier_ecdh_poseidon_transfer_key_derivation.sol";
import {Groth16Verifier as AddDataVerifier} from "../src/groth16_verifier_addDataWithCheck.sol";

contract NFTMarketplaceTest is Test {
    MockEncryptedERC721 public encryptedERC721;
    NFTMarketplace public marketplace;
    address alice;
    address bob;
    address carol;

    EcdhPoseidonVerifier public ecdhVerifier;
    AddDataVerifier public addDataVerifier;
    renderMetadata public metadata;

    uint256 constant OFFER_PRICE_1 = 1 ether;
    uint256 constant OFFER_PRICE_2 = 2 ether;
    uint256 constant OFFER_PRICE_3 = 0.5 ether;

    uint256 constant tokenId = 1;

    function setUp() public {
        ecdhVerifier = new EcdhPoseidonVerifier();
        addDataVerifier = new AddDataVerifier();
        metadata = new renderMetadata();
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        carol = makeAddr("carol");

        encryptedERC721 = new MockEncryptedERC721(
            address(ecdhVerifier),
            address(addDataVerifier),
            address(metadata)
        );

        // Deploy marketplace as owner
        vm.prank(alice);
        marketplace = new NFTMarketplace(address(encryptedERC721));

        // Give test accounts some ETH
        vm.deal(bob, 10 ether);
        vm.deal(carol, 10 ether);
    }

    function WriteToNoteMapping() public {
        // Calculate the slot for tokenId in the mapping
        bytes32 mappingSlot = bytes32(uint256(4)); // Slot 4 (shifted by 1 after adding Owned)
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

    function test_fullfillOrderWithData() public {
        // mint token 1
        encryptedERC721.MockMint(tokenId, alice);
        assertTrue(
            encryptedERC721.ownerOf(tokenId) == alice,
            "Mock Minting Failed lol"
        );
        // write encrypted data manualy
        WriteToNoteMapping();
        // buyer register public key
        vm.startPrank(bob);
        encryptedERC721.registerPublicKey(
            0x2e95bec4621b7e0b4b13b01d1b553910e32677cbffb2db820a99049773918784,
            0x15d69efb02d63d5548194e7e1b8c1066c870a67b716e4d6b764fd884111c66bf
        );
        // todo:alice needs to register key aswell!!
        vm.stopPrank();

        // create offer
        vm.prank(bob);
        marketplace.createOffer{value: OFFER_PRICE_1}();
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

        encryptedERC721.approve(address(marketplace), tokenId);

        marketplace.fulfillOffer(
            0, // offerId
            alice, // from
            bob, // to
            1, // tokenId
            pA, // _pA
            pB,
            pC, // _pC
            pubSignals // _pubSignals
        );
        vm.stopPrank();
    }
}
