const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  const TicketERC721 = await ethers.getContractFactory("TicketERC721");
  const ticketNFT = await TicketERC721.deploy("Ticket Wave Pass", "TWP", deployer.address);

  await ticketNFT.waitForDeployment();
  console.log(`TicketERC721 deployed to ${await ticketNFT.getAddress()}`);
  console.log("Set TICKET_NFT to this address before deploying TicketBooking.");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

