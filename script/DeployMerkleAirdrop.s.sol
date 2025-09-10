// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script } from "forge-std/Script.sol";
import {MerkleAirdrop, IERC20} from "../src/MerkleAirdrop.sol";
import {CatToken} from "../src/CatToken.sol";

contract DeployMerkleAirdrop is Script{
    bytes32 public ROOT = 0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;
    uint256 public AMOUNT_TO_TRANSFER = 4 * (25 * 1e18);
    function run() external returns (MerkleAirdrop,CatToken){
       return deployMerkleAirdrop();
    }

    function deployMerkleAirdrop() public returns (MerkleAirdrop, CatToken) {
        vm.startBroadcast();
        CatToken catToken = new CatToken();
        MerkleAirdrop drop = new MerkleAirdrop(ROOT,catToken);
        catToken.mint(catToken.owner(), AMOUNT_TO_TRANSFER);
        IERC20(catToken).transfer(address(drop),AMOUNT_TO_TRANSFER);
        vm.stopBroadcast();
        return (drop,catToken);
    }

}