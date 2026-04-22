// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {console} from "forge-std/Script.sol";
import {renderMetadata} from "../src/Metadata.sol";
import {DeploymentHelper} from "./DeploymentHelper.sol";

contract GetHTMLScript is DeploymentHelper {
    renderMetadata public metadata;

    function setUp() public {
        address metadataAddress = readAddressFromLog("renderMetadata");
        metadata = renderMetadata(metadataAddress);
        console.log("Loaded metadata contract at:", metadataAddress);
    }

    function run() public {
        string memory fullHTML = metadata.getHTML(
            [
                uint256(
                    1449977492390061938136261328164513801562966733995683221016789398937375298
                ),
                uint256(
                    1760161102909066653522920623937150171010465096996572315906643674116564007
                ),
                uint256(
                    4106159803705361287511688909594400768973776799935963383924246081645186913726
                )
            ]
        );

        vm.writeFile("onchain.html", fullHTML);
        console.log("HTML written to onchain.html");
    }
}
