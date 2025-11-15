
# Newton Wallet - Complete Deployment Guide

## 🚀 Production Deployment Checklist

### Phase 1: Pre-Launch Preparation (Weeks 1-4)

#### 1.1 Fill Checkpoint Hashes
**Status**: ⚠️ Required before mainnet

**Steps**:
```bash
# 1. Deploy testnet and mine to checkpoint heights
# Run full node and mine blocks 0, 1000, 10000, 50000, 100000

# 2. Extract block hashes at checkpoint heights
# Use blockchain explorer or RPC commands

# 3. Update Blockchain.swift with actual hashes
```

**File**: `Newton/NewtonCore/Blockchain.swift`

```swift
public static let checkpoints: [UInt64: String] = [
    0: "0000000000000000000000000000000000000000000000000000000000000000", // Genesis
    1000: "YOUR_BLOCK_HASH_AT_1000",
    10000: "YOUR_BLOCK_HASH_AT_10000",
    50000: "YOUR_BLOCK_HASH_AT_50000",
    100000: "YOUR_BLOCK_HASH_AT_100000"
]
```

#### 1.2 Set Up DNS Seed Servers
**Status**: ⚠️ Critical for peer discovery

**Required Infrastructure**:
- 3-5 seed servers with public IPs
- DNS A records for seed domains
- DNS seed daemon software

**DNS Configuration**:
```bash
# Set up DNS A records (use your DNS provider)
seed.newtoncoin.io    → 45.79.143.25
seed1.newtoncoin.io   → 104.200.29.15
seed2.newtoncoin.io   → 192.81.221.45
seed3.newtoncoin.io   → [additional IPs]
```

**DNS Seed Daemon** (two options):

**Option A: Use bitcoin-seeder (recommended)**
```bash
# Clone bitcoin-seeder
git clone https://github.com/sipa/bitcoin-seeder.git
cd bitcoin-seeder

# Configure for Newton
# Edit dns.c and change:
# - Port from 8333 to Newton port
# - Protocol version
# - Magic bytes for Newton network

# Build
make

# Run
./dnsseed -h seed.newtoncoin.io -n ns1.newtoncoin.io -m admin@newtoncoin.io
```

**Option B: Custom DNS Seed Server**

Create: `dns-seed-server.swift`

```swift
import Foundation
import Network

/// Simple DNS seed server for Newton
class DNSSeedServer {
    private var activeNodes: [String] = []
    private let port: UInt16 = 53

    func start() {
        // Listen on port 53
        // Return random subset of active full nodes
        // Update node list every 60 seconds
    }

    func updateNodeList() {
        // Ping known nodes
        // Remove stale nodes
        // Add new discovered nodes
    }
}
```

#### 1.3 Deploy Full Nodes
**Minimum**: 5 full nodes for mainnet launch

**Server Requirements**:
- **CPU**: 4+ cores
- **RAM**: 8+ GB
- **Storage**: 500 GB SSD
- **Bandwidth**: 100+ Mbps
- **OS**: Ubuntu 22.04 LTS

**Deployment**:
```bash
# 1. Set up server
ssh root@your-server-ip

# 2. Install dependencies
apt update
apt install -y build-essential git

# 3. Clone and build
git clone https://github.com/your-org/newton-wallet.git
cd newton-wallet
swift build -c release

# 4. Configure
mkdir -p ~/.newton
cat > ~/.newton/config.json <<EOF
{
  "port": 8333,
  "rpcPort": 8332,
  "dataDir": "/var/newton/data",
  "minerAddress": "YOUR_MINER_ADDRESS"
}
EOF

# 5. Run as service
sudo cp newton.service /etc/systemd/system/
sudo systemctl enable newton
sudo systemctl start newton

# 6. Verify
sudo systemctl status newton
tail -f /var/log/newton/debug.log
```

#### 1.4 Create Monitoring Dashboard

**Prometheus + Grafana Setup**:
```yaml
# prometheus.yml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'newton-nodes'
    static_configs:
      - targets:
        - 'node1.newtoncoin.io:9100'
        - 'node2.newtoncoin.io:9100'
        - 'node3.newtoncoin.io:9100'
```

**Metrics to Monitor**:
- Block height
- Peer count
- Transaction mempool size
- Hash rate
- Network difficulty
- Block propagation time

---

### Phase 2: Testnet Launch (Weeks 5-12)

#### 2.1 Deploy Testnet

**Network Parameters**:
```swift
// TestnetConfig.swift
public enum NetworkType {
    case mainnet
    case testnet
}

public struct NetworkConfig {
    public static var current: NetworkType = .testnet

    public static let port: UInt16 = current == .testnet ? 18333 : 8333
    public static let magic: UInt32 = current == .testnet ? 0x0b110907 : 0xd9b4bef9
    public static let genesisTimestamp: TimeInterval = current == .testnet ?
        Date().timeIntervalSince1970 : 1699800000
}
```

#### 2.2 Faucet for Testnet

Create: `testnet-faucet.swift`

```swift
import Vapor

func routes(_ app: Application) throws {
    app.post("faucet") { req async throws -> Response in
        let address = try req.content.decode(FaucetRequest.self).address

        // Validate address
        guard address.hasPrefix("tnewt1q") else {
            throw Abort(.badRequest, reason: "Invalid testnet address")
        }

        // Send 10 testnet NEWT
        let tx = try await sendTestnetCoins(to: address, amount: 10.0)

        return Response(status: .ok, body: .init(string: tx.txid))
    }
}
```

#### 2.3 Block Explorer

**Frontend**: React + Next.js
**Backend**: REST API

**API Endpoints**:
```
GET /api/blocks - List recent blocks
GET /api/block/:hash - Block details
GET /api/tx/:txid - Transaction details
GET /api/address/:addr - Address balance and history
GET /api/stats - Network statistics
```

**Implementation**:
```swift
// BlockExplorerAPI.swift
import Vapor

func routes(_ app: Application) throws {
    app.get("api", "block", ":hash") { req async throws -> Block in
        let hash = req.parameters.get("hash")!
        return try await blockchain.getBlock(hash: hash)
    }

    app.get("api", "address", ":addr") { req async throws -> AddressInfo in
        let addr = req.parameters.get("addr")!
        let balance = blockchain.balance(for: addr)
        let txs = blockchain.getTransactions(for: addr)
        return AddressInfo(address: addr, balance: balance, transactions: txs)
    }
}
```

#### 2.4 Testing Checklist

**Functional Tests**:
- [ ] Send transaction
- [ ] Receive transaction
- [ ] Mine block
- [ ] Sync from genesis
- [ ] RBF replacement
- [ ] Multi-sig transaction
- [ ] Time-locked transaction
- [ ] SegWit transaction
- [ ] Peer discovery
- [ ] Network sync

**Stress Tests**:
- [ ] 10,000 transactions in mempool
- [ ] Sync 100,000 blocks
- [ ] 100 concurrent connections
- [ ] Fork resolution
- [ ] Chain reorganization

**Security Tests**:
- [ ] Double-spend attempt
- [ ] Invalid signature
- [ ] Invalid block
- [ ] Malformed transaction
- [ ] Network attack (eclipse, sybil)

---

### Phase 3: Security Audit (Weeks 13-16)

#### 3.1 Code Audit Checklist

**Cryptography**:
- [ ] Key generation (proper randomness)
- [ ] Signature validation
- [ ] Hash functions (no collisions)
- [ ] Merkle tree implementation

**Consensus**:
- [ ] Block validation
- [ ] Transaction validation
- [ ] Double-spend prevention
- [ ] Difficulty adjustment
- [ ] Chain selection (longest chain)

**Network**:
- [ ] DoS protection
- [ ] Eclipse attack prevention
- [ ] Peer banning logic
- [ ] Message validation

**Wallet**:
- [ ] Key storage security
- [ ] Backup/recovery
- [ ] No key leakage
- [ ] Secure communication

#### 3.2 Bug Bounty Program

**Rewards**:
- Critical (remote code execution, fund theft): $10,000
- High (consensus break, DoS): $5,000
- Medium (wallet vulnerability): $2,000
- Low (UI bug, minor issue): $500

**Scope**:
- Core blockchain consensus
- Wallet security
- Network protocol
- Smart contracts (when implemented)

**Out of Scope**:
- Social engineering
- Physical attacks
- Third-party dependencies

---

### Phase 4: Mainnet Launch (Week 17+)

#### 4.1 Genesis Block Creation

```swift
// Generate mainnet genesis block
public static func generateMainnetGenesis() -> Block {
    let genesisTimestamp: TimeInterval = 1735689600 // Jan 1, 2025 00:00 UTC

    // Include message in coinbase
    let message = "Newton blockchain - The future of decentralized finance"

    let genesisTx = Transaction.coinbase(
        to: "GENESIS",
        reward: 50.0,
        fees: 0
    )

    return Block(
        index: 0,
        timestamp: genesisTimestamp,
        transactions: [genesisTx],
        previousHash: Data(repeating: 0, count: 32),
        nonce: 0,
        difficulty: 1000
    )
}
```

#### 4.2 Launch Coordination

**Timeline**:
```
T-24h: Deploy all full nodes
T-12h: Start DNS seeds
T-6h:  Final testing
T-1h:  Announce launch
T-0:   Mine genesis block
T+1h:  Monitor network
T+24h: Post-launch review
```

**Communication**:
- Twitter/X announcement
- Discord/Telegram notifications
- Email to community
- Press release
- Reddit AMA

#### 4.3 Mining Setup

**Solo Mining**:
```bash
# Configure miner
./newton-miner --address YOUR_ADDRESS --threads 8

# Or use Apple Neural Engine
./newton-miner --address YOUR_ADDRESS --neural-engine
```

**Pool Mining**:
```bash
# Run pool server
./newton-pool --port 3333 --fee 1.0

# Connect miners
./newton-miner --pool pool.newtoncoin.io:3333 --address YOUR_ADDRESS
```

#### 4.4 Exchange Listings

**Requirements**:
- Stable mainnet (3+ months)
- Active development team
- Security audit report
- Sufficient liquidity
- Community demand

**Integration Guide for Exchanges**:
```swift
// ExchangeIntegration.swift

// 1. Generate deposit addresses
let depositAddr = wallet.generateNewAddress(userId: "user123")

// 2. Monitor deposits
blockchain.onNewBlock { block in
    for tx in block.transactions {
        if let userId = addressToUserId[tx.to] {
            creditUserAccount(userId, amount: tx.amount)
        }
    }
}

// 3. Process withdrawals
func withdraw(userId: String, to: String, amount: Double) throws {
    let tx = try wallet.createTransaction(
        to: to,
        amount: amount,
        fee: 0.001
    )
    blockchain.broadcast(tx)
}
```

---

### Phase 5: Post-Launch Operations

#### 5.1 Maintenance Checklist

**Daily**:
- [ ] Monitor node health
- [ ] Check block propagation
- [ ] Review logs for errors
- [ ] Update network statistics

**Weekly**:
- [ ] Software updates
- [ ] Security patches
- [ ] Community engagement
- [ ] Development progress

**Monthly**:
- [ ] Performance optimization
- [ ] Feature releases
- [ ] Security audit
- [ ] Community survey

#### 5.2 Upgrade Process

**Soft Fork** (backward-compatible):
```bash
# 1. Release new version
git tag v1.1.0
git push --tags

# 2. Notify node operators
# Email + Discord announcement

# 3. Gradual rollout
# Update 10% of nodes per day

# 4. Monitor for issues
# Watch for orphaned blocks
```

**Hard Fork** (not backward-compatible):
```swift
// Set activation block height
public static let hardForkHeight: UInt64 = 200_000

public func validateBlock(_ block: Block) -> Bool {
    if block.index >= Self.hardForkHeight {
        // New consensus rules
        return validateBlockV2(block)
    } else {
        // Old consensus rules
        return validateBlockV1(block)
    }
}
```

#### 5.3 Incident Response

**Severity Levels**:
1. **Critical**: Network halt, consensus break, fund loss
2. **High**: Major bug, DoS attack, wallet issue
3. **Medium**: Performance degradation, minor bug
4. **Low**: UI glitch, documentation error

**Response Plan**:
```
1. Assess severity
2. Notify team
3. Isolate problem
4. Deploy hotfix
5. Post-mortem
6. Update procedures
```

---

## 📦 Docker Deployment

### Full Node Docker Image

**Dockerfile**:
```dockerfile
FROM swift:5.9

WORKDIR /app

# Copy source
COPY . .

# Build
RUN swift build -c release

# Expose ports
EXPOSE 8333 8332

# Run
CMD [".build/release/newton-node"]
```

**Docker Compose**:
```yaml
version: '3.8'

services:
  newton-node:
    build: .
    ports:
      - "8333:8333"
      - "8332:8332"
    volumes:
      - newton-data:/var/newton/data
    restart: unless-stopped
    environment:
      - NETWORK=mainnet
      - MINER_ADDRESS=${MINER_ADDRESS}

  prometheus:
    image: prom/prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml

  grafana:
    image: grafana/grafana
    ports:
      - "3000:3000"
    depends_on:
      - prometheus

volumes:
  newton-data:
```

---

## 🌍 Geographic Distribution

**Recommended Node Locations**:
- North America: 2 nodes (US East, US West)
- Europe: 2 nodes (London, Frankfurt)
- Asia: 2 nodes (Singapore, Tokyo)
- Other: 1 node (Australia)

**Benefits**:
- Low latency worldwide
- DDoS resilience
- Legal jurisdiction diversity
- Network redundancy

---

## 📚 Additional Resources

### Documentation
- [API Reference](https://docs.newtoncoin.io/api)
- [Developer Guide](https://docs.newtoncoin.io/dev)
- [Mining Guide](https://docs.newtoncoin.io/mining)
- [Wallet Tutorial](https://docs.newtoncoin.io/wallet)

### Community
- Website: https://newtoncoin.io
- Discord: https://discord.gg/newton
- Twitter: @newtoncoin
- Reddit: r/newtoncoin
- GitHub: https://github.com/newton-blockchain

### Support
- Email: support@newtoncoin.io
- Bug Reports: https://github.com/newton-blockchain/issues
- Security: security@newtoncoin.io

---

## ✅ Final Pre-Launch Checklist

- [ ] All tests passing (unit + integration)
- [ ] Security audit completed
- [ ] Checkpoints configured
- [ ] DNS seeds operational
- [ ] Full nodes deployed (minimum 5)
- [ ] Block explorer live
- [ ] Documentation complete
- [ ] Community informed
- [ ] Marketing materials ready
- [ ] Exchange contacts established
- [ ] Incident response plan ready
- [ ] Monitoring dashboards configured
- [ ] Backup plan in place
- [ ] Legal review completed

---

**Last Updated**: 2025-01-13
**Network**: Testnet → Mainnet
**Status**: Ready for Production 🚀
