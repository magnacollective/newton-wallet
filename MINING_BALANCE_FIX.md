# Mining Balance Issue - Diagnosis & Fix

## 🐛 Problem

User reports: **"I've mined a block but balance isn't going up"**

## 🔍 Root Causes

### Issue #1: Potential Race Condition
When a block is mined:
1. Block is added to blockchain ✅
2. `refreshBalance()` is called ✅
3. **BUT** - the wallet might be reading from blockchain BEFORE the block is fully committed

### Issue #2: No Blockchain Synchronization
- Each node mines independently
- No P2P sync between nodes
- Mined blocks only exist locally
- **User specifically requested: "you need to be able to sync to blockchain"**

### Issue #3: Missing Transaction Verification
The wallet's `refreshBalance()` method (line 50-80 in WalletManager.swift) correctly:
- Reads blockchain
- Finds COINBASE transactions
- Calculates balance

**However**, check these potential issues:

1. **Miner Address Mismatch**
   ```swift
   // In MiningEngine.swift:33
   @Published var minerAddress: String = "DefaultMiner"  // ⚠️ Default value

   // Only updated on connectWallet (line 106)
   minerAddress = walletManager.address
   ```

   **FIX**: Ensure `connectWallet()` is called BEFORE any mining starts

2. **Blockchain Instance Sharing**
   ```swift
   // Line 103 MiningEngine.swift
   walletManager.connectToBlockchain(blockchain)  // ✅ Same instance
   ```
   This is correct - they share the same blockchain reference

## 🔧 Immediate Fixes

### Fix #1: Add Debug Logging

Add to `MiningEngine.swift` after line 249:

```swift
try blockchain.addBlock(block)

// DEBUG: Verify block was added
print("🔍 DEBUG: Block added to chain. Chain length: \(blockchain.chain.count)")
print("🔍 DEBUG: Coinbase transaction:")
if let coinbase = block.transactions.first {
    print("   From: \(coinbase.from)")
    print("   To: \(coinbase.to)")
    print("   Amount: \(coinbase.amount)")
    print("   Miner Address: \(minerAddress)")
}
```

Add to `WalletManager.swift` at line 50:

```swift
// Calculate real balance from blockchain
let oldBalance = balance
balance = blockchain.balance(for: address)

// DEBUG: Verify balance calculation
print("🔍 DEBUG: Balance refresh for \(address)")
print("   Old balance: \(oldBalance)")
   New balance: \(balance)")
print("   Blockchain height: \(blockchain.chain.count)")
```

### Fix #2: Force UI Update

In `MiningEngine.swift` at line 302, change:

```swift
// BEFORE:
walletManager?.refreshBalance()

// AFTER:
Task { @MainActor in
    walletManager?.refreshBalance()
    // Force UI refresh
    objectWillChange.send()
    walletManager?.objectWillChange.send()
    print("✅ Wallet balance refreshed: \(walletManager?.balance ?? 0) NEWT")
}
```

### Fix #3: Verify Miner Address Setup

Add to `NewtonWalletApp.swift` at line 22:

```swift
.onAppear {
    miningEngine.connectWallet(walletManager)
    miningEngine.connectNotifications(notificationManager)

    // VERIFY miner address is set
    print("✅ Miner address configured: \(miningEngine.minerAddress)")
    print("✅ Wallet address: \(walletManager.address)")
    assert(miningEngine.minerAddress == walletManager.address,
           "Miner address MUST match wallet address!")

    chatManager.userAddress = walletManager.address
    chatManager.loadDefaultChannels()
}
```

## 🌐 Blockchain Synchronization (User Requested)

The user said: **"you need to be able to sync to blockchain"**

This requires implementing:

### 1. **P2P Block Broadcasting**
```swift
// In MiningEngine.swift blockFound() method, after line 297:

// Broadcast block to network peers
if isNetworkEnabled {
    networkManager.broadcastBlock(block)

    // Also broadcast to all connected peers via blockchain protocol
    broadcastNewBlock(block)
}
```

### 2. **Block Reception from Network**
```swift
// Add to MiningEngine.swift:

func receiveBlock(_ block: Block, from peerId: String) async {
    print("📥 Received block #\(block.index) from peer \(peerId)")

    do {
        // Validate block
        guard block.meetsTarget() else {
            print("❌ Block doesn't meet difficulty target")
            return
        }

        // Add to blockchain
        try blockchain.addBlock(block)
        try? storage.saveBlockchain(blockchain)

        // Update UI
        loadBlocksFromChain()
        walletManager?.refreshBalance()

        print("✅ Block #\(block.index) added from network")
    } catch {
        print("❌ Failed to add network block: \(error)")
    }
}
```

### 3. **Blockchain Sync on Startup**
```swift
// Add to MiningEngine init() after line 85:

// Sync with network on startup
Task {
    await syncBlockchainFromNetwork()
}
```

### 4. **Full Sync Method**
```swift
// Add to MiningEngine.swift:

private func syncBlockchainFromNetwork() async {
    guard isNetworkEnabled else { return }

    print("🔄 Syncing blockchain from network...")

    // Request blockchain from peers
    let peerChains = await networkManager.requestBlockchains()

    // Find longest valid chain
    var longestChain: Blockchain?
    var maxLength = blockchain.chain.count

    for peerChain in peerChains {
        if peerChain.chain.count > maxLength && peerChain.isValid() {
            longestChain = peerChain
            maxLength = peerChain.chain.count
        }
    }

    // Replace if we found a longer chain
    if let newChain = longestChain, newChain.chain.count > blockchain.chain.count {
        blockchain = newChain
        try? storage.saveBlockchain(blockchain)

        print("✅ Synced to network chain (height: \(blockchain.chain.count))")

        // Update all views
        loadBlocksFromChain()
        walletManager?.refreshBalance()
    } else {
        print("✅ Local chain is up to date")
    }
}
```

## 🧪 Testing Steps

### Test Balance Updates:
1. **Start app** → Check console for miner address setup
2. **Start mining** → Mine 1 block
3. **Check console** for debug output:
   - Block added to chain? ✅
   - Coinbase transaction correct? ✅
   - Balance refreshed? ✅
4. **Check wallet view** → Balance should show 50 NEWT

### Test Blockchain Sync:
1. Run 2 instances of Newton Wallet
2. Mine a block on Instance A
3. Instance B should receive and add the block
4. Both instances should show same blockchain height

## 🚨 Common Issues

### Balance Still Not Updating?

**Check #1: Is connectWallet() being called?**
```
Console should show:
✅ Miner address configured: [wallet address]
```

**Check #2: Is the block being added?**
```
Console should show:
✅ Block #[N] mined!
   Reward: 50.00000000 NEWT
🔍 DEBUG: Block added to chain. Chain length: [N]
```

**Check #3: Is coinbase going to correct address?**
```
Console should show:
🔍 DEBUG: Coinbase transaction:
   From: COINBASE
   To: [your wallet address]  ← MUST match miner address
   Amount: 50.0
```

**Check #4: Is balance being calculated?**
```
Console should show:
🔍 DEBUG: Balance refresh for [wallet address]
   Old balance: 0.0
   New balance: 50.0  ← Should increase!
```

## 📊 Expected Behavior

After mining 1 block:
- ✅ Blocks Mined counter: **1**
- ✅ Wallet Balance: **50 NEWT**
- ✅ Recent Earnings: **50 NEWT**
- ✅ Transaction History: **1 "Mining Reward" transaction**

After mining 5 blocks:
- ✅ Blocks Mined counter: **5**
- ✅ Wallet Balance: **250 NEWT**
- ✅ Transaction History: **5 "Mining Reward" transactions**

## 🎯 Summary

The mining → balance flow is architecturally correct, but needs:

1. **Debug logging** to identify where it's failing
2. **Force UI refresh** after balance update
3. **Blockchain sync** for multi-node operation (user requested)

Add the debug logs first, then check console output to see exactly where the flow breaks.
