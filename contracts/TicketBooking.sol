// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {ITicketNFT} from "./interfaces/ITicketNFT.sol";

contract TicketBooking is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct Package {
        uint256 capacity;
        uint256 price;
        uint256 initialSupply;
        uint256 remaining;
        string tokenURI;
    }

    enum SaleState {
        Inactive,
        Active,
        Completed
    }

    IERC20 public immutable paymentToken;
    ITicketNFT public immutable ticketNFT;
    address public treasury;
    uint256 public immutable waveId;
    uint64 public immutable startTime;
    uint64 public immutable endTime;
    SaleState public saleState;
    uint256 public fundsRaised;

    Package[] private _packages;
    mapping(address => uint256) private _bookingCapacity;
    mapping(uint256 => address[]) private _packageBookings;

    event TicketsBooked(
        address indexed customer,
        uint256 indexed packageId,
        uint256 indexed tokenId,
        uint256 capacity,
        uint256 price
    );
    event SaleActivated();
    event SaleCompleted();
    event TreasuryUpdated(address indexed treasury);

    error InvalidAddress();
    error InvalidSaleWindow();
    error InvalidPackageConfig();
    error SaleNotActive();
    error SaleNotStarted();
    error SaleEnded();
    error PackageNotFound();
    error PackageSoldOut();
    error BookingLimitExceeded();

    constructor(
        address paymentToken_,
        address ticketNFT_,
        uint256[] memory packageCapacities_,
        uint256[] memory packagePrices_,
        uint256[] memory packageSupplies_,
        string[] memory packageTokenURIs_,
        uint64 startTime_,
        uint64 endTime_,
        address treasury_,
        uint256 waveId_
    ) Ownable(msg.sender) {
        if (paymentToken_ == address(0) || ticketNFT_ == address(0) || treasury_ == address(0)) revert InvalidAddress();
        if (startTime_ >= endTime_) revert InvalidSaleWindow();
        if (
            packageCapacities_.length == 0 ||
            packageCapacities_.length != packagePrices_.length ||
            packageCapacities_.length != packageSupplies_.length ||
            packageCapacities_.length != packageTokenURIs_.length
        ) revert InvalidPackageConfig();

        paymentToken = IERC20(paymentToken_);
        ticketNFT = ITicketNFT(ticketNFT_);
        startTime = startTime_;
        endTime = endTime_;
        treasury = treasury_;
        waveId = waveId_;
        saleState = SaleState.Inactive;

        for (uint256 i = 0; i < packageCapacities_.length; i++) {
            if (packageCapacities_[i] == 0 || packageSupplies_[i] == 0) revert InvalidPackageConfig();
            _packages.push(Package({
                capacity: packageCapacities_[i],
                price: packagePrices_[i],
                initialSupply: packageSupplies_[i],
                remaining: packageSupplies_[i],
                tokenURI: packageTokenURIs_[i]
            }));
        }
    }

    function bookTickets(uint256 packageId) external nonReentrant returns (uint256 tokenId) {
        _requireActiveSale();
        if (_bookingCapacity[msg.sender] != 0) revert BookingLimitExceeded();
        if (packageId >= _packages.length) revert PackageNotFound();

        Package storage ticketPackage = _packages[packageId];
        if (ticketPackage.remaining == 0) revert PackageSoldOut();

        ticketPackage.remaining -= 1;
        _bookingCapacity[msg.sender] = ticketPackage.capacity;
        _packageBookings[packageId].push(msg.sender);
        fundsRaised += ticketPackage.price;

        paymentToken.safeTransferFrom(msg.sender, treasury, ticketPackage.price);
        tokenId = ticketNFT.safeMintTicket(
            msg.sender,
            waveId,
            packageId,
            ticketPackage.capacity,
            ticketPackage.tokenURI
        );

        emit TicketsBooked(msg.sender, packageId, tokenId, ticketPackage.capacity, ticketPackage.price);
        _completeIfSoldOut();
    }

    function activateSales() external onlyOwner {
        if (saleState == SaleState.Completed) revert SaleEnded();
        saleState = SaleState.Active;
        emit SaleActivated();
    }

    function endSales() external onlyOwner {
        saleState = SaleState.Completed;
        emit SaleCompleted();
    }

    function setTreasury(address treasury_) external onlyOwner {
        if (treasury_ == address(0)) revert InvalidAddress();
        treasury = treasury_;
        emit TreasuryUpdated(treasury_);
    }

    function packageCount() external view returns (uint256) {
        return _packages.length;
    }

    function packageDetails(uint256 packageId) external view returns (Package memory) {
        if (packageId >= _packages.length) revert PackageNotFound();
        return _packages[packageId];
    }

    function bookingOf(address customer) external view returns (uint256) {
        return _bookingCapacity[customer];
    }

    function packageBookings(uint256 packageId) external view returns (address[] memory) {
        if (packageId >= _packages.length) revert PackageNotFound();
        return _packageBookings[packageId];
    }

    function ticketsAvailable() public view returns (uint256 tickets) {
        for (uint256 i = 0; i < _packages.length; i++) {
            tickets += _packages[i].remaining * _packages[i].capacity;
        }
    }

    function ticketsBooked() public view returns (uint256 tickets) {
        for (uint256 i = 0; i < _packages.length; i++) {
            tickets += (_packages[i].initialSupply - _packages[i].remaining) * _packages[i].capacity;
        }
    }

    function hardcap() public view returns (uint256 amount) {
        for (uint256 i = 0; i < _packages.length; i++) {
            amount += _packages[i].initialSupply * _packages[i].price;
        }
    }

    function remainingRaise() public view returns (uint256 amount) {
        for (uint256 i = 0; i < _packages.length; i++) {
            amount += _packages[i].remaining * _packages[i].price;
        }
    }

    function isActiveSale() public view returns (bool) {
        return saleState == SaleState.Active && block.timestamp >= startTime && block.timestamp < endTime;
    }

    function _requireActiveSale() private view {
        if (saleState != SaleState.Active) revert SaleNotActive();
        if (block.timestamp < startTime) revert SaleNotStarted();
        if (block.timestamp >= endTime) revert SaleEnded();
    }

    function _completeIfSoldOut() private {
        for (uint256 i = 0; i < _packages.length; i++) {
            if (_packages[i].remaining > 0) return;
        }
        saleState = SaleState.Completed;
        emit SaleCompleted();
    }
}

