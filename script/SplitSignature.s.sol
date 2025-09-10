// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import { Script, console } from "forge-std/Script.sol";
//EIP-191/ECDSA 签名拆分的测试脚本
/**
 * @title 
 * @author 
 * @notice 
 * 用户签名 → 前端生成 signature（65 字节）
  Foundry 脚本或服务端拆签名 → 得到 v,r,s
  链上调用 claim(amount, v, r, s)
  合约用 ecrecover 验证签名是否由可信签名者生成
  验证通过 → 发放代币
 */
contract SplitSignature is Script {
    error SplitSignature__SplitSignatureScript__InvalidSignatureLength();

    function splitSignature(bytes memory sig)
        internal
        pure
        returns (
            uint8 v,
            bytes32 r,
            bytes32 s
        )
    {
        if (sig.length != 65) {
            revert SplitSignature__SplitSignatureScript__InvalidSignatureLength();
        }

        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
            v := byte(0, mload(add(sig, 96)))
        }
    }

    function run() external {
        //Foundry 提供的函数，用于读取文件内容。假设你的 signature.txt 内容是一个 hex 字符串
        string memory sig = vm.readFile("signature.txt");
        bytes memory sigBytes = vm.parseBytes(sig);
        (uint8 v, bytes32 r, bytes32 s) = splitSignature(sigBytes);
        console.log("v value:");
        console.log(v);
        console.log("r value:");
        console.logBytes32(r);
        console.log("s value:");
        console.logBytes32(s);
    }
}