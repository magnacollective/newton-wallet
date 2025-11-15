import Foundation

/// The Newton blockchain
public class Blockchain {
    public var chain: [Block]
    public var difficulty: UInt32
    public var utxoSet: UTXOSet  // UTXO set for tracking unspent outputs

    public static let initialBlockReward: Double = 50.0
    public static let halvingInterval: UInt64 = 210_000 // Halve every 210,000 blocks (~12 years at 3min/block)
    public static let maxSupply: Double = 21_000_000.0 // 21 million NEWT max supply
    public static let blockTime: TimeInterval = 180.0 // 3 minute target

    /// Checkpoints: Hardcoded block hashes to prevent long-range attacks
    /// Format: [height: blockHash]
    public static let checkpoints: [UInt64: String] = [
        0: "genesis",
        1000: "",  // To be filled after mainnet launch
        10000: "", // To be filled after mainnet launch
        50000: "", // To be filled after mainnet launch
        100000: "" // To be filled after mainnet launch
    ]

    public init() {
        self.chain = [Block.genesis()]
        self.difficulty = 1000 // Starting difficulty
        self.utxoSet = UTXOSet()
    }

    /// Get the latest block
    public var latestBlock: Block {
        return chain.last!
    }

    /// Calculate block reward for a given block height
    public static func blockReward(at height: UInt64) -> Double {
        let halvings = height / halvingInterval

        // After 64 halvings, reward becomes 0 (also prevents overflow)
        if halvings >= 64 {
            return 0.0
        }

        // Halve the reward: 50 → 25 → 12.5 → 6.25 → ...
        let reward = initialBlockReward / pow(2.0, Double(halvings))
        return reward
    }

    /// Get total supply mined so far
    public var totalSupply: Double {
        var supply: Double = 0

        for block in chain {
            supply += Self.blockReward(at: block.index)
        }

        return supply
    }

    /// Add a mined block to the chain
    public func addBlock(_ block: Block) throws {
        guard block.index == latestBlock.index + 1 else {
            throw BlockchainError.invalidIndex
        }

        guard block.previousHash == latestBlock.hash else {
            throw BlockchainError.invalidPreviousHash
        }

        guard block.meetsTarget() else {
            throw BlockchainError.insufficientWork
        }

        // Validate checkpoint if this block is at a checkpoint height
        if let checkpointHash = Self.checkpoints[block.index] {
            let blockHashHex = block.hash.map { String(format: "%02x", $0) }.joined()
            if !checkpointHash.isEmpty && blockHashHex != checkpointHash {
                throw BlockchainError.checkpointMismatch
            }
        }

        chain.append(block)

        // Update UTXO set with transactions from this block
        for tx in block.transactions {
            // Add new UTXOs from this transaction's outputs
            let txHash = tx.from == "COINBASE" ? "COINBASE-\(block.index)" : (tx.txid ?? UUID().uuidString)
            let utxo = UTXO(
                txHash: txHash,
                outputIndex: 0,
                address: tx.to,
                amount: tx.amount,
                blockHeight: block.index
            )
            utxoSet.add(utxo)

            // Note: UTXO spending would be handled by transaction inputs
            // For now, we're using a simplified account-based model for coinbase
            // Regular transactions would need proper UTXO input/output handling
        }

        // Adjust difficulty every 10 blocks for more responsive adjustment
        if block.index % 10 == 0 {
            adjustDifficulty()
        }

        // DEBUG: Log UTXO set update
        print("🔄 UTXO set updated for block #\(block.index)")
        print("   Total UTXOs: \(utxoSet.count)")
    }

    /// Create a new block template for mining
    public func createBlockTemplate(minerAddress: String, transactions: [Transaction] = []) -> Block {
        var txs = transactions

        let nextHeight = latestBlock.index + 1

        // Calculate total fees from transactions
        let totalFees = txs.reduce(0.0) { $0 + $1.fee }

        // Add coinbase transaction (mining reward + transaction fees)
        let reward = Self.blockReward(at: nextHeight)
        let coinbase = Transaction.coinbase(to: minerAddress, reward: reward, fees: totalFees)
        txs.insert(coinbase, at: 0)

        return Block(
            index: nextHeight,
            transactions: txs,
            previousHash: latestBlock.hash,
            difficulty: difficulty
        )
    }

    /// Adjust mining difficulty based on actual block time
    private func adjustDifficulty() {
        guard chain.count >= 10 else { return }

        let last10Blocks = chain.suffix(10)
        let timeSpan = last10Blocks.last!.timestamp - last10Blocks.first!.timestamp
        let expectedTime = Self.blockTime * 10

        let ratio = timeSpan / expectedTime

        // Adjust difficulty proportionally to maintain 3 minute blocks
        // More aggressive adjustment for faster convergence
        let adjustmentFactor: Double
        if ratio < 0.5 {
            // Blocks way too fast, double difficulty
            adjustmentFactor = 2.0
        } else if ratio < 0.8 {
            // Blocks too fast, increase by 25%
            adjustmentFactor = 1.25
        } else if ratio > 2.0 {
            // Blocks way too slow, halve difficulty
            adjustmentFactor = 0.5
        } else if ratio > 1.2 {
            // Blocks too slow, decrease by 20%
            adjustmentFactor = 0.8
        } else {
            // Within acceptable range, no adjustment
            adjustmentFactor = 1.0
        }

        let oldDifficulty = difficulty
        difficulty = max(100, UInt32(Double(difficulty) * adjustmentFactor)) // Minimum difficulty of 100

        if adjustmentFactor != 1.0 {
            print("⚙️  Difficulty adjusted: \(oldDifficulty) → \(difficulty) (actual/expected: \(String(format: "%.2f", ratio)))")
        }
    }

    /// Validate the entire blockchain
    public func isValid() -> Bool {
        for i in 1..<chain.count {
            let current = chain[i]
            let previous = chain[i - 1]

            // Check hash linkage
            if current.previousHash != previous.hash {
                return false
            }

            // Check proof of work
            if !current.meetsTarget() {
                return false
            }

            // Check index
            if current.index != previous.index + 1 {
                return false
            }

            // Validate checkpoints
            if let checkpointHash = Self.checkpoints[current.index] {
                if !checkpointHash.isEmpty {
                    let blockHashHex = current.hash.map { String(format: "%02x", $0) }.joined()
                    if blockHashHex != checkpointHash {
                        print("❌ Checkpoint validation failed at height \(current.index)")
                        return false
                    }
                }
            }
        }

        return true
    }

    /// Check if we can skip validation before a checkpoint
    public func canSkipValidationBefore(height: UInt64) -> Bool {
        // Find the highest checkpoint before this height
        let checkpointsBefore = Self.checkpoints.keys.filter { $0 <= height }
        return !checkpointsBefore.isEmpty
    }

    /// Get balance for an address (using UTXO set)
    public func balance(for address: String) -> Double {
        // Use UTXO set for fast balance lookup
        return utxoSet.balance(for: address, currentHeight: UInt64(chain.count - 1))
    }

    /// Get balance for an address (legacy account-based method - fallback)
    public func balanceLegacy(for address: String) -> Double {
        var balance: Double = 0

        for block in chain {
            for tx in block.transactions {
                if tx.to == address {
                    balance += tx.amount
                }
                if tx.from == address {
                    balance -= tx.amount
                }
            }
        }

        return balance
    }

    /// Get all UTXOs for an address
    public func getUTXOs(for address: String) -> [UTXO] {
        return utxoSet.getUTXOs(for: address)
    }

    /// Rebuild UTXO set from blockchain (used during sync or recovery)
    public func rebuildUTXOSet() {
        print("🔄 Rebuilding UTXO set from blockchain...")
        utxoSet.clear()

        // Process each block in order
        for block in chain {
            // Process each transaction
            for tx in block.transactions {
                // For legacy transactions, convert to UTXO format
                if tx.from == "COINBASE" {
                    // Coinbase transaction
                    let utxo = UTXO(
                        txHash: String(tx.hash.map { String(format: "%02x", $0) }.joined().prefix(16)),
                        outputIndex: 0,
                        address: tx.to,
                        amount: tx.amount,
                        blockHeight: block.index
                    )
                    utxoSet.add(utxo)
                } else {
                    // Regular transaction - simplified UTXO creation
                    let txHash = String(tx.hash.map { String(format: "%02x", $0) }.joined().prefix(16))

                    // Create output for recipient
                    let utxo = UTXO(
                        txHash: txHash,
                        outputIndex: 0,
                        address: tx.to,
                        amount: tx.amount,
                        blockHeight: block.index
                    )
                    utxoSet.add(utxo)
                }
            }
        }

        print("✅ UTXO set rebuilt: \(utxoSet.count) UTXOs")
    }
}

public enum BlockchainError: Error {
    case invalidIndex
    case invalidPreviousHash
    case insufficientWork
    case checkpointMismatch
}
