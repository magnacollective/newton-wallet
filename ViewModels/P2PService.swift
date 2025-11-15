import Foundation
import Network

// MARK: - P2P Service using Apple Network Framework

@MainActor
class P2PService: ObservableObject {

    // MARK: - Published Properties

    @Published var isRunning: Bool = false
    @Published var connectedPeers: [PeerConnection] = []
    @Published var discoveredPeers: [P2PPeerInfo] = []

    // MARK: - Private Properties

    private var listener: NWListener?
    private var browser: NWBrowser?
    private let serviceType = "_newton._tcp"
    private let serviceDomain = "local"
    private var connections: [String: PeerConnection] = [:]

    // Protocol handlers
    private var blockchainRequestHandler: ((String, @escaping (Blockchain?) -> Void) -> Void)?
    private var blockReceivedHandler: (([String: Any]) -> Void)?
    private var chatMessageHandler: (([String: Any]) -> Void)?

    // Peer identification
    private let localPeerID: String
    private let localPeerName: String

    init(peerName: String = "Newton-\(UUID().uuidString.prefix(8))") {
        self.localPeerID = UUID().uuidString
        self.localPeerName = peerName
    }

    // MARK: - Service Control

    func start(port: UInt16 = 10333) throws {
        guard !isRunning else { return }

        print("🚀 Starting P2P service...")
        print("   Peer ID: \(localPeerID)")
        print("   Peer Name: \(localPeerName)")
        print("   Port: \(port)")

        // Start listener for incoming connections
        try startListener(port: port)

        // Start browser for peer discovery
        startBrowser()

        isRunning = true
        print("✅ P2P service started")
    }

    func stop() {
        print("🛑 Stopping P2P service...")

        // Close all connections
        for connection in connections.values {
            connection.connection.cancel()
        }
        connections.removeAll()
        connectedPeers.removeAll()

        // Stop listener
        listener?.cancel()
        listener = nil

        // Stop browser
        browser?.cancel()
        browser = nil

        isRunning = false
        print("✅ P2P service stopped")
    }

    // MARK: - Listener (Incoming Connections)

    private func startListener(port: UInt16) throws {
        let parameters = NWParameters.tcp

        // Configure TLS for secure connections
        let tlsOptions = NWProtocolTLS.Options()
        parameters.defaultProtocolStack.applicationProtocols.insert(tlsOptions, at: 0)

        // Allow local network connections
        parameters.allowLocalEndpointReuse = true
        parameters.acceptLocalOnly = false

        // Create listener
        listener = try NWListener(using: parameters, on: NWEndpoint.Port(integerLiteral: port))

        // Set service for Bonjour advertisement
        // Create TXT record without custom extension to avoid type issues
        listener?.service = NWListener.Service(
            name: localPeerName,
            type: serviceType,
            domain: serviceDomain
        )

        // Handle new connections
        listener?.newConnectionHandler = { [weak self] connection in
            Task { @MainActor in
                self?.handleIncomingConnection(connection)
            }
        }

        // Handle state changes
        listener?.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                self?.handleListenerStateChange(state)
            }
        }

        // Start listening
        listener?.start(queue: .main)
    }

    private func handleListenerStateChange(_ state: NWListener.State) {
        switch state {
        case .ready:
            if let port = listener?.port {
                print("✅ Listener ready on port \(port)")
            }
        case .failed(let error):
            print("❌ Listener failed: \(error)")
        case .cancelled:
            print("⚠️  Listener cancelled")
        default:
            break
        }
    }

    private func handleIncomingConnection(_ connection: NWConnection) {
        print("📥 Incoming connection from \(connection.endpoint)")

        let peerConnection = PeerConnection(
            connection: connection,
            peerID: "incoming-\(UUID().uuidString.prefix(8))",
            peerName: "Unknown",
            isIncoming: true
        )

        setupConnection(peerConnection)
    }

    // MARK: - Browser (Peer Discovery)

    private func startBrowser() {
        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        browser = NWBrowser(for: .bonjour(type: serviceType, domain: serviceDomain), using: parameters)

        // Handle discovered peers
        browser?.browseResultsChangedHandler = { [weak self] results, changes in
            Task { @MainActor in
                self?.handleBrowseResults(results, changes: changes)
            }
        }

        // Handle state changes
        browser?.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                self?.handleBrowserStateChange(state)
            }
        }

        browser?.start(queue: .main)
    }

    private func handleBrowserStateChange(_ state: NWBrowser.State) {
        switch state {
        case .ready:
            print("✅ Browser ready - discovering peers...")
        case .failed(let error):
            print("❌ Browser failed: \(error)")
        case .cancelled:
            print("⚠️  Browser cancelled")
        default:
            break
        }
    }

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>, changes: Set<NWBrowser.Result.Change>) {
        for change in changes {
            switch change {
            case .added(let result):
                handlePeerDiscovered(result)
            case .removed(let result):
                handlePeerRemoved(result)
            case .changed(old: _, new: let result, flags: _):
                handlePeerChanged(result)
            default:
                break
            }
        }

        // Update discovered peers list
        discoveredPeers = results.compactMap { result -> P2PPeerInfo? in
            guard case .service(let name, let type, let domain, _) = result.endpoint else {
                return nil
            }
            return P2PPeerInfo(
                name: name,
                type: type,
                domain: domain,
                endpoint: result.endpoint
            )
        }
    }

    private func handlePeerDiscovered(_ result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }

        // Don't connect to ourselves
        if name == localPeerName {
            return
        }

        // Generate peer ID from name (TXT records disabled to avoid type issues)
        let peerID = "peer-\(name)-\(UUID().uuidString.prefix(8))"

        print("🔍 Discovered peer: \(name) (ID: \(peerID))")

        // Auto-connect to discovered peers
        connectToPeer(result: result)
    }

    private func handlePeerRemoved(_ result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }
        print("👋 Peer left: \(name)")

        // Remove connection if exists
        if let connection = connections.values.first(where: { $0.peerName == name }) {
            connection.connection.cancel()
            connections.removeValue(forKey: connection.peerID)
            updateConnectedPeers()
        }
    }

    private func handlePeerChanged(_ result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }
        print("🔄 Peer changed: \(name)")
    }

    // MARK: - Connection Management

    func connectToPeer(result: NWBrowser.Result) {
        guard case .service(let name, _, _, _) = result.endpoint else { return }

        // Generate peer ID from name (TXT records disabled to avoid type issues)
        let peerID = "peer-\(name)-\(UUID().uuidString.prefix(8))"

        // Check if already connected
        if connections[peerID] != nil {
            print("⚠️  Already connected to \(name)")
            return
        }

        print("🔗 Connecting to peer: \(name)")

        let parameters = NWParameters.tcp
        let tlsOptions = NWProtocolTLS.Options()
        parameters.defaultProtocolStack.applicationProtocols.insert(tlsOptions, at: 0)

        let connection = NWConnection(to: result.endpoint, using: parameters)

        let peerConnection = PeerConnection(
            connection: connection,
            peerID: peerID,
            peerName: name,
            isIncoming: false
        )

        setupConnection(peerConnection)
    }

    private func setupConnection(_ peerConnection: PeerConnection) {
        let connection = peerConnection.connection

        // Handle state changes
        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                self?.handleConnectionStateChange(state, for: peerConnection)
            }
        }

        // Start connection
        connection.start(queue: .main)
    }

    private func handleConnectionStateChange(_ state: NWConnection.State, for peerConnection: PeerConnection) {
        switch state {
        case .ready:
            print("✅ Connected to peer: \(peerConnection.peerName)")
            connections[peerConnection.peerID] = peerConnection
            updateConnectedPeers()

            // Start receiving messages
            receiveMessage(from: peerConnection)

            // Send handshake
            sendHandshake(to: peerConnection)

        case .failed(let error):
            print("❌ Connection failed to \(peerConnection.peerName): \(error)")
            connections.removeValue(forKey: peerConnection.peerID)
            updateConnectedPeers()

        case .cancelled:
            print("⚠️  Connection cancelled to \(peerConnection.peerName)")
            connections.removeValue(forKey: peerConnection.peerID)
            updateConnectedPeers()

        default:
            break
        }
    }

    private func updateConnectedPeers() {
        connectedPeers = Array(connections.values)
        print("📊 Connected peers: \(connectedPeers.count)")
    }

    // MARK: - Message Protocol

    private func sendHandshake(to peerConnection: PeerConnection) {
        let handshake: [String: Any] = [
            "type": "handshake",
            "peer_id": localPeerID,
            "peer_name": localPeerName,
            "version": "1.0",
            "timestamp": Date().timeIntervalSince1970
        ]

        sendMessage(handshake, to: peerConnection)
    }

    func sendMessage(_ message: [String: Any], to peerConnection: PeerConnection) {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: message)

            // Prepend message length (4 bytes, big-endian)
            var lengthData = Data()
            var length = UInt32(jsonData.count).bigEndian
            lengthData.append(Data(bytes: &length, count: 4))

            let fullData = lengthData + jsonData

            peerConnection.connection.send(content: fullData, completion: .contentProcessed { error in
                if let error = error {
                    print("❌ Failed to send message: \(error)")
                }
            })
        } catch {
            print("❌ Failed to serialize message: \(error)")
        }
    }

    func broadcast(_ message: [String: Any]) {
        print("📡 Broadcasting message to \(connections.count) peer(s)")
        for peerConnection in connections.values {
            sendMessage(message, to: peerConnection)
        }
    }

    private func receiveMessage(from peerConnection: PeerConnection) {
        // First, receive the 4-byte length prefix
        peerConnection.connection.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self = self else { return }

            if let error = error {
                print("❌ Error receiving message length: \(error)")
                return
            }

            guard let lengthData = data, lengthData.count == 4 else {
                print("❌ Invalid message length data")
                return
            }

            // Parse message length
            let length = lengthData.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }

            // Receive the actual message
            peerConnection.connection.receive(minimumIncompleteLength: Int(length), maximumLength: Int(length)) { [weak self] messageData, _, _, error in
                Task { @MainActor in
                    if let error = error {
                        print("❌ Error receiving message: \(error)")
                        return
                    }

                    guard let messageData = messageData else {
                        print("❌ No message data received")
                        return
                    }

                    self?.handleReceivedMessage(messageData, from: peerConnection)

                    // Continue receiving messages
                    self?.receiveMessage(from: peerConnection)
                }
            }
        }
    }

    private func handleReceivedMessage(_ data: Data, from peerConnection: PeerConnection) {
        do {
            guard let message = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                print("❌ Invalid message format")
                return
            }

            guard let type = message["type"] as? String else {
                print("❌ Message missing type")
                return
            }

            print("📥 Received message: \(type) from \(peerConnection.peerName)")

            // Route message to appropriate handler
            switch type {
            case "handshake":
                handleHandshake(message, from: peerConnection)
            case "blockchain_request":
                handleBlockchainRequest(message, from: peerConnection)
            case "blockchain_response":
                handleBlockchainResponse(message, from: peerConnection)
            case "block":
                handleBlockReceived(message, from: peerConnection)
            case "chat_message":
                handleChatMessage(message, from: peerConnection)
            default:
                print("⚠️  Unknown message type: \(type)")
            }

        } catch {
            print("❌ Failed to parse message: \(error)")
        }
    }

    // MARK: - Protocol Handlers

    private func handleHandshake(_ message: [String: Any], from peerConnection: PeerConnection) {
        if let peerName = message["peer_name"] as? String,
           let peerId = message["peer_id"] as? String {
            print("🤝 Handshake from \(peerName) (ID: \(peerId))")

            // Update peer info
            if let existingConnection = connections[peerConnection.peerID] {
                connections.removeValue(forKey: peerConnection.peerID)
                connections[peerId] = PeerConnection(
                    connection: existingConnection.connection,
                    peerID: peerId,
                    peerName: peerName,
                    isIncoming: existingConnection.isIncoming
                )
                updateConnectedPeers()
            }
        }
    }

    private func handleBlockchainRequest(_ message: [String: Any], from peerConnection: PeerConnection) {
        print("📡 Blockchain request from \(peerConnection.peerName)")

        blockchainRequestHandler?(peerConnection.peerID) { blockchain in
            Task { @MainActor in
                guard let blockchain = blockchain else {
                    print("⚠️  No blockchain to send")
                    return
                }

                do {
                    // Encode just the chain array (Block is Codable)
                    let encoder = JSONEncoder()
                    let chainData = try encoder.encode(blockchain.chain)
                    let chainArray = try JSONSerialization.jsonObject(with: chainData) as? [[String: Any]] ?? []

                    let response: [String: Any] = [
                        "type": "blockchain_response",
                        "chain": chainArray,
                        "difficulty": blockchain.difficulty,
                        "peer_id": self.localPeerID
                    ]

                    self.sendMessage(response, to: peerConnection)
                    print("📤 Sent blockchain (\(blockchain.chain.count) blocks) to \(peerConnection.peerName)")
                } catch {
                    print("❌ Failed to encode blockchain: \(error)")
                }
            }
        }
    }

    private func handleBlockchainResponse(_ message: [String: Any], from peerConnection: PeerConnection) {
        print("📥 Blockchain response from \(peerConnection.peerName)")
        // Store for retrieval by requestBlockchain()
        peerConnection.pendingBlockchain = message["blockchain"] as? [String: Any]
    }

    private func handleBlockReceived(_ message: [String: Any], from peerConnection: PeerConnection) {
        print("📥 Block received from \(peerConnection.peerName)")
        blockReceivedHandler?(message)
    }

    private func handleChatMessage(_ message: [String: Any], from peerConnection: PeerConnection) {
        print("💬 Chat message from \(peerConnection.peerName)")
        chatMessageHandler?(message)
    }

    // MARK: - Public API

    func requestBlockchain(from peerID: String) async -> Blockchain? {
        guard let peerConnection = connections[peerID] else {
            print("⚠️  Peer \(peerID) not connected")
            return nil
        }

        let request: [String: Any] = [
            "type": "blockchain_request",
            "peer_id": localPeerID,
            "timestamp": Date().timeIntervalSince1970
        ]

        sendMessage(request, to: peerConnection)

        // Wait for response (with timeout)
        let timeout = Date().addingTimeInterval(10.0)
        while Date() < timeout {
            if let blockchainDict = peerConnection.pendingBlockchain {
                peerConnection.pendingBlockchain = nil

                // Decode blockchain chain array
                do {
                    guard let chainArray = blockchainDict["chain"] as? [[String: Any]] else {
                        print("❌ Invalid blockchain format")
                        return nil
                    }

                    let chainData = try JSONSerialization.data(withJSONObject: chainArray)
                    let blocks = try JSONDecoder().decode([Block].self, from: chainData)

                    // Create new Blockchain with received blocks
                    let blockchain = Blockchain()
                    blockchain.chain = blocks
                    if let difficulty = blockchainDict["difficulty"] as? UInt32 {
                        blockchain.difficulty = difficulty
                    }

                    print("✅ Decoded blockchain with \(blocks.count) blocks")
                    return blockchain
                } catch {
                    print("❌ Failed to decode blockchain: \(error)")
                    return nil
                }
            }

            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1s
        }

        print("⚠️  Blockchain request timeout")
        return nil
    }

    func broadcastBlock(_ block: [String: Any]) {
        let message: [String: Any] = [
            "type": "block",
            "block": block,
            "peer_id": localPeerID,
            "timestamp": Date().timeIntervalSince1970
        ]

        broadcast(message)
    }

    func sendChatMessage(_ chatMessage: [String: Any], to peerID: String? = nil) {
        let message: [String: Any] = [
            "type": "chat_message",
            "message": chatMessage,
            "peer_id": localPeerID,
            "timestamp": Date().timeIntervalSince1970
        ]

        if let peerID = peerID, let peerConnection = connections[peerID] {
            sendMessage(message, to: peerConnection)
        } else {
            broadcast(message)
        }
    }

    // MARK: - Handler Registration

    func registerBlockchainRequestHandler(_ handler: @escaping (String, @escaping (Blockchain?) -> Void) -> Void) {
        self.blockchainRequestHandler = handler
        print("✅ Blockchain request handler registered")
    }

    func registerBlockReceivedHandler(_ handler: @escaping ([String: Any]) -> Void) {
        self.blockReceivedHandler = handler
        print("✅ Block received handler registered")
    }

    func registerChatMessageHandler(_ handler: @escaping ([String: Any]) -> Void) {
        self.chatMessageHandler = handler
        print("✅ Chat message handler registered")
    }
}

// MARK: - Supporting Types

class PeerConnection: Identifiable, ObservableObject, @unchecked Sendable {
    let id = UUID()
    let connection: NWConnection
    let peerID: String
    let peerName: String
    let isIncoming: Bool
    var pendingBlockchain: [String: Any]?

    init(connection: NWConnection, peerID: String, peerName: String, isIncoming: Bool) {
        self.connection = connection
        self.peerID = peerID
        self.peerName = peerName
        self.isIncoming = isIncoming
    }
}

struct P2PPeerInfo: Identifiable {
    let id = UUID()
    let name: String
    let type: String
    let domain: String
    let endpoint: NWEndpoint
}

// MARK: - NWTXTRecord Helper (Simplified)

// Note: TXT records removed to avoid NWTXTRecord subscript type issues
// Peer ID and version info can be exchanged during initial handshake instead
