// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface ITicketNFT {
    function safeMintTicket(
        address to,
        uint256 waveId,
        uint256 packageId,
        uint256 capacity,
        string calldata uri
    ) external returns (uint256 tokenId);
}

