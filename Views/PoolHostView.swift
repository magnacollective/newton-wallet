import SwiftUI

struct PoolHostView: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Mining Pool Host")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                        Text("Host your own Newton mining pool")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()

                    // Server status
                    HStack(spacing: 12) {
                        Circle()
                            .fill(miningEngine.isHostingPool ? .green : .gray)
                            .frame(width: 12, height: 12)
                            .shadow(color: miningEngine.isHostingPool ? .green.opacity(0.5) : .clear, radius: 4)

                        Text(miningEngine.isHostingPool ? "Pool Running" : "Pool Offline")
                            .font(.system(.body, design: .rounded))
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }

                // Pool configuration
                VStack(alignment: .leading, spacing: 16) {
                    Text("Pool Configuration")
                        .font(.system(.title3, design: .rounded))
                        .fontWeight(.semibold)

                    HStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pool Port")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("8334", value: $miningEngine.poolServerPort, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .disabled(miningEngine.isHostingPool)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Pool Fee")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack {
                                TextField("2.0", value: $miningEngine.poolServerFee, format: .number)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 80)
                                    .disabled(miningEngine.isHostingPool)
                                Text("%")
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 8) {
                            if miningEngine.isHostingPool {
                                Button("Stop Pool") {
                                    miningEngine.stopPoolServer()
                                }
                                .buttonStyle(.bordered)
                                .tint(.red)
                            } else {
                                Button("Start Pool") {
                                    miningEngine.startPoolServer()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }

                    if miningEngine.isHostingPool {
                        Divider()

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Share this address with miners:")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack {
                                Text(miningEngine.getPoolAddress())
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .padding(8)
                                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))

                                Button {
                                    copyPoolAddress()
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }
                .padding(20)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                // Pool statistics
                if miningEngine.isHostingPool {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        PoolStatCard(
                            label: "Pool Hash Rate",
                            value: formatHashRate(miningEngine.totalPoolHashRate),
                            color: NewtonColors.primary
                        )

                        PoolStatCard(
                            label: "Active Miners",
                            value: "\(miningEngine.connectedMiners.count)",
                            color: NewtonColors.accent
                        )

                        PoolStatCard(
                            label: "Total Shares",
                            value: "\(miningEngine.totalPoolShares)",
                            color: NewtonColors.warning
                        )

                        PoolStatCard(
                            label: "Blocks Found",
                            value: "\(miningEngine.poolBlocksFound)",
                            color: NewtonColors.secondary
                        )
                    }

                    // Connected miners
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Connected Miners")
                            .font(.system(.title3, design: .rounded))
                            .fontWeight(.semibold)

                        if miningEngine.connectedMiners.isEmpty {
                            NewtonEmptyState(
                                icon: "person.3",
                                title: "No Miners Connected",
                                message: "Share your pool address with miners to get started"
                            )
                        } else {
                            ForEach(miningEngine.connectedMiners) { miner in
                                MinerRow(miner: miner)
                            }
                        }
                    }
                    .padding(20)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }

                // Info card
                VStack(alignment: .leading, spacing: 12) {
                    Label("About Pool Hosting", systemImage: "info.circle")
                        .font(.headline)

                    Text("Hosting a mining pool allows multiple miners to combine their computing power. As the pool operator, you coordinate work distribution and handle payouts. Miners connect to your pool address and receive work assignments.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Divider()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Pool operators typically charge 1-3% fee")
                        Text("• Higher fee = fewer miners, but more profit per block")
                        Text("• Lower fee = more miners, more blocks found")
                        Text("• Ensure port \(miningEngine.poolServerPort) is open in your firewall")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(20)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(24)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Actions

    private func copyPoolAddress() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(miningEngine.getPoolAddress(), forType: .string)
        print("📋 Pool address copied to clipboard")
    }

    private func formatHashRate(_ rate: Double) -> String {
        if rate < 1_000 {
            return String(format: "%.1f H/s", rate)
        } else if rate < 1_000_000 {
            return String(format: "%.1f KH/s", rate / 1_000)
        } else if rate < 1_000_000_000 {
            return String(format: "%.1f MH/s", rate / 1_000_000)
        } else {
            return String(format: "%.1f GH/s", rate / 1_000_000_000)
        }
    }
}

// MARK: - Miner Row

struct MinerRow: View {
    let miner: PoolMinerInfo

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "person.circle.fill")
                .font(.title)
                .foregroundStyle(.blue.gradient)
                .frame(width: 44, height: 44)
                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(miner.workerName)
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.semibold)

                Text("\(miner.address)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .font(.system(.caption, design: .monospaced))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(formatHashRate(miner.hashRate))
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.semibold)
                    .foregroundStyle(.blue)

                Text("\(miner.sharesAccepted)/\(miner.sharesSubmitted) shares")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .trailing, spacing: 4) {
                Text(miner.connectedSince, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                let acceptRate = Double(miner.sharesAccepted) / Double(miner.sharesSubmitted) * 100
                Text(String(format: "%.1f%% rate", acceptRate))
                    .font(.caption)
                    .foregroundStyle(acceptRate > 95 ? .green : .orange)
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }

    private func formatHashRate(_ rate: Double) -> String {
        if rate < 1_000 {
            return String(format: "%.0f H/s", rate)
        } else if rate < 1_000_000 {
            return String(format: "%.1f KH/s", rate / 1_000)
        } else {
            return String(format: "%.1f MH/s", rate / 1_000_000)
        }
    }
}
