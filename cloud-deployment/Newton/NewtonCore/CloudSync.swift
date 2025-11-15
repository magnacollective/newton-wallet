import Foundation

/// Automatic cloud sync service for Newton Wallet
/// Syncs blockchain data to Railway API automatically
public class CloudSync {

    // MARK: - Configuration

    public struct Config: Codable {
        var railwayURL: String
        var apiKey: String
        var autoSync: Bool
        var syncInterval: TimeInterval  // seconds between syncs

        public static let `default` = Config(
            railwayURL: "",
            apiKey: "",
            autoSync: false,
            syncInterval: 300  // 5 minutes
        )
    }

    // MARK: - Properties

    private var config: Config
    private var syncTimer: Timer?
    private var isSyncing = false
    private let configFile: URL

    public var lastSyncTime: Date?
    public var lastSyncStatus: SyncStatus = .idle

    public enum SyncStatus {
        case idle
        case syncing
        case success(blockCount: Int)
        case error(String)
    }

    // MARK: - Initialization

    public init() {
        // Load config from disk
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let configDir = appSupport.appendingPathComponent("Newton", isDirectory: true)
        try? FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)

        self.configFile = configDir.appendingPathComponent("cloud_sync_config.json")
        self.config = Self.loadConfig(from: configFile) ?? Config.default

        print("☁️  CloudSync initialized")
        print("   Railway URL: \(config.railwayURL.isEmpty ? "Not configured" : config.railwayURL)")
        print("   Auto-sync: \(config.autoSync ? "Enabled" : "Disabled")")
    }

    // MARK: - Configuration Management

    public func updateConfig(railwayURL: String, apiKey: String, autoSync: Bool) {
        config.railwayURL = railwayURL
        config.apiKey = apiKey
        config.autoSync = autoSync

        saveConfig()

        // Restart timer if auto-sync is enabled
        if autoSync {
            startAutoSync()
        } else {
            stopAutoSync()
        }

        print("☁️  Cloud sync configuration updated")
    }

    public func getConfig() -> Config {
        return config
    }

    private func saveConfig() {
        do {
            let data = try JSONEncoder().encode(config)
            try data.write(to: configFile)
            print("💾 Cloud sync config saved")
        } catch {
            print("❌ Failed to save config: \(error)")
        }
    }

    private static func loadConfig(from url: URL) -> Config? {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(Config.self, from: data)
        } catch {
            print("❌ Failed to load config: \(error)")
            return nil
        }
    }

    // MARK: - Auto-Sync

    public func startAutoSync() {
        guard config.autoSync && !config.railwayURL.isEmpty else {
            print("⚠️  Auto-sync not started: disabled or not configured")
            return
        }

        stopAutoSync()  // Stop any existing timer

        print("🔄 Starting auto-sync (every \(Int(config.syncInterval/60)) minutes)")

        syncTimer = Timer.scheduledTimer(withTimeInterval: config.syncInterval, repeats: true) { [weak self] _ in
            Task {
                await self?.syncNow()
            }
        }

        // Also sync immediately on start
        Task {
            await syncNow()
        }
    }

    public func stopAutoSync() {
        syncTimer?.invalidate()
        syncTimer = nil
        print("⏸️  Auto-sync stopped")
    }

    // MARK: - Manual Sync

    public func syncNow(blockchain: Blockchain? = nil) async {
        guard !isSyncing else {
            print("⏳ Sync already in progress, skipping...")
            return
        }

        guard !config.railwayURL.isEmpty && !config.apiKey.isEmpty else {
            print("⚠️  Cannot sync: Railway URL or API key not configured")
            lastSyncStatus = .error("Not configured")
            return
        }

        isSyncing = true
        lastSyncStatus = .syncing

        print("☁️  Syncing blockchain to cloud...")

        do {
            // Load blockchain from storage if not provided
            let blocksToSync: [Block]
            if let blockchain = blockchain {
                blocksToSync = blockchain.chain
            } else {
                blocksToSync = try loadBlockchainFromDisk()
            }

            print("📦 Uploading \(blocksToSync.count) blocks to Railway...")

            // Upload to Railway
            try await uploadToRailway(blocks: blocksToSync)

            lastSyncTime = Date()
            lastSyncStatus = .success(blockCount: blocksToSync.count)

            print("✅ Sync successful! \(blocksToSync.count) blocks uploaded")
            print("   Time: \(Date())")

        } catch {
            print("❌ Sync failed: \(error.localizedDescription)")
            lastSyncStatus = .error(error.localizedDescription)
        }

        isSyncing = false
    }

    // MARK: - Sync on New Block

    /// Call this whenever a new block is mined
    public func syncOnNewBlock(blockchain: Blockchain) {
        guard config.autoSync else { return }

        print("📡 New block detected, syncing to cloud...")

        Task {
            await syncNow(blockchain: blockchain)
        }
    }

    // MARK: - Upload Logic

    private func uploadToRailway(blocks: [Block]) async throws {
        guard let url = URL(string: "\(config.railwayURL)/api/upload") else {
            throw CloudSyncError.invalidURL
        }

        // Prepare request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.apiKey, forHTTPHeaderField: "X-API-Key")
        request.timeoutInterval = 30

        // Encode blocks
        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(blocks)

        // Send request
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CloudSyncError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw CloudSyncError.serverError(httpResponse.statusCode, errorMessage)
        }

        // Parse response
        let responseData = try JSONDecoder().decode(UploadResponse.self, from: data)
        print("   Server response: \(responseData.message)")
    }

    // MARK: - Load Blockchain

    private func loadBlockchainFromDisk() throws -> [Block] {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let blocksFile = appSupport.appendingPathComponent("Newton/blocks.json")

        guard FileManager.default.fileExists(atPath: blocksFile.path) else {
            throw CloudSyncError.noBlockchainData
        }

        let data = try Data(contentsOf: blocksFile)
        let blocks = try JSONDecoder().decode([Block].self, from: data)

        return blocks
    }

    // MARK: - Status Info

    public func getStatusString() -> String {
        if !config.autoSync {
            return "Disabled"
        }

        switch lastSyncStatus {
        case .idle:
            return "Ready"
        case .syncing:
            return "Syncing..."
        case .success(let count):
            if let lastSync = lastSyncTime {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .short
                let timeAgo = formatter.localizedString(for: lastSync, relativeTo: Date())
                return "✅ \(count) blocks • \(timeAgo)"
            }
            return "✅ \(count) blocks"
        case .error(let message):
            return "❌ \(message)"
        }
    }
}

// MARK: - Supporting Types

struct UploadResponse: Codable {
    let success: Bool
    let message: String
    let block_height: Int?
}

enum CloudSyncError: LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(Int, String)
    case noBlockchainData

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid Railway URL"
        case .invalidResponse:
            return "Invalid server response"
        case .serverError(let code, let message):
            return "Server error \(code): \(message)"
        case .noBlockchainData:
            return "No blockchain data found"
        }
    }
}
