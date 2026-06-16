# Ticket Wave Contracts

Ticket Wave Contracts is a Hardhat starter for ERC-20 priced ticket sale waves that mint ERC-721 tickets after purchase.

The original seed was a package-based booking contract. This version keeps that product idea and makes it safer and more useful: payments are handled with `SafeERC20`, deployment uses environment variables, ticket purchases mint NFT passes, and the empty NFT placeholders are replaced with concrete ERC-721 contracts.

## Use Case

Use this repo when you want a small on-chain sale primitive for campaigns such as:

- event tickets sold in package sizes like `x1`, `x3`, `x5`, or `x10`
- gated drops where buyers pay in an ERC-20 token
- wave-based access passes with limited inventory
- NFT ticket metadata hosted on IPFS

The core flow is:

1. Deploy `TicketERC721`.
2. Deploy `TicketBooking` with package sizes, prices, supplies, metadata URIs, sale window, payment token, and treasury.
3. Set the booking contract as the ticket NFT minter.
4. Activate sales.
5. Buyers approve the ERC-20 and call `bookTickets(packageId)`.
6. The contract transfers payment to treasury and mints a ticket NFT to the buyer.

## Contracts

- `TicketBooking.sol` manages the sale wave, package inventory, ERC-20 payment, and ticket NFT minting.
- `TicketERC721.sol` represents purchased ticket bundles and supports owner-controlled redemption.
- `CardERC721.sol` is a minimal collectible card contract for campaign rewards or membership cards.
- `MockERC20.sol` is test-only and should not be deployed to production.

## Security Notes

- No private keys, RPC secrets, explorer keys, or Pinata keys are committed.
- Deployment reads from `.env`.
- ERC-20 transfers use OpenZeppelin `SafeERC20`.
- `bookTickets` is protected by `ReentrancyGuard`.
- Constructor input is validated for zero addresses, invalid windows, empty packages, and mismatched arrays.
- Each wallet can book once per sale wave. Remove that rule only if your product needs repeat purchases.
- This is a starter contract set, not an audited production system.

## Setup

```bash
npm install
cp .env.example .env
npm run compile
npm test
```

## Deployment

Deploy the ticket NFT:

```bash
npx hardhat run scripts/deployTicketNFT.js --network amoy
```

Set `TICKET_NFT` in `.env` to the deployed address, then deploy the sale:

```bash
npx hardhat run scripts/deployTicketBooking.js --network amoy
```

After deployment, call `setMinter(<TicketBooking address>)` on `TicketERC721`, then call `activateSales()` on `TicketBooking`.

The minter step is scripted:

```bash
npx hardhat run scripts/setTicketMinter.js --network amoy
```

## Environment

`PACKAGE_PRICES` must use the payment token's smallest unit. For USDC or USDT, `1000000` means `1.00`.

`START_TIME` and `END_TIME` are Unix timestamps in seconds.

`PACKAGE_URIS` should point to the metadata JSON for each ticket package, for example `ipfs://...`.
