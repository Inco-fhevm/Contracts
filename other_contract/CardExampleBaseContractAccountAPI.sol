// SPDX-License-Identifier: Apache-2.0

/* 
This contract is an example contract to demonstrate 
the cross-chain function call using AccountAPI
on the base chain.
*/

pragma solidity >=0.8.13 <0.9.0;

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

interface HiddenCard {
    function getCard(address user) external;
}

contract Card {
    
    uint32 DestinationDomain;
    // HiddenCard contract on the Inco network.
    address hiddencard;
    // Interchain Execute Router contract address on the current chain.
    address iacRouter;
    bytes32 messageId;
    uint8 card;
    // Virtual account of the HiddenCard contract on the current chain.
    address inco_contract;
    address private immutable deployer;
    bool private initialized;

    constructor() {
        deployer = msg.sender;
    }

    // The deployer must set the trusted cross-chain addresses exactly once.
    function initialize(uint32 _DestinationDomain, address _hiddencard, address _iacRouter) public {
        require(msg.sender == deployer, "only deployer");
        require(!initialized, "already initialized");
        require(_hiddencard != address(0) && _iacRouter != address(0), "invalid address");

        DestinationDomain = _DestinationDomain;
        hiddencard = _hiddencard;
        iacRouter = _iacRouter;
        initialized = true;
    }

    function CardGet(address user) public {
        HiddenCard _Hiddencard = HiddenCard(hiddencard);

        messageId = IInterchainAccountRouter(iacRouter).callRemote(
            DestinationDomain,
            address(_Hiddencard),
            0,
            abi.encodeCall(_Hiddencard.getCard, (user))
        );
    }

    function getICA(address _contract) public view returns(address) {
        return IInterchainAccountRouter(iacRouter).getRemoteInterchainAccount(DestinationDomain, _contract);
    }

}