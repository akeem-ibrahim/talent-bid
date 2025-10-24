# TalentBid Protocol

**Decentralized Talent Marketplace on Stacks (Secured by Bitcoin)**

---

## 🔍 Overview

**TalentBid** is a decentralized, trustless freelance auction protocol built on the Stacks blockchain, leveraging Bitcoin’s finality. It enables verified talent providers to monetize their services through competitive, time-bound bidding while maintaining transparency, escrow enforcement, and immutable on-chain reputation.

The protocol uses Clarity smart contracts to orchestrate registration, bidding, escrow, and settlement — ensuring that all interactions are secure, tamper-proof, and censorship-resistant.

---

## ⚙️ System Overview

### Key Participants

* **Talent Providers**: Freelancers who register and create auctions for their services.
* **Clients/Bidders**: Users who place bids on active talent auctions.
* **Protocol Contract**: Smart contract managing auctions, escrow, fees, and settlements.

### Lifecycle Flow

1. **Talent Registration**: A user registers as a verified service provider.
2. **Auction Creation**: The talent sets up an auction, specifying service details, category, price, and duration.
3. **Bidding**: Clients place bids, with each bid exceeding the last by at least 5%.
4. **Escrow & Refunds**: Funds are held in escrow by the contract; previous highest bidders are refunded automatically.
5. **Completion**: After expiry, talent finalizes the auction and receives funds if a valid bidder exists.

---

## 🏗️ Contract Architecture

### Constants

* `FEE-RATE`: 5% platform fee.
* `MIN-AUCTION-DURATION`: 144 blocks (~24 hours).
* `MAX-AUCTION-DURATION`: 4320 blocks (~30 days).
* `MIN-PRICE`: 1 STX.
* `MAX-PRICE`: 1,000,000 STX.

### Errors

Comprehensive error handling using enumerated error codes (e.g., `ERR-NOT-AUTHORIZED`, `ERR-AUCTION-EXPIRED`, etc.) to enforce logical contract constraints and state transitions.

---

## 🧱 Core Modules

### Talent Management

* **`register-talent`**: Registers a user as a talent provider.
* **`get-talent-info`** *(read-only)*: Returns a talent’s profile.
* **`is-registered`** *(read-only)*: Checks registration status.

### Auction Lifecycle

* **`create-auction`**: Creates a new auction with details like title, description, category, price, and duration.
* **`place-bid`**: Allows users to place bids with automatic escrow and fee handling.
* **`complete-auction`**: Finalizes the auction and releases funds to the talent provider.

### Auction Queries

* **`get-auction`** *(read-only)*: Returns details for a specific auction.
* **`can-complete-auction`** *(read-only)*: Returns whether an auction is eligible for completion.
* **`get-contract-stats`** *(read-only)*: Returns platform-wide metrics.

---

## 🔁 Data Flow

### Auction Flow Diagram

```mermaid
sequenceDiagram
    participant Talent as Talent Provider
    participant Client as Bidder
    participant Contract as TalentBid Contract

    Talent->>Contract: register-talent()
    Talent->>Contract: create-auction(title, desc, price, duration)
    loop Auction Active
        Client->>Contract: place-bid(auction-id, amount)
        Contract->>Client: Refund previous bidder
        Contract->>Contract: Escrow new bid
    end
    Talent->>Contract: complete-auction(auction-id)
    Contract->>Talent: Transfer highest bid (minus fee)
```

---

## 🗃️ Storage Structures

### `talents` (Map)

| Field                 | Type   | Description                       |
| --------------------- | ------ | --------------------------------- |
| `verified`            | `bool` | Talent registration flag          |
| `rating`              | `uint` | Placeholder for future reputation |
| `total-earnings`      | `uint` | Cumulative STX earnings           |
| `auctions-completed`  | `uint` | Count of fulfilled auctions       |
| `registration-height` | `uint` | Block height of registration      |

### `auctions` (Map)

| Field             | Type                 | Description                        |
| ----------------- | -------------------- | ---------------------------------- |
| `talent`          | `principal`          | Auction creator                    |
| `title`           | `string-ascii (100)` | Service title                      |
| `description`     | `string-ascii (500)` | Detailed service description       |
| `price`           | `uint`               | Starting price                     |
| `end-height`      | `uint`               | Block height at which auction ends |
| `highest-bid`     | `uint`               | Leading bid amount                 |
| `highest-bidder`  | `optional principal` | Current highest bidder             |
| `status`          | `string-ascii (10)`  | "active" or "completed"            |
| `category`        | `string-ascii (50)`  | Service category                   |
| `creation-height` | `uint`               | Block height when auction created  |

---

## 🔐 Security Considerations

* **Escrowed STX**: Bids are locked in contract, preventing rug pulls.
* **Refunds**: Previous bidders are automatically refunded upon being outbid.
* **Self-Bidding Prevention**: Talent providers cannot bid on their own auctions.
* **Immutable Metadata**: Auction parameters and history are permanently recorded on-chain.

---

## 📈 Platform Stats

The protocol tracks key performance metrics using global variables:

* `total-auctions-completed`: Number of completed auctions.
* `total-fees-collected`: Cumulative STX collected as platform fees.

Accessible via `get-contract-stats()`.

---

## 📌 Future Enhancements

* **Dispute Resolution Layer**
* **On-chain Rating System**
* **Talent Verification DAO**
* **Support for Milestone-Based Auctions**
* **Integration with sBTC for Bitcoin-native payments**

---

## 🛠️ Development & Deployment

* **Language**: [Clarity](https://docs.stacks.co/write-smart-contracts/clarity-lang) (Stacks Smart Contract Language)
* **Stacks Blockchain**: Layer 2 secured by Bitcoin
* **Testing**: Recommended via [Clarinet](https://docs.stacks.co/clarity/clarinet-cli)

---

## 🧾 License

MIT License — Open for use, modification, and commercial deployment.

---

## ✉️ Contact

For questions, audits, or integration requests, reach out to the TalentBid development team or open an issue in the repository.
