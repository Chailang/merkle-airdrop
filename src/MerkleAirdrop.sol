// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import { IERC20, SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { ECDSA } from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import { MerkleProof } from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
/*
ERC20 空投 + Merkle 树校验 + EIP-712 签名，是比较典型的安全空投实现


EIP712：用来做 结构化消息签名验证（off-chain 授权空投），保证签名不可篡改。
SafeERC20：安全转账 ERC20，防止对方合约无法接收代币导致转账失败。
ECDSA：用于验证签名是否合法。
MerkleProof：用于验证用户是否在空投白名单（Merkle 树）中。
*/
contract MerkleAirdrop is EIP712{

    using ECDSA for bytes32;
    using SafeERC20 for IERC20; // Prevent sending tokens to recipients who can’t receive
    /*//////////////////////////////////////////////////////////////
                               error
    //////////////////////////////////////////////////////////////*/
    error MerkleAirdrop__InvalidProof(); //Merkle 树校验失败
    error MerkleAirdrop__AlreadyClaimed(); //重复领取
    error MerkleAirdrop__InvalidSignature(); //签名验证失败

    /*//////////////////////////////////////////////////////////////
                               var
    //////////////////////////////////////////////////////////////*/

    IERC20 private immutable i_airdropToken; //
    bytes32 private immutable i_merkleRoot; //白名单的 Merkle 根，用于验证用户是否有资格领取
    mapping(address => bool) private s_hasClaimed;

    //EIP-712 的类型哈希，用于结构化消息签名
    bytes32 private constant MESSAGE_TYPEHASH = keccak256("AirdropClaim(address account,uint256 amount)");
    // define the message hash struct
    struct AirdropClaim {
        address account;
        uint256 amount;
    }

    /*//////////////////////////////////////////////////////////////
                               event
    //////////////////////////////////////////////////////////////*/

    event Claimed(address account, uint256 amount);
    event MerkleRootUpdated(bytes32 newMerkleRoot);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
     constructor(bytes32 merkleRoot, IERC20 airdropToken) EIP712("MerkleAirdrop","1.0.0"){
        i_airdropToken = airdropToken;
        i_merkleRoot = merkleRoot;
     }
     function claim(
        address account,
        uint256 amount,
        bytes32[] calldata merkleProof,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (s_hasClaimed[account]){
            revert MerkleAirdrop__AlreadyClaimed();
        }

        //Verify the signature 
         // Verify the signature
        if (!_isValidSignature(account, getMessageHash(account, amount), v, r, s)) {
            revert MerkleAirdrop__InvalidSignature();
        }

        // Verify the merkle proof
        // calculate the leaf node hash
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(account, amount))));
        // verify the merkle proof
        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert MerkleAirdrop__InvalidProof();
        }

        s_hasClaimed[account] = true; // prevent users claiming more than once and draining the contract
        emit Claimed(account, amount);
        // transfer the tokens
        i_airdropToken.safeTransfer(account, amount);

    }

    /*//////////////////////////////////////////////////////////////
                             VIEW AND PURE
    //////////////////////////////////////////////////////////////*/
    function getMerkleRoot() external view returns (bytes32) {
        return i_merkleRoot;
    }

    function getAirdropToken() external view returns (IERC20) {
        return i_airdropToken;
    }
     /*//////////////////////////////////////////////////////////////
                             INTERNAL
    //////////////////////////////////////////////////////////////*/
    
    // verify whether the recovered signer is the expected signer/the account to airdrop tokens for
    function _isValidSignature(
        address signer,
        bytes32 digest,
        uint8 _v,
        bytes32 _r,
        bytes32 _s
    )
        internal
        pure
        returns (bool)
    {
        // could also use SignatureChecker.isValidSignatureNow(signer, digest, signature)
        (
            address actualSigner,
            /*ECDSA.RecoverError recoverError*/
            ,
            /*bytes32 signatureLength*/
        ) = ECDSA.tryRecover(digest, _v, _r, _s);
        return (actualSigner == signer);
    }
    // message we expect to have been signed
    //EIP-712 消息哈希
    //构造消息的结构化哈希 _hashTypedDataV4 会加上 domain separator（合约名、版本、链ID）确保签名在当前合约和链上有效
    function getMessageHash(address account, uint256 amount) public view returns (bytes32) {
        return _hashTypedDataV4(
            keccak256(abi.encode(MESSAGE_TYPEHASH, AirdropClaim({ account: account, amount: amount })))
        );
    }


}