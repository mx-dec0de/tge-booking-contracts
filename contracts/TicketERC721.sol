// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract TicketERC721 is ERC721, ERC721URIStorage, Ownable {
    struct Ticket {
        uint256 waveId;
        uint256 packageId;
        uint256 capacity;
        bool redeemed;
    }

    uint256 private _nextTokenId = 1;
    address public minter;
    mapping(uint256 => Ticket) private _tickets;

    event MinterUpdated(address indexed minter);
    event TicketMinted(address indexed owner, uint256 indexed tokenId, uint256 indexed waveId, uint256 packageId);
    event TicketRedeemed(uint256 indexed tokenId, address indexed owner);

    error NotMinter();
    error InvalidMinter();
    error TicketAlreadyRedeemed();

    constructor(string memory name_, string memory symbol_, address owner_) ERC721(name_, symbol_) Ownable(owner_) {}

    modifier onlyMinter() {
        if (msg.sender != minter) revert NotMinter();
        _;
    }

    function setMinter(address minter_) external onlyOwner {
        if (minter_ == address(0)) revert InvalidMinter();
        minter = minter_;
        emit MinterUpdated(minter_);
    }

    function safeMintTicket(
        address to,
        uint256 waveId,
        uint256 packageId,
        uint256 capacity,
        string calldata uri
    ) external onlyMinter returns (uint256 tokenId) {
        tokenId = _nextTokenId++;
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);
        _tickets[tokenId] = Ticket({
            waveId: waveId,
            packageId: packageId,
            capacity: capacity,
            redeemed: false
        });
        emit TicketMinted(to, tokenId, waveId, packageId);
    }

    function redeem(uint256 tokenId) external onlyOwner {
        _requireOwned(tokenId);
        Ticket storage ticket = _tickets[tokenId];
        if (ticket.redeemed) revert TicketAlreadyRedeemed();
        ticket.redeemed = true;
        emit TicketRedeemed(tokenId, ownerOf(tokenId));
    }

    function ticketOf(uint256 tokenId) external view returns (Ticket memory) {
        _requireOwned(tokenId);
        return _tickets[tokenId];
    }

    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}

