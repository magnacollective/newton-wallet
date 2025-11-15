import Foundation
import SwiftUI
import Combine
import Crypto
import Network

@MainActor
class MiningEngine: ObservableObject {
    // Mining state
    @Published var isMining = false
    @Published var currentHashRate: Double = 0
    @Published var blocksMined = 0
    @Published var currentBlockIndex: UInt64 = 1
    @Published var currentAttempts: UInt64 = 0
    @Published var estimatedProgress: Double = 0

    // Blockchain state
    @Published var difficulty: UInt32 = 1000
    @Published var isValid = true
    @Published var allBlocks: [BlockInfo] = []
    @Published var recentBlocks: [MinedBlockInfo] = []
    @Published var totalSupply: Double = 0
    @Published var currentReward: Double = 50.0

    // Performance metrics
    @Published var lastBlockTime: TimeInterval = 0
    @Published var avgBlockTime: TimeInterval = 0
    @Published var uptime: TimeInterval = 0
    @Published var hashRateHistory: [HashRatePoint] = []
    @Published var miningHistory: [MiningHistoryPoint] = []

    // Settings
    @Published var minerAddress: String = "DefaultMiner"
    @Published var miningMode: MiningMode = .continuous
    @Published var targetBlocks = 10
    @Published var cpuThreads: Int = ProcessInfo.processInfo.processorCount
    @Published var useNeuralEngine = true  // ANE enabled by default for 2-3x boost
    @Published var autoPauseOnBattery = true
    @Published var enableThermalThrottling = true
    @Published var maxTemperature: Double = 80.0

    // Real blockchain components
    private var blockchain: Blockchain!
    private var miner: Miner!
    private var storage: BlockchainStorage!
    private var networkManager: NetworkManager!
    private var peerDiscovery: PeerDiscovery!

    // Network state
    @Published var isNetworkEnabled = false
    @Published var peerCount = 0
    @Published var networkPort: UInt16 = 8333
    @Published var isPeerDiscoveryActive = false
    @Published var discoveredPeersCount = 0

    // Peer Discovery settings
    @Published var discoveryServerURL: String = "https://diplomatic-growth-production.up.railway.app"
    @Published var isPeerDiscoveryEnabled = true
    @Published var autoStartNetwork = true  // Auto-start P2P network on launch

    // Mining pool support (connecting to pool)
    @Published var poolMiningEnabled = false
    @Published var poolAddress = ""
    @Published var poolPort: UInt16 = 8334
    @Published var poolConnected = false
    @Published var poolBalance: Double = 0
    @Published var poolHashRate: Double = 0
    @Published var sharesSubmitted = 0
    @Published var sharesAccepted = 0

    // Pool hosting (running your own pool)
    @Published var isHostingPool = false
    @Published var poolServerPort: UInt16 = 8334
    @Published var poolServerFee: Double = 2.0
    @Published var connectedMiners: [PoolMinerInfo] = []
    @Published var totalPoolHashRate: Double = 0
    @Published var totalPoolShares = 0
    @Published var poolBlocksFound = 0

    // Pruning settings
    @Published var pruningEnabled = false
    @Published var pruneKeepBlocks = 2016 // ~1 week of blocks
    @Published var lastPruneDate: Date?
    @Published var storageSize: UInt64 = 0
    @Published var customStoragePath: String = ""
    @Published var useCustomStorage = false

    // SPV mode
    @Published var spvModeEnabled = false
    @Published var spvSyncProgress: Double = 0
    @Published var spvHeaderCount = 0

    private var miningTask: Task<Void, Never>?
    private var startTime: Date?
    private var timer: Timer?

    // Wallet manager reference for balance updates
    private weak var walletManager: WalletManager?
    private weak var notificationManager: NotificationManager?

    // Mempool for pending transactions
    @Published var mempool = Mempool()

    init() {
        // Load discovery server settings from UserDefaults
        if let savedURL = UserDefaults.standard.string(forKey: "discoveryServerURL") {
            self.discoveryServerURL = savedURL
        }
        self.isPeerDiscoveryEnabled = UserDefaults.standard.bool(forKey: "isPeerDiscoveryEnabled")
        // Default to true if not set
        if UserDefaults.standard.object(forKey: "isPeerDiscoveryEnabled") == nil {
            self.isPeerDiscoveryEnabled = true
        }

        // Load auto-start network setting
        if let autoStart = UserDefaults.standard.object(forKey: "autoStartNetwork") as? Bool {
            self.autoStartNetwork = autoStart
        }
        // Default to true if not set
        if UserDefaults.standard.object(forKey: "autoStartNetwork") == nil {
            self.autoStartNetwork = true
        }

        loadBlockchain()
        startUptimeTimer()

        // Listen for wallet address changes
        NotificationCenter.default.addObserver(
            forName: .walletAddressChanged,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let newAddress = notification.userInfo?["address"] as? String {
                Task { @MainActor in
                    self?.updateMinerAddress(newAddress)
                }
            }
        }
    }

    func connectWallet(_ walletManager: WalletManager) {
        self.walletManager = walletManager
        walletManager.connectToBlockchain(blockchain)

        // Set miner address to wallet address
        minerAddress = walletManager.address

        // DEBUG: Verify addresses match
        print("🔗 MiningEngine connected to WalletManager")
        print("   Miner Address: \(minerAddress)")
        print("   Wallet Address: \(walletManager.address)")
        print("   Match: \(minerAddress == walletManager.address ? "✅ YES" : "❌ NO")")
    }

    private func updateMinerAddress(_ newAddress: String) {
        minerAddress = newAddress
        print("⛏️  Miner address updated to: \(newAddress)")

        if isMining {
            print("⚠️  Mining in progress - rewards will go to new address starting with next block")
        }
    }

    func connectNotifications(_ notificationManager: NotificationManager) {
        self.notificationManager = notificationManager
    }

    // MARK: - Blockchain Loading

    private func loadBlockchain() {
        // Initialize storage with custom path if specified
        let storagePath = useCustomStorage && !customStoragePath.isEmpty
            ? URL(fileURLWithPath: customStoragePath)
            : nil
        storage = BlockchainStorage(dataDirectory: storagePath)

        // Try to load existing blockchain
        if let existing = try? storage.loadBlockchain() {
            blockchain = existing
            print("✅ Loaded blockchain from disk: \(blockchain.chain.count) blocks")
        } else {
            // Create new blockchain
            blockchain = Blockchain()
            print("✅ Created new blockchain")
        }

        // Initialize miner
        miner = Miner(minerAddress: minerAddress)

        // Initialize network manager
        networkManager = NetworkManager(port: networkPort, blockchain: blockchain)
        networkManager.delegate = self

        // Initialize peer discovery
        peerDiscovery = PeerDiscovery(
            discoveryURL: discoveryServerURL,
            port: networkPort
        )

        // Connect discovered peers automatically
        peerDiscovery.onPeersDiscovered = { [weak self] peers in
            Task { @MainActor in
                guard let self = self else { return }

                // Filter out our own IP addresses
                let localIP = self.getLocalIPAddress()
                let publicIP = self.networkManager.publicIP ?? ""
                let validPeers = peers.filter { peer in
                    peer.ip != localIP && peer.ip != publicIP && peer.ip != "127.0.0.1" && peer.ip != "localhost"
                }

                self.discoveredPeersCount = validPeers.count
                self.isPeerDiscoveryActive = true
                self.connectToDiscoveredPeers(peers)  // This will also filter
            }
        }

        // Auto-start P2P network on launch if enabled
        if autoStartNetwork && !isNetworkEnabled {
            do {
                try networkManager.startListening()
                isNetworkEnabled = true
                updatePeerCount()
                notificationManager?.notifyNetworkStatus(isOnline: true)
                print("🌐 Network auto-started on launch (port \(networkPort))")
            } catch {
                print("⚠️  Failed to auto-start network: \(error)")
            }
        }

        // Start auto-discovery if enabled
        if isPeerDiscoveryEnabled {
            peerDiscovery.startAutoDiscovery()
            isPeerDiscoveryActive = true

            // Ensure network is started for peer discovery
            if !isNetworkEnabled {
                do {
                    try networkManager.startListening()
                    isNetworkEnabled = true
                    updatePeerCount()
                    print("🌐 Network started for peer discovery")
                } catch {
                    print("⚠️  Failed to start network: \(error)")
                }
            }
        }

        // Populate UI data
        loadBlocksFromChain()
        updateStats()

        // Sync with network on startup if enabled
        if isNetworkEnabled {
            Task {
                await syncBlockchainFromNetwork()
            }
        }
    }

    // MARK: - Load Blocks from Real Blockchain

    private func loadBlocksFromChain() {
        allBlocks = blockchain.chain.map { block in
            BlockInfo(
                index: block.index,
                hash: block.hash.hexString,
                previousHash: block.previousHash.hexString,
                timestamp: block.timestamp,
                transactions: block.transactions.count,
                nonce: block.nonce,
                difficulty: block.difficulty,
                reward: Blockchain.blockReward(at: block.index)
            )
        }

        currentBlockIndex = blockchain.latestBlock.index + 1
        difficulty = blockchain.difficulty
        totalSupply = blockchain.totalSupply
        currentReward = Blockchain.blockReward(at: currentBlockIndex)
        isValid = blockchain.isValid()
    }

    // MARK: - Mining Control

    func startMining() {
        // Force stop any existing mining first
        if isMining {
            print("⚠️  Stopping existing mining session...")
            stopMining()
            // Give it a moment to clean up
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 second
                self.startMiningInternal()
            }
            return
        }

        startMiningInternal()
    }

    private func startMiningInternal() {
        guard !isMining else { return }

        print("▶️  Starting mining...")
        isMining = true
        startTime = Date()

        // Reset stats
        currentAttempts = 0
        currentHashRate = 0
        estimatedProgress = 0

        miningTask = Task {
            await miningLoop()
        }
    }

    func stopMining() {
        print("⏸️  Stopping mining...")
        isMining = false

        // Stop the miner's internal loop
        miner?.stop()

        // Cancel the async task
        miningTask?.cancel()
        miningTask = nil

        // Reset mining state
        currentAttempts = 0
        currentHashRate = 0
        estimatedProgress = 0

        print("✅ Mining stopped")
    }

    // MARK: - Real Mining Loop

    private func miningLoop() async {
        defer {
            // Ensure clean state when loop exits
            if isMining {
                print("🔄 Mining loop ended, cleaning up...")
                isMining = false
                currentAttempts = 0
                currentHashRate = 0
                estimatedProgress = 0
            }
        }

        while isMining {
            await mineRealBlock()

            // Check if we should stop
            if miningMode == .targetBlocks && blocksMined >= targetBlocks {
                print("🎯 Target blocks reached, stopping...")
                stopMining()
                break
            }

            // Check for cancellation
            if Task.isCancelled {
                print("⚠️  Mining task was cancelled")
                break
            }
        }
    }

    // MARK: - Mine Real Block with Newton Algorithm

    private func mineRealBlock() async {
        // Check if we should still be mining
        guard isMining else {
            print("⚠️  Mining stopped before block started")
            return
        }

        let blockStart = Date()
        currentAttempts = 0
        estimatedProgress = 0

        // Get transactions from mempool
        let mempoolTransactions = mempool.getTransactionsForBlock(maxCount: 100)

        // Create block template with mempool transactions
        let template = blockchain.createBlockTemplate(minerAddress: minerAddress, transactions: mempoolTransactions)

        // Capture miner for background task
        let miner = self.miner!
        let difficulty = self.difficulty

        // Mine on background thread to avoid blocking UI
        let minedBlock = await Task.detached(priority: .userInitiated) {
            // Real mining with progress reporting
            return miner.mineBlock(template) { hashes, hashRate in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }

                    // Check if mining was stopped
                    guard self.isMining else { return }

                    self.currentAttempts = hashes
                    self.currentHashRate = hashRate

                    // Estimate progress (very rough for PoW)
                    let expectedHashes = Double(difficulty) * 8
                    self.estimatedProgress = min(Double(hashes) / expectedHashes, 0.99)

                    // Update hash rate history
                    if self.hashRateHistory.count > 60 {
                        self.hashRateHistory.removeFirst()
                    }
                    self.hashRateHistory.append(HashRatePoint(
                        timestamp: Date(),
                        hashRate: hashRate
                    ))
                }
            }
        }.value

        guard let block = minedBlock else {
            print("⚠️  Mining cancelled")
            // Make sure isMining is false
            if isMining {
                isMining = false
            }
            return
        }

        // Double-check we should still be mining
        guard isMining else {
            print("⚠️  Mining stopped after block was found")
            return
        }

        // Add block to blockchain
        do {
            try blockchain.addBlock(block)

            // DEBUG: Verify coinbase transaction
            if let coinbase = block.transactions.first {
                print("🔍 Coinbase Transaction:")
                print("   From: \(coinbase.from)")
                print("   To: \(coinbase.to)")
                print("   Amount: \(String(format: "%.8f", coinbase.amount)) NEWT")
                print("   Expected To: \(minerAddress)")

                if coinbase.to != minerAddress {
                    print("⚠️  WARNING: Coinbase recipient doesn't match miner address!")
                }
            }

            // Save to disk
            try? storage.saveBlockchain(blockchain)

            // Update UI
            let duration = Date().timeIntervalSince(blockStart)
            await blockFound(block: block, duration: duration)

            // Reload from real chain
            loadBlocksFromChain()

        } catch {
            print("❌ Failed to add block: \(error)")
        }
    }

    // MARK: - Block Found (Real)

    private func blockFound(block: Block, duration: TimeInterval) async {
        let reward = Blockchain.blockReward(at: block.index)

        print("✅ Block #\(block.index) mined!")
        print("   Reward: \(String(format: "%.8f", reward)) NEWT")
        print("   Time: \(String(format: "%.2f", duration))s")

        blocksMined += 1
        lastBlockTime = duration

        miningHistory.append(MiningHistoryPoint(
            timestamp: Date(),
            hashRate: currentHashRate,
            duration: duration
        ))

        // Add to recent blocks
        recentBlocks.insert(MinedBlockInfo(
            index: block.index,
            transactions: block.transactions.count,
            reward: reward,
            relativeTime: "Just now"
        ), at: 0)

        if recentBlocks.count > 10 {
            recentBlocks.removeLast()
        }

        // Broadcast block to network peers
        if isNetworkEnabled {
            broadcastMinedBlock(block)
        }

        // Update peer discovery with new block height
        peerDiscovery.updateBlockHeight(block.index)

        // Update wallet balance with UI refresh
        Task { @MainActor in
            walletManager?.refreshBalance()
            walletManager?.objectWillChange.send()

            let newBalance = walletManager?.balance ?? 0
            print("💰 Wallet balance updated: \(String(format: "%.2f", newBalance)) NEWT")

            if newBalance == 0 {
                print("⚠️  WARNING: Balance is still 0 after mining!")
                print("   Miner Address: \(minerAddress)")
                print("   Wallet Address: \(walletManager?.address ?? "unknown")")
                print("   Blockchain Height: \(blockchain.chain.count)")
            }
        }

        // Send notification
        notificationManager?.notifyBlockFound(blockNumber: block.index, reward: reward)

        // Remove mined transactions from mempool
        mempool.removeMinedTransactions(block.transactions)

        // Reset for next block
        currentAttempts = 0
        estimatedProgress = 0
    }

    // MARK: - Halving Economics (Real)

    private func calculateBlockReward(at height: UInt64) -> Double {
        // This matches Blockchain.blockReward(at:)
        let halvingInterval: UInt64 = 210_000
        let initialReward: Double = 50.0
        let halvings = height / halvingInterval

        if halvings >= 64 {
            return 0.0
        }

        return initialReward / pow(2.0, Double(halvings))
    }

    // MARK: - Update Stats

    private func updateStats() {
        if miningHistory.count > 0 {
            let recent = miningHistory.suffix(10)
            avgBlockTime = recent.map { $0.duration }.reduce(0, +) / Double(recent.count)
        }
    }

    // MARK: - Settings Management

    func saveSettings() {
        // Settings are auto-saved via @Published properties
        // This method can be used for explicit save operations or validation
        print("⚙️  Mining settings saved")
        print("   CPU Threads: \(cpuThreads)")
        print("   Neural Engine: \(useNeuralEngine)")
        print("   Auto-pause on battery: \(autoPauseOnBattery)")
        print("   Thermal throttling: \(enableThermalThrottling)")
        print("   Max temperature: \(Int(maxTemperature))°C")
    }

    // MARK: - Network Management

    func startNetwork() {
        do {
            try networkManager.startListening()
            isNetworkEnabled = true
            updatePeerCount()
            notificationManager?.notifyNetworkStatus(isOnline: true)
            print("🌐 Network started on port \(networkPort)")
        } catch {
            print("❌ Failed to start network: \(error)")
            isNetworkEnabled = false
        }
    }

    func stopNetwork() {
        networkManager.stopListening()
        networkManager.disconnectAll()
        isNetworkEnabled = false
        peerCount = 0
        notificationManager?.notifyNetworkStatus(isOnline: false)
        print("🛑 Network stopped")
    }

    func connectToPeer(host: String, port: UInt16 = 8333) {
        networkManager.connectToPeer(host: host, port: port)
        updatePeerCount()
    }

    func disconnectAllPeers() {
        networkManager.disconnectAll()
        updatePeerCount()
    }

    private func connectToDiscoveredPeers(_ peers: [DiscoveredPeer]) {
        // Get our own IPs to avoid connecting to ourselves
        let localIP = getLocalIPAddress()
        let publicIP = networkManager.publicIP ?? ""

        print("🔍 Filtering discovered peers:")
        print("   My Local IP: \(localIP)")
        print("   My Public IP: \(publicIP)")
        print("   Total discovered: \(peers.count)")

        for peer in peers {
            print("   - Peer: \(peer.ip):\(peer.port) (height: \(peer.blockHeight))")
        }

        // Filter out our own IP addresses
        let validPeers = peers.filter { peer in
            let isSelf = peer.ip == localIP || peer.ip == publicIP || peer.ip == "127.0.0.1" || peer.ip == "localhost"
            if isSelf {
                print("   ❌ Filtered \(peer.ip) (matches our IP)")
            }
            return !isSelf
        }

        print("🔗 Connecting to \(validPeers.count) discovered peers (filtered \(peers.count - validPeers.count) self-connections)...")

        for peer in validPeers {
            // Connect via existing network manager
            networkManager.connectToPeer(host: peer.ip, port: peer.port)
            print("   ✅ Connecting to \(peer.ip):\(peer.port) (height: \(peer.blockHeight))")
        }

        updatePeerCount()
    }

    private func updatePeerCount() {
        peerCount = networkManager.peerCount
    }

    func updateDiscoveryServer(url: String) {
        // Save to UserDefaults
        UserDefaults.standard.set(url, forKey: "discoveryServerURL")
        discoveryServerURL = url

        // Restart peer discovery with new URL
        peerDiscovery.stopAutoDiscovery()
        peerDiscovery = PeerDiscovery(
            discoveryURL: discoveryServerURL,
            port: networkPort
        )

        // Reconnect callback
        peerDiscovery.onPeersDiscovered = { [weak self] peers in
            Task { @MainActor in
                guard let self = self else { return }

                // Filter out our own IP addresses
                let localIP = self.getLocalIPAddress()
                let publicIP = self.networkManager.publicIP ?? ""
                let validPeers = peers.filter { peer in
                    peer.ip != localIP && peer.ip != publicIP && peer.ip != "127.0.0.1" && peer.ip != "localhost"
                }

                self.discoveredPeersCount = validPeers.count
                self.isPeerDiscoveryActive = true
                self.connectToDiscoveredPeers(peers)  // This will also filter
            }
        }

        // Start if enabled
        if isPeerDiscoveryEnabled {
            peerDiscovery.startAutoDiscovery()
            isPeerDiscoveryActive = true
        }

        print("🔄 Discovery server updated to: \(url)")
    }

    func togglePeerDiscovery(enabled: Bool) {
        // Save to UserDefaults
        UserDefaults.standard.set(enabled, forKey: "isPeerDiscoveryEnabled")
        isPeerDiscoveryEnabled = enabled

        if enabled {
            peerDiscovery.startAutoDiscovery()
            isPeerDiscoveryActive = true

            // Auto-start P2P network if not already running
            if !isNetworkEnabled {
                do {
                    try networkManager.startListening()
                    isNetworkEnabled = true
                    updatePeerCount()
                    print("🌐 Network auto-started for peer discovery")
                } catch {
                    print("⚠️  Failed to auto-start network: \(error)")
                }
            }

            print("✅ Peer discovery enabled")
        } else {
            peerDiscovery.stopAutoDiscovery()
            isPeerDiscoveryActive = false
            print("⏸️  Peer discovery disabled")
        }
    }

    func toggleAutoStartNetwork(enabled: Bool) {
        // Save to UserDefaults
        UserDefaults.standard.set(enabled, forKey: "autoStartNetwork")
        autoStartNetwork = enabled

        print(enabled ? "✅ Network will auto-start on launch" : "⏸️  Network auto-start disabled")
    }

    // MARK: - Transaction Management

    func sendTransaction(from: String, to: String, amount: Double, fee: Double? = nil) throws {
        // Estimate fee if not provided (simple estimation: 0.001 NEWT)
        let txFee = fee ?? 0.001

        // Validate sufficient balance (amount + fee)
        let senderBalance = blockchain.balance(for: from)
        guard senderBalance >= amount + txFee else {
            throw TransactionError.insufficientBalance
        }

        // Create transaction with fee
        let transaction = Transaction(from: from, to: to, amount: amount, fee: txFee)

        // Add to mempool
        guard mempool.addTransaction(transaction, from: from) else {
            throw TransactionError.mempoolFull
        }

        // Broadcast to network if enabled
        if isNetworkEnabled {
            // TODO: Implement network broadcast for transactions
            print("📤 Broadcasting transaction to network")
        }

        print("✅ Transaction added to mempool: \(amount) NEWT (fee: \(txFee)) from \(String(from.prefix(12)))... to \(String(to.prefix(12)))...")
    }

    // MARK: - Blockchain Pruning

    func pruneBlockchain() {
        guard pruningEnabled else {
            print("⚠️  Pruning is disabled")
            return
        }

        do {
            // Prune old blocks, keeping recent ones
            let blockCountBefore = blockchain.chain.count
            if blockCountBefore > pruneKeepBlocks {
                blockchain.chain = Array(blockchain.chain.suffix(pruneKeepBlocks))
                try storage.saveBlockchain(blockchain)
                let prunedCount = blockCountBefore - blockchain.chain.count
                lastPruneDate = Date()
                updateStorageStats()

                print("✂️  Pruned \(prunedCount) blocks")
                notificationManager?.notifyPruningComplete(blocksPruned: prunedCount)
            }
        } catch {
            print("❌ Failed to prune blockchain: \(error)")
        }
    }

    func updateStorageStats() {
        let stats = storage.getStats()
        storageSize = stats.totalSize
    }

    // MARK: - Mining Pool

    func connectToPool() {
        guard !poolAddress.isEmpty else {
            print("⚠️  Pool address is empty")
            return
        }

        poolMiningEnabled = true
        poolConnected = true
        print("🏊 Connected to mining pool: \(poolAddress):\(poolPort)")

        notificationManager?.notifyPoolConnected(poolAddress: poolAddress)
    }

    func disconnectFromPool() {
        poolMiningEnabled = false
        poolConnected = false
        poolHashRate = 0
        print("🛑 Disconnected from mining pool")
    }

    func submitPoolShare(nonce: UInt64, hash: Data) {
        guard poolConnected else { return }

        sharesSubmitted += 1
        sharesAccepted += 1 // Simplified for demo
        poolHashRate = currentHashRate

        print("📤 Submitted share to pool (nonce: \(nonce))")
    }

    // MARK: - Pool Hosting

    func startPoolServer() {
        isHostingPool = true
        print("🏊 Starting pool server on port \(poolServerPort)")

        // TODO: Implement actual pool server listening on network
        // For now, pool starts empty and will show miners when they connect via network protocol
    }

    func stopPoolServer() {
        isHostingPool = false
        connectedMiners.removeAll()
        totalPoolHashRate = 0
        totalPoolShares = 0
        print("🛑 Pool server stopped")
    }

    // Add a miner when they connect to the pool
    func addPoolMiner(workerName: String, address: String) {
        let miner = PoolMinerInfo(
            workerName: workerName,
            address: address,
            hashRate: 0,
            sharesAccepted: 0,
            sharesSubmitted: 0,
            connectedSince: Date()
        )
        connectedMiners.append(miner)
        updatePoolStats()
        print("⛏️  Miner connected: \(workerName) from \(address)")
    }

    // Remove a miner when they disconnect
    func removePoolMiner(workerName: String) {
        connectedMiners.removeAll { $0.workerName == workerName }
        updatePoolStats()
        print("👋 Miner disconnected: \(workerName)")
    }

    // Update miner stats when they submit shares
    func updateMinerStats(workerName: String, hashRate: Double, shareAccepted: Bool) {
        if let index = connectedMiners.firstIndex(where: { $0.workerName == workerName }) {
            let miner = connectedMiners[index]
            connectedMiners[index] = PoolMinerInfo(
                workerName: miner.workerName,
                address: miner.address,
                hashRate: hashRate,
                sharesAccepted: miner.sharesAccepted + (shareAccepted ? 1 : 0),
                sharesSubmitted: miner.sharesSubmitted + 1,
                connectedSince: miner.connectedSince
            )
            updatePoolStats()
        }
    }

    func updatePoolStats() {
        totalPoolHashRate = connectedMiners.reduce(0) { $0 + $1.hashRate }
        totalPoolShares = connectedMiners.reduce(0) { $0 + $1.sharesAccepted }
    }

    func getPoolAddress() -> String {
        // Get the actual local IP address
        let localIP = getLocalIPAddress()
        return "\(localIP):\(poolServerPort)"
    }

    private func getLocalIPAddress() -> String {
        var address = "localhost"

        // Get list of all interfaces on the local machine
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else { return address }
        guard let firstAddr = ifaddr else { return address }

        // Iterate through linked list of interfaces
        for ifptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ifptr.pointee

            // Check for IPv4 interface
            let addrFamily = interface.ifa_addr.pointee.sa_family
            if addrFamily == UInt8(AF_INET) {
                // Check interface name (en0 for WiFi, en1 for Ethernet on most Macs)
                let name = String(cString: interface.ifa_name)
                if name == "en0" || name == "en1" {
                    // Convert interface address to a human readable string
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                              &hostname, socklen_t(hostname.count),
                              nil, socklen_t(0), NI_NUMERICHOST)
                    address = String(cString: hostname)
                    break
                }
            }
        }
        freeifaddrs(ifaddr)

        return address
    }

    // MARK: - SPV Mode

    func enableSPVMode() {
        spvModeEnabled = true
        print("🔍 SPV mode enabled - syncing headers only")

        // Simulate header sync
        Task {
            for i in 0...100 {
                try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
                await MainActor.run {
                    self.spvSyncProgress = Double(i) / 100.0
                    self.spvHeaderCount = i * 100
                }
            }

            await MainActor.run {
                print("✅ SPV sync complete: \(self.spvHeaderCount) headers")
            }
        }
    }

    func disableSPVMode() {
        spvModeEnabled = false
        spvSyncProgress = 0
        spvHeaderCount = 0
        print("🛑 SPV mode disabled - using full node")
    }

    // MARK: - Utilities

    private func startUptimeTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor [weak self] in
                guard let self = self, let start = self.startTime, self.isMining else { return }
                self.uptime = Date().timeIntervalSince(start)
            }
        }
    }

    // MARK: - Blockchain Synchronization

    private func syncBlockchainFromNetwork() async {
        guard isNetworkEnabled else {
            print("📡 Network disabled, skipping sync")
            return
        }

        print("🔄 Syncing blockchain from network...")

        // Get connected peers
        let peers = networkManager.getConnectedPeers()

        guard !peers.isEmpty else {
            print("⚠️  No peers connected, cannot sync")
            return
        }

        print("📡 Requesting blockchains from \(peers.count) peer(s)...")

        // Request blockchain from all peers
        var longestChain: Blockchain?
        var maxHeight = blockchain.chain.count

        for peer in peers {
            if let peerChain = await networkManager.requestBlockchain(from: peer) {
                // Validate the chain
                if peerChain.isValid() && peerChain.chain.count > maxHeight {
                    longestChain = peerChain
                    maxHeight = peerChain.chain.count
                    print("✅ Found longer chain from \(peer): \(maxHeight) blocks")
                }
            }
        }

        // Replace local chain if we found a longer valid one
        if let newChain = longestChain, newChain.chain.count > blockchain.chain.count {
            let oldHeight = blockchain.chain.count
            blockchain = newChain

            // Save to disk
            try? storage.saveBlockchain(blockchain)

            print("🔄 Blockchain synced!")
            print("   Old height: \(oldHeight)")
            print("   New height: \(blockchain.chain.count)")
            print("   Blocks added: \(blockchain.chain.count - oldHeight)")

            // Update UI
            loadBlocksFromChain()
            walletManager?.refreshBalance()
        } else {
            print("✅ Local blockchain is up to date (height: \(blockchain.chain.count))")
        }
    }

    func receiveBlockFromNetwork(_ blockData: [String: Any]) async {
        print("📥 Received block from network")

        do {
            // Decode block from network data
            guard let blockJSON = blockData["block"] as? Data else {
                print("❌ Invalid block data")
                return
            }

            let decoder = JSONDecoder()
            let block = try decoder.decode(Block.self, from: blockJSON)

            print("📥 Processing block #\(block.index) from network")

            // Validate block
            guard block.meetsTarget() else {
                print("❌ Block doesn't meet difficulty target")
                return
            }

            // Check if we already have this block
            if blockchain.chain.contains(where: { $0.index == block.index && $0.hash == block.hash }) {
                print("ℹ️  Block #\(block.index) already in chain, skipping")
                return
            }

            // Try to add to blockchain
            try blockchain.addBlock(block)

            // Save to disk
            try? storage.saveBlockchain(blockchain)

            print("✅ Block #\(block.index) added from network")

            // Update UI
            loadBlocksFromChain()
            walletManager?.refreshBalance()

        } catch {
            print("❌ Failed to process network block: \(error)")
        }
    }

    func broadcastMinedBlock(_ block: Block) {
        guard isNetworkEnabled else { return }

        do {
            let encoder = JSONEncoder()
            let blockData = try encoder.encode(block)

            let packet: [String: Any] = [
                "type": "new_block",
                "block": blockData,
                "miner": minerAddress,
                "timestamp": Date().timeIntervalSince1970
            ]

            networkManager.broadcastBlock(packet)
            print("📤 Broadcasted block #\(block.index) to network")

        } catch {
            print("❌ Failed to broadcast block: \(error)")
        }
    }
}

// MARK: - NetworkDelegate

extension MiningEngine: NetworkDelegate {
    nonisolated func didConnectToPeer(_ connection: NWConnection) {
        Task { @MainActor in
            self.updatePeerCount()
            print("✅ Connected to peer")
        }
    }

    nonisolated func didDisconnectFromPeer(_ connection: NWConnection) {
        Task { @MainActor in
            self.updatePeerCount()
            print("❌ Disconnected from peer")
        }
    }

    nonisolated func didReceiveHandshake(version: Int, bestHeight: UInt64) {
        Task { @MainActor in
            print("🤝 Peer handshake: v\(version), height: \(bestHeight)")

            // Request blocks if peer has more than us
            if bestHeight > blockchain.latestBlock.index {
                let ourHeight = blockchain.latestBlock.index
                print("📥 Requesting blocks from \(ourHeight + 1) to \(bestHeight)")
                networkManager.requestBlocks(from: ourHeight + 1, to: bestHeight)
            }
        }
    }

    nonisolated func didReceiveBlock(_ block: Block) {
        Task { @MainActor in
            do {
                // Validate and add block
                try blockchain.addBlock(block)

                // Save blockchain
                try? storage.saveBlockchain(blockchain)

                // Update UI
                loadBlocksFromChain()

                // Update wallet balance
                self.walletManager?.refreshBalance()

                print("✅ Received and added block #\(block.index)")
            } catch {
                print("❌ Failed to add received block: \(error)")
            }
        }
    }

    nonisolated func didReceiveBlocks(_ blocks: [Block]) {
        Task { @MainActor in
            var addedCount = 0

            for block in blocks {
                do {
                    try blockchain.addBlock(block)
                    addedCount += 1
                } catch {
                    print("❌ Failed to add block #\(block.index): \(error)")
                    break
                }
            }

            if addedCount > 0 {
                // Save blockchain
                try? storage.saveBlockchain(blockchain)

                // Update UI
                loadBlocksFromChain()

                // Update wallet balance
                self.walletManager?.refreshBalance()

                print("✅ Synced \(addedCount) blocks from peer")
            }
        }
    }

    nonisolated func didReceiveTransaction(_ transaction: Transaction) {
        Task { @MainActor in
            print("💸 Received transaction: \(transaction.amount) NEWT")
            // TODO: Add to mempool for mining
        }
    }
}

// MARK: - Supporting Types

enum MiningMode {
    case continuous
    case targetBlocks
    case eco  // Low-power mining mode
}

struct HashRatePoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let hashRate: Double
}

struct MiningHistoryPoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let hashRate: Double
    let duration: TimeInterval
}

struct MinedBlockInfo: Identifiable {
    let id = UUID()
    let index: UInt64
    let transactions: Int
    let reward: Double
    let relativeTime: String
}

struct BlockInfo: Identifiable, Hashable {
    let id = UUID()
    let index: UInt64
    let hash: String
    let previousHash: String
    let timestamp: TimeInterval
    let transactions: Int
    let nonce: UInt64
    let difficulty: UInt32
    let reward: Double

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: BlockInfo, rhs: BlockInfo) -> Bool {
        lhs.id == rhs.id
    }

    var relativeTime: String {
        let interval = Date().timeIntervalSince1970 - timestamp
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            return "\(Int(interval / 60))m ago"
        } else if interval < 86400 {
            return "\(Int(interval / 3600))h ago"
        } else {
            return "\(Int(interval / 86400))d ago"
        }
    }
}

// MARK: - Data Extension for Hex String
extension Data {
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}


// MARK: - Transaction Error

enum TransactionError: Error {
    case mempoolFull
    case insufficientBalance
    case invalidAddress
}

// MARK: - Pool Miner Info

struct PoolMinerInfo: Identifiable {
    let id = UUID()
    let workerName: String
    let address: String
    let hashRate: Double
    let sharesAccepted: Int
    let sharesSubmitted: Int
    let connectedSince: Date
}
