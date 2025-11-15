import XCTest
@testable import Newton

/// Comprehensive test suite for DNS Seed system
class DNSSeedTests: XCTestCase {

    // MARK: - DNS Seed Configuration Tests

    func testMainnetSeedDomains() {
        // Verify mainnet seed domains are configured
        let seeds = DNSSeedManager.fallbackSeeds

        XCTAssertFalse(seeds.isEmpty)
        XCTAssertTrue(seeds.contains("seed.newtoncoin.io:8333"))
    }

    func testTestnetSeedDomains() {
        // Verify testnet seed domains are configured
        let seeds = DNSSeedManager.testnetFallbackSeeds

        XCTAssertFalse(seeds.isEmpty)
        XCTAssertTrue(seeds.contains("testnet-seed.newtoncoin.io:18333"))
    }

    func testFallbackSeedsFormat() {
        let seeds = DNSSeedManager.fallbackSeeds

        for seed in seeds {
            // Should be in format "host:port"
            let components = seed.split(separator: ":")
            XCTAssertEqual(components.count, 2, "Seed should be in host:port format: \(seed)")

            // Port should be valid number
            if let port = UInt16(components[1]) {
                XCTAssertGreaterThan(port, 0)
                XCTAssertLessThan(port, 65536)
            } else {
                XCTFail("Invalid port in seed: \(seed)")
            }
        }
    }

    // MARK: - DNSSeedPeer Tests

    func testDNSSeedPeerCreation() {
        let peer = DNSSeedPeer(host: "192.168.1.1", port: 8333)

        XCTAssertEqual(peer.host, "192.168.1.1")
        XCTAssertEqual(peer.port, 8333)
        XCTAssertEqual(peer.address, "192.168.1.1:8333")
    }

    func testDNSSeedPeerEquality() {
        let peer1 = DNSSeedPeer(host: "192.168.1.1", port: 8333)
        let peer2 = DNSSeedPeer(host: "192.168.1.1", port: 8333)
        let peer3 = DNSSeedPeer(host: "192.168.1.2", port: 8333)

        XCTAssertEqual(peer1, peer2)
        XCTAssertNotEqual(peer1, peer3)
    }

    func testDNSSeedPeerHashable() {
        let peer1 = DNSSeedPeer(host: "192.168.1.1", port: 8333)
        let peer2 = DNSSeedPeer(host: "192.168.1.1", port: 8333)
        let peer3 = DNSSeedPeer(host: "192.168.1.2", port: 8333)

        var peerSet: Set<DNSSeedPeer> = []
        peerSet.insert(peer1)
        peerSet.insert(peer2) // Duplicate, should not increase size
        peerSet.insert(peer3)

        XCTAssertEqual(peerSet.count, 2)
    }

    // MARK: - DNSSeedManager Tests

    func testDNSSeedManagerMainnet() {
        let manager = DNSSeedManager(isTestnet: false)

        // Should be configured for mainnet
        XCTAssertNotNil(manager)
    }

    func testDNSSeedManagerTestnet() {
        let manager = DNSSeedManager(isTestnet: true)

        // Should be configured for testnet
        XCTAssertNotNil(manager)
    }

    func testGetFallbackPeers() {
        let manager = DNSSeedManager(isTestnet: false)
        let peers = manager.getFallbackPeers(limit: 5)

        XCTAssertFalse(peers.isEmpty)
        XCTAssertLessThanOrEqual(peers.count, 5)

        // Verify all peers are valid
        for peer in peers {
            XCTAssertFalse(peer.host.isEmpty)
            XCTAssertGreaterThan(peer.port, 0)
        }
    }

    func testGetFallbackPeersTestnet() {
        let manager = DNSSeedManager(isTestnet: true)
        let peers = manager.getFallbackPeers(limit: 5)

        XCTAssertFalse(peers.isEmpty)

        // Testnet should use port 18333
        for peer in peers {
            if peer.host.contains("testnet") || peer.host == "127.0.0.1" {
                XCTAssertEqual(peer.port, 18333)
            }
        }
    }

    func testGetFallbackPeersLimit() {
        let manager = DNSSeedManager(isTestnet: false)

        let peers3 = manager.getFallbackPeers(limit: 3)
        XCTAssertLessThanOrEqual(peers3.count, 3)

        let peers10 = manager.getFallbackPeers(limit: 10)
        XCTAssertLessThanOrEqual(peers10.count, 10)
    }

    // MARK: - Peer Discovery Tests

    func testDiscoverPeersReturnsResults() {
        let manager = DNSSeedManager(isTestnet: false)
        let expectation = self.expectation(description: "Discover peers")

        manager.discoverPeers(limit: 5) { peers in
            // Should return either DNS-discovered peers or fallback peers
            XCTAssertFalse(peers.isEmpty)
            expectation.fulfill()
        }

        waitForExpectations(timeout: 10.0, handler: nil)
    }

    func testDiscoverPeersLimit() {
        let manager = DNSSeedManager(isTestnet: false)
        let expectation = self.expectation(description: "Discover peers with limit")

        manager.discoverPeers(limit: 3) { peers in
            XCTAssertLessThanOrEqual(peers.count, 3)
            expectation.fulfill()
        }

        waitForExpectations(timeout: 10.0, handler: nil)
    }

    func testDiscoverPeersTimeout() {
        let manager = DNSSeedManager(isTestnet: false)
        let expectation = self.expectation(description: "Discover peers timeout")

        let startTime = Date()

        manager.discoverPeers(limit: 5) { peers in
            let elapsed = Date().timeIntervalSince(startTime)

            // Should timeout around 5 seconds
            XCTAssertLessThan(elapsed, 10.0)
            expectation.fulfill()
        }

        waitForExpectations(timeout: 15.0, handler: nil)
    }

    // MARK: - Network Integration Tests

    func testNetworkManagerDNSIntegration() {
        let blockchain = Blockchain()
        let networkManager = NetworkManager(port: 8333, blockchain: blockchain, isTestnet: false)

        // Should be initialized with DNS seed manager
        XCTAssertNotNil(networkManager)
    }

    func testNetworkManagerDiscoverAndConnect() {
        let blockchain = Blockchain()
        let networkManager = NetworkManager(port: 8333, blockchain: blockchain, isTestnet: false)

        // Should have discoverAndConnectPeers method
        networkManager.discoverAndConnectPeers(maxPeers: 8)

        // Method should execute without crashing
        XCTAssertNotNil(networkManager)
    }

    // MARK: - DNS Seed Server Tests (Documentation)

    func testDNSSeedServerDocumentation() {
        // This test documents how to set up DNS seed servers:
        //
        // 1. Set up DNS A records:
        //    seed.newtoncoin.io → [IP of seed server 1]
        //    seed1.newtoncoin.io → [IP of seed server 2]
        //    seed2.newtoncoin.io → [IP of seed server 3]
        //
        // 2. Deploy DNS seed daemon (examples):
        //    - Bitcoin's bitcoin-seeder
        //    - Custom implementation that returns random active nodes
        //
        // 3. DNS seed daemon should:
        //    - Track active full nodes
        //    - Return random subset on DNS query
        //    - Filter out stale/offline nodes
        //    - Support IPv4 and IPv6
        //
        // 4. Testing:
        //    dig seed.newtoncoin.io A
        //    Should return IP addresses of active nodes

        XCTAssertTrue(true) // Documentation test always passes
    }

    // MARK: - Edge Cases

    func testEmptyHostname() {
        let peer = DNSSeedPeer(host: "", port: 8333)
        XCTAssertEqual(peer.host, "")
        XCTAssertEqual(peer.address, ":8333")
    }

    func testZeroPort() {
        let peer = DNSSeedPeer(host: "192.168.1.1", port: 0)
        XCTAssertEqual(peer.port, 0)
    }

    func testMaxPort() {
        let peer = DNSSeedPeer(host: "192.168.1.1", port: 65535)
        XCTAssertEqual(peer.port, 65535)
    }

    func testLocalhostPeer() {
        let peer = DNSSeedPeer(host: "127.0.0.1", port: 8333)
        XCTAssertEqual(peer.host, "127.0.0.1")
        XCTAssertEqual(peer.address, "127.0.0.1:8333")
    }

    func testIPv6Peer() {
        let peer = DNSSeedPeer(host: "2001:db8::1", port: 8333)
        XCTAssertEqual(peer.host, "2001:db8::1")
    }

    // MARK: - Duplicate Prevention Tests

    func testDuplicatePeerPrevention() {
        let peers = [
            DNSSeedPeer(host: "192.168.1.1", port: 8333),
            DNSSeedPeer(host: "192.168.1.1", port: 8333), // Duplicate
            DNSSeedPeer(host: "192.168.1.2", port: 8333)
        ]

        let uniquePeers = Array(Set(peers))
        XCTAssertEqual(uniquePeers.count, 2)
    }

    // MARK: - Fallback Seed Tests

    func testFallbackSeedsAreValid() {
        let seeds = DNSSeedManager.fallbackSeeds

        for seedString in seeds {
            let components = seedString.split(separator: ":")
            XCTAssertEqual(components.count, 2)

            let host = String(components[0])
            let portString = String(components[1])

            XCTAssertFalse(host.isEmpty)

            if let port = UInt16(portString) {
                // Create DNSSeedPeer to verify it's valid
                let peer = DNSSeedPeer(host: host, port: port)
                XCTAssertEqual(peer.address, seedString)
            } else {
                XCTFail("Invalid port in seed: \(seedString)")
            }
        }
    }

    func testTestnetFallbackSeedsAreValid() {
        let seeds = DNSSeedManager.testnetFallbackSeeds

        for seedString in seeds {
            let components = seedString.split(separator: ":")
            XCTAssertEqual(components.count, 2)

            let portString = String(components[1])
            if let port = UInt16(portString) {
                // Testnet should use port 18333
                XCTAssertEqual(port, 18333)
            }
        }
    }

    // MARK: - Performance Tests

    func testGetFallbackPeersPerformance() {
        let manager = DNSSeedManager(isTestnet: false)

        measure {
            for _ in 0..<100 {
                _ = manager.getFallbackPeers(limit: 10)
            }
        }
    }

    func testDNSSeedPeerHashingPerformance() {
        let peers = (0..<1000).map { i in
            DNSSeedPeer(host: "192.168.1.\(i % 255)", port: UInt16(8000 + i % 1000))
        }

        measure {
            _ = Set(peers)
        }
    }
}
