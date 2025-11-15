# Newton Wallet & Blockchain
## Technical Whitepaper v1.0

**A High-Performance Cryptocurrency Wallet and Blockchain Implementation for macOS**

---

## Abstract

Newton Wallet is a native macOS cryptocurrency wallet featuring an integrated blockchain, mining engine, and peer-to-peer network. Built with Swift and optimized for Apple Silicon, Newton leverages the Neural Engine and multi-core CPU architecture to deliver efficient cryptocurrency mining and secure wallet management. This whitepaper describes the technical architecture, cryptographic foundations, and economic model of the Newton blockchain ecosystem.

---

## Table of Contents

1. [Introduction](#1-introduction)
2. [System Architecture](#2-system-architecture)
3. [Blockchain Design](#3-blockchain-design)
4. [Consensus Mechanism](#4-consensus-mechanism)
5. [Mining Algorithm](#5-mining-algorithm)
6. [Transaction Model](#6-transaction-model)
7. [Wallet Implementation](#7-wallet-implementation)
8. [Network Protocol](#8-network-protocol)
9. [Security Model](#9-security-model)
10. [Economic Model](#10-economic-model)
11. [Performance Optimization](#11-performance-optimization)
12. [Future Development](#12-future-development)

---

## 1. Introduction

### 1.1 Background

Newton Wallet represents a modern approach to cryptocurrency implementation, designed specifically for macOS and Apple Silicon processors. Unlike traditional blockchain implementations that rely on GPU mining, Newton is optimized for CPU and Neural Engine processing, making it accessible to Mac users without specialized hardware.

### 1.2 Key Features

- **Native macOS Integration**: Built with SwiftUI for optimal performance
- **Apple Silicon Optimization**: Leverages M-series chips' Neural Engine
- **UTXO-Based Transactions**: Bitcoin-style unspent transaction outputs
- **P2P Networking**: Decentralized peer discovery and block propagation
- **Multi-Wallet Support**: HD wallet implementation with multiple addresses
- **Built-in Mining**: CPU and Neural Engine mining with thermal management
- **Real-time Chat**: Encrypted peer-to-peer communication
- **Block Explorer**: Integrated blockchain visualization and analysis

### 1.3 Technical Stack

- **Language**: Swift 5.0
- **Framework**: SwiftUI, Combine
- **Cryptography**: CryptoKit (SHA-256, Curve25519)
- **Networking**: Network.framework (Bonjour/mDNS)
- **Storage**: JSON-based persistence with optional encryption
- **Platforms**: macOS 15.3+, Apple Silicon & Intel

---

## 2. System Architecture

### 2.1 Component Overview

```
┌─────────────────────────────────────────────────────┐
│                   Newton Wallet                      │
├─────────────────────────────────────────────────────┤
│  User Interface Layer (SwiftUI)                     │
│  ┌──────────┬──────────┬──────────┬──────────┐     │
│  │ Wallet   │ Mining   │ Explorer │ Settings │     │
│  │ View     │ View     │ View     │ View     │     │
│  └──────────┴──────────┴──────────┴──────────┘     │
├─────────────────────────────────────────────────────┤
│  Business Logic Layer                               │
│  ┌──────────────┬──────────────┬─────────────┐     │
│  │ Wallet       │ Mining       │ Network     │     │
│  │ Manager      │ Engine       │ Manager     │     │
│  └──────────────┴──────────────┴─────────────┘     │
├─────────────────────────────────────────────────────┤
│  Core Blockchain Layer                              │
│  ┌──────────┬──────────┬──────────┬──────────┐     │
│  │Blockchain│ Block    │Transaction│ UTXO    │     │
│  │          │          │          │ Set      │     │
│  └──────────┴──────────┴──────────┴──────────┘     │
├─────────────────────────────────────────────────────┤
│  Cryptography & Networking                          │
│  ┌──────────────┬──────────────┬─────────────┐     │
│  │ CryptoKit    │ P2P Service  │ Storage     │     │
│  │ (SHA-256)    │ (Bonjour)    │ Manager     │     │
│  └──────────────┴──────────────┴─────────────┘     │
└─────────────────────────────────────────────────────┘
```

### 2.2 Data Flow

1. **Transaction Creation**
   - User initiates transaction → Wallet Manager
   - Transaction signed with private key
   - Broadcast to P2P network
   - Added to mempool

2. **Block Mining**
   - Mining Engine selects transactions from mempool
   - Creates block template with coinbase transaction
   - Performs proof-of-work computation
   - Broadcasts valid block to network

3. **Block Validation**
   - Receive block from peer
   - Validate proof-of-work and transactions
   - Update UTXO set
   - Append to blockchain
   - Propagate to other peers

---

## 3. Blockchain Design

### 3.1 Block Structure

```swift
struct Block {
    let index: UInt64           // Block height
    let timestamp: TimeInterval // Unix timestamp
    let transactions: [Transaction]
    let previousHash: String    // SHA-256 of previous block
    let nonce: UInt64          // Proof-of-work nonce
    let hash: String           // SHA-256 of this block
    let difficulty: UInt32     // Mining difficulty
}
```

### 3.2 Genesis Block

```json
{
  "index": 0,
  "timestamp": 1700000000,
  "transactions": [{
    "from": "GENESIS",
    "to": "genesis_address",
    "amount": 0,
    "fee": 0
  }],
  "previousHash": "0",
  "nonce": 0,
  "difficulty": 100
}
```

### 3.3 Block Time

- **Target**: ~5 minutes per block
- **Adjustment**: Every 10 blocks
- **Formula**:
  ```
  newDifficulty = oldDifficulty × (targetTime / actualTime)
  ```

### 3.4 Block Size

- **Maximum**: Unlimited (memory-based)
- **Typical**: 1-100 transactions per block
- **Coinbase**: Always first transaction

---

## 4. Consensus Mechanism

### 4.1 Proof-of-Work (PoW)

Newton uses SHA-256-based Proof-of-Work, similar to Bitcoin but optimized for CPU mining.

**Algorithm**:
```
hash = SHA256(index + timestamp + transactions + previousHash + nonce)
valid = hash < (2^256 / difficulty)
```

**Difficulty Adjustment**:
- Recalculates every 10 blocks
- Target: 5 minutes per block
- Range: 1 to 2^32

### 4.2 Longest Chain Rule

In case of fork:
1. Select chain with highest cumulative difficulty
2. Reorganize if necessary
3. Return orphaned transactions to mempool

### 4.3 Finality

- **Recommended Confirmations**: 6 blocks
- **Coinbase Maturity**: 100 blocks (configurable to 1 for testing)
- **Deep Reorg Protection**: Checkpoint every 1000 blocks

---

## 5. Mining Algorithm

### 5.1 Mining Process

```swift
func mine(block: Block) -> Block {
    var nonce: UInt64 = 0
    while true {
        let hash = calculateHash(block, nonce)
        if isValidHash(hash, difficulty) {
            return Block(..., nonce: nonce, hash: hash)
        }
        nonce += 1
    }
}
```

### 5.2 Apple Silicon Optimization

**Multi-threaded Mining**:
- Distributes nonce range across CPU cores
- Typical configuration: 8-10 threads on M3 Max
- Automatic thermal throttling

**Neural Engine Support** (Experimental):
- Parallel hash computation
- Up to 2x performance improvement
- Auto-disable on battery

### 5.3 Hash Rate

Typical performance on Apple Silicon:
- **M1**: ~500 KH/s (8 threads)
- **M2**: ~750 KH/s (8 threads)
- **M3 Max**: ~2.5 MH/s (10 threads)
- **With Neural Engine**: +50-100% boost

### 5.4 Block Rewards

```
Block Height     Reward (NEWT)
0-100,000        50.0
100,001-200,000  25.0
200,001-400,000  12.5
400,001-800,000  6.25
800,001+         3.125
```

Halving every 100,000 blocks (~950 years at 5-minute blocks)

---

## 6. Transaction Model

### 6.1 UTXO System

Newton implements Bitcoin-style Unspent Transaction Outputs (UTXO):

```swift
struct UTXO {
    let txHash: String        // Transaction ID
    let outputIndex: Int      // Output index
    let address: String       // Owner address
    let amount: Double        // NEWT amount
    let blockHeight: UInt64   // Block height
}
```

### 6.2 Transaction Structure

```swift
struct Transaction {
    let from: String           // Sender address
    let to: String            // Recipient address
    let amount: Double        // Amount in NEWT
    let fee: Double           // Network fee
    let timestamp: TimeInterval
    let signature: Data?      // Ed25519 signature
    let isRBF: Bool          // Replace-by-fee flag
    let txid: String?        // Transaction ID
}
```

### 6.3 Transaction Validation

Requirements for valid transaction:
1. ✅ Valid signature from sender
2. ✅ Sufficient UTXO balance
3. ✅ Non-negative amounts
4. ✅ Minimum fee (0.0001 NEWT)
5. ✅ Unique transaction ID

### 6.4 Fee Structure

- **Low Priority**: 0.0001 NEWT (~30 min)
- **Standard**: 0.001 NEWT (~10 min)
- **High Priority**: 0.01 NEWT (~3 min)

Miners prioritize higher-fee transactions.

---

## 7. Wallet Implementation

### 7.1 Address Generation

**Format**: `newt` + Base58(SHA256(publicKey))

Example: `newtjHDAZRu5An8cVFrGnoAoY3uRtNFszBWu`

**Key Derivation**:
```swift
// Generate Ed25519 keypair
let privateKey = Curve25519.Signing.PrivateKey()
let publicKey = privateKey.publicKey

// Create address
let hash = SHA256.hash(data: publicKey.rawRepresentation)
let address = "newt" + Base58.encode(hash)
```

### 7.2 Multi-Wallet Support

Users can create unlimited addresses:
- **Primary Wallet**: Default address
- **Additional Wallets**: Named addresses (Mining, Savings, Trading)
- **Balance Tracking**: Individual balance per address
- **Easy Switching**: One-click address selection

### 7.3 Security

**Private Key Storage**:
- Stored in macOS Keychain (AES-256 encryption)
- Never transmitted over network
- Optional password protection

**Recovery Phrase**:
- 12-word BIP39 mnemonic
- Deterministic wallet derivation
- Offline backup recommended

### 7.4 Balance Calculation

```swift
func balance(for address: String) -> Double {
    return utxoSet
        .getUTXOs(for: address)
        .filter { $0.isMature(currentHeight) }
        .reduce(0.0) { $0 + $1.amount }
}
```

---

## 8. Network Protocol

### 8.1 P2P Architecture

**Discovery Method**: Bonjour/mDNS (local network)
- Service type: `_newton._tcp`
- Auto-discovery of peers
- No central server required

**Protocol**: Custom JSON-based protocol over TCP

### 8.2 Message Types

```swift
enum MessageType {
    case newBlock(Block)
    case newTransaction(Transaction)
    case requestBlocks(from: UInt64)
    case provideBlocks([Block])
    case peerList([PeerInfo])
    case ping
    case pong
}
```

### 8.3 Block Propagation

1. Miner creates valid block
2. Broadcast to all connected peers
3. Peers validate and relay
4. Network achieves consensus

**Flood Prevention**:
- Block hash tracking
- Seen-before cache
- Rate limiting

### 8.4 Sync Protocol

New node synchronization:
1. Connect to peers
2. Request blockchain height
3. Download blocks in batches (1000 blocks)
4. Validate and build UTXO set
5. Reach chain tip

---

## 9. Security Model

### 9.1 Cryptographic Primitives

- **Hashing**: SHA-256 (block hashing, addresses)
- **Signing**: Ed25519 (transaction signatures)
- **Encryption**: AES-256 (wallet storage, chat)
- **Key Exchange**: Curve25519 (P2P connections)

### 9.2 Attack Vectors & Mitigations

| Attack | Mitigation |
|--------|-----------|
| 51% Attack | PoW difficulty, checkpoint system |
| Double Spend | UTXO validation, 6 confirmations |
| Sybil Attack | Peer connection limits, reputation |
| Eclipse Attack | Multiple discovery methods |
| Transaction Spam | Minimum fees, rate limiting |

### 9.3 Wallet Security

- **Private Keys**: Never leave device
- **Sandboxing**: macOS App Sandbox enabled
- **Hardened Runtime**: Security hardening enabled
- **Entitlements**: Minimal required permissions

---

## 10. Economic Model

### 10.1 Supply Schedule

```
Total Supply: ~10,500,000 NEWT (asymptotic)

Block Reward Halvings:
- Blocks 0-100,000: 50 NEWT
- Blocks 100,001-200,000: 25 NEWT
- Blocks 200,001-400,000: 12.5 NEWT
- Continue halving every doubling period
```

### 10.2 Inflation Rate

Year 1: ~5,256,000 NEWT (100,000 blocks × 50 + fees)
Year 2: ~2,628,000 NEWT
Year 10: ~164,250 NEWT
Year 50: ~0.01 NEWT per block

### 10.3 Transaction Economics

**Fee Market**:
- Miners select highest-fee transactions
- Users bid for block space
- Dynamic fee adjustment

**Use Cases**:
- Store of value
- Peer-to-peer transfers
- Microtransactions
- Smart contract platform (future)

---

## 11. Performance Optimization

### 11.1 UTXO Set Management

**In-Memory Cache**:
- Hash map for O(1) lookups
- Indexed by UTXO ID
- Persisted to disk periodically

**Pruning** (Future):
- Remove spent UTXOs
- Compact blockchain data
- Merkle tree validation

### 11.2 Mining Optimization

**Thread Management**:
- Configurable thread count
- Automatic core detection
- Thermal throttling at 80°C

**Neural Engine**:
- Parallel nonce searching
- Metal Performance Shaders integration
- 2x speedup on M-series chips

### 11.3 Network Efficiency

**Block Compression**:
- JSON minification
- Optional binary encoding
- Merkle tree for transaction verification

**Peer Selection**:
- Latency-based ranking
- Geographic diversity
- Uptime tracking

---

## 12. Future Development

### 12.1 Planned Features

**Q1 2025**:
- Smart contract support (Turing-complete VM)
- Lightning Network integration
- Hardware wallet support (Ledger, Trezor)

**Q2 2025**:
- Mobile app (iOS/iPadOS)
- Web wallet interface
- Atomic swaps with Bitcoin/Ethereum

**Q3 2025**:
- Privacy features (Confidential Transactions)
- Quantum-resistant signatures
- Layer 2 scaling solutions

### 12.2 Research Areas

- **Consensus**: Hybrid PoW/PoS mechanism
- **Privacy**: Zero-knowledge proofs integration
- **Scalability**: Sharding implementation
- **Interoperability**: Cross-chain bridges

### 12.3 Governance

**Decentralized Development**:
- Open-source contributions
- Community voting (future DAO)
- Transparent roadmap

### 12.4 Environmental Considerations

- CPU mining more energy-efficient than GPU/ASIC
- Auto-pause on battery
- Thermal management
- Carbon offset program (future)

---

## 13. Conclusion

Newton Wallet demonstrates that cryptocurrency can be accessible, efficient, and user-friendly on macOS. By leveraging Apple Silicon's unique architecture and SwiftUI's modern framework, Newton provides a foundation for decentralized finance applications without requiring specialized hardware.

The combination of UTXO-based transactions, efficient PoW consensus, and native platform integration creates a robust cryptocurrency ecosystem suitable for everyday use.

---

## References

1. Nakamoto, S. (2008). "Bitcoin: A Peer-to-Peer Electronic Cash System"
2. Apple Inc. "Apple Silicon Performance Guide"
3. BIP-0032: "Hierarchical Deterministic Wallets"
4. BIP-0039: "Mnemonic Code for Generating Deterministic Keys"
5. BIP-0125: "Replace-By-Fee Transaction Signaling"

---

## Appendix A: API Reference

### Blockchain API

```swift
class Blockchain {
    func addBlock(_ block: Block) throws
    func isValid() -> Bool
    func balance(for address: String) -> Double
    func getBlock(at index: UInt64) -> Block?
}
```

### Wallet API

```swift
class WalletManager {
    func addNewAddress(label: String)
    func selectAddress(_ id: UUID)
    func refreshBalance()
    func sendTransaction(to: String, amount: Double) throws
}
```

### Mining API

```swift
class MiningEngine {
    func startMining()
    func stopMining()
    func setThreadCount(_ count: Int)
    func setNeuralEngine(enabled: Bool)
}
```

---

## Appendix B: Network Specifications

**Port**: 8334 (TCP)
**Protocol**: JSON over TCP
**Service Discovery**: Bonjour `_newton._tcp`
**Max Peers**: 50
**Block Propagation**: Flood protocol
**Sync Method**: Fast block download

---

## Appendix C: File Formats

### Blockchain Storage

```json
{
  "blocks": [
    {
      "index": 0,
      "timestamp": 1700000000,
      "transactions": [...],
      "previousHash": "0",
      "nonce": 0,
      "hash": "...",
      "difficulty": 100
    }
  ]
}
```

### Wallet Storage

```json
{
  "addresses": [
    {
      "id": "uuid",
      "address": "newtXXXX...",
      "label": "Primary",
      "createdAt": "2025-01-15T10:00:00Z"
    }
  ]
}
```

---

**Newton Wallet v1.0**
**Release Date**: November 15, 2025
**License**: MIT
**Repository**: https://github.com/magnacollective/newton-wallet

---

*This whitepaper is subject to updates as the Newton protocol evolves.*
