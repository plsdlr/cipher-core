// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;

import {Owned} from "../lib/solmate/src/auth/Owned.sol";
import {ECDSA} from "../lib/solady/src/utils/ECDSA.sol";
import {EIP712} from "../lib/solady/src/utils/EIP712.sol";

interface IEncryptedERC721 {
    function mintFrom(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to
    ) external;

    function tokenIds() external view returns (uint256);

    function maxNumber() external view returns (uint256);

    function price() external view returns (uint256);
}

/// @notice Minter facade for EncryptedERC721
/// @dev Handles fixed supply enforcement, pricing, and ECDSA-based allowlist discounts.
///      The allowlist works by the project owner pre-signing a typed message for each
///      approved address off-chain. The contract recovers the signer from the submitted
///      signature and checks it matches the known signer wallet — no Merkle tree needed.
/// @author plsdlr
contract CipherMinter is EIP712, Owned {
    // ============================================================
    //                      CONSTANTS
    // ============================================================

    /// @notice Discount price for allowlisted minters
    /// @dev Public price is read directly from the NFT contract (nft.price())
    ///      so there is a single source of truth for the base price.
    uint256 public constant ALLOWLIST_PRICE = 0.08 ether;

    /// @dev EIP-712 typehash: keccak256("Allowlist(address wallet)")
    bytes32 public constant ALLOWLIST_TYPEHASH =
        keccak256("Allowlist(address wallet)");

    // ============================================================
    //                      STATE
    // ============================================================

    /// @notice The EncryptedERC721 contract this minter controls
    IEncryptedERC721 public immutable nft;

    /// @notice Wallet whose private key signs allowlist entries off-chain
    /// @dev To add an address to the allowlist: sign Allowlist(address) with this key
    address public signer;

    /// @notice Artist wallet — receives all mint proceeds immediately
    address public artist;

    /// @notice Tracks addresses that have consumed their allowlist spot
    mapping(address => bool) public allowlistUsed;

    // ============================================================
    //                      EVENTS
    // ============================================================

    event SignerUpdated(address indexed oldSigner, address indexed newSigner);
    event ArtistUpdated(address indexed oldArtist, address indexed newArtist);

    // ============================================================
    //                      CONSTRUCTOR
    // ============================================================

    /// @param _nft      Address of the EncryptedERC721 contract
    /// @param _artist   Wallet that receives mint proceeds
    /// @param _signer   Wallet that signs allowlist entries off-chain
    constructor(
        address _nft,
        address _artist,
        address _signer
    ) Owned(msg.sender) {
        require(_nft != address(0), "Invalid nft");
        require(_artist != address(0), "Invalid artist");
        require(_signer != address(0), "Invalid signer");
        nft = IEncryptedERC721(_nft);
        artist = _artist;
        signer = _signer;
    }

    // ============================================================
    //                    EIP-712 DOMAIN
    // ============================================================

    /// @dev Used by Solady's EIP712 base to build the domain separator.
    ///      Domain includes contract address + chainId, so signatures from
    ///      one deployment cannot be replayed on another.
    function _domainNameAndVersion()
        internal
        pure
        override
        returns (string memory name, string memory version)
    {
        return ("CipherMinter", "1");
    }

    // ============================================================
    //                      MINT FUNCTIONS
    // ============================================================

    /// @notice Public mint at full price
    /// @param _pA ZK proof parameter A
    /// @param _pB ZK proof parameter B
    /// @param _pC ZK proof parameter C
    /// @param _pubSignals Public signals (ZK circuit outputs)
    /// @param to Address to receive the minted token
    function mint(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to
    ) external payable {
        require(msg.value == nft.price(), "Wrong price");
        _processMint(_pA, _pB, _pC, _pubSignals, to);
    }

    /// @notice Allowlist mint at discounted price
    /// @dev The caller must provide a signature that was produced off-chain by the
    ///      signer wallet over the EIP-712 message Allowlist(address wallet=msg.sender).
    ///
    ///      How to generate the signature (ethers.js v6):
    ///        const domain = { name: "CipherMinter", version: "1", chainId, verifyingContract: minterAddress };
    ///        const types  = { Allowlist: [{ name: "wallet", type: "address" }] };
    ///        const sig    = await signerWallet.signTypedData(domain, types, { wallet: userAddress });
    ///
    /// @param _pA  ZK proof parameter A
    /// @param _pB  ZK proof parameter B
    /// @param _pC  ZK proof parameter C
    /// @param _pubSignals Public signals (ZK circuit outputs)
    /// @param to   Address to receive the minted token
    /// @param sig  65-byte ECDSA signature from the signer wallet
    function mintAllowlist(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to,
        bytes calldata sig
    ) external payable {
        require(msg.value == ALLOWLIST_PRICE, "Wrong allowlist price");
        require(!allowlistUsed[msg.sender], "Allowlist spot already used");

        // Rebuild the exact message the signer signed: Allowlist(wallet=msg.sender)
        // ECDSA.recover returns the address whose private key produced `sig` over `digest`
        // If that address == signer, the project owner approved this specific caller
        bytes32 digest = _hashTypedData(
            keccak256(abi.encode(ALLOWLIST_TYPEHASH, msg.sender))
        );
        require(
            ECDSA.recover(digest, sig) == signer,
            "Invalid allowlist signature"
        );

        allowlistUsed[msg.sender] = true;
        _processMint(_pA, _pB, _pC, _pubSignals, to);
    }

    // ============================================================
    //                    OWNER FUNCTIONS
    // ============================================================

    /// @notice Replace the allowlist signing wallet
    /// @dev Rotate this if the signer key is ever compromised
    function setSigner(address _signer) external onlyOwner {
        require(_signer != address(0), "Invalid signer");
        emit SignerUpdated(signer, _signer);
        signer = _signer;
    }

    /// @notice Update the artist payment address
    function setArtist(address _artist) external onlyOwner {
        require(_artist != address(0), "Invalid artist");
        emit ArtistUpdated(artist, _artist);
        artist = _artist;
    }

    /// @notice Recover any ETH that gets stuck (should normally be zero)
    function withdraw() external onlyOwner {
        (bool ok, ) = owner.call{value: address(this).balance}("");
        require(ok, "Withdraw failed");
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /// @notice How many tokens are still mintable
    function remainingSupply() external view returns (uint256) {
        return nft.maxNumber() - nft.tokenIds();
    }

    // ============================================================
    //                      INTERNAL
    // ============================================================

    function _processMint(
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[14] calldata _pubSignals,
        address to
    ) internal {
        // Send ETH to artist before minting (checks-effects-interactions)
        (bool ok, ) = artist.call{value: msg.value}("");
        require(ok, "ETH transfer to artist failed");

        nft.mintFrom(_pA, _pB, _pC, _pubSignals, to);
    }
}
