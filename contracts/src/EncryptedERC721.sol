// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;

import {Groth16Verifier as EcdhPoseidonVerifier} from "./groth16_verifier_ecdh_poseidon_transfer_key_derivation.sol";
import {Groth16Verifier as AddDataVerifier} from "./groth16_verifier_addDataWithCheck.sol";
import {ERC721} from "../lib/solady/src/tokens/ERC721.sol";
import {Owned} from "../lib/solmate/src/auth/Owned.sol";
import {BabyJubjub} from "./BabyJubjub.sol";

///*****************************************
///*                                       *
///*                                       *
///*                                       *
///*       THE OBJECT OF KNOWLEDGE         *
///*            BY REVELATION              *
///*      IS NOTHING THAN OBEDIENCE        *
///*                                       *
///*                                       *
///*                                       *
///*****************************************

/// CIPHER v.01

/// @notice Interface for metadata rendering contract
/// @dev Used to generate on-chain metadata for Cipher NFTs
interface IMetaData {
    /// @notice Returns collection-level metadata
    function collectionMetadata(
        uint editionSize
    ) external view returns (string memory);

    /// @notice Returns token-level metadata with encrypted fields
    function renderGlowieMetadata(
        uint256 n,
        uint256 field1,
        uint256 field2,
        uint256 field3,
        uint256 field4
    ) external view returns (string memory);
}

/// @notice ERC721 NFT with zero-knowledge encrypted on-chain data
/// @dev Implements encrypted transfers using ZK proofs and ECDH key exchange
/// @author plsdlr
contract EncryptedERC721 is ERC721, Owned {
    /// @notice Emitted when a verified transfer with re-encryption occurs
    /// @dev Contains public keys of sender and recipient
    /// @param from Sender's public key as [x, y] coordinates
    /// @param to Recipient's public key as [x, y] coordinates
    /// @param id Token ID being transferred
    event VerifiedTransfer(
        uint256[2] indexed from,
        uint256[2] indexed to,
        uint256 indexed id
    );

    /// @notice Emitted when metadata contract address is updated
    event MetadataUpdated(
        address indexed oldMetadata,
        address indexed newMetadata
    );

    /// @notice Emitted when artist address is updated
    event ArtistAddressUpdated(
        address indexed oldArtist,
        address indexed newArtist
    );

    /// @notice Emitted when verifier contracts are updated
    event VerifiersUpdated(
        address indexed ecdhVerifier,
        address indexed addDataVerifier,
        uint256 newVersion
    );

    /// @dev ZK verifier for ECDH-based encrypted transfers
    EcdhPoseidonVerifier private ecdhVerifier;

    /// @dev ZK verifier for adding/updating encrypted data
    AddDataVerifier private addDataVerifier;

    /// @notice Maps user addresses to their public encryption keys
    /// @dev Keys are stored as [x, y] coordinates on the Baby Jubjub curve
    mapping(address => uint256[2]) public userPublicKeys;

    /// @notice Maps token IDs to their encrypted data
    mapping(uint => note) public tokenIdToNote;

    /// @notice Maps token IDs to the previous owner's address
    /// @dev Used to track transfer history
    mapping(uint => address) public mapLastOwner;

    /// @notice Number of plaintext field elements per token (Baby Jubjub scalar field values)
    /// @dev C = ceil(N/3)*3 + 1 = 4 ciphertext fields are stored per token
    uint256 public constant N = 3;

    /// @notice Mint price in wei (0.1 ETH)
    uint256 public constant price = 0.1 ether;

    /// @notice Number of nfts
    uint256 public constant maxNumber = 150;

    /// @notice Artist wallet address receiving mint proceeds
    address public artist;

    /// @notice Address of the metadata rendering contract
    address public metadata;

    /// @notice Counter for minted tokens
    uint256 public tokenIds;

    /// @notice Version counter for verifier updates
    uint256 public verifierVersion;

    /// @notice Trusted minter contract — handles pricing and allowlist
    address public minter;

    /// @notice Structure holding encrypted data for each token
    /// @dev Four fields of encrypted data stored as uint256 values
    struct note {
        /// @dev First encrypted field
        uint256 field1;
        /// @dev Second encrypted field
        uint256 field2;
        /// @dev Third encrypted field
        uint256 field3;
        /// @dev Fourth encrypted field
        uint256 field4;
    }

    /// @notice Initializes the contract with verifier and metadata addresses
    /// @param _ecdhVerifierAddress Address of the ECDH transfer proof verifier
    /// @param _addDataVerifierAddress Address of the add/update data proof verifier
    /// @param _metadataAddress Address of the metadata rendering contract
    constructor(
        address _ecdhVerifierAddress,
        address _addDataVerifierAddress,
        address _metadataAddress
    ) Owned(msg.sender) {
        ecdhVerifier = EcdhPoseidonVerifier(_ecdhVerifierAddress);
        addDataVerifier = AddDataVerifier(_addDataVerifierAddress);
        metadata = _metadataAddress;
        artist = 0x000000000000000000000000000000000000dEaD; // TODO: replace with real artist address before mainnet deployment
        verifierVersion = 1;
    }

    // ============================================================
    //                    ERC721 OVERRIDES
    // ============================================================

    /// @notice Returns the token collection name
    /// @return Collection name "CIPHER"
    function name() public view virtual override returns (string memory) {
        return "CIPHER";
    }

    /// @notice Returns the token collection symbol
    /// @return Collection symbol "CIP"
    function symbol() public view virtual override returns (string memory) {
        return "CIP";
    }

    /// @notice Returns the metadata URI for a token
    /// @dev Calls the metadata contract to generate dynamic metadata including encrypted fields
    /// @param id Token ID
    /// @return Base64 encoded data URI containing token metadata
    function tokenURI(
        uint256 id
    ) public view virtual override returns (string memory) {
        return
            IMetaData(metadata).renderGlowieMetadata(
                id,
                tokenIdToNote[id].field1,
                tokenIdToNote[id].field2,
                tokenIdToNote[id].field3,
                tokenIdToNote[id].field4
            );
    }

    // ============================================================
    //                 TIMESTAMP & FLAG STORAGE
    // ============================================================

    /// @notice Packs timestamp and encryption flag into token's extra data
    /// @dev Uses ERC721's extraData (96 bits): 95 bits for timestamp, 1 bit for flag
    /// @dev flag == true: Encrypted with owner's own keypair
    /// @dev flag == false: Encrypted via ECDH with previous sender
    /// @param tokenId Token ID to update
    /// @param timestamp Unix timestamp of encryption
    /// @param flag Encryption method indicator
    function setTimestampAndFlag(
        uint256 tokenId,
        uint256 timestamp,
        bool flag
    ) internal {
        // Ensure timestamp fits within 95 bits
        require(timestamp < (1 << 95), "Timestamp too large");

        uint96 packedValue = uint96(timestamp);

        // Set the highest bit if flag is true
        if (flag) {
            packedValue |= uint96(1 << 95);
        }

        _setExtraData(tokenId, packedValue);
    }

    // ============================================================
    //                   PUBLIC KEY MANAGEMENT
    // ============================================================

    /// @notice Registers a user's public encryption key
    /// @dev Public key must be a valid point on the Baby Jubjub curve
    /// @param x X-coordinate of the public key
    /// @param y Y-coordinate of the public key
    function registerPublicKey(uint256 x, uint256 y) public {
        require(BabyJubjub.isValidPublicKey(x, y), "Invalid Baby Jubjub point");
        userPublicKeys[msg.sender] = [x, y];
    }

    // ============================================================
    //                    OWNER FUNCTIONS
    // ============================================================

    /// @notice Updates the metadata contract address
    /// @dev Only callable by contract owner
    /// @param _newMetadata Address of the new metadata contract
    function setMetadata(address _newMetadata) external onlyOwner {
        require(_newMetadata != address(0), "Invalid metadata address");
        address oldMetadata = metadata;
        metadata = _newMetadata;
        emit MetadataUpdated(oldMetadata, _newMetadata);
    }

    /// @notice Updates the artist wallet address
    /// @dev Only callable by contract owner
    /// @param _newArtist Address of the new artist wallet
    function updateArtistAddress(address _newArtist) external onlyOwner {
        require(_newArtist != address(0), "Invalid artist address");
        address oldArtist = artist;
        artist = _newArtist;
        emit ArtistAddressUpdated(oldArtist, _newArtist);
    }

    /// @notice Sets the trusted minter contract address
    /// @dev Only callable by owner. Minter can call mintFrom without payment checks.
    /// @param _minter Address of the CipherMinter contract
    function setMinter(address _minter) external onlyOwner {
        require(_minter != address(0), "Invalid minter address");
        minter = _minter;
    }

    /// @notice Updates the ZK proof verifier contracts
    /// @dev Only callable by contract owner, increments verifierVersion
    /// @param _ecdhVerifier Address of the new ECDH verifier contract
    /// @param _addDataVerifier Address of the new add/update data verifier contract
    function updateVerifiers(
        address _ecdhVerifier,
        address _addDataVerifier
    ) external onlyOwner {
        require(_ecdhVerifier != address(0), "Invalid ECDH verifier address");
        require(
            _addDataVerifier != address(0),
            "Invalid add data verifier address"
        );

        ecdhVerifier = EcdhPoseidonVerifier(_ecdhVerifier);
        addDataVerifier = AddDataVerifier(_addDataVerifier);
        verifierVersion++;

        emit VerifiersUpdated(_ecdhVerifier, _addDataVerifier, verifierVersion);
    }

    // ============================================================
    //                    MINTING & RE-ENCRYPTION
    // ============================================================

    /// @notice Mints a new NFT — callable only by the trusted minter contract
    /// @dev Minter handles all payment and allowlist logic. No ETH accepted here.
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals (same layout as mint)
    /// @param to Address to receive the minted token
    function mintFrom(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to
    ) external {
        require(msg.sender == minter, "Only minter");
        require(_pubSignals[13] == 0, "Invalid mode: must be mint mode");

        tokenIds = tokenIds + 1;
        require(tokenIds <= maxNumber, "Mint over");

        bool works = addDataVerifier.verifyProof(_pA, _pB, _pC, _pubSignals);
        require(works, "Invalid Proof");

        setNote(
            _pubSignals[3],
            _pubSignals[4],
            _pubSignals[5],
            _pubSignals[6],
            tokenIds
        );
        _mint(to, tokenIds);
        setTimestampAndFlag(tokenIds, _pubSignals[2], true);
    }

    /// @notice Mints a new NFT with encrypted data
    /// @dev Requires payment of mint price and valid ZK proof of encryption
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals:
    /// @param to Address to receive the minted token
    function mint(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to
    ) external payable {
        require(msg.value == price, "Value doesn't match price");

        // first mode, multiple changes allowed since this is mint
        require(_pubSignals[13] == 0, "Invalid mode: must be mint mode");

        // we dont check for previos dataslots because this is the first time writing into the slots
        // the user just sends the same data twice
        tokenIds = tokenIds + 1;

        require(tokenIds <= maxNumber, "Mint over");

        (bool sent, ) = artist.call{value: msg.value}("");
        require(sent, "Failed to send Ether");

        // Verify the ZK proof for encrypted data
        bool works = addDataVerifier.verifyProof(_pA, _pB, _pC, _pubSignals);
        require(works == true, "Invalid Proof");
        // Store the encrypted data on-chain
        setNote(
            _pubSignals[3],
            _pubSignals[4],
            _pubSignals[5],
            _pubSignals[6],
            tokenIds
        );
        _mint(to, tokenIds);
        setTimestampAndFlag(tokenIds, _pubSignals[2], true); // newNonce (used as timestamp)
    }

    /// @notice Re-encrypts the data of an owned token with a new cipher
    /// @dev Only callable by token owner, updates encrypted fields with new values
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals:
    /// @param id Token ID to re-encrypt
    function reCipher(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        uint256 id
    ) external {
        require(
            msg.sender == ERC721.ownerOf(id),
            "MSG SENDER NEEDS TO BE OWNER"
        );

        // second mode, only one changes allowed
        require(_pubSignals[13] == 1, "NEEDS TO BE RECIPHER MODE");

        require(getFlag(id) == false, "CAN ONLY RECIPHER ONCE AFTER TRANSFER");

        require(
            tokenIdToNote[id].field1 == _pubSignals[7],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[id].field2 == _pubSignals[8],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[id].field3 == _pubSignals[9],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[id].field4 == _pubSignals[10],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );

        // Verify the ZK proof for new encrypted data
        bool works = addDataVerifier.verifyProof(_pA, _pB, _pC, _pubSignals);
        require(works == true, "Invalid Proof");
        setNote(
            _pubSignals[3],
            _pubSignals[4],
            _pubSignals[5],
            _pubSignals[6],
            id
        );
        setTimestampAndFlag(id, _pubSignals[2], true); // newNonce (used as timestamp)
    }

    // ============================================================
    //                    VERIFIED TRANSFERS
    // ============================================================

    /// @notice Disabled - prevents direct transfers without re-encryption
    /// @dev Always reverts, forcing use of verifiedTransferFrom
    function transferFrom(
        address from,
        address to,
        uint256 id
    ) public payable virtual override {
        revert("Use verifiedTransferFrom instead");
    }

    /// @notice Disabled - prevents safe transfers without re-encryption
    /// @dev Always reverts, forcing use of verifiedTransferFrom
    function safeTransferFrom(
        address from,
        address to,
        uint256 id
    ) public payable virtual override {
        revert("Use verifiedTransferFrom instead");
    }

    /// @notice Disabled - prevents safe transfers without re-encryption
    /// @dev Always reverts, forcing use of verifiedTransferFrom
    function safeTransferFrom(
        address from,
        address to,
        uint256 id,
        bytes calldata data
    ) public payable virtual override {
        revert("Use verifiedTransferFrom instead");
    }

    /// @notice Transfers token with ZK-verified re-encryption to recipient
    /// @dev Verifies proof, re-encrypts data for recipient, then transfers
    /// @param from Current owner address
    /// @param to Recipient address
    /// @param id Token ID to transfer
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals: [recipientPubKeyX, recipientPubKeyY, timestamp, newField1-4, oldField1-4, senderPubKeyX, senderPubKeyY]
    function verifiedTransferFrom(
        address from,
        address to,
        uint256 id,
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[13] calldata _pubSignals
    ) public virtual {
        verifyEncryption(_pA, _pB, _pC, _pubSignals, id, to);
        ERC721.transferFrom(from, to, id);
        mapLastOwner[id] = from;
        emit VerifiedTransfer(
            [_pubSignals[11], _pubSignals[12]],
            [_pubSignals[0], _pubSignals[1]],
            id
        );
    }

    /// @notice Verifies the encryption proof for a transfer
    /// @dev Validates old encrypted data matches, recipient keys match, and ZK proof is valid
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals array containing keys and encrypted data
    /// @param tokenId Token ID being transferred
    /// @param recifer Recipient address
    function verifyEncryption(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[13] calldata _pubSignals,
        uint tokenId,
        address recifer
    ) internal {
        // Verify old encrypted data matches current token data
        require(
            tokenIdToNote[tokenId].field1 == _pubSignals[7],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[tokenId].field2 == _pubSignals[8],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[tokenId].field3 == _pubSignals[9],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );
        require(
            tokenIdToNote[tokenId].field4 == _pubSignals[10],
            "OLD ENCRYPTED DATA DOESN'T MATCH"
        );

        // Verify recipient's public key matches
        require(
            userPublicKeys[recifer][0] == _pubSignals[0],
            "RECIVER KEYS DONT MATCH"
        );
        require(
            userPublicKeys[recifer][1] == _pubSignals[1],
            "RECIVER KEYS DONT MATCH"
        );

        // Verify the ZK proof for ECDH re-encryption
        bool validProof = ecdhVerifier.verifyProof(_pA, _pB, _pC, _pubSignals);
        require(validProof == true, "Invalid Proof");

        // Store newly encrypted data for recipient
        setNote(
            _pubSignals[3],
            _pubSignals[4],
            _pubSignals[5],
            _pubSignals[6],
            tokenId
        );
        // Set flag to false (ECDH encryption)
        setTimestampAndFlag(tokenId, _pubSignals[2], false);
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /// @notice Returns the number of plaintext field elements this contract was deployed with
    /// @dev C = ceil(N/3)*3 + 1 = 4 ciphertext fields are stored per token
    function plaintextLength() external pure returns (uint256) {
        return N;
    }

    /// @notice Returns the number of ciphertext uint256 fields stored per token
    /// @dev C = ceil(N/3)*3 + 1; Poseidon encrypts in blocks of 3, plus one authentication tag
    function ciphertextLength() external pure returns (uint256) {
        return ((N + 2) / 3) * 3 + 1;
    }

    /// @notice Gets the encryption timestamp for a token
    /// @param tokenId Token ID to query
    /// @return Timestamp when the token was last encrypted
    function getTimestamp(uint256 tokenId) external view returns (uint256) {
        require(_exists(tokenId), "Token does not exist");

        uint96 packedValue = _getExtraData(tokenId);
        return uint256(packedValue & ~uint96(1 << 95));
    }

    /// @notice Gets the encryption method flag for a token
    /// @dev True if encrypted with owner's keypair, false if encrypted via ECDH
    /// @param tokenId Token ID to query
    /// @return Encryption method flag
    function getFlag(uint256 tokenId) public view returns (bool) {
        require(_exists(tokenId), "Token does not exist");

        uint96 packedValue = _getExtraData(tokenId);
        return (packedValue & uint96(1 << 95)) != 0;
    }

    /// @notice Gets both timestamp and flag for a token
    /// @param tokenId Token ID to query
    /// @return timestamp Encryption timestamp
    /// @return flag Encryption method indicator
    function getTimestampAndFlag(
        uint256 tokenId
    ) public view returns (uint256 timestamp, bool flag) {
        require(_exists(tokenId), "Token does not exist");

        uint96 packedValue = _getExtraData(tokenId);
        timestamp = uint256(packedValue & ~uint96(1 << 95));
        flag = (packedValue & uint96(1 << 95)) != 0;
    }

    /// @notice Gets all encrypted data and metadata for a token
    /// @param tokenId Token ID to query
    /// @return ciphertext Array of C=4 ciphertext uint256 values
    /// @return timestamp Encryption timestamp
    /// @return flag Encryption method flag (true = self-encrypted, false = ECDH)
    function getEncryptedNote(
        uint256 tokenId
    )
        external
        view
        returns (uint256[] memory ciphertext, uint256 timestamp, bool flag)
    {
        (uint256 _timestamp, bool _flag) = getTimestampAndFlag(tokenId);
        uint256[] memory ct = new uint256[](4);
        ct[0] = tokenIdToNote[tokenId].field1;
        ct[1] = tokenIdToNote[tokenId].field2;
        ct[2] = tokenIdToNote[tokenId].field3;
        ct[3] = tokenIdToNote[tokenId].field4;
        return (ct, _timestamp, _flag);
    }

    /// @notice Returns all token IDs owned by an address in a given range
    /// @dev More gas efficient than standard enumerable extension
    /// @param start Starting token ID (inclusive)
    /// @param end Ending token ID (exclusive)
    /// @param owner Address to query tokens for
    /// @return Array of token IDs owned by the address
    function returnTokenIdsOfOwner(
        uint256 start,
        uint256 end,
        address owner
    ) external view returns (uint[] memory) {
        require(start < end, "END > START");
        uint[] memory idsOwnedByAddress = new uint256[](end - start);
        uint256 counter = 0;
        for (start; start < end; start = start + 1) {
            if (_exists(start)) {
                if (ownerOf(start) == owner) {
                    idsOwnedByAddress[counter] = start;
                    counter = counter + 1;
                }
            }
        }
        // Resize the array to actual length
        assembly {
            mstore(idsOwnedByAddress, counter)
        }
        return idsOwnedByAddress;
    }

    // ============================================================
    //                    INTERNAL FUNCTIONS
    // ============================================================

    /// @notice Stores encrypted data for a token
    /// @dev Internal function to update the note mapping
    /// @param a First encrypted field
    /// @param b Second encrypted field
    /// @param c Third encrypted field
    /// @param d Fourth encrypted field
    /// @param tokenId Token ID to update
    function setNote(
        uint256 a,
        uint256 b,
        uint256 c,
        uint256 d,
        uint tokenId
    ) internal {
        tokenIdToNote[tokenId] = note(a, b, c, d);
    }
}
