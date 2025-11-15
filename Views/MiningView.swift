import SwiftUI
import Charts

struct MiningView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var showingSettings = false
    @State private var selectedMetric: MiningMetric = .hashrate

    var body: some View {
        ScrollView {
            VStack(spacing: NewtonSpacing.lg) {
                MiningHeader(miningEngine: miningEngine, showingSettings: $showingSettings)

                // Mining Address Indicator
                MiningAddressIndicator()

                miningStatsGrid

                if miningEngine.isMining {
                    currentBlockProgress
                }

                algorithmPerformance
                performanceChart
                hardwareOptimizationSection
            }
            .padding(NewtonSpacing.lg)
        }
        .background(NewtonColors.background)
        .sheet(isPresented: $showingSettings) {
            MiningSettingsSheet(isPresented: $showingSettings)
                .environmentObject(miningEngine)
        }
    }

    private var miningStatsGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: NewtonSpacing.md) {
            StatCard(
                title: "HASH RATE",
                value: formatHashRateValue(miningEngine.currentHashRate),
                subtitle: formatHashRateUnit(miningEngine.currentHashRate),
                icon: "bolt.fill",
                color: miningEngine.isMining ? NewtonColors.accent : .gray,
                trend: miningEngine.isMining ? 12.5 : nil
            )

            StatCard(
                title: "BLOCKS FOUND",
                value: "\(miningEngine.blocksMined)",
                subtitle: miningEngine.blocksMined > 0 ? "+\(String(format: "%.1f", Double(miningEngine.blocksMined) * miningEngine.currentReward)) NEWT" : "Start mining",
                icon: "cube.fill",
                color: NewtonColors.secondary,
                trend: miningEngine.blocksMined > 0 ? 5.2 : nil
            )

            StatCard(
                title: "UPTIME",
                value: formatUptime(miningEngine.uptime),
                subtitle: miningEngine.isMining ? "Currently running" : "Idle",
                icon: "timer",
                color: NewtonColors.primary,
                trend: nil
            )
        }
    }

    private var currentBlockProgress: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(
                title: "Current Block Progress",
                icon: "cube",
                color: NewtonColors.accent
            )

            VStack(spacing: NewtonSpacing.md) {
                ProgressBarView(
                    label: "Block #\(miningEngine.currentBlockIndex)",
                    progress: miningEngine.estimatedProgress,
                    color: NewtonColors.accent
                )

                LazyVGrid(columns: [
                    GridItem(.flexible()),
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
                        label: "Estimated Time",
                        value: estimatedTimeRemaining(),
                        icon: "clock",
                        color: NewtonColors.blockColor
                    )

                    TechnicalDataRow(
                        label: "Block Reward",
                        value: String(format: "%.2f NEWT", miningEngine.currentReward),
                        icon: "gift",
                        color: NewtonColors.warning
                    )
                }
            }
            .padding(NewtonSpacing.lg)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
        }
    }

    private var algorithmPerformance: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(
                title: "Newton Algorithm Performance",
                icon: "cpu.fill",
                color: NewtonColors.primary
            )

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: NewtonSpacing.sm) {
                TechnicalDataRow(
                    label: "Difficulty Target",
                    value: formatDifficulty(miningEngine.difficulty),
                    icon: "target",
                    color: NewtonColors.danger
                )

                TechnicalDataRow(
                    label: "CPU Threads",
                    value: "\(miningEngine.cpuThreads) cores",
                    icon: "cpu",
                    color: NewtonColors.primary
                )

                TechnicalDataRow(
                    label: "Neural Engine",
                    value: miningEngine.useNeuralEngine ? "Enabled" : "Disabled",
                    icon: "brain.head.profile",
                    color: NewtonColors.secondary
                )

                TechnicalDataRow(
                    label: "Avg Block Time",
                    value: String(format: "%.1fs", miningEngine.avgBlockTime),
                    icon: "timer",
                    color: NewtonColors.accent
                )

                TechnicalDataRow(
                    label: "Memory Usage",
                    value: "8 MB Scratchpad",
                    icon: "memorychip",
                    color: NewtonColors.networkColor
                )

                TechnicalDataRow(
                    label: "Algorithm Version",
                    value: "NewtonHash v1.0",
                    icon: "checkmark.seal",
                    color: NewtonColors.txColor
                )
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var performanceChart: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                SectionHeader(
                    title: "Performance Metrics",
                    icon: "chart.xyaxis.line",
                    color: NewtonColors.accent
                )

                Spacer()

                Picker("", selection: $selectedMetric) {
                    Text("Hash Rate").tag(MiningMetric.hashrate)
                    Text("Block Time").tag(MiningMetric.blocktime)
                    Text("Difficulty").tag(MiningMetric.difficulty)
                }
                .pickerStyle(.segmented)
                .frame(width: 280)
            }

            chartContent
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    @ViewBuilder
    private var chartContent: some View {
        if !miningEngine.hashRateHistory.isEmpty && selectedMetric == .hashrate {
            Chart(miningEngine.hashRateHistory.suffix(20)) { point in
                BarMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Hash Rate", point.hashRate)
                )
                .foregroundStyle(NewtonColors.accent.gradient)
            }
            .frame(height: 200)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        } else if !miningEngine.miningHistory.isEmpty && selectedMetric == .blocktime {
            Chart(miningEngine.miningHistory.suffix(20)) { point in
                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Duration", point.duration)
                )
                .foregroundStyle(NewtonColors.secondary.gradient)
                .lineStyle(StrokeStyle(lineWidth: 3))

                PointMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Duration", point.duration)
                )
                .foregroundStyle(NewtonColors.secondary)
            }
            .frame(height: 200)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisValueLabel {
                        if let seconds = value.as(Double.self) {
                            Text("\(Int(seconds))s")
                                .font(NewtonTypography.mono(NewtonTypography.caption1))
                        }
                    }
                }
            }
        } else {
            NewtonEmptyState(
                icon: "chart.xyaxis.line",
                title: "No Data Yet",
                message: "Start mining to see performance metrics",
                showLogo: false
            )
            .frame(height: 200)
        }
    }

    private var hardwareOptimizationSection: some View {
        HStack(spacing: NewtonSpacing.md) {
            optimizationTips
            miningQuickStats
        }
    }

    private var optimizationTips: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(
                title: "Optimization Tips",
                icon: "lightbulb.fill",
                color: NewtonColors.warning
            )

            VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                TipRow(
                    icon: "cpu",
                    text: "Use all CPU cores for maximum hash rate",
                    enabled: miningEngine.cpuThreads == ProcessInfo.processInfo.processorCount
                )

                TipRow(
                    icon: "brain.head.profile",
                    text: "Enable Neural Engine for 2-3x boost",
                    enabled: miningEngine.useNeuralEngine
                )

                TipRow(
                    icon: "thermometer.medium",
                    text: "Monitor temperature to prevent throttling",
                    enabled: miningEngine.enableThermalThrottling
                )

                TipRow(
                    icon: "bolt.batteryblock",
                    text: "Plug in for best performance",
                    enabled: !miningEngine.autoPauseOnBattery
                )

                TipRow(
                    icon: "network",
                    text: "Join a pool for consistent rewards",
                    enabled: miningEngine.poolMiningEnabled
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var miningQuickStats: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(
                title: "Mining Stats",
                icon: "chart.bar.fill",
                color: NewtonColors.secondary
            )

            VStack(spacing: NewtonSpacing.sm) {
                QuickStatRow(
                    label: "Total Supply",
                    value: String(format: "%.0f NEWT", miningEngine.totalSupply),
                    icon: "dollarsign.circle",
                    color: NewtonColors.primary
                )

                QuickStatRow(
                    label: "Your Earnings",
                    value: String(format: "%.2f NEWT", Double(miningEngine.blocksMined) * miningEngine.currentReward),
                    icon: "wallet.pass",
                    color: NewtonColors.accent
                )

                QuickStatRow(
                    label: "Network Difficulty",
                    value: formatDifficulty(miningEngine.difficulty),
                    icon: "chart.line.uptrend.xyaxis",
                    color: NewtonColors.warning
                )

                QuickStatRow(
                    label: "Mempool",
                    value: "\(miningEngine.mempool.transactionCount) tx",
                    icon: "tray.full",
                    color: NewtonColors.secondary
                )

                QuickStatRow(
                    label: "Chain Height",
                    value: "#\(miningEngine.currentBlockIndex - 1)",
                    icon: "arrow.up.right",
                    color: NewtonColors.blockColor
                )

                QuickStatRow(
                    label: "Next Halving",
                    value: blocksUntilHalving(),
                    icon: "arrow.down.circle",
                    color: NewtonColors.danger
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    // MARK: - Helpers

    private func formatHashRateValue(_ rate: Double) -> String {
        if rate < 1_000 { return String(format: "%.0f", rate) }
        else if rate < 1_000_000 { return String(format: "%.1f", rate / 1_000) }
        else if rate < 1_000_000_000 { return String(format: "%.1f", rate / 1_000_000) }
        else { return String(format: "%.1f", rate / 1_000_000_000) }
    }

    private func formatHashRateUnit(_ rate: Double) -> String {
        if rate < 1_000 { return "H/s" }
        else if rate < 1_000_000 { return "KH/s" }
        else if rate < 1_000_000_000 { return "MH/s" }
        else { return "GH/s" }
    }

    private func formatUptime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        else if minutes > 0 { return "\(minutes) min" }
        else { return "\(Int(seconds)) sec" }
    }

    private func formatDifficulty(_ diff: UInt32) -> String {
        let d = Double(diff)
        if d < 1_000 { return "\(Int(d))" }
        else if d < 1_000_000 { return String(format: "%.1fK", d / 1_000) }
        else { return String(format: "%.1fM", d / 1_000_000) }
    }

    private func estimatedTimeRemaining() -> String {
        guard miningEngine.currentHashRate > 0 else { return "Calculating..." }
        let expectedHashes = Double(miningEngine.difficulty) * 8
        let remaining = expectedHashes - Double(miningEngine.currentAttempts)
        let seconds = remaining / miningEngine.currentHashRate

        if seconds < 60 { return "\(Int(seconds))s" }
        else if seconds < 3600 { return "\(Int(seconds / 60))m" }
        else { return "\(Int(seconds / 3600))h" }
    }

    private func blocksUntilHalving() -> String {
        let halvingInterval: UInt64 = 210_000
        let currentBlock = miningEngine.currentBlockIndex
        let nextHalving = ((currentBlock / halvingInterval) + 1) * halvingInterval
        let blocksLeft = nextHalving - currentBlock
        return "\(blocksLeft) blocks"
    }
}

// MARK: - Mining Address Indicator

struct MiningAddressIndicator: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            Image(systemName: "wallet.pass.fill")
                .font(.title2)
                .foregroundStyle(NewtonColors.accent)

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text("MINING REWARDS TO")
                    .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                    .foregroundStyle(.secondary)
                    .tracking(1)

                Text(miningEngine.minerAddress)
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .medium))
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(NewtonColors.accent)
                .font(.title3)
        }
        .padding(NewtonSpacing.md)
        .background(
            NewtonColors.accent.opacity(0.05),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.md)
                .stroke(NewtonColors.accent.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Mining Header

struct MiningHeader: View {
    let miningEngine: MiningEngine
    @Binding var showingSettings: Bool

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text("MINING CONTROL")
                    .font(NewtonTypography.display(NewtonTypography.largeTitle, weight: .black))
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .tracking(1)

                Text("Newton Proof-of-Work Mining")
                    .font(NewtonTypography.custom(NewtonTypography.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
                    .tracking(0.5)
            }

            Spacer()

            VStack(spacing: NewtonSpacing.md) {
                // Settings button
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                        .padding(NewtonSpacing.md)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)

                // Start/Stop button
                Button {
                    if miningEngine.isMining {
                        miningEngine.stopMining()
                    } else {
                        miningEngine.startMining()
                    }
                } label: {
                    HStack(spacing: NewtonSpacing.sm) {
                        Image(systemName: miningEngine.isMining ? "stop.circle.fill" : "play.circle.fill")
                            .font(.system(size: 20, weight: .semibold))

                        Text(miningEngine.isMining ? "STOP" : "START")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                            .tracking(1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, NewtonSpacing.lg)
                    .padding(.vertical, NewtonSpacing.md)
                    .background(
                        miningEngine.isMining ? NewtonColors.danger : NewtonColors.accent,
                        in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Tip Row

struct TipRow: View {
    let icon: String
    let text: String
    let enabled: Bool

    var body: some View {
        HStack(spacing: NewtonSpacing.sm) {
            Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(enabled ? NewtonColors.accent : .secondary)
                .frame(width: 20)

            Text(text)
                .font(NewtonTypography.custom(NewtonTypography.callout))
                .foregroundStyle(enabled ? .primary : .secondary)

            Spacer()
        }
        .padding(NewtonSpacing.sm)
        .background(
            enabled ? NewtonColors.accent.opacity(0.1) : Color.clear,
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
    }
}

// MARK: - Quick Stat Row

struct QuickStatRow: View {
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
                    .font(NewtonTypography.mono(NewtonTypography.callout, weight: .bold))
                    .foregroundStyle(color)
            }

            Spacer()
        }
        .padding(NewtonSpacing.sm)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
    }
}

// MARK: - Mining Metric

enum MiningMetric {
    case hashrate
    case blocktime
    case difficulty
}

// MARK: - Mining Settings Sheet

struct MiningSettingsSheet: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            Text("Mining Settings")
                .font(NewtonTypography.display(NewtonTypography.title2, weight: .bold))

            Form {
                Section("Mining Address") {
                    VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                        Text("Rewards will be sent to:")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                            .foregroundStyle(.secondary)

                        Picker("Address", selection: Binding(
                            get: { walletManager.selectedAddressId ?? walletManager.addresses.first?.id ?? UUID() },
                            set: { newId in
                                walletManager.selectAddress(newId)
                            }
                        )) {
                            ForEach(walletManager.addresses) { addr in
                                VStack(alignment: .leading) {
                                    Text(addr.label)
                                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                                    Text(addr.address)
                                        .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                                        .foregroundStyle(.secondary)
                                }
                                .tag(addr.id)
                            }
                        }

                        Text("Current: \(miningEngine.minerAddress)")
                            .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                            .foregroundStyle(.secondary)
                            .padding(NewtonSpacing.xs)
                            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                    }
                }

                Section("Performance") {
                    Stepper("CPU Threads: \(miningEngine.cpuThreads)", value: $miningEngine.cpuThreads, in: 1...ProcessInfo.processInfo.processorCount)

                    Toggle("Use Neural Engine", isOn: $miningEngine.useNeuralEngine)
                }

                Section("Power Management") {
                    Toggle("Auto-pause on Battery", isOn: $miningEngine.autoPauseOnBattery)

                    Toggle("Thermal Throttling", isOn: $miningEngine.enableThermalThrottling)

                    Slider(value: $miningEngine.maxTemperature, in: 60...90, step: 5) {
                        Text("Max Temperature: \(Int(miningEngine.maxTemperature))°C")
                    }
                }
            }
            .formStyle(.grouped)

            Button("Done") {
                miningEngine.saveSettings()
                isPresented = false
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 500, height: 550)
    }
}
