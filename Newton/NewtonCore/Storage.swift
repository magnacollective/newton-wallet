import Foundation

/// Persistent storage for the Newton blockchain
public class BlockchainStorage {
    private let storageDirectory: URL
    private let blocksFile: URL
    private let stateFile: URL

    public init(dataDirectory: URL? = nil) {
        // Use application support directory by default
        if let dataDir = dataDirectory {
            self.storageDirectory = dataDir
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.storageDirectory = appSupport.appendingPathComponent("Newton", isDirectory: true)
        }

        self.blocksFile = storageDirectory.appendingPathComponent("blocks.json")
        self.stateFile = storageDirectory.appendingPathComponent("state.json")

        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Save

    /// Save the entire blockchain to disk
    public func saveBlockchain(_ blockchain: Blockchain) throws {
        // Save blocks
        let blocksData = try JSONEncoder().encode(blockchain.chain)
        try blocksData.write(to: blocksFile, options: .atomic)

        // Save state
        let state = BlockchainState(
            difficulty: blockchain.difficulty,
            lastSaveTime: Date().timeIntervalSince1970
        )
        let stateData = try JSONEncoder().encode(state)
        try stateData.write(to: stateFile, options: .atomic)

        print("💾 Blockchain saved: \(blockchain.chain.count) blocks")
    }

    /// Save a single block (append-only)
    public func appendBlock(_ block: Block) throws {
        // Load existing blocks
        var blocks: [Block] = []
        if FileManager.default.fileExists(atPath: blocksFile.path) {
            let data = try Data(contentsOf: blocksFile)
            blocks = try JSONDecoder().decode([Block].self, from: data)
        }

        // Append new block
        blocks.append(block)

        // Save back
        let data = try JSONEncoder().encode(blocks)
        try data.write(to: blocksFile, options: .atomic)
    }

    // MARK: - Load

    /// Load the blockchain from disk
    public func loadBlockchain() throws -> Blockchain {
        guard FileManager.default.fileExists(atPath: blocksFile.path) else {
            // No saved blockchain, return new one
            return Blockchain()
        }

        // Load blocks
        let blocksData = try Data(contentsOf: blocksFile)
        let blocks = try JSONDecoder().decode([Block].self, from: blocksData)

        // Load state
        var difficulty: UInt32 = 100
        if FileManager.default.fileExists(atPath: stateFile.path) {
            let stateData = try Data(contentsOf: stateFile)
            let state = try JSONDecoder().decode(BlockchainState.self, from: stateData)
            difficulty = state.difficulty
        }

        // Create blockchain and restore state
        let blockchain = Blockchain()
        blockchain.chain = blocks
        blockchain.difficulty = difficulty

        print("📂 Blockchain loaded: \(blocks.count) blocks")

        // Validate loaded chain
        if !blockchain.isValid() {
            throw StorageError.corruptedData
        }

        return blockchain
    }

    // MARK: - Utilities

    /// Check if saved blockchain exists
    public func hasStoredBlockchain() -> Bool {
        return FileManager.default.fileExists(atPath: blocksFile.path)
    }

    /// Delete all stored data
    public func clearStorage() throws {
        try? FileManager.default.removeItem(at: blocksFile)
        try? FileManager.default.removeItem(at: stateFile)
        print("🗑️  Blockchain storage cleared")
    }

    /// Get storage statistics
    public func getStats() -> StorageStats {
        var blocksSize: UInt64 = 0
        var stateSize: UInt64 = 0

        if let blocksAttr = try? FileManager.default.attributesOfItem(atPath: blocksFile.path) {
            blocksSize = blocksAttr[.size] as? UInt64 ?? 0
        }

        if let stateAttr = try? FileManager.default.attributesOfItem(atPath: stateFile.path) {
            stateSize = stateAttr[.size] as? UInt64 ?? 0
        }

        return StorageStats(
            blocksFileSize: blocksSize,
            stateFileSize: stateSize,
            totalSize: blocksSize + stateSize,
            location: storageDirectory.path
        )
    }
}

// MARK: - Data Models

struct BlockchainState: Codable {
    let difficulty: UInt32
    let lastSaveTime: TimeInterval
}

public struct StorageStats {
    public let blocksFileSize: UInt64
    public let stateFileSize: UInt64
    public let totalSize: UInt64
    public let location: String

    public var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(totalSize), countStyle: .file)
    }
}

// MARK: - Errors

public enum StorageError: Error {
    case corruptedData
    case fileNotFound
    case writeError
    case readError
}
