// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;
// MOCK Contract for an encrypted NFT
import {console} from "forge-std/Test.sol";
import {EncryptedERC721} from "./EncryptedERC721.sol";

contract MockEncryptedERC721 is EncryptedERC721 {
    constructor(
        address _ecdhVerifierAddress,
        address _addDataVerifierAddress,
        address _metadataAddress
    ) EncryptedERC721(_ecdhVerifierAddress, _addDataVerifierAddress, _metadataAddress) {}

    function MockMint(uint256 tokenId, address to) external {
        _mint(to, tokenId);
    }
}
