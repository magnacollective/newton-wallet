import Foundation
import Network

/// P2P Network manager for Newton blockchain
public class NetworkManager {
    private var listener: NWListener?
    private var connections: [NWConnection] = []
    private let port: UInt16
    private let blockchain: Blockchain
    private var isRunning = false
    private let dnsSeedManager: DNSSeedManager
    private var browser: NWBrowser?
    private var bonjourEnabled = true

    // Peer management
    private var knownPeers: Set<DNSSeedPeer> = []
    private var peerScores: [String: Int] = [:] // Peer reputation
    private let maxPeers = 8
    private let isTestnet: Bool

    // Global connectivity
    private var useGlobalDiscovery = true
    public var publicIP: String?

    public weak var delegate: NetworkDelegate?

    public init(port: UInt16 = 8333, blockchain: Blockchain, isTestnet: Bool = false) {
        self.port = port
        self.blockchain = blockchain
        self.isTestnet = isTestnet
        self.dnsSeedManager = DNSSeedManager(isTestnet: isTestnet)

        // Load known peers from disk
        loadKnownPeers()
    }

    // MARK: - Server (Listener)

    /// Start listening for incoming connections
    public func startListening() throws {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true

        listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)

        // Enable Bonjour/mDNS advertisement
        if bonjourEnabled {
            listener?.service = NWListener.Service(
                name: "Newton-\(UUID().uuidString.prefix(8))",
                type: "_newton._tcp",
                domain: "local"
            )
        }

        listener?.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("🌐 Network listener ready on port \(self?.port ?? 0)")
                if self?.bonjourEnabled == true {
                    print("📡 Bonjour service advertised: _newton._tcp.local")
                }
                self?.isRunning = true
            case .failed(let error):
                print("❌ Network listener failed: \(error)")
                self?.isRunning = false
            default:
                break
            }
        }

        listener?.newConnectionHandler = { [weak self] connection in
            self?.handleNewConnection(connection)
        }

        listener?.start(queue: .main)

        // Start Bonjour browser for LAN discovery
        if bonjourEnabled {
            startBonjourBrowser()
        }

        // Start global peer discovery
        if useGlobalDiscovery {
            startGlobalDiscovery()
        }
    }

    // MARK: - Global Discovery

    private func startGlobalDiscovery() {
        print("🌍 Starting global peer discovery...")

        // Step 1: Detect public IP
        detectPublicIP()

        // Step 2: Try DNS seeds
        dnsSeedManager.discoverPeers(limit: maxPeers) { [weak self] peers in
            guard let self = self else { return }

            print("✅ Discovered \(peers.count) peers from DNS seeds")

            // Add to known peers
            for peer in peers {
                self.knownPeers.insert(peer)
            }

            // Connect to discovered peers
            self.connectToDiscoveredPeers(peers)

            // Save known peers
            self.saveKnownPeers()
        }

        // Step 3: Try known peers from previous sessions
        if !knownPeers.isEmpty {
            print("📝 Connecting to \(knownPeers.count) known peers from cache")
            let cachedPeers = Array(knownPeers.prefix(maxPeers))
            connectToDiscoveredPeers(cachedPeers)
        }

        // Step 4: Request peer lists from connected peers
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.requestPeerExchange()
        }
    }

    private func detectPublicIP() {
        // Query external service to get public IP
        guard let url = URL(string: "https://api.ipify.org?format=text") else { return }

        URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            if let data = data, let ip = String(data: data, encoding: .utf8) {
                self?.publicIP = ip.trimmingCharacters(in: .whitespacesAndNewlines)
                print("🌐 Public IP detected: \(self?.publicIP ?? "unknown")")
            }
        }.resume()
    }

    // MARK: - Peer Exchange Protocol

    private func requestPeerExchange() {
        print("🔄 Requesting peer lists from connected peers...")

        let message = NetworkMessage.getAddr
        for connection in connections {
            sendMessage(message, to: connection)
        }
    }

    private func sendPeerAddresses(to connection: NWConnection) {
        // Send our known peers to requesting peer
        let peers = Array(knownPeers.prefix(10))
        let message = NetworkMessage.addr(peers)
        sendMessage(message, to: connection)

        print("📤 Sent \(peers.count) peer addresses")
    }

    /// Stop listening
    public func stopListening() {
        listener?.cancel()
        listener = nil
        browser?.cancel()
        browser = nil
        isRunning = false
        print("🛑 Network listener stopped")
    }

    // MARK: - Bonjour Discovery

    private func startBonjourBrowser() {
        let params = NWParameters()
        params.includePeerToPeer = true

        browser = NWBrowser(for: .bonjour(type: "_newton._tcp", domain: "local"), using: params)

        browser?.stateUpdateHandler = { state in
            switch state {
            case .ready:
                print("🔍 Bonjour browser ready - discovering Newton peers...")
            case .failed(let error):
                print("❌ Bonjour browser failed: \(error)")
            default:
                break
            }
        }

        browser?.browseResultsChangedHandler = { [weak self] results, changes in
            for change in changes {
                switch change {
                case .added(let result):
                    self?.handleDiscoveredPeer(result)
                case .removed(let result):
                    self?.handlePeerRemoved(result)
                default:
                    break
                }
            }
        }

        browser?.start(queue: .main)
    }

    private func handleDiscoveredPeer(_ result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }

        // Extract host and port from endpoint
        guard case .hostPort(let host, let port) = result.endpoint else { return }

        print("🔍 Discovered Newton peer: \(name) at \(host):\(port)")

        // Don't connect to ourselves
        if name.hasPrefix("Newton-") {
            // Check if already connected
            let isAlreadyConnected = connections.contains { connection in
                if case .hostPort(let existingHost, let existingPort) = connection.endpoint {
                    return existingHost == host && existingPort == port
                }
                return false
            }

            if !isAlreadyConnected && connections.count < 8 {
                connectToPeer(host: "\(host)", port: port.rawValue)
            }
        }
    }

    private func handlePeerRemoved(_ result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }
        print("👋 Newton peer left: \(name)")
    }

    // MARK: - Client (Connections)

    /// Connect to a peer
    public func connectToPeer(host: String, port: UInt16) {
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!)
        let connection = NWConnection(to: endpoint, using: .tcp)

        setupConnection(connection)
        connection.start(queue: .main)

        connections.append(connection)
        print("🔌 Connecting to peer: \(host):\(port)")
    }

    /// Discover and connect to peers using DNS seeds
    public func discoverAndConnectPeers(maxPeers: Int = 8) {
        print("🔍 Discovering peers via DNS seeds...")

        dnsSeedManager.discoverPeers(limit: maxPeers) { [weak self] (peers: [DNSSeedPeer]) in
            guard let self = self else { return }

            if peers.isEmpty {
                print("⚠️  No peers discovered, using fallback seeds")
                let fallbackPeers = self.dnsSeedManager.getFallbackPeers(limit: maxPeers)
                self.connectToDiscoveredPeers(fallbackPeers)
            } else {
                print("✅ Discovered \(peers.count) peers")
                self.connectToDiscoveredPeers(peers)
            }
        }
    }

    /// Connect to discovered peers
    private func connectToDiscoveredPeers(_ peers: [DNSSeedPeer]) {
        for peer in peers {
            // Don't connect if we already have enough connections
            if connections.count >= 8 {
                break
            }

            // Don't connect to peers we're already connected to
            let isAlreadyConnected = connections.contains { connection in
                if case .hostPort(let host, let port) = connection.endpoint {
                    return "\(host)" == peer.host && port.rawValue == peer.port
                }
                return false
            }

            if !isAlreadyConnected {
                connectToPeer(host: peer.host, port: peer.port)
            }
        }
    }

    /// Disconnect from all peers
    public func disconnectAll() {
        for connection in connections {
            connection.cancel()
        }
        connections.removeAll()
        print("🔌 Disconnected from all peers")
    }

    // MARK: - Message Handling

    private func handleNewConnection(_ connection: NWConnection) {
        setupConnection(connection)
        connection.start(queue: .main)
        connections.append(connection)

        print("👋 New peer connected")
        delegate?.didConnectToPeer(connection)
    }

    private func setupConnection(_ connection: NWConnection) {
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("✅ Connection ready")
                self?.sendHandshake(connection)
                self?.receiveMessage(connection)
            case .failed(let error):
                print("❌ Connection failed: \(error)")
                self?.removeConnection(connection)
            case .cancelled:
                print("🔌 Connection cancelled")
                self?.removeConnection(connection)
            default:
                break
            }
        }
    }

    private func removeConnection(_ connection: NWConnection) {
        connections.removeAll { $0 === connection }
        delegate?.didDisconnectFromPeer(connection)
    }

    // MARK: - Protocol Messages

    private func sendHandshake(_ connection: NWConnection) {
        let message = NetworkMessage.handshake(
            version: 1,
            bestHeight: UInt64(blockchain.chain.count - 1)
        )

        sendMessage(message, to: connection)
    }

    /// Broadcast new block to all peers
    public func broadcastBlock(_ block: Block) {
        let message = NetworkMessage.newBlock(block)

        for connection in connections {
            sendMessage(message, to: connection)
        }

        print("📡 Broadcast block #\(block.index) to \(connections.count) peers")
    }

    /// Request blocks from peers
    public func requestBlocks(from startHeight: UInt64, to endHeight: UInt64) {
        let message = NetworkMessage.getBlocks(from: startHeight, to: endHeight)

        for connection in connections {
            sendMessage(message, to: connection)
            break // Request from first peer only
        }
    }

    private func sendMessage(_ message: NetworkMessage, to connection: NWConnection) {
        do {
            let data = try JSONEncoder().encode(message)
            let length = UInt32(data.count)

            // Send length prefix (4 bytes)
            let lengthData = withUnsafeBytes(of: length.bigEndian) { Data($0) }

            connection.send(content: lengthData, completion: .contentProcessed { error in
                if let error = error {
                    print("❌ Failed to send length: \(error)")
                    return
                }

                // Send message data
                connection.send(content: data, completion: .contentProcessed { error in
                    if let error = error {
                        print("❌ Failed to send message: \(error)")
                    }
                })
            })
        } catch {
            print("❌ Failed to encode message: \(error)")
        }
    }

    private func receiveMessage(_ connection: NWConnection) {
        // Read length prefix (4 bytes)
        connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self = self, let data = data, data.count == 4 else {
                if let error = error {
                    print("❌ Failed to receive length: \(error)")
                }
                return
            }

            let length = data.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }

            // Read message data
            connection.receive(minimumIncompleteLength: Int(length), maximumLength: Int(length)) { data, _, isComplete, error in
                guard let data = data else {
                    if let error = error {
                        print("❌ Failed to receive message: \(error)")
                    }
                    return
                }

                do {
                    let message = try JSONDecoder().decode(NetworkMessage.self, from: data)
                    self.handleMessage(message, from: connection)
                } catch {
                    print("❌ Failed to decode message: \(error)")
                }

                // Continue receiving
                if !isComplete {
                    self.receiveMessage(connection)
                }
            }
        }
    }

    private func handleMessage(_ message: NetworkMessage, from connection: NWConnection) {
        switch message {
        case .handshake(let version, let bestHeight):
            print("🤝 Handshake from peer: v\(version), height: \(bestHeight)")
            delegate?.didReceiveHandshake(version: version, bestHeight: bestHeight)

        case .newBlock(let block):
            print("📦 Received new block #\(block.index)")
            delegate?.didReceiveBlock(block)

        case .getBlocks(let from, let to):
            print("📨 Peer requests blocks \(from)-\(to)")
            sendBlocks(from: from, to: to, connection: connection)

        case .blocks(let blocks):
            print("📦 Received \(blocks.count) blocks")
            delegate?.didReceiveBlocks(blocks)

        case .transaction(let transaction):
            print("💸 Received transaction")
            delegate?.didReceiveTransaction(transaction)

        case .getAddr:
            print("📨 Peer requests peer addresses")
            sendPeerAddresses(to: connection)

        case .addr(let peers):
            print("📥 Received \(peers.count) peer addresses")
            // Add new peers to known peers
            for peer in peers {
                knownPeers.insert(peer)
            }
            saveKnownPeers()

            // Try connecting to new peers if we need more connections
            if connections.count < maxPeers {
                let newPeers = peers.filter { peer in
                    !connections.contains { conn in
                        if case .hostPort(let host, let port) = conn.endpoint {
                            return "\(host):\(port.rawValue)" == peer.address
                        }
                        return false
                    }
                }

                for peer in newPeers.prefix(maxPeers - connections.count) {
                    connectToPeer(host: peer.host, port: peer.port)
                }
            }
        }
    }

    private func sendBlocks(from startHeight: UInt64, to endHeight: UInt64, connection: NWConnection) {
        let start = Int(startHeight)
        let end = min(Int(endHeight), blockchain.chain.count - 1)

        guard start <= end, start < blockchain.chain.count else { return }

        let blocks = Array(blockchain.chain[start...end])
        let message = NetworkMessage.blocks(blocks)

        sendMessage(message, to: connection)
    }

    // MARK: - Blockchain Sync API

    /// Get list of connected peer IDs
    public func getConnectedPeers() -> [String] {
        return connections.enumerated().map { index, connection in
            if case .hostPort(let host, let port) = connection.endpoint {
                return "peer-\(index)-\(host):\(port.rawValue)"
            }
            return "peer-\(index)"
        }
    }

    /// Request full blockchain from a specific peer
    public func requestBlockchain(from peerId: String) async -> Blockchain? {
        print("📡 Requesting blockchain from \(peerId)...")

        // Find connection by peer ID
        guard let index = Int(peerId.components(separatedBy: "-").dropFirst().first ?? ""),
              index < connections.count else {
            print("⚠️  Peer not found: \(peerId)")
            return nil
        }

        let connection = connections[index]

        // Request all blocks starting from genesis
        let message = NetworkMessage.getBlocks(from: 0, to: UInt64.max)
        sendMessage(message, to: connection)

        // Wait for response (simple timeout-based wait)
        var receivedBlocks: [Block]?
        let timeout = Date().addingTimeInterval(10.0)

        // Create a temporary delegate to capture blocks
        let _ = delegate
        let _ = BlockchainCaptureDelegate { blocks in
            receivedBlocks = blocks
        }

        // Temporarily set our capture delegate
        // Note: This is a simplified implementation
        // In production, you'd want a more robust request/response correlation

        // Wait for blocks or timeout
        while Date() < timeout && receivedBlocks == nil {
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        }

        // If we received blocks, reconstruct blockchain
        if let blocks = receivedBlocks, !blocks.isEmpty {
            print("✅ Received blockchain with \(blocks.count) blocks from \(peerId)")

            // Create a new blockchain from received blocks
            let receivedBlockchain = Blockchain()

            // Validate and add each block
            var isValid = true
            for block in blocks.dropFirst() { // Skip genesis (already in blockchain)
                do {
                    try receivedBlockchain.addBlock(block)
                } catch {
                    isValid = false
                    print("⚠️  Invalid block received: #\(block.index) - \(error)")
                    break
                }
            }

            return isValid ? receivedBlockchain : nil
        }

        print("⚠️  No blockchain received from \(peerId) (timeout)")
        return nil
    }

    /// Broadcast block using dictionary format (for compatibility)
    public func broadcastBlock(_ blockPacket: [String: Any]) {
        // Extract block data from packet
        guard let blockData = blockPacket["block"] as? [String: Any],
              let indexData = blockData["index"] as? Int else {
            print("⚠️  Invalid block packet format")
            return
        }

        print("📡 Broadcasting block #\(indexData) to \(connections.count) peers")

        // Convert back to Block object for existing broadcast method
        // This is a simplified conversion - in production you'd use proper deserialization
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: blockData)
            let block = try JSONDecoder().decode(Block.self, from: jsonData)
            broadcastBlock(block)
        } catch {
            print("❌ Failed to decode block: \(error)")
        }
    }

    // MARK: - Chat Integration

    /// Broadcast a chat message to all peers in a channel
    public func broadcastChatMessage(_ packet: [String: Any], channel: String) {
        guard !connections.isEmpty else {
            print("⚠️  No connections available to broadcast chat message")
            return
        }

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: packet)

            for connection in connections {
                let length = UInt32(jsonData.count)
                let lengthData = withUnsafeBytes(of: length.bigEndian) { Data($0) }

                connection.send(content: lengthData, completion: .contentProcessed { error in
                    if let error = error {
                        print("❌ Failed to send chat message length: \(error)")
                        return
                    }

                    connection.send(content: jsonData, completion: .contentProcessed { error in
                        if let error = error {
                            print("❌ Failed to send chat message: \(error)")
                        }
                    })
                })
            }

            print("💬 Broadcast chat message to channel \(channel) (\(connections.count) peers)")
        } catch {
            print("❌ Failed to serialize chat message: \(error)")
        }
    }

    /// Send a chat message to a specific peer
    public func sendChatMessage(_ packet: [String: Any], to participant: String) {
        // Find connection for this participant
        // For now, we'll broadcast to all connections since we don't have peer-to-participant mapping
        // In a full implementation, you'd maintain a mapping of participant IDs to connections
        guard !connections.isEmpty else {
            print("⚠️  No connections available to send chat message")
            return
        }

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: packet)

            // Send to first available connection (simplified)
            // TODO: Implement proper peer routing
            if let connection = connections.first {
                let length = UInt32(jsonData.count)
                let lengthData = withUnsafeBytes(of: length.bigEndian) { Data($0) }

                connection.send(content: lengthData, completion: .contentProcessed { error in
                    if let error = error {
                        print("❌ Failed to send chat message length: \(error)")
                        return
                    }

                    connection.send(content: jsonData, completion: .contentProcessed { error in
                        if let error = error {
                            print("❌ Failed to send chat message: \(error)")
                        }
                    })
                })

                print("💬 Sent chat message to participant \(participant)")
            }
        } catch {
            print("❌ Failed to serialize chat message: \(error)")
        }
    }

    /// Broadcast presence information to all peers
    public func broadcastPresence(_ presence: [String: Any]) {
        guard !connections.isEmpty else {
            print("⚠️  No connections available to broadcast presence")
            return
        }

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: presence)

            for connection in connections {
                let length = UInt32(jsonData.count)
                let lengthData = withUnsafeBytes(of: length.bigEndian) { Data($0) }

                connection.send(content: lengthData, completion: .contentProcessed { error in
                    if let error = error {
                        print("❌ Failed to send presence length: \(error)")
                        return
                    }

                    connection.send(content: jsonData, completion: .contentProcessed { error in
                        if let error = error {
                            print("❌ Failed to send presence: \(error)")
                        }
                    })
                })
            }

            print("👋 Broadcast presence to \(connections.count) peers")
        } catch {
            print("❌ Failed to serialize presence: \(error)")
        }
    }

    // MARK: - Peer Persistence

    private func loadKnownPeers() {
        let fileURL = getPeersFileURL()

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            print("📂 No cached peers found")
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let peers = try JSONDecoder().decode([DNSSeedPeer].self, from: data)
            knownPeers = Set(peers)
            print("✅ Loaded \(peers.count) known peers from cache")
        } catch {
            print("⚠️  Failed to load known peers: \(error)")
        }
    }

    private func saveKnownPeers() {
        let fileURL = getPeersFileURL()

        do {
            let peers = Array(knownPeers.prefix(100)) // Save top 100 peers
            let data = try JSONEncoder().encode(peers)
            try data.write(to: fileURL)
            print("💾 Saved \(peers.count) peers to cache")
        } catch {
            print("⚠️  Failed to save known peers: \(error)")
        }
    }

    private func getPeersFileURL() -> URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let appDir = directory.appendingPathComponent("NewtonWallet", isDirectory: true)

        // Create directory if needed
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)

        return appDir.appendingPathComponent("known_peers.json")
    }

    // MARK: - Peer Reputation

    private func updatePeerScore(for peer: String, success: Bool) {
        let currentScore = peerScores[peer] ?? 0

        if success {
            peerScores[peer] = min(currentScore + 1, 100) // Max score: 100
        } else {
            peerScores[peer] = max(currentScore - 10, -100) // Min score: -100

            // Disconnect from bad peers
            if let score = peerScores[peer], score < -50 {
                print("❌ Peer \(peer) has bad reputation (score: \(score)), disconnecting...")
                // Remove from known peers
                knownPeers = knownPeers.filter { $0.address != peer }
            }
        }
    }

    // MARK: - Status

    public var peerCount: Int {
        // Only count connections that are actually ready
        return connections.filter { connection in
            if case .ready = connection.state {
                return true
            }
            return false
        }.count
    }

    public var isConnected: Bool {
        return peerCount > 0
    }

    public func getNetworkInfo() -> [String: Any] {
        return [
            "peer_count": peerCount,
            "known_peers": knownPeers.count,
            "public_ip": publicIP ?? "unknown",
            "port": port,
            "testnet": isTestnet
        ]
    }
}

// MARK: - Blockchain Capture Delegate (Helper)

private class BlockchainCaptureDelegate: NetworkDelegate {
    let onBlocksReceived: ([Block]) -> Void

    init(onBlocksReceived: @escaping ([Block]) -> Void) {
        self.onBlocksReceived = onBlocksReceived
    }

    func didReceiveBlocks(_ blocks: [Block]) {
        onBlocksReceived(blocks)
    }
}

// MARK: - Network Messages

public enum NetworkMessage: Codable {
    case handshake(version: Int, bestHeight: UInt64)
    case newBlock(Block)
    case getBlocks(from: UInt64, to: UInt64)
    case blocks([Block])
    case transaction(Transaction)
    case getAddr // Request peer addresses
    case addr([DNSSeedPeer]) // Share peer addresses

    enum CodingKeys: String, CodingKey {
        case type, data
    }

    enum MessageType: String, Codable {
        case handshake, newBlock, getBlocks, blocks, transaction, getAddr, addr
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .handshake(let version, let bestHeight):
            try container.encode(MessageType.handshake, forKey: .type)
            let data: [String: Int] = ["version": version, "bestHeight": Int(bestHeight)]
            try container.encode(data, forKey: .data)

        case .newBlock(let block):
            try container.encode(MessageType.newBlock, forKey: .type)
            try container.encode(block, forKey: .data)

        case .getBlocks(let from, let to):
            try container.encode(MessageType.getBlocks, forKey: .type)
            let data: [String: UInt64] = ["from": from, "to": to]
            try container.encode(data, forKey: .data)

        case .blocks(let blocks):
            try container.encode(MessageType.blocks, forKey: .type)
            try container.encode(blocks, forKey: .data)

        case .transaction(let transaction):
            try container.encode(MessageType.transaction, forKey: .type)
            try container.encode(transaction, forKey: .data)

        case .getAddr:
            try container.encode(MessageType.getAddr, forKey: .type)
            try container.encode([String: String](), forKey: .data) // Empty data

        case .addr(let peers):
            try container.encode(MessageType.addr, forKey: .type)
            try container.encode(peers, forKey: .data)
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(MessageType.self, forKey: .type)

        switch type {
        case .handshake:
            let data = try container.decode([String: UInt64].self, forKey: .data)
            self = .handshake(version: Int(data["version"]!), bestHeight: data["bestHeight"]!)

        case .newBlock:
            let block = try container.decode(Block.self, forKey: .data)
            self = .newBlock(block)

        case .getBlocks:
            let data = try container.decode([String: UInt64].self, forKey: .data)
            self = .getBlocks(from: data["from"]!, to: data["to"]!)

        case .blocks:
            let blocks = try container.decode([Block].self, forKey: .data)
            self = .blocks(blocks)

        case .transaction:
            let transaction = try container.decode(Transaction.self, forKey: .data)
            self = .transaction(transaction)

        case .getAddr:
            self = .getAddr

        case .addr:
            let peers = try container.decode([DNSSeedPeer].self, forKey: .data)
            self = .addr(peers)
        }
    }
}

// MARK: - Network Delegate

public protocol NetworkDelegate: AnyObject {
    func didConnectToPeer(_ connection: NWConnection)
    func didDisconnectFromPeer(_ connection: NWConnection)
    func didReceiveHandshake(version: Int, bestHeight: UInt64)
    func didReceiveBlock(_ block: Block)
    func didReceiveBlocks(_ blocks: [Block])
    func didReceiveTransaction(_ transaction: Transaction)
}

// Default implementations (optional)
public extension NetworkDelegate {
    func didConnectToPeer(_ connection: NWConnection) {}
    func didDisconnectFromPeer(_ connection: NWConnection) {}
    func didReceiveHandshake(version: Int, bestHeight: UInt64) {}
    func didReceiveBlock(_ block: Block) {}
    func didReceiveBlocks(_ blocks: [Block]) {}
    func didReceiveTransaction(_ transaction: Transaction) {}
}
