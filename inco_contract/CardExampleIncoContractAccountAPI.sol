// SPDX-License-Identifier: BSD-3-Clause-Clear

/* 
This contract is an example contract to demonstrate 
the cross-chain function call using AccountAPI 
on the inco chain.
*/

pragma solidity >=0.8.13 <0.9.0;

import "fhevm/abstracts/EIP712WithModifier.sol";
import "fhevm/lib/TFHE.sol";

contract HiddenCard is EIP712WithModifier {

    mapping (address => euint8) public encryptedCards;
    address public caller_contract;
    address private immutable deployer;
    bool private initialized;

    constructor() EIP712WithModifier("Authorization token", "1") {
        deployer = msg.sender;
    }

    // The deployer must set the trusted cross-chain caller exactly once.
    function initialize(address _caller_contract) public {
        require(msg.sender == deployer, "only deployer");
        require(!initialized, "already initialized");
        require(_caller_contract != address(0), "invalid caller contract");

        caller_contract = _caller_contract;
        initialized = true;
    }

    // A random encrypted uint8 is generated
    function getCard(address user) external {
        require(caller_contract == msg.sender, "not right caller contract");
        encryptedCards[user] = TFHE.randEuint8();
    }

    function viewCard(address user) external view returns (uint8) {
        return TFHE.decrypt(encryptedCards[user]);
    }
}