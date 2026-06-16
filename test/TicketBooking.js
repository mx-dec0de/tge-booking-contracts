const { expect } = require("chai");
const { ethers, time } = require("hardhat");

describe("TicketBooking", function () {
  async function deployFixture() {
    const [owner, buyer, treasury] = await ethers.getSigners();

    const MockERC20 = await ethers.getContractFactory("MockERC20");
    const paymentToken = await MockERC20.deploy();

    const TicketERC721 = await ethers.getContractFactory("TicketERC721");
    const ticketNFT = await TicketERC721.deploy("Ticket Wave Pass", "TWP", owner.address);

    const now = await time.latest();
    const TicketBooking = await ethers.getContractFactory("TicketBooking");
    const booking = await TicketBooking.deploy(
      await paymentToken.getAddress(),
      await ticketNFT.getAddress(),
      [1, 3],
      [100n, 250n],
      [2, 1],
      ["ipfs://ticket-x1", "ipfs://ticket-x3"],
      now,
      now + 3600,
      treasury.address,
      1
    );

    await ticketNFT.setMinter(await booking.getAddress());
    await paymentToken.mint(buyer.address, 1000n);

    return { owner, buyer, treasury, paymentToken, ticketNFT, booking };
  }

  it("books a package, transfers payment, and mints a ticket NFT", async function () {
    const { buyer, treasury, paymentToken, ticketNFT, booking } = await deployFixture();

    await booking.activateSales();
    await paymentToken.connect(buyer).approve(await booking.getAddress(), 100n);

    await expect(booking.connect(buyer).bookTickets(0))
      .to.emit(booking, "TicketsBooked")
      .withArgs(buyer.address, 0, 1, 1, 100n);

    expect(await paymentToken.balanceOf(treasury.address)).to.equal(100n);
    expect(await ticketNFT.ownerOf(1)).to.equal(buyer.address);
    expect(await ticketNFT.tokenURI(1)).to.equal("ipfs://ticket-x1");
    expect(await booking.bookingOf(buyer.address)).to.equal(1);
  });

  it("prevents duplicate bookings per wallet", async function () {
    const { buyer, paymentToken, booking } = await deployFixture();

    await booking.activateSales();
    await paymentToken.connect(buyer).approve(await booking.getAddress(), 350n);
    await booking.connect(buyer).bookTickets(0);

    await expect(booking.connect(buyer).bookTickets(1)).to.be.revertedWithCustomError(
      booking,
      "BookingLimitExceeded"
    );
  });

  it("requires active sales", async function () {
    const { buyer, paymentToken, booking } = await deployFixture();

    await paymentToken.connect(buyer).approve(await booking.getAddress(), 100n);
    await expect(booking.connect(buyer).bookTickets(0)).to.be.revertedWithCustomError(
      booking,
      "SaleNotActive"
    );
  });
});

