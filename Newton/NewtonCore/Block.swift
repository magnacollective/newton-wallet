import Foundation
import Crypto

/// A block in the Newton blockchain
public struct Block: Codable {
    public let index: UInt64
    public let timestamp: TimeInterval
    public let transactions: [Transaction]
    public let previousHash: Data
    public let nonce: UInt64
    public let difficulty: UInt32

    /// Computed block hash (mining result)
    public var hash: Data {
        return computeHash()
    }

    public init(
        index: UInt64,
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        transactions: [Transaction],
        previousHash: Data,
        nonce: UInt64 = 0,
        difficulty: UInt32
    ) {
        self.index = index
        self.timestamp = timestamp
        self.transactions = transactions
        self.previousHash = previousHash
        self.nonce = nonce
        self.difficulty = difficulty
    }

    /// Create the genesis block
    public static func genesis() -> Block {
        return Block(
            index: 0,
            timestamp: 1699800000, // Fixed timestamp for genesis
            transactions: [],
            previousHash: Data(repeating: 0, count: 32),
            nonce: 0,
            difficulty: 1000 // Starting difficulty for 3-minute blocks
        )
    }

    /// Compute the block header for hashing
    public func headerData() -> Data {
        var data = Data()

        withUnsafeBytes(of: index.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: timestamp.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        data.append(previousHash)
        withUnsafeBytes(of: difficulty.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: nonce.bigEndian) { data.append(contentsOf: $0) }

        // Merkle root of transactions
        let txRoot = merkleRoot(of: transactions)
        data.append(txRoot)

        return data
    }

    /// Simple merkle root calculation
    private func merkleRoot(of transactions: [Transaction]) -> Data {
        guard !transactions.isEmpty else {
            return Data(SHA256.hash(data: Data()))
        }

        var hashes = transactions.map { tx in
            Data(SHA256.hash(data: tx.data()))
        }

        while hashes.count > 1 {
            var newLevel: [Data] = []

            for i in stride(from: 0, to: hashes.count, by: 2) {
                let left = hashes[i]
                let right = i + 1 < hashes.count ? hashes[i + 1] : left

                var combined = Data()
                combined.append(left)
                combined.append(right)

                newLevel.append(Data(SHA256.hash(data: combined)))
            }

            hashes = newLevel
        }

        return hashes[0]
    }

    /// Compute hash (will be replaced by NewtonHash algorithm)
    private func computeHash() -> Data {
        return Data(SHA256.hash(data: headerData()))
    }

    /// Check if block hash meets difficulty target
    public func meetsTarget() -> Bool {
        let hash = self.hash
        let target = difficultyToTarget(difficulty)
        return hash.compare(to: target) <= 0
    }
}

/// Convert difficulty to target bytes
func difficultyToTarget(_ difficulty: UInt32) -> Data {
    // Simple difficulty -> target conversion
    // Lower target = harder to mine
    // Target = 2^256 / difficulty

    var target = Data(repeating: 0xFF, count: 32)

    // Simplified: just make first bytes harder
    let leadingZeros = min(Int(difficulty / 1000000), 8)
    for i in 0..<leadingZeros {
        target[i] = 0x00
    }

    return target
}

extension Data {
    /// Compare data as big-endian numbers
    func compare(to other: Data) -> Int {
        let minCount = Swift.min(count, other.count)

        for i in 0..<minCount {
            if self[i] < other[i] { return -1 }
            if self[i] > other[i] { return 1 }
        }

        return count.compare(to: other.count)
    }
}

extension Int {
    func compare(to other: Int) -> Int {
        if self < other { return -1 }
        if self > other { return 1 }
        return 0
    }
}
