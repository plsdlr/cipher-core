// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {Base64} from "solady/utils/Base64.sol";
import {JSONParserLib} from "solady/utils/JSONParserLib.sol";
import {EncryptedERC721} from "../src/EncryptedERC721.sol";

contract TokenUriScript is Script {
    using JSONParserLib for string;
    using JSONParserLib for JSONParserLib.Item;

    EncryptedERC721 public encryptedERC721;

    function setUp() public {
        encryptedERC721 = EncryptedERC721(
            vm.envAddress("ENCRYPTED_ERC721_ADDRESS")
        );
    }

    function run() public {
        string memory uri = encryptedERC721.tokenURI(1);
        console.log("tokenURI(1):", uri);

        // Decode base64 JSON: strip "data:application/json;base64," (29 chars)
        string memory jsonBase64 = _substring(uri, 29, bytes(uri).length);
        bytes memory jsonBytes = Base64.decode(jsonBase64);
        string memory jsonString = string(jsonBytes);

        // Parse JSON and extract image field
        JSONParserLib.Item memory json = jsonString.parse();
        string memory imageDataUri = json.at('"image"').value();

        // Strip surrounding quotes added by JSONParserLib
        imageDataUri = _substring(imageDataUri, 1, bytes(imageDataUri).length - 1);
        console.log("image field:", imageDataUri);

        // Decode base64 SVG: strip "data:image/svg+xml;base64," (26 chars)
        string memory svgBase64 = _substring(imageDataUri, 26, bytes(imageDataUri).length);
        bytes memory svgBytes = Base64.decode(svgBase64);
        string memory svg = string(svgBytes);

        vm.writeFile("token1.svg", svg);
        console.log("SVG written to token1.svg");
    }

    function _substring(
        string memory str,
        uint256 start,
        uint256 end
    ) internal pure returns (string memory) {
        bytes memory strBytes = bytes(str);
        bytes memory result = new bytes(end - start);
        for (uint256 i = start; i < end; i++) {
            result[i - start] = strBytes[i];
        }
        return string(result);
    }
}
