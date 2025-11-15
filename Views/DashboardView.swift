import SwiftUI
import Charts

struct DashboardView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @EnvironmentObject var walletManager: WalletManager
    @State private var selectedTimeRange: TimeRange = .hour

    var body: some View {
        ScrollView {
            VStack(spacing: NewtonSpacing.lg) {
                // Header with live status
                DashboardHeader(miningEngine: miningEngine)

                // Primary stats grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: NewtonSpacing.md) {
                    StatCard(
                        title: "TOTAL BALANCE",
                        value: String(format: "%.8f", walletManager.balance),
                        subtitle: "≈ $\(String(format: "%.2f", walletManager.balance * 0.0))",
                        icon: "dollarsign.circle.fill",
                        color: NewtonColors.primary,
                        trend: walletManager.recentEarnings > 0 ? walletManager.recentEarnings / walletManager.balance * 100 : nil
                    )

                    StatCard(
                        title: "HASH RATE",
                        value: formatHashRateValue(miningEngine.currentHashRate),
                        subtitle: formatHashRateUnit(miningEngine.currentHashRate),
                        icon: "bolt.fill",
                        color: NewtonColors.accent,
                        trend: miningEngine.isMining ? 15.3 : nil
                    )

                    StatCard(
                        title: "BLOCKS MINED",
                        value: "\(miningEngine.blocksMined)",
                        subtitle: miningEngine.lastBlockTime > 0 ? "\(Int(miningEngine.lastBlockTime))s last" : "No blocks",
                        icon: "cube.fill",
                        color: NewtonColors.secondary,
                        trend: miningEngine.blocksMined > 0 ? 8.2 : nil
                    )

                    StatCard(
                        title: "NETWORK DIFF",
                        value: formatDifficulty(miningEngine.difficulty),
                        subtitle: "Current target",
                        icon: "chart.line.uptrend.xyaxis",
                        color: NewtonColors.warning,
                        trend: -2.1
                    )
                }

                // Technical metrics
                VStack(alignment: .leading, spacing: NewtonSpacing.lg) {
                    SectionHeader(
                        title: "Mining Performance",
                        icon: "cpu.fill",
                        color: NewtonColors.primary
                    )

                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: NewtonSpacing.sm) {
                        TechnicalDataRow(
                            label: "Current Attempts",
                            value: String(format: "%llu", miningEngine.currentAttempts),
                            icon: "number",
                            color: NewtonColors.hashColor
                        )

                        TechnicalDataRow(
                            label: "Progress",
                            value: String(format: "%.2f%%", miningEngine.estimatedProgress * 100),
                            icon: "chart.bar.fill",
                            color: NewtonColors.blockColor
                        )

                        TechnicalDataRow(
                            label: "Avg Block Time",
                            value: String(format: "%.1fs", miningEngine.avgBlockTime),
                            icon: "clock.fill",
                            color: NewtonColors.txColor
                        )

                        TechnicalDataRow(
                            label: "CPU Threads",
                            value: "\(miningEngine.cpuThreads)",
                            icon: "cpu",
                            color: NewtonColors.networkColor
                        )

                        TechnicalDataRow(
                            label: "Uptime",
                            value: formatUptime(miningEngine.uptime),
                            icon: "timer",
                            color: NewtonColors.accent
                        )

                        TechnicalDataRow(
                            label: "Mempool Size",
                            value: "\(miningEngine.mempool.transactionCount) tx",
                            icon: "tray.full.fill",
                            color: NewtonColors.secondary
                        )
                    }
                }
                .padding(NewtonSpacing.lg)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))

                // Hash rate chart
                VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                    HStack {
                        SectionHeader(
                            title: "Hash Rate Analytics",
                            icon: "waveform.path.ecg",
                            color: NewtonColors.accent
                        )

                        Spacer()

                        Picker("", selection: $selectedTimeRange) {
                            Text("1H").tag(TimeRange.hour)
                            Text("24H").tag(TimeRange.day)
                            Text("7D").tag(TimeRange.week)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 180)
                    }

                    if !miningEngine.hashRateHistory.isEmpty {
                        Chart(miningEngine.hashRateHistory) { point in
                            LineMark(
                                x: .value("Time", point.timestamp),
                                y: .value("Hash Rate", point.hashRate)
                            )
                            .foregroundStyle(NewtonColors.primaryGradient)
                            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            .interpolationMethod(.catmullRom)

                            AreaMark(
                                x: .value("Time", point.timestamp),
                                y: .value("Hash Rate", point.hashRate)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [NewtonColors.primary.opacity(0.3), NewtonColors.primary.opacity(0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .interpolationMethod(.catmullRom)
                        }
                        .frame(height: 280)
                        .chartYAxis {
                            AxisMarks(position: .leading) { value in
                                AxisValueLabel {
                                    if let rate = value.as(Double.self) {
                                        Text(formatHashRateShort(rate))
                                            .font(NewtonTypography.mono(NewtonTypography.caption1))
                                    }
                                }
                                AxisGridLine()
                            }
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                AxisValueLabel {
                                    if let date = value.as(Date.self) {
                                        Text(date, format: .dateTime.hour().minute())
                                            .font(NewtonTypography.mono(NewtonTypography.caption1))
                                    }
                                }
                            }
                        }

                        // Chart stats
                        HStack(spacing: NewtonSpacing.xl) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("PEAK")
                                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                Text(formatHashRate(miningEngine.hashRateHistory.map { $0.hashRate }.max() ?? 0))
                                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                    .foregroundStyle(NewtonColors.accent)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("AVERAGE")
                                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                Text(formatHashRate(miningEngine.hashRateHistory.map { $0.hashRate }.reduce(0, +) / Double(max(1, miningEngine.hashRateHistory.count))))
                                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                    .foregroundStyle(NewtonColors.primary)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("CURRENT")
                                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                Text(formatHashRate(miningEngine.currentHashRate))
                                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                    .foregroundStyle(NewtonColors.secondary)
                            }
                        }
                        .padding(.top, NewtonSpacing.md)
                    } else {
                        NewtonEmptyState(
                            icon: "chart.xyaxis.line",
                            title: "No Mining Data",
                            message: "Start mining to see real-time hash rate analytics"
                        )
                        .frame(height: 200)
                    }
                }
                .padding(NewtonSpacing.lg)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))

                // Blockchain stats
                HStack(spacing: NewtonSpacing.md) {
                    // Left column - Recent blocks
                    VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                        SectionHeader(
                            title: "Recent Blocks",
                            icon: "cube.transparent",
                            color: NewtonColors.blockColor
                        )

                        if miningEngine.recentBlocks.isEmpty {
                            NewtonEmptyState(
                                icon: "cube.transparent",
                                title: "No Blocks Mined",
                                message: "Start mining to see your blocks appear here"
                            )
                        } else {
                            ForEach(miningEngine.recentBlocks.prefix(5)) { block in
                                RecentBlockRow(block: block)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NewtonSpacing.lg)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))

                    // Right column - System info
                    VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                        SectionHeader(
                            title: "System Status",
                            icon: "info.circle.fill",
                            color: NewtonColors.networkColor
                        )

                        VStack(spacing: NewtonSpacing.sm) {
                            SystemMetricRow(
                                label: "Processor",
                                value: "\(ProcessInfo.processInfo.processorCount)-Core Apple Silicon",
                                icon: "cpu",
                                color: NewtonColors.primary
                            )

                            SystemMetricRow(
                                label: "Memory",
                                value: "\(ProcessInfo.processInfo.physicalMemory / 1_000_000_000) GB RAM",
                                icon: "memorychip",
                                color: NewtonColors.accent
                            )

                            SystemMetricRow(
                                label: "Network",
                                value: miningEngine.isNetworkEnabled ? "Online • \(miningEngine.peerCount) peers" : "Offline",
                                icon: "network",
                                color: miningEngine.isNetworkEnabled ? NewtonColors.accent : .gray
                            )

                            SystemMetricRow(
                                label: "Chain Height",
                                value: "#\(miningEngine.currentBlockIndex - 1)",
                                icon: "arrow.up.right",
                                color: NewtonColors.secondary
                            )

                            SystemMetricRow(
                                label: "Total Supply",
                                value: String(format: "%.2f NEWT", miningEngine.totalSupply),
                                icon: "dollarsign.circle",
                                color: NewtonColors.warning
                            )

                            SystemMetricRow(
                                label: "Block Reward",
                                value: String(format: "%.2f NEWT", miningEngine.currentReward),
                                icon: "gift",
                                color: NewtonColors.primary
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NewtonSpacing.lg)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
                }
            }
            .padding(NewtonSpacing.lg)
        }
        .background(NewtonColors.background)
    }

    private func formatHashRateValue(_ rate: Double) -> String {
        if rate < 1_000 {
            return String(format: "%.0f", rate)
        } else if rate < 1_000_000 {
            return String(format: "%.1f", rate / 1_000)
        } else if rate < 1_000_000_000 {
            return String(format: "%.1f", rate / 1_000_000)
        } else {
            return String(format: "%.1f", rate / 1_000_000_000)
        }
    }

    private func formatHashRateUnit(_ rate: Double) -> String {
        if rate < 1_000 { return "H/s" }
        else if rate < 1_000_000 { return "KH/s" }
        else if rate < 1_000_000_000 { return "MH/s" }
        else { return "GH/s" }
    }

    private func formatHashRate(_ rate: Double) -> String {
        "\(formatHashRateValue(rate)) \(formatHashRateUnit(rate))"
    }

    private func formatHashRateShort(_ rate: Double) -> String {
        if rate < 1_000 {
            return "\(Int(rate))H"
        } else if rate < 1_000_000 {
            return String(format: "%.0fK", rate / 1_000)
        } else {
            return String(format: "%.0fM", rate / 1_000_000)
        }
    }

    private func formatDifficulty(_ diff: UInt32) -> String {
        let d = Double(diff)
        if d < 1_000 { return "\(Int(d))" }
        else if d < 1_000_000 { return String(format: "%.1fK", d / 1_000) }
        else { return String(format: "%.1fM", d / 1_000_000) }
    }

    private func formatUptime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        else if minutes > 0 { return "\(minutes)m" }
        else { return "\(Int(seconds))s" }
    }
}

// MARK: - Dashboard Header

struct DashboardHeader: View {
    let miningEngine: MiningEngine

    var body: some View {
        HStack(alignment: .top) {
            // Newton Logo
            Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .padding(.trailing, NewtonSpacing.md)

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text("NEWTON DASHBOARD")
                    .font(NewtonTypography.display(NewtonTypography.largeTitle, weight: .black))
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .tracking(1)

                Text("Apple Silicon Mining Platform")
                    .font(NewtonTypography.custom(NewtonTypography.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
                    .tracking(0.5)
            }

            Spacer()

            // Live status indicator
            HStack(spacing: NewtonSpacing.md) {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(miningEngine.isMining ? "MINING ACTIVE" : "IDLE")
                        .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(miningEngine.isMining ? NewtonColors.accent : .secondary)
                        .tracking(1)

                    if miningEngine.isMining {
                        Text("\(formatHashRate(miningEngine.currentHashRate))")
                            .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                ZStack {
                    Circle()
                        .fill(miningEngine.isMining ? NewtonColors.accent : .gray)
                        .frame(width: 16, height: 16)

                    if miningEngine.isMining {
                        Circle()
                            .fill(NewtonColors.accent)
                            .frame(width: 16, height: 16)
                            .opacity(0.5)
                            .scaleEffect(1.5)
                            .animation(
                                .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
                                value: miningEngine.isMining
                            )
                    }
                }
            }
            .padding(.horizontal, NewtonSpacing.lg)
            .padding(.vertical, NewtonSpacing.md)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
            .overlay(
                RoundedRectangle(cornerRadius: NewtonRadius.md)
                    .stroke(miningEngine.isMining ? NewtonColors.accent.opacity(0.3) : Color.clear, lineWidth: 1)
            )
        }
        .padding(.bottom, NewtonSpacing.sm)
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

// MARK: - Recent Block Row

struct RecentBlockRow: View {
    let block: MinedBlockInfo

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            Image(systemName: "cube.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(NewtonColors.blockColor.gradient)
                .frame(width: 40, height: 40)
                .background(NewtonColors.blockColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text("Block #\(block.index)")
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                    .foregroundStyle(NewtonColors.blockColor)

                Text("\(block.transactions) tx")
                    .font(NewtonTypography.mono(NewtonTypography.caption1))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("+\(String(format: "%.2f", block.reward))")
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                    .foregroundStyle(NewtonColors.accent)

                Text(block.relativeTime)
                    .font(NewtonTypography.mono(NewtonTypography.caption1))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(NewtonSpacing.md)
        .background(NewtonColors.surface.opacity(0.5), in: RoundedRectangle(cornerRadius: NewtonRadius.md))
    }
}

// MARK: - System Metric Row

struct SystemMetricRow: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: NewtonSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Text(value)
                    .font(NewtonTypography.mono(NewtonTypography.callout, weight: .semibold))
                    .foregroundStyle(color)
            }

            Spacer()
        }
        .padding(NewtonSpacing.sm)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
    }
}

// MARK: - Time Range

enum TimeRange {
    case hour
    case day
    case week
}
