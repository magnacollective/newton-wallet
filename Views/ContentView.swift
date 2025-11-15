import SwiftUI

struct ContentView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @EnvironmentObject var walletManager: WalletManager
    @State private var selectedTab: Tab = .dashboard

    enum Tab {
        case dashboard, wallet, blockchain, mining, poolHost, chat, console
    }

    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(selection: $selectedTab) {
                Section("Overview") {
                    Label("Dashboard", systemImage: "chart.line.uptrend.xyaxis")
                        .tag(Tab.dashboard)

                    Label("Wallet", systemImage: "bitcoinsign.circle.fill")
                        .tag(Tab.wallet)
                }

                Section("Blockchain") {
                    Label("Explorer", systemImage: "cube.transparent")
                        .tag(Tab.blockchain)

                    Label("Mining", systemImage: "gearshape.2.fill")
                        .tag(Tab.mining)

                    Label("Pool Host", systemImage: "server.rack")
                        .tag(Tab.poolHost)
                }

                Section("Community") {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
                        .tag(Tab.chat)
                }

                Section("Developer") {
                    Label("Console", systemImage: "terminal.fill")
                        .tag(Tab.console)
                }

                Section("Stats") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "cpu")
                                .foregroundStyle(.secondary)
                            Text("Hash Rate")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(formatHashRate(miningEngine.currentHashRate))
                            .font(.system(.title3, design: .rounded))
                            .bold()
                            .foregroundStyle(miningEngine.isMining ? .green : .secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "bitcoinsign.circle")
                                .foregroundStyle(.secondary)
                            Text("Balance")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("\(walletManager.balance, specifier: "%.1f") NEWT")
                            .font(.system(.title3, design: .rounded))
                            .bold()
                            .foregroundStyle(.orange)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 250)
            .listStyle(.sidebar)

        } detail: {
            // Main content
            switch selectedTab {
            case .dashboard:
                DashboardView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .wallet:
                WalletView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .blockchain:
                BlockExplorerView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .mining:
                MiningView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .poolHost:
                PoolHostView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .chat:
                ChatView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .console:
                ConsoleView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func formatHashRate(_ rate: Double) -> String {
        if rate < 1_000 {
            return String(format: "%.1f H/s", rate)
        } else if rate < 1_000_000 {
            return String(format: "%.1f KH/s", rate / 1_000)
        } else {
            return String(format: "%.1f MH/s", rate / 1_000_000)
        }
    }
}
