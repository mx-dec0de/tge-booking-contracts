const { ethers } = require("hardhat");
const { required, csv } = require("./env");

function parseBigIntList(name) {
  return csv(name).map((value) => BigInt(value));
}

async function main() {
  const TicketBooking = await ethers.getContractFactory("TicketBooking");
  const booking = await TicketBooking.deploy(
    required("PAYMENT_TOKEN"),
    required("TICKET_NFT"),
    parseBigIntList("PACKAGE_CAPACITIES"),
    parseBigIntList("PACKAGE_PRICES"),
    parseBigIntList("PACKAGE_SUPPLIES"),
    csv("PACKAGE_URIS"),
    BigInt(required("START_TIME")),
    BigInt(required("END_TIME")),
    required("TREASURY"),
    BigInt(required("WAVE_ID"))
  );

  await booking.waitForDeployment();
  console.log(`TicketBooking deployed to ${await booking.getAddress()}`);
  console.log(`Run setMinter(${await booking.getAddress()}) on TicketERC721 before activating sales.`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

