const { ethers } = require("hardhat");
const { required } = require("./env");

async function main() {
  const ticketNFT = await ethers.getContractAt("TicketERC721", required("TICKET_NFT"));
  const tx = await ticketNFT.setMinter(required("TICKET_BOOKING"));
  await tx.wait();
  console.log(`Ticket minter set to ${required("TICKET_BOOKING")}`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

