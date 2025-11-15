import Foundation

/// Automatic peer discovery service
/// Nodes announce themselves and discover other nodes instantly
/// Like BitTorrent trackers - centralized discovery, decentralized blockchain
public class PeerDiscovery {

    // MARK: - Configuration

    /// Discovery server URL (deploy to Railway or any cheap VPS)
    private let discoveryURL: String

    /// This node's unique ID
    private let nodeID: String

    /// Port this node is listening on
    private let port: UInt16

    /// Current blockchain height
    private var blockHeight: UInt64 = 0

    /// Announce timer
    private var announceTimer: Timer?

    /// Callback when peers discovered
    public var onPeersDiscovered: (([DiscoveredPeer]) -> Void)?

    // MARK: - Initialization

    public init(discoveryURL: String, nodeID: String? = nil, port: UInt16 = 8333) {
        self.discoveryURL = discoveryURL
        self.nodeID = nodeID ?? UUID().uuidString
        self.port = port

        print("🔍 Peer discovery initialized")
        print("   Discovery server: \(discoveryURL)")
        print("   Node ID: \(self.nodeID)")
    }

    // MARK: - Auto-Discovery

    /// Start automatic peer discovery
    /// Announces to discovery server every 2 minutes
    public func startAutoDiscovery() {
        // Announce immediately
        announce()

        // Then announce every 2 minutes to stay in active list
        announceTimer = Timer.scheduledTimer(withTimeInterval: 120, repeats: true) { [weak self] _ in
            self?.announce()
        }

        print("🔄 Auto-discovery started (announces every 2 min)")
    }

    public func stopAutoDiscovery() {
        announceTimer?.invalidate()
        announceTimer = nil
        print("⏸️  Auto-discovery stopped")
    }

    // MARK: - Announce

    /// Announce this node to discovery server
    public func announce() {
        Task {
            do {
                let peers = try await announceToServer()
                print("✅ Announced to discovery server")
                print("   Discovered \(peers.count) active peers")

                // Notify callback
                await MainActor.run {
                    onPeersDiscovered?(peers)
                }
            } catch {
                print("❌ Failed to announce: \(error.localizedDescription)")
            }
        }
    }

    private func announceToServer() async throws -> [DiscoveredPeer] {
        guard let url = URL(string: "\(discoveryURL)/announce") else {
            throw DiscoveryError.invalidURL
        }

        // Prepare announce data
        let announceData: [String: Any] = [
            "peer_id": nodeID,
            "port": port,
            "version": 1,
            "block_height": blockHeight
        ]

        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: announceData)
        request.timeoutInterval = 10

        // Send request
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw DiscoveryError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw DiscoveryError.serverError(httpResponse.statusCode)
        }

        // Parse response
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let peersArray = json?["peers"] as? [[String: Any]] else {
            throw DiscoveryError.invalidResponse
        }

        // Parse peers
        var peers: [DiscoveredPeer] = []
        for peerData in peersArray {
            if let ip = peerData["ip"] as? String,
               let port = peerData["port"] as? Int {
                peers.append(DiscoveredPeer(
                    ip: ip,
                    port: UInt16(port),
                    version: peerData["version"] as? Int ?? 1,
                    blockHeight: peerData["block_height"] as? Int ?? 0
                ))
            }
        }

        return peers
    }

    // MARK: - Get Peers

    /// Manually fetch peer list (without announcing)
    public func getPeers() async throws -> [DiscoveredPeer] {
        guard let url = URL(string: "\(discoveryURL)/peers") else {
            throw DiscoveryError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw DiscoveryError.invalidResponse
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let peersArray = json?["peers"] as? [[String: Any]] else {
            throw DiscoveryError.invalidResponse
        }

        var peers: [DiscoveredPeer] = []
        for peerData in peersArray {
            if let ip = peerData["ip"] as? String,
               let port = peerData["port"] as? Int {
                peers.append(DiscoveredPeer(
                    ip: ip,
                    port: UInt16(port),
                    version: peerData["version"] as? Int ?? 1,
                    blockHeight: peerData["block_height"] as? Int ?? 0
                ))
            }
        }

        return peers
    }

    // MARK: - Update State

    /// Update this node's block height
    public func updateBlockHeight(_ height: UInt64) {
        self.blockHeight = height
    }
}

// MARK: - Supporting Types

public struct DiscoveredPeer {
    public let ip: String
    public let port: UInt16
    public let version: Int
    public let blockHeight: Int

    public var address: String {
        "\(ip):\(port)"
    }
}

enum DiscoveryError: LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid discovery server URL"
        case .invalidResponse:
            return "Invalid response from discovery server"
        case .serverError(let code):
            return "Discovery server error: \(code)"
        }
    }
}
