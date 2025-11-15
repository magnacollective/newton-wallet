import Foundation

// MARK: - Chat Network Manager for P2P Communication

@MainActor
class ChatNetworkManager: ObservableObject {
    @Published var isConnected: Bool = false
    @Published var peerCount: Int = 0

    // P2P Service
    private var p2pService: P2PService

    // Protocol handlers
    private var chatMessageHandler: (([String: Any]) -> Void)?
    private var presenceHandler: (([String: Any]) -> Void)?
    private var blockHandler: (([String: Any]) -> Void)?
    private var blockchainRequestHandler: ((String, @escaping (Blockchain?) -> Void) -> Void)?

    init() {
        // Initialize P2P service
        self.p2pService = P2PService()

        print("🌐 Network Manager initialized")

        // Setup P2P handlers
        setupP2PHandlers()
    }

    private func setupP2PHandlers() {
        // Handle received blocks
        p2pService.registerBlockReceivedHandler { [weak self] message in
            Task { @MainActor in
                self?.blockHandler?(message)
            }
        }

        // Handle blockchain requests
        p2pService.registerBlockchainRequestHandler { [weak self] peerID, completion in
            Task { @MainActor in
                self?.blockchainRequestHandler?(peerID, completion)
            }
        }

        // Handle chat messages
        p2pService.registerChatMessageHandler { [weak self] message in
            Task { @MainActor in
                if let chatMessage = message["message"] as? [String: Any] {
                    self?.chatMessageHandler?(chatMessage)
                }
            }
        }
    }

    // MARK: - Chat Protocol Methods

    func broadcastChatMessage(_ packet: [String: Any], channel: String) {
        print("📡 Broadcasting to channel \(channel): \(packet["type"] ?? "unknown")")
        p2pService.sendChatMessage(packet)
    }

    func sendChatMessage(_ packet: [String: Any], to peerId: String) {
        print("📤 Sending to peer \(peerId): \(packet["type"] ?? "unknown")")
        p2pService.sendChatMessage(packet, to: peerId)
    }

    func broadcastPresence(_ presence: [String: Any]) {
        if let username = presence["username"] as? String {
            print("👋 Broadcasting presence for \(username)")
        }
        p2pService.sendChatMessage(presence)
    }

    func registerChatHandler(_ handler: @escaping ([String: Any]) -> Void) {
        self.chatMessageHandler = handler
    }

    func registerPresenceHandler(_ handler: @escaping ([String: Any]) -> Void) {
        self.presenceHandler = handler
    }

    // MARK: - Blockchain Protocol Methods

    func getConnectedPeers() -> [String] {
        return p2pService.connectedPeers.map { $0.peerID }
    }

    func requestBlockchain(from peerId: String) async -> Blockchain? {
        print("📡 Requesting blockchain from \(peerId)...")
        return await p2pService.requestBlockchain(from: peerId)
    }

    func broadcastBlock(_ blockPacket: [String: Any]) {
        let peerCount = p2pService.connectedPeers.count
        print("📡 Broadcasting block to \(peerCount) peer(s)")
        p2pService.broadcastBlock(blockPacket)
    }

    func registerBlockHandler(_ handler: @escaping ([String: Any]) -> Void) {
        self.blockHandler = handler
        print("✅ Block handler registered")
    }

    func registerBlockchainRequestHandler(_ handler: @escaping (String, @escaping (Blockchain?) -> Void) -> Void) {
        self.blockchainRequestHandler = handler
        print("✅ Blockchain request handler registered")
    }

    // MARK: - Network Connection

    func connect() {
        guard !isConnected else { return }

        do {
            try p2pService.start()
            isConnected = true
            updatePeerCount()
            print("✅ Connected to Newton P2P network")
        } catch {
            print("❌ Failed to start P2P service: \(error)")
        }
    }

    func disconnect() {
        guard isConnected else { return }

        p2pService.stop()
        isConnected = false
        peerCount = 0
        print("❌ Disconnected from Newton P2P network")
    }

    private func updatePeerCount() {
        peerCount = p2pService.connectedPeers.count
    }

    // MARK: - Public API

    var connectedPeerNames: [String] {
        return p2pService.connectedPeers.map { $0.peerName }
    }

    var discoveredPeerNames: [String] {
        return p2pService.discoveredPeers.map { $0.name }
    }
}
