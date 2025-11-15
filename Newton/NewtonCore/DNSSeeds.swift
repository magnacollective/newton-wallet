import Foundation
import Network

/// DNS Seed Manager for peer discovery
public class DNSSeedManager {
    /// List of DNS seed domains (mainnet)
    private static let seedDomains = [
        "seed.newtoncoin.io",
        "seed1.newtoncoin.io",
        "seed2.newtoncoin.io",
        "seed3.newtoncoin.io"
    ]

    /// Fallback hardcoded seed nodes (IP:Port)
    public static let fallbackSeeds = [
        "seed.newtoncoin.io:8333",
        "45.79.143.25:8333",
        "104.200.29.15:8333",
        "192.81.221.45:8333"
    ]

    /// Testnet DNS seeds
    private static let testnetSeedDomains = [
        "testnet-seed.newtoncoin.io"
    ]

    /// Testnet fallback seeds
    public static let testnetFallbackSeeds = [
        "testnet-seed.newtoncoin.io:18333",
        "127.0.0.1:18333"
    ]

    private let isTestnet: Bool

    public init(isTestnet: Bool = false) {
        self.isTestnet = isTestnet
    }

    /// Discover peers using DNS seeds
    public func discoverPeers(limit: Int = 10, completion: @escaping ([DNSSeedPeer]) -> Void) {
        let seeds = isTestnet ? Self.testnetSeedDomains : Self.seedDomains

        var allPeers: [DNSSeedPeer] = []
        let dispatchGroup = DispatchGroup()

        for seed in seeds {
            dispatchGroup.enter()

            // Query DNS seed for peer addresses
            queryDNSSeed(domain: seed) { peers in
                allPeers.append(contentsOf: peers)
                dispatchGroup.leave()
            }
        }

        dispatchGroup.notify(queue: .main) {
            // Remove duplicates and limit
            let uniquePeers = Array(Set(allPeers)).prefix(limit)
            completion(Array(uniquePeers))
        }

        // Timeout after 5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            if allPeers.isEmpty {
                print("⚠️  DNS seed discovery timed out, using fallback seeds")
                completion(self.getFallbackPeers(limit: limit))
            }
        }
    }

    /// Query a DNS seed domain for peer IP addresses
    private func queryDNSSeed(domain: String, completion: @escaping ([DNSSeedPeer]) -> Void) {
        // Perform DNS A record lookup
        let host = NWEndpoint.Host(domain)
        let port = NWEndpoint.Port(rawValue: isTestnet ? 18333 : 8333)!

        // Create a dummy connection to resolve DNS
        let connection = NWConnection(host: host, port: port, using: .tcp)

        connection.stateUpdateHandler = { state in
            switch state {
            case .ready:
                if let endpoint = connection.currentPath?.remoteEndpoint {
                    if case .hostPort(let host, let port) = endpoint {
                        let peer = DNSSeedPeer(host: "\(host)", port: UInt16(port.rawValue))
                        completion([peer])
                    }
                }
                connection.cancel()

            case .failed, .cancelled:
                completion([])
                connection.cancel()

            default:
                break
            }
        }

        connection.start(queue: .main)

        // Timeout after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            connection.cancel()
        }
    }

    /// Get fallback seed nodes
    public func getFallbackPeers(limit: Int = 10) -> [DNSSeedPeer] {
        let seeds = isTestnet ? Self.testnetFallbackSeeds : Self.fallbackSeeds

        return seeds.prefix(limit).compactMap { seed in
            let components = seed.split(separator: ":")
            guard components.count == 2,
                  let port = UInt16(components[1]) else {
                return nil
            }

            return DNSSeedPeer(host: String(components[0]), port: port)
        }
    }

    /// Check if DNS seeds are reachable
    public func testDNSSeeds(completion: @escaping ([String: Bool]) -> Void) {
        let seeds = isTestnet ? Self.testnetSeedDomains : Self.seedDomains
        var results: [String: Bool] = [:]
        let dispatchGroup = DispatchGroup()

        for seed in seeds {
            dispatchGroup.enter()

            queryDNSSeed(domain: seed) { peers in
                results[seed] = !peers.isEmpty
                dispatchGroup.leave()
            }
        }

        dispatchGroup.notify(queue: .main) {
            completion(results)
        }
    }
}

/// DNS Seed Peer information
public struct DNSSeedPeer: Hashable, Codable {
    public let host: String
    public let port: UInt16

    public init(host: String, port: UInt16) {
        self.host = host
        self.port = port
    }

    public var address: String {
        return "\(host):\(port)"
    }
}
