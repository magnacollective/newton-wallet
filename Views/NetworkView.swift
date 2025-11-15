import SwiftUI

struct NetworkView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var listenPort: String = "8333"
    @State private var connectAddress: String = ""
    @State private var connectPort: String = "8333"
    @State private var isListening = false
    @State private var peers: [NetworkPeerInfo] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "network")
                            .font(.title)
                            .foregroundStyle(.blue)
                        Text("P2P Network")
                            .font(.largeTitle.bold())
                    }
                    Text("Connect to other Newton nodes")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()

                // Network Status
                GroupBox {
                    VStack(spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Network Status")
                                    .font(.headline)
                                Text(isListening ? "Listening for connections" : "Not listening")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Circle()
                                .fill(isListening ? .green : .gray)
                                .frame(width: 12, height: 12)
                        }

                        Divider()

                        HStack(spacing: 30) {
                            VStack {
                                Text("\(peers.count)")
                                    .font(.title.bold())
                                Text("Peers")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            VStack {
                                Text(formatBytes(peers.reduce(0) { $0 + $1.bytesReceived }))
                                    .font(.title.bold())
                                Text("Received")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            VStack {
                                Text(formatBytes(peers.reduce(0) { $0 + $1.bytesSent }))
                                    .font(.title.bold())
                                Text("Sent")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                }
                .padding(.horizontal)

                // Listening
                GroupBox {
                    VStack(spacing: 12) {
                        HStack {
                            Text("Start Listening")
                                .font(.headline)
                            Spacer()
                            Toggle("", isOn: $isListening)
                                .labelsHidden()
                        }

                        if isListening {
                            HStack {
                                Text("Port:")
                                    .foregroundStyle(.secondary)
                                TextField("Port", text: $listenPort)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 100)
                                    .disabled(true)
                            }
                        }
                    }
                    .padding()
                }
                .padding(.horizontal)

                // Connect to Peer
                GroupBox {
                    VStack(spacing: 12) {
                        Text("Connect to Peer")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack {
                            TextField("IP Address or hostname", text: $connectAddress)
                                .textFieldStyle(.roundedBorder)

                            TextField("Port", text: $connectPort)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 80)

                            Button("Connect") {
                                connectToPeer()
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(connectAddress.isEmpty)
                        }

                        // Quick connect buttons
                        HStack(spacing: 8) {
                            Text("Quick:")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Button("localhost") {
                                connectAddress = "127.0.0.1"
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding()
                }
                .padding(.horizontal)

                // Connected Peers
                GroupBox {
                    VStack(spacing: 12) {
                        Text("Connected Peers (\(peers.count))")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if peers.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "network.slash")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                                Text("No peers connected")
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(peers) { peer in
                                    PeerRow(peer: peer, onDisconnect: {
                                        disconnectPeer(peer)
                                    })
                                }
                            }
                        }
                    }
                    .padding()
                }
                .padding(.horizontal)

                // Blockchain Sync Status
                GroupBox {
                    VStack(spacing: 12) {
                        Text("Blockchain Sync")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack {
                            Text("Local Height:")
                            Spacer()
                            Text("\(miningEngine.currentBlockIndex)")
                                .foregroundStyle(.secondary)
                        }

                        HStack {
                            Text("Network Height:")
                            Spacer()
                            Text("\(networkHeight)")
                                .foregroundStyle(.secondary)
                        }

                        if syncProgress < 1.0 {
                            VStack(spacing: 4) {
                                ProgressView(value: syncProgress)
                                Text("Syncing... \(Int(syncProgress * 100))%")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding()
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
        }
    }

    // MARK: - Computed Properties

    private var networkHeight: UInt64 {
        peers.map { $0.bestHeight }.max() ?? miningEngine.currentBlockIndex
    }

    private var syncProgress: Double {
        guard networkHeight > 0 else { return 1.0 }
        return Double(miningEngine.currentBlockIndex) / Double(networkHeight)
    }

    // MARK: - Actions

    private func connectToPeer() {
        guard !connectAddress.isEmpty else { return }

        // TODO: Implement real P2P connection
        // This would call: NetworkManager.shared.connect(to: connectAddress, port: Int(connectPort) ?? 8333)

        let newPeer = NetworkPeerInfo(
            address: connectAddress,
            port: Int(connectPort) ?? 8333,
            bestHeight: miningEngine.currentBlockIndex,
            bytesReceived: 0,
            bytesSent: 0,
            connectedSince: Date()
        )
        peers.append(newPeer)

        // Clear fields
        connectAddress = ""
    }

    private func disconnectPeer(_ peer: NetworkPeerInfo) {
        peers.removeAll { $0.id == peer.id }
        // TODO: Call NetworkManager.shared.disconnect(peer.id)
    }

    private func formatBytes(_ bytes: Int) -> String {
        let kb = Double(bytes) / 1024
        let mb = kb / 1024
        let gb = mb / 1024

        if gb >= 1 {
            return String(format: "%.1f GB", gb)
        } else if mb >= 1 {
            return String(format: "%.1f MB", mb)
        } else if kb >= 1 {
            return String(format: "%.1f KB", kb)
        } else {
            return "\(bytes) B"
        }
    }
}

// MARK: - Peer Row

struct PeerRow: View {
    let peer: NetworkPeerInfo
    let onDisconnect: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                    Text("\(peer.address):\(peer.port)")
                        .font(.system(.body, design: .monospaced))
                }

                HStack(spacing: 12) {
                    Text("Height: \(peer.bestHeight)")
                    Text("⬇︎ \(formatBytes(peer.bytesReceived))")
                    Text("⬆︎ \(formatBytes(peer.bytesSent))")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Disconnect") {
                onDisconnect()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
    }

    private func formatBytes(_ bytes: Int) -> String {
        let kb = Double(bytes) / 1024
        if kb >= 1024 {
            return String(format: "%.1f MB", kb / 1024)
        } else if kb >= 1 {
            return String(format: "%.0f KB", kb)
        } else {
            return "\(bytes) B"
        }
    }
}

// MARK: - Supporting Types

struct NetworkPeerInfo: Identifiable {
    let id = UUID()
    let address: String
    let port: Int
    let bestHeight: UInt64
    var bytesReceived: Int
    var bytesSent: Int
    let connectedSince: Date
}

#Preview {
    NetworkView()
        .environmentObject(MiningEngine())
}
