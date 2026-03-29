// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script} from "forge-std/Script.sol";
import {EWasteTracker} from "../src/EWasteTracker.sol";
import {console} from "forge-std/console.sol";

contract DeployScript is Script {
    function run() public {
        vm.startBroadcast();

        EWasteTracker tracker = new EWasteTracker();

        console.log("EWasteTracker deployed at:", address(tracker));

        vm.stopBroadcast();
    }
}
