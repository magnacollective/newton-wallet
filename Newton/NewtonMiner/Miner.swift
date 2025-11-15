import Foundation
// Note: In Xcode project, all files are in the same target - no need to import NewtonCore

/// Mining engine for Newton blockchain
public class Miner {
    private let minerAddress: String
    private var isRunning = false
    private var hashRate: Double = 0
    private var totalHashes: UInt64 = 0

    public init(minerAddress: String) {
        self.minerAddress = minerAddress
    }

    /// Mine a single block
    ///
    /// - Parameter block: Block template to mine
    /// - Returns: Mined block with valid nonce, or nil if stopped
    public func mineBlock(_ block: Block, reportProgress: ((UInt64, Double) -> Void)? = nil) -> Block? {
        isRunning = true
        totalHashes = 0

        let startTime = Date()
        var nonce: UInt64 = 0
        var lastReport = Date()

        print("🔨 Mining block #\(block.index) (difficulty: \(block.difficulty))...")

        while isRunning {
            // Try this nonce
            let candidate = Block(
                index: block.index,
                timestamp: block.timestamp,
                transactions: block.transactions,
                previousHash: block.previousHash,
                nonce: nonce,
                difficulty: block.difficulty
            )

            // Compute hash using NewtonHash algorithm
            let hash = NewtonHash.hash(headerData: candidate.headerData(), nonce: nonce)

            totalHashes += 1

            // Check if it meets target
            if NewtonHash.meetsTarget(hash, difficulty: block.difficulty) {
                let elapsed = Date().timeIntervalSince(startTime)
                let finalHashRate = Double(totalHashes) / elapsed

                print("✅ Block mined! Nonce: \(nonce)")
                print("   Hashes: \(totalHashes)")
                print("   Time: \(String(format: "%.2f", elapsed))s")
                print("   Hash rate: \(formatHashRate(finalHashRate))")

                return candidate
            }

            // Report progress every second
            if Date().timeIntervalSince(lastReport) >= 1.0 {
                let elapsed = Date().timeIntervalSince(startTime)
                hashRate = Double(totalHashes) / elapsed

                reportProgress?(totalHashes, hashRate)

                print("   ⚡ \(formatHashRate(hashRate)) | \(totalHashes) hashes | \(String(format: "%.1f", elapsed))s")

                lastReport = Date()
            }

            nonce += 1

            // Safety limit for testing
            if nonce > 1_000_000 {
                print("⚠️  Reached safety limit (1M hashes), stopping...")
                break
            }
        }

        return nil
    }

    /// Mine continuously on a blockchain
    public func startMining(blockchain: Blockchain) {
        isRunning = true

        while isRunning {
            let template = blockchain.createBlockTemplate(minerAddress: minerAddress)

            if let minedBlock = mineBlock(template) {
                do {
                    try blockchain.addBlock(minedBlock)
                    let reward = Blockchain.blockReward(at: minedBlock.index)
                    print("📦 Block #\(minedBlock.index) added to chain")
                    print("💰 Reward: \(String(format: "%.8f", reward)) NEWT")
                    print("💼 Balance: \(blockchain.balance(for: minerAddress)) NEWT")
                    print("")
                } catch {
                    print("❌ Failed to add block: \(error)")
                }
            }
        }
    }

    /// Stop mining
    public func stop() {
        isRunning = false
    }

    // MARK: - Helpers

    private func formatHashRate(_ rate: Double) -> String {
        if rate < 1_000 {
            return String(format: "%.1f H/s", rate)
        } else if rate < 1_000_000 {
            return String(format: "%.1f KH/s", rate / 1_000)
        } else {
            return String(format: "%.1f MH/s", rate / 1_000_000)
        }
    }
}
