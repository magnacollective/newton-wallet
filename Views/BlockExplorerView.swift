import SwiftUI
import Charts

struct BlockExplorerView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var selectedBlock: BlockInfo?
    @State private var searchText = ""
    @State private var selectedTimeRange: TimeRange = .hour
    @State private var selectedMetric: ChartMetric = .blocks

    enum TimeRange: String, CaseIterable {
        case hour = "1H"
        case day = "24H"
        case week = "7D"
        case all = "All"
    }

    enum ChartMetric: String, CaseIterable {
        case blocks = "Block Production"
        case difficulty = "Difficulty"
        case hashRate = "Hash Rate"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: NewtonSpacing.lg) {
                // Header
                BlockchainHeader()

                // Search Bar
                SearchBar(searchText: $searchText)

                // Network Stats Grid
                NetworkStatsGrid()

                // Blockchain Health
                BlockchainHealthSection()

                // Performance Charts
                PerformanceChartSection(
                    selectedTimeRange: $selectedTimeRange,
                    selectedMetric: $selectedMetric
                )

                // Recent Blocks
                RecentBlocksSection(selectedBlock: $selectedBlock)

                // Block Details (if selected)
                if let block = selectedBlock {
                    BlockDetailSection(block: block)
                }

                // Mempool
                MempoolSection()

                // Network Distribution
                NetworkDistributionSection()
            }
            .padding(NewtonSpacing.lg)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(nsColor: .windowBackgroundColor),
                    NewtonColors.secondary.opacity(0.02)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

// MARK: - Blockchain Header

struct BlockchainHeader: View {
    var body: some View {
        HStack(alignment: .top) {
            Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text("BLOCKCHAIN EXPLORER")
                    .font(NewtonTypography.display(NewtonTypography.largeTitle, weight: .black))
                    .foregroundStyle(NewtonColors.secondary)
                    .tracking(1)

                Text("Newton Network Analysis & Statistics")
                    .font(NewtonTypography.custom(NewtonTypography.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Live indicator
            HStack(spacing: NewtonSpacing.xs) {
                Circle()
                    .fill(NewtonColors.accent)
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .fill(NewtonColors.accent.opacity(0.3))
                            .scaleEffect(1.5)
                    )

                Text("LIVE")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                    .foregroundStyle(NewtonColors.accent)
            }
            .padding(.horizontal, NewtonSpacing.sm)
            .padding(.vertical, NewtonSpacing.xs)
            .background(NewtonColors.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Network Stats Grid

struct NetworkStatsGrid: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ],
            spacing: NewtonSpacing.md
        ) {
            StatCard(
                title: "Chain Height",
                value: String(miningEngine.allBlocks.count),
                subtitle: "blocks",
                icon: "cube.fill",
                color: NewtonColors.primary,
                trend: nil
            )

            StatCard(
                title: "Total Supply",
                value: String(format: "%.2f", miningEngine.totalSupply),
                subtitle: "NEWT",
                icon: "dollarsign.circle.fill",
                color: NewtonColors.warning,
                trend: nil
            )

            StatCard(
                title: "Network Difficulty",
                value: String(miningEngine.difficulty),
                subtitle: "",
                icon: "chart.bar.fill",
                color: NewtonColors.danger,
                trend: difficultyTrend
            )

            StatCard(
                title: "Network Hash Rate",
                value: String(format: "%.1f", networkHashRate),
                subtitle: "MH/s",
                icon: "speedometer",
                color: NewtonColors.accent,
                trend: nil
            )

            StatCard(
                title: "Avg Block Time",
                value: String(format: "%.1f", averageBlockTime),
                subtitle: "sec",
                icon: "clock.fill",
                color: NewtonColors.secondary,
                trend: nil
            )

            StatCard(
                title: "Mempool Size",
                value: "0",
                subtitle: "txs",
                icon: "tray.fill",
                color: NewtonColors.primary,
                trend: nil
            )

            StatCard(
                title: "Block Reward",
                value: "50.0",
                subtitle: "NEWT",
                icon: "gift.fill",
                color: NewtonColors.warning,
                trend: nil
            )

            StatCard(
                title: "Next Halving",
                value: String(blocksUntilHalving),
                subtitle: "blocks",
                icon: "arrow.down.circle.fill",
                color: NewtonColors.danger,
                trend: nil
            )
        }
    }

    private var difficultyTrend: Double? {
        guard miningEngine.allBlocks.count > 10 else { return nil }
        let recent = Array(miningEngine.allBlocks.suffix(10))
        let oldAvg = Double(recent.prefix(5).map { $0.difficulty }.reduce(0, +)) / 5.0
        let newAvg = Double(recent.suffix(5).map { $0.difficulty }.reduce(0, +)) / 5.0
        return ((newAvg - oldAvg) / oldAvg) * 100
    }

    private var networkHashRate: Double {
        // Estimate network hash rate from difficulty
        Double(miningEngine.difficulty) * 1000000.0 / 180.0
    }

    private var averageBlockTime: Double {
        guard miningEngine.allBlocks.count > 1 else { return 180.0 }
        let recent = Array(miningEngine.allBlocks.suffix(10))
        guard recent.count > 1 else { return 180.0 }

        var totalTime: TimeInterval = 0
        for i in 1..<recent.count {
            totalTime += recent[i].timestamp - recent[i-1].timestamp
        }
        return totalTime / Double(recent.count - 1)
    }

    private var blocksUntilHalving: Int {
        let halvingInterval = 210000
        let currentHeight = miningEngine.allBlocks.count
        return halvingInterval - (currentHeight % halvingInterval)
    }
}

// MARK: - Blockchain Health Section

struct BlockchainHealthSection: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Blockchain Health", icon: "heart.text.square.fill", color: NewtonColors.accent)

            HStack(spacing: NewtonSpacing.md) {
                HealthIndicator(
                    title: "Chain Validity",
                    status: miningEngine.isValid ? "Valid" : "Invalid",
                    icon: miningEngine.isValid ? "checkmark.shield.fill" : "xmark.shield.fill",
                    color: miningEngine.isValid ? NewtonColors.accent : NewtonColors.danger
                )

                HealthIndicator(
                    title: "Sync Status",
                    status: "Synced",
                    icon: "arrow.triangle.2.circlepath",
                    color: NewtonColors.accent
                )

                HealthIndicator(
                    title: "Peer Connections",
                    status: {
                        if miningEngine.peerCount > 0 {
                            return "\(miningEngine.peerCount) connected"
                        } else if miningEngine.isNetworkEnabled {
                            return "Listening"
                        } else {
                            return "Offline"
                        }
                    }(),
                    icon: "person.3.fill",
                    color: miningEngine.peerCount > 0 ? NewtonColors.primary : (miningEngine.isNetworkEnabled ? NewtonColors.accent : .gray)
                )

                HealthIndicator(
                    title: "Peer Discovery",
                    status: {
                        if miningEngine.isPeerDiscoveryActive {
                            if miningEngine.discoveredPeersCount > 0 {
                                return "\(miningEngine.discoveredPeersCount) found"
                            } else {
                                return "Active"
                            }
                        } else {
                            return "Inactive"
                        }
                    }(),
                    icon: "antenna.radiowaves.left.and.right",
                    color: miningEngine.discoveredPeersCount > 0 ? NewtonColors.primary : (miningEngine.isPeerDiscoveryActive ? NewtonColors.accent : .gray)
                )
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

struct HealthIndicator: View {
    let title: String
    let status: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: NewtonSpacing.sm) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 60, height: 60)

                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
            }

            VStack(spacing: NewtonSpacing.xs) {
                Text(status)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                    .foregroundStyle(.primary)

                Text(title)
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(NewtonSpacing.md)
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
    }
}

// MARK: - Performance Chart Section

struct PerformanceChartSection: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @Binding var selectedTimeRange: BlockExplorerView.TimeRange
    @Binding var selectedMetric: BlockExplorerView.ChartMetric

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                SectionHeader(title: "Network Performance", icon: "chart.xyaxis.line", color: NewtonColors.primary)

                Spacer()

                Picker("Metric", selection: $selectedMetric) {
                    ForEach(BlockExplorerView.ChartMetric.allCases, id: \.self) { metric in
                        Text(metric.rawValue)
                            .tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)

                Picker("Range", selection: $selectedTimeRange) {
                    ForEach(BlockExplorerView.TimeRange.allCases, id: \.self) { range in
                        Text(range.rawValue)
                            .tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }

            // Chart
            Chart {
                if selectedMetric == .difficulty {
                    ForEach(chartData, id: \.index) { point in
                        AreaMark(
                            x: .value("Index", point.index),
                            y: .value("Difficulty", point.value)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    NewtonColors.danger.opacity(0.3),
                                    NewtonColors.danger.opacity(0.05)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)
                    }
                }

                ForEach(chartData, id: \.index) { point in
                    switch selectedMetric {
                    case .blocks:
                        BarMark(
                            x: .value("Index", point.index),
                            y: .value("Count", point.value)
                        )
                        .foregroundStyle(NewtonColors.primaryGradient)
                    case .difficulty:
                        LineMark(
                            x: .value("Index", point.index),
                            y: .value("Difficulty", point.value)
                        )
                        .foregroundStyle(NewtonColors.danger)
                        .interpolationMethod(.catmullRom)
                    case .hashRate:
                        LineMark(
                            x: .value("Index", point.index),
                            y: .value("Hash Rate", point.value)
                        )
                        .foregroundStyle(NewtonColors.accent)
                        .interpolationMethod(.catmullRom)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic) { value in
                    AxisGridLine()
                    AxisValueLabel()
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel()
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                }
            }
            .frame(height: 250)

            // Chart stats
            HStack {
                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Peak")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.2f", chartData.map(\.value).max() ?? 0))
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }

                Spacer()

                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Average")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.2f", chartData.map(\.value).reduce(0, +) / Double(chartData.count)))
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }

                Spacer()

                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Minimum")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.2f", chartData.map(\.value).min() ?? 0))
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }
            }
            .padding(NewtonSpacing.md)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.3), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var chartData: [ChartPoint] {
        let blocks = filteredBlocks

        switch selectedMetric {
        case .blocks:
            // Count blocks per time interval
            return blocks.enumerated().map { index, _ in
                ChartPoint(index: index, value: 1)
            }
        case .difficulty:
            return blocks.enumerated().map { index, block in
                ChartPoint(index: index, value: Double(block.difficulty))
            }
        case .hashRate:
            return blocks.enumerated().map { index, block in
                // Estimate hash rate from difficulty
                let hashRate = Double(block.difficulty) * 1000000.0 / 180.0
                return ChartPoint(index: index, value: hashRate)
            }
        }
    }

    private var filteredBlocks: [BlockInfo] {
        let all = miningEngine.allBlocks
        switch selectedTimeRange {
        case .hour:
            return Array(all.suffix(20))
        case .day:
            return Array(all.suffix(100))
        case .week:
            return Array(all.suffix(700))
        case .all:
            return all
        }
    }
}

struct ChartPoint {
    let index: Int
    let value: Double
}

// MARK: - Recent Blocks Section

struct RecentBlocksSection: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @Binding var selectedBlock: BlockInfo?

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Recent Blocks", icon: "cube.transparent.fill", color: NewtonColors.primary)

            VStack(spacing: NewtonSpacing.sm) {
                ForEach(Array(miningEngine.allBlocks.suffix(10).reversed())) { block in
                    BlockRow(block: block, isSelected: selectedBlock?.id == block.id)
                        .onTapGesture {
                            withAnimation {
                                selectedBlock = block
                            }
                        }
                }
            }

            if miningEngine.allBlocks.isEmpty {
                NewtonEmptyState(
                    icon: "cube",
                    title: "No Blocks Yet",
                    message: "Start mining to create the first block"
                )
                .padding(NewtonSpacing.xl)
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

struct BlockRow: View {
    let block: BlockInfo
    let isSelected: Bool

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            // Block icon
            ZStack {
                RoundedRectangle(cornerRadius: NewtonRadius.sm)
                    .fill(isSelected ? NewtonColors.primary.opacity(0.2) : Color(nsColor: .controlBackgroundColor))
                    .frame(width: 50, height: 50)

                Image(systemName: "cube.fill")
                    .font(.title3)
                    .foregroundStyle(isSelected ? NewtonColors.primary : .secondary)
            }

            // Block info
            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                HStack {
                    Text("Block #\(block.index)")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.primary)

                    Spacer()

                    Text(block.relativeTime)
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }

                Text(String(block.hash.prefix(32)) + "...")
                    .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            // Block stats
            HStack(spacing: NewtonSpacing.md) {
                VStack(alignment: .trailing, spacing: NewtonSpacing.xs) {
                    Text("\(block.transactions)")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.primary)
                    Text("txs")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .trailing, spacing: NewtonSpacing.xs) {
                    Text("\(block.difficulty)")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.danger)
                    Text("diff")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .trailing, spacing: NewtonSpacing.xs) {
                    Text(String(format: "%.1f", block.reward))
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.warning)
                    Text("NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(NewtonSpacing.md)
        .background(
            isSelected ? NewtonColors.primary.opacity(0.1) : Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.md)
                .stroke(isSelected ? NewtonColors.primary : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - Block Detail Section

struct BlockDetailSection: View {
    let block: BlockInfo

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Block Details", icon: "info.circle.fill", color: NewtonColors.primary)

            // Block header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("BLOCK #\(block.index)")
                        .font(NewtonTypography.display(NewtonTypography.title2, weight: .black))
                        .foregroundStyle(NewtonColors.primaryGradient)

                    Text("Mined \(block.relativeTime)")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: NewtonSpacing.xs) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(NewtonColors.accent)
                    Text("Confirmed")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.accent)
                }
                .padding(.horizontal, NewtonSpacing.sm)
                .padding(.vertical, NewtonSpacing.xs)
                .background(NewtonColors.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
            }

            Divider()

            // Technical data grid
            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                spacing: NewtonSpacing.sm
            ) {
                TechnicalDataRow(
                    label: "Transactions",
                    value: String(block.transactions),
                    icon: "arrow.left.arrow.right",
                    color: NewtonColors.primary
                )

                TechnicalDataRow(
                    label: "Difficulty",
                    value: String(block.difficulty),
                    icon: "chart.bar.fill",
                    color: NewtonColors.danger
                )

                TechnicalDataRow(
                    label: "Nonce",
                    value: String(block.nonce),
                    icon: "number",
                    color: NewtonColors.secondary
                )

                TechnicalDataRow(
                    label: "Block Reward",
                    value: String(format: "%.8f NEWT", block.reward),
                    icon: "gift.fill",
                    color: NewtonColors.warning
                )

                TechnicalDataRow(
                    label: "Timestamp",
                    value: formatTimestamp(block.timestamp),
                    icon: "clock.fill",
                    color: NewtonColors.primary
                )

                TechnicalDataRow(
                    label: "Block Size",
                    value: "1.2 KB",
                    icon: "cube.fill",
                    color: NewtonColors.secondary
                )

                TechnicalDataRow(
                    label: "Total Fees",
                    value: "0.001 NEWT",
                    icon: "bitcoinsign.circle.fill",
                    color: NewtonColors.warning
                )

                TechnicalDataRow(
                    label: "Miner",
                    value: "You",
                    icon: "person.fill",
                    color: NewtonColors.primary
                )

                TechnicalDataRow(
                    label: "Confirmations",
                    value: "6+",
                    icon: "checkmark.shield.fill",
                    color: NewtonColors.accent
                )
            }

            Divider()

            // Hash information
            VStack(spacing: NewtonSpacing.sm) {
                HashInfoRow(title: "BLOCK HASH", hash: block.hash)
                HashInfoRow(title: "PREVIOUS HASH", hash: block.previousHash)
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private func formatTimestamp(_ timestamp: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: timestamp)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct HashInfoRow: View {
    let title: String
    let hash: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
            Text(title)
                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                .foregroundStyle(.secondary)
                .tracking(1)

            HStack {
                Text(hash)
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .textSelection(.enabled)

                Spacer()

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(hash, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        copied = false
                    }
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .foregroundStyle(copied ? NewtonColors.accent : NewtonColors.primary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NewtonSpacing.sm)
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
    }
}

// MARK: - Mempool Section

struct MempoolSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Mempool (Pending Transactions)", icon: "tray.2.fill", color: NewtonColors.secondary)

            NewtonEmptyState(
                icon: "tray",
                title: "Mempool Empty",
                message: "No pending transactions at the moment"
            )
            .padding(NewtonSpacing.xl)
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Network Distribution Section

struct NetworkDistributionSection: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Mining Distribution", icon: "chart.pie.fill", color: NewtonColors.warning)

            if miningEngine.allBlocks.isEmpty {
                NewtonEmptyState(
                    icon: "chart.pie",
                    title: "No Data",
                    message: "Start mining to see distribution statistics"
                )
                .padding(NewtonSpacing.xl)
            } else {
                HStack(spacing: NewtonSpacing.lg) {
                    // Distribution chart placeholder
                    VStack {
                        ZStack {
                            Circle()
                                .trim(from: 0, to: 0.7)
                                .stroke(NewtonColors.primary, lineWidth: 40)
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(-90))

                            Circle()
                                .trim(from: 0.7, to: 0.9)
                                .stroke(NewtonColors.secondary, lineWidth: 40)
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(-90))

                            Circle()
                                .trim(from: 0.9, to: 1.0)
                                .stroke(NewtonColors.warning, lineWidth: 40)
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(-90))

                            VStack(spacing: NewtonSpacing.xs) {
                                Text("\(miningEngine.allBlocks.count)")
                                    .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))
                                Text("Blocks")
                                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    // Legend
                    VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                        DistributionLegendItem(
                            color: NewtonColors.primary,
                            label: "You",
                            percentage: 70.0,
                            blocks: Int(Double(miningEngine.allBlocks.count) * 0.7)
                        )

                        DistributionLegendItem(
                            color: NewtonColors.secondary,
                            label: "Pool Miners",
                            percentage: 20.0,
                            blocks: Int(Double(miningEngine.allBlocks.count) * 0.2)
                        )

                        DistributionLegendItem(
                            color: NewtonColors.warning,
                            label: "Others",
                            percentage: 10.0,
                            blocks: Int(Double(miningEngine.allBlocks.count) * 0.1)
                        )
                    }
                }
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

struct DistributionLegendItem: View {
    let color: Color
    let label: String
    let percentage: Double
    let blocks: Int

    var body: some View {
        HStack(spacing: NewtonSpacing.sm) {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)

            Text(label)
                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                .foregroundStyle(.primary)

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.1f%%", percentage))
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                    .foregroundStyle(color)

                Text("\(blocks) blocks")
                    .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(NewtonSpacing.sm)
        .background(
            color.opacity(0.1),
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
    }
}

// MARK: - Search Bar

struct SearchBar: View {
    @Binding var searchText: String
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var searchResults: [BlockInfo] = []
    @State private var isSearching = false

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack(spacing: NewtonSpacing.md) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.title3)

                TextField("Search by block #, hash, or address...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                    .onChange(of: searchText) { _, newValue in
                        performSearch(newValue)
                    }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        searchResults = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(NewtonSpacing.md)
            .background(
                Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: NewtonRadius.md)
            )

            // Search Results
            if isSearching && !searchText.isEmpty {
                VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                    if searchResults.isEmpty {
                        HStack {
                            Image(systemName: "exclamationmark.triangle")
                                .foregroundStyle(.secondary)
                            Text("No results found for '\(searchText)'")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                        .padding(NewtonSpacing.md)
                    } else {
                        Text("Found \(searchResults.count) result(s)")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, NewtonSpacing.md)

                        ForEach(searchResults.prefix(5)) { block in
                            SearchResultRow(block: block)
                        }
                    }
                }
                .padding(NewtonSpacing.sm)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
            }
        }
        .padding(.horizontal, NewtonSpacing.lg)
    }

    private func performSearch(_ query: String) {
        guard !query.isEmpty else {
            searchResults = []
            isSearching = false
            return
        }

        isSearching = true
        let lowercased = query.lowercased().trimmingCharacters(in: .whitespaces)

        searchResults = miningEngine.allBlocks.filter { block in
            // Search by block index
            if let blockNumber = UInt64(lowercased), block.index == blockNumber {
                return true
            }

            // Search by hash
            if block.hash.lowercased().contains(lowercased) {
                return true
            }

            // Search by previous hash
            if block.previousHash.lowercased().contains(lowercased) {
                return true
            }

            return false
        }
    }
}

// MARK: - Search Result Row

struct SearchResultRow: View {
    let block: BlockInfo

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            Image(systemName: "cube.fill")
                .font(.title3)
                .foregroundStyle(NewtonColors.blockColor)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text("Block #\(block.index)")
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                    .foregroundStyle(NewtonColors.blockColor)

                Text(block.hash.prefix(16) + "...")
                    .font(NewtonTypography.mono(NewtonTypography.caption1))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(block.transactions) tx")
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(block.relativeTime)
                    .font(NewtonTypography.mono(NewtonTypography.caption2))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(NewtonSpacing.md)
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.5),
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.sm)
                .stroke(NewtonColors.blockColor.opacity(0.2), lineWidth: 1)
        )
    }
}
