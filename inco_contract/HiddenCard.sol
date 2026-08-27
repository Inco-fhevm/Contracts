// SPDX-License-Identifier: BSD-3-Clause-Clear

pragma solidity >=0.8.13 <0.9.0;

import "fhevm/abstracts/EIP712WithModifier.sol";
import "fhevm/lib/TFHE.sol";

interface IInterchainAccountRouter {

    function callRemote(
        uint32 _destination,
        address _to,
        uint256 _value,
        bytes calldata _data
    ) external returns (bytes32);

    function getRemoteInterchainAccount(uint32 _destination, address _owner)
        external
        view
        returns (address);

}

interface Card {
    function receiveCard(uint8 _card) external;
}

contract CardDealer is EIP712WithModifier {
    // used for output authorization
    bytes32 private DOMAIN_SEPARATOR;
    mapping (address => euint8) public encryptedCards;
    uint32 DestinationDomain;
    // Card contract address on the destination chain.
    address card;
    // Interchain Execute Router contract address on the current chain.
    address iexRouter;
    bytes32 messageId;
    // Virtual account of the HiddenCard contract on the current chain.
    address remote_contract;
    address private immutable deployer;
    bool private initialized;

    constructor() EIP712WithModifier("Authorization token", "1") {
        deployer = msg.sender;
    }

    function initialize(uint32 _DestinationDomain, address _card, address _iexRouter, address _remote_contract) public {
        require(msg.sender == deployer, "only deployer");
        require(!initialized, "already initialized");
        require(_card != address(0) && _iexRouter != address(0) && _remote_contract != address(0), "invalid address");

        DestinationDomain = _DestinationDomain;
        card = _card;
        iexRouter = _iexRouter;
        remote_contract = _remote_contract;
        initialized = true;
    }

    // Generate a random encrypted card for a user through the configured remote account.
    function getCard(address user) public {
        require(msg.sender == remote_contract, "not right remote contract");
        encryptedCards[user] = TFHE.randEuint8();
    }


    function returnCard(address user) external view returns (uint8) {
        require(remote_contract == msg.sender, "not right remote contract");
        return TFHE.decrypt(encryptedCards[user]);
    }

    function sendCard(address user) public {
        Card _Card = Card(card);

        uint8 _card = TFHE.decrypt(encryptedCards[user]);

        messageId = IInterchainAccountRouter(iexRouter).callRemote(
            DestinationDomain,
            address(_Card),
            0,
            abi.encodeCall(_Card.receiveCard, (_card))
        );
    }

    function getICA(address _contract) public view returns(address) {
        return IInterchainAccountRouter(iexRouter).getRemoteInterchainAccount(DestinationDomain, _contract);
    }

    function remoteContractView() public view returns(address) {
        return remote_contract;
    }

    // An EIP-712 signature proves that the user is requesting their own card.
    // The card is decrypted and re-encrypted with a public key supplied by the user so the RPC provider cannot inspect it.
    // The user can decrypt the result with the corresponding private key stored on the client.
    function viewCard(bytes32 publicKey, bytes calldata signature) public view onlySignedPublicKey(publicKey, signature) returns (bytes memory) {
        return TFHE.reencrypt(encryptedCards[msg.sender], publicKey, 0);
    }
}
