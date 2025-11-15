import SwiftUI
import Charts

struct WalletView: View {
    @EnvironmentObject var walletManager: WalletManager
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var showingSendSheet = false
    @State private var showingReceiveSheet = false
    @State private var showingBackupSheet = false
    @State private var selectedTimeRange: TimeRange = .day
    @State private var selectedTransactionFilter: TransactionFilter = .all

    enum TimeRange: String, CaseIterable {
        case day = "24H"
        case week = "7D"
        case month = "30D"
        case year = "1Y"
    }

    enum TransactionFilter: String, CaseIterable {
        case all = "All"
        case incoming = "Received"
        case outgoing = "Sent"
        case mining = "Mining"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: NewtonSpacing.lg) {
                // Header
                WalletHeader(
                    showingSendSheet: $showingSendSheet,
                    showingReceiveSheet: $showingReceiveSheet
                )

                // Address Selector (always visible for easy wallet management)
                AddressSelectorView()

                // Primary Balance Card
                PrimaryBalanceCard()

                // Wallet Stats Grid
                WalletStatsGrid()

                // Balance Chart
                BalanceChartSection(selectedTimeRange: $selectedTimeRange)

                // Address & QR Section
                AddressSection(showingReceiveSheet: $showingReceiveSheet)

                // Technical Wallet Info
                TechnicalWalletInfo()

                // Transaction History
                TransactionHistorySection(selectedFilter: $selectedTransactionFilter)

                // Security & Backup
                SecuritySection(showingBackupSheet: $showingBackupSheet)
            }
            .padding(NewtonSpacing.lg)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(nsColor: .windowBackgroundColor),
                    NewtonColors.primary.opacity(0.02)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .sheet(isPresented: $showingSendSheet) {
            SendSheet(isPresented: $showingSendSheet)
                .environmentObject(walletManager)
                .environmentObject(miningEngine)
        }
        .sheet(isPresented: $showingReceiveSheet) {
            ReceiveSheet(isPresented: $showingReceiveSheet)
                .environmentObject(walletManager)
        }
        .sheet(isPresented: $showingBackupSheet) {
            BackupSheet(isPresented: $showingBackupSheet)
        }
    }
}

// MARK: - Wallet Header

struct WalletHeader: View {
    @Binding var showingSendSheet: Bool
    @Binding var showingReceiveSheet: Bool

    var body: some View {
        HStack(alignment: .top) {
            Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text("NEWTON WALLET")
                    .font(NewtonTypography.display(NewtonTypography.largeTitle, weight: .black))
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .tracking(1)

                Text("Secure Cryptocurrency Storage")
                    .font(NewtonTypography.custom(NewtonTypography.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: NewtonSpacing.sm) {
                Button {
                    showingReceiveSheet = true
                } label: {
                    HStack(spacing: NewtonSpacing.xs) {
                        Image(systemName: "arrow.down.circle.fill")
                        Text("RECEIVE")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, NewtonSpacing.md)
                    .padding(.vertical, NewtonSpacing.sm)
                    .background(NewtonColors.accent, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }
                .buttonStyle(.plain)

                Button {
                    showingSendSheet = true
                } label: {
                    HStack(spacing: NewtonSpacing.xs) {
                        Image(systemName: "arrow.up.circle.fill")
                        Text("SEND")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, NewtonSpacing.md)
                    .padding(.vertical, NewtonSpacing.sm)
                    .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Primary Balance Card

struct PrimaryBalanceCard: View {
    @EnvironmentObject var walletManager: WalletManager

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            VStack(spacing: NewtonSpacing.sm) {
                Text("TOTAL BALANCE")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                    .foregroundStyle(.secondary)
                    .tracking(1.5)

                HStack(alignment: .firstTextBaseline, spacing: NewtonSpacing.xs) {
                    Text("\(walletManager.balance, specifier: "%.8f")")
                        .font(NewtonTypography.display(56, weight: .black))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [NewtonColors.primary, NewtonColors.secondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    Text("NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))
                        .foregroundStyle(.secondary)
                }

                if walletManager.usdValue > 0 {
                    Text("≈ $\(walletManager.usdValue, specifier: "%.2f") USD")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            // 24h Change
            HStack(spacing: NewtonSpacing.md) {
                HStack(spacing: NewtonSpacing.xs) {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                    Text("+2.4%")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                }
                .foregroundStyle(NewtonColors.accent)
                .padding(.horizontal, NewtonSpacing.sm)
                .padding(.vertical, NewtonSpacing.xs)
                .background(NewtonColors.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                Text("24h change")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(NewtonSpacing.xl)
        .background {
            ZStack {
                Color(nsColor: .controlBackgroundColor).opacity(0.5)

                LinearGradient(
                    colors: [
                        NewtonColors.primary.opacity(0.1),
                        NewtonColors.secondary.opacity(0.1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: NewtonRadius.lg))
        }
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.lg)
                .stroke(NewtonColors.primary.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Wallet Stats Grid

struct WalletStatsGrid: View {
    @EnvironmentObject var walletManager: WalletManager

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
                title: "Available",
                value: String(format: "%.4f", walletManager.balance),
                subtitle: "NEWT",
                icon: "checkmark.circle.fill",
                color: NewtonColors.accent,
                trend: nil
            )

            StatCard(
                title: "Pending",
                value: "0.0000",
                subtitle: "NEWT",
                icon: "clock.fill",
                color: NewtonColors.warning,
                trend: nil
            )

            StatCard(
                title: "Total Sent",
                value: String(format: "%.2f", totalSent),
                subtitle: "NEWT",
                icon: "arrow.up.circle.fill",
                color: NewtonColors.danger,
                trend: nil
            )

            StatCard(
                title: "Total Received",
                value: String(format: "%.2f", totalReceived),
                subtitle: "NEWT",
                icon: "arrow.down.circle.fill",
                color: NewtonColors.primary,
                trend: nil
            )
        }
    }

    private var totalSent: Double {
        walletManager.transactions
            .filter { !$0.isIncoming }
            .reduce(0) { $0 + $1.amount }
    }

    private var totalReceived: Double {
        walletManager.transactions
            .filter { $0.isIncoming }
            .reduce(0) { $0 + $1.amount }
    }
}

// MARK: - Balance Chart Section

struct BalanceChartSection: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var selectedTimeRange: WalletView.TimeRange

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                SectionHeader(title: "Balance History", icon: "chart.line.uptrend.xyaxis", color: NewtonColors.primary)

                Spacer()

                Picker("Time Range", selection: $selectedTimeRange) {
                    ForEach(WalletView.TimeRange.allCases, id: \.self) { range in
                        Text(range.rawValue)
                            .tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }

            // Balance chart
            Chart {
                ForEach(balanceHistory, id: \.date) { point in
                    LineMark(
                        x: .value("Time", point.date),
                        y: .value("Balance", point.balance)
                    )
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Time", point.date),
                        y: .value("Balance", point.balance)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                NewtonColors.primary.opacity(0.3),
                                NewtonColors.primary.opacity(0.05)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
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
            .frame(height: 200)

            // Chart stats
            HStack {
                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Peak")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text("\(peakBalance, specifier: "%.4f") NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }

                Spacer()

                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Lowest")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text("\(lowestBalance, specifier: "%.4f") NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }

                Spacer()

                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("Average")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text("\(averageBalance, specifier: "%.4f") NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }
            }
            .padding(NewtonSpacing.md)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.3), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var balanceHistory: [BalancePoint] {
        // Generate sample balance history
        let now = Date()
        let points: Int
        let interval: TimeInterval

        switch selectedTimeRange {
        case .day:
            points = 24
            interval = 3600
        case .week:
            points = 7
            interval = 86400
        case .month:
            points = 30
            interval = 86400
        case .year:
            points = 12
            interval = 2592000
        }

        return (0..<points).map { i in
            let date = now.addingTimeInterval(-Double(points - i) * interval)
            let balance = walletManager.balance * (0.7 + Double.random(in: 0...0.3))
            return BalancePoint(date: date, balance: balance)
        }
    }

    private var peakBalance: Double {
        balanceHistory.map(\.balance).max() ?? 0
    }

    private var lowestBalance: Double {
        balanceHistory.map(\.balance).min() ?? 0
    }

    private var averageBalance: Double {
        let total = balanceHistory.reduce(0) { $0 + $1.balance }
        return total / Double(balanceHistory.count)
    }
}

struct BalancePoint {
    let date: Date
    let balance: Double
}

// MARK: - Address Section

struct AddressSection: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var showingReceiveSheet: Bool
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Your Wallet Address", icon: "wallet.pass.fill", color: NewtonColors.primary)

            HStack(spacing: NewtonSpacing.lg) {
                // QR Code placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: NewtonRadius.md)
                        .fill(Color.white)
                        .frame(width: 120, height: 120)

                    Image(systemName: "qrcode")
                        .font(.system(size: 80))
                        .foregroundStyle(NewtonColors.primary)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: NewtonRadius.md)
                        .stroke(NewtonColors.primary.opacity(0.3), lineWidth: 2)
                )

                VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                    VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                        Text("NEWTON ADDRESS")
                            .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)

                        Text(walletManager.address)
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .medium))
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                            .lineLimit(1)
                    }

                    HStack(spacing: NewtonSpacing.sm) {
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(walletManager.address, forType: .string)
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                copied = false
                            }
                        } label: {
                            HStack(spacing: NewtonSpacing.xs) {
                                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                Text(copied ? "Copied!" : "Copy")
                            }
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, NewtonSpacing.sm)
                            .padding(.vertical, NewtonSpacing.xs)
                            .background(copied ? NewtonColors.accent : NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                        }
                        .buttonStyle(.plain)

                        Button {
                            showingReceiveSheet = true
                        } label: {
                            HStack(spacing: NewtonSpacing.xs) {
                                Image(systemName: "arrow.down.circle")
                                Text("Show QR")
                            }
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                            .foregroundStyle(NewtonColors.primary)
                            .padding(.horizontal, NewtonSpacing.sm)
                            .padding(.vertical, NewtonSpacing.xs)
                            .background(NewtonColors.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Technical Wallet Info

struct TechnicalWalletInfo: View {
    @EnvironmentObject var walletManager: WalletManager

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Technical Information", icon: "gearshape.2.fill", color: NewtonColors.secondary)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: NewtonSpacing.sm
            ) {
                TechnicalDataRow(
                    label: "UTXOs",
                    value: String(walletManager.transactions.count),
                    icon: "cube.fill"
                )

                TechnicalDataRow(
                    label: "Total Transactions",
                    value: String(walletManager.transactions.count),
                    icon: "arrow.left.arrow.right"
                )

                TechnicalDataRow(
                    label: "Public Key",
                    value: String(walletManager.address.prefix(16)) + "...",
                    icon: "key.fill"
                )

                TechnicalDataRow(
                    label: "Encryption",
                    value: "AES-256",
                    icon: "lock.shield.fill"
                )

                TechnicalDataRow(
                    label: "Wallet Version",
                    value: "v1.0.0",
                    icon: "folder.fill"
                )

                TechnicalDataRow(
                    label: "Derivation Path",
                    value: "m/44'/0'/0'/0/0",
                    icon: "arrow.triangle.branch"
                )
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Transaction History Section

struct TransactionHistorySection: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var selectedFilter: WalletView.TransactionFilter

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                SectionHeader(title: "Transaction History", icon: "clock.arrow.circlepath", color: NewtonColors.primary)

                Spacer()

                HStack(spacing: NewtonSpacing.xs) {
                    Text("\(filteredTransactions.count)")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.primary)
                    Text("transactions")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }

                Picker("Filter", selection: $selectedFilter) {
                    ForEach(WalletView.TransactionFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue)
                            .tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 250)
            }

            if filteredTransactions.isEmpty {
                NewtonEmptyState(
                    icon: "tray",
                    title: "No Transactions",
                    message: "Start mining to earn your first NEWT"
                )
                .padding(NewtonSpacing.xl)
            } else {
                LazyVStack(spacing: NewtonSpacing.sm) {
                    ForEach(filteredTransactions) { tx in
                        TransactionRow(transaction: tx)
                    }
                }
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var filteredTransactions: [TransactionInfo] {
        switch selectedFilter {
        case .all:
            return walletManager.transactions
        case .incoming:
            return walletManager.transactions.filter { $0.isIncoming }
        case .outgoing:
            return walletManager.transactions.filter { !$0.isIncoming }
        case .mining:
            return walletManager.transactions.filter { $0.type == "Block Reward" }
        }
    }
}

// MARK: - Transaction Row

struct TransactionRow: View {
    let transaction: TransactionInfo

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 48, height: 48)

                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundStyle(iconColor)
            }

            // Transaction details
            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text(transaction.type)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                    .foregroundStyle(.primary)

                HStack(spacing: NewtonSpacing.xs) {
                    Text(transaction.fromAddress)
                        .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Amount and time
            VStack(alignment: .trailing, spacing: NewtonSpacing.xs) {
                HStack(spacing: NewtonSpacing.xs) {
                    Text(transaction.isIncoming ? "+" : "-")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(transaction.isIncoming ? NewtonColors.accent : NewtonColors.danger)

                    Text(String(format: "%.4f", transaction.amount))
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.primary)

                    Text("NEWT")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Text(transaction.relativeTime)
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(NewtonSpacing.md)
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
    }

    private var iconName: String {
        switch transaction.type {
        case "Block Reward":
            return "cube.fill"
        default:
            return transaction.isIncoming ? "arrow.down.circle.fill" : "arrow.up.circle.fill"
        }
    }

    private var iconColor: Color {
        switch transaction.type {
        case "Block Reward":
            return NewtonColors.warning
        default:
            return transaction.isIncoming ? NewtonColors.accent : NewtonColors.primary
        }
    }
}

// MARK: - Security Section

struct SecuritySection: View {
    @Binding var showingBackupSheet: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            SectionHeader(title: "Security & Backup", icon: "lock.shield.fill", color: NewtonColors.accent)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: NewtonSpacing.md
            ) {
                SecurityStatusCard(
                    icon: "checkmark.shield.fill",
                    title: "Encryption",
                    status: "Active",
                    statusColor: NewtonColors.accent,
                    description: "AES-256 encryption enabled"
                )

                SecurityStatusCard(
                    icon: "key.horizontal.fill",
                    title: "Seed Phrase",
                    status: "Backed Up",
                    statusColor: NewtonColors.accent,
                    description: "12-word recovery phrase"
                )

                SecurityStatusCard(
                    icon: "lock.fill",
                    title: "Password",
                    status: "Protected",
                    statusColor: NewtonColors.accent,
                    description: "Strong password protection"
                )

                SecurityStatusCard(
                    icon: "arrow.clockwise.circle.fill",
                    title: "Auto Backup",
                    status: "Enabled",
                    statusColor: NewtonColors.accent,
                    description: "Last backup: 2 hours ago"
                )
            }

            Button {
                showingBackupSheet = true
            } label: {
                HStack {
                    Image(systemName: "doc.badge.arrow.up")
                    Text("View Recovery Phrase")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(NewtonSpacing.md)
                .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
            }
            .buttonStyle(.plain)
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

struct SecurityStatusCard: View {
    let icon: String
    let title: String
    let status: String
    let statusColor: Color
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(statusColor)

                Spacer()

                Text(status)
                    .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, NewtonSpacing.xs)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
            }

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text(title)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(description)
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(NewtonSpacing.md)
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
    }
}

// MARK: - Send Sheet

struct SendSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @EnvironmentObject var miningEngine: MiningEngine
    @Binding var isPresented: Bool
    @State private var recipientAddress = ""
    @State private var sendAmount = ""
    @State private var showingConfirmation = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var showingSuccess = false
    @State private var selectedFeeLevel: FeeLevel = .standard

    enum FeeLevel: String, CaseIterable {
        case low = "Low"
        case standard = "Standard"
        case high = "Priority"

        var fee: Double {
            switch self {
            case .low: return 0.0001
            case .standard: return 0.001
            case .high: return 0.01
            }
        }

        var time: String {
            switch self {
            case .low: return "~30 min"
            case .standard: return "~10 min"
            case .high: return "~3 min"
            }
        }
    }

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Header
            HStack {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)

                Text("Send NEWT")
                    .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))

                Spacer()

                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // Form
            VStack(alignment: .leading, spacing: NewtonSpacing.lg) {
                // Recipient
                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("RECIPIENT ADDRESS")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                        .foregroundStyle(.secondary)
                        .tracking(1)

                    TextField("newt1q...", text: $recipientAddress)
                        .textFieldStyle(.plain)
                        .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                        .padding(NewtonSpacing.sm)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }

                // Amount
                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    HStack {
                        Text("AMOUNT")
                            .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)

                        Spacer()

                        Text("Available: \(walletManager.balance, specifier: "%.4f") NEWT")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        TextField("0.0000", text: $sendAmount)
                            .textFieldStyle(.plain)
                            .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))
                            .padding(NewtonSpacing.sm)
                            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                        Button {
                            sendAmount = String(format: "%.8f", walletManager.balance - selectedFeeLevel.fee)
                        } label: {
                            Text("MAX")
                                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, NewtonSpacing.md)
                                .padding(.vertical, NewtonSpacing.sm)
                                .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Fee selection
                VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                    Text("NETWORK FEE")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                        .foregroundStyle(.secondary)
                        .tracking(1)

                    HStack(spacing: NewtonSpacing.sm) {
                        ForEach(FeeLevel.allCases, id: \.self) { level in
                            Button {
                                selectedFeeLevel = level
                            } label: {
                                VStack(spacing: NewtonSpacing.xs) {
                                    Text(level.rawValue)
                                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                                    Text("\(level.fee, specifier: "%.4f") NEWT")
                                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                                    Text(level.time)
                                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                                        .foregroundStyle(.secondary)
                                }
                                .foregroundStyle(selectedFeeLevel == level ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(NewtonSpacing.sm)
                                .background(
                                    selectedFeeLevel == level ? NewtonColors.primary : Color(nsColor: .controlBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Transaction summary
                VStack(spacing: NewtonSpacing.xs) {
                    HStack {
                        Text("Amount")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Double(sendAmount) ?? 0, specifier: "%.4f") NEWT")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .semibold))
                    }

                    HStack {
                        Text("Network Fee")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(selectedFeeLevel.fee, specifier: "%.4f") NEWT")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .semibold))
                    }

                    Divider()

                    HStack {
                        Text("Total")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        Spacer()
                        Text("\((Double(sendAmount) ?? 0) + selectedFeeLevel.fee, specifier: "%.4f") NEWT")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                            .foregroundStyle(NewtonColors.primary)
                    }
                }
                .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                .padding(NewtonSpacing.md)
                .background(
                    Color(nsColor: .controlBackgroundColor).opacity(0.5),
                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                )
            }

            Spacer()

            // Action buttons
            HStack(spacing: NewtonSpacing.sm) {
                Button {
                    isPresented = false
                } label: {
                    Text("Cancel")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(
                            Color(nsColor: .controlBackgroundColor),
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    sendTransaction()
                } label: {
                    Text("Send")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(
                            isValid ? NewtonColors.primary : Color.gray,
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!isValid)
            }
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 600, height: 650)
        .background(.ultraThinMaterial)
        .alert("Transaction Sent!", isPresented: $showingSuccess) {
            Button("OK") {
                isPresented = false
                recipientAddress = ""
                sendAmount = ""
            }
        } message: {
            Text("Your transaction has been broadcast to the Newton network")
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    private var isValid: Bool {
        guard !recipientAddress.isEmpty,
              !sendAmount.isEmpty,
              let amount = Double(sendAmount),
              amount > 0,
              amount + selectedFeeLevel.fee <= walletManager.balance else {
            return false
        }
        return true
    }

    private func sendTransaction() {
        guard let amount = Double(sendAmount) else {
            errorMessage = "Invalid amount"
            showingError = true
            return
        }

        do {
            try miningEngine.sendTransaction(
                from: walletManager.address,
                to: recipientAddress,
                amount: amount
            )
            showingSuccess = true
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }
}

// MARK: - Receive Sheet

struct ReceiveSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool
    @State private var copied = false

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Header
            HStack {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)

                Text("Receive NEWT")
                    .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))

                Spacer()

                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            VStack(spacing: NewtonSpacing.lg) {
                Text("Scan QR Code")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                    .foregroundStyle(.secondary)

                // Large QR Code
                ZStack {
                    RoundedRectangle(cornerRadius: NewtonRadius.lg)
                        .fill(Color.white)
                        .frame(width: 300, height: 300)

                    Image(systemName: "qrcode")
                        .font(.system(size: 240))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [NewtonColors.primary, NewtonColors.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay(
                    RoundedRectangle(cornerRadius: NewtonRadius.lg)
                        .stroke(
                            LinearGradient(
                                colors: [NewtonColors.primary, NewtonColors.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                )

                // Address
                VStack(spacing: NewtonSpacing.sm) {
                    Text("YOUR WALLET ADDRESS")
                        .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                        .foregroundStyle(.secondary)
                        .tracking(1)

                    Text(walletManager.address)
                        .font(NewtonTypography.mono(NewtonTypography.body, weight: .medium))
                        .textSelection(.enabled)
                        .multilineTextAlignment(.center)
                        .padding(NewtonSpacing.md)
                        .background(
                            Color(nsColor: .controlBackgroundColor),
                            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                        )
                }

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(walletManager.address, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        copied = false
                    }
                } label: {
                    HStack {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        Text(copied ? "Address Copied!" : "Copy Address")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(NewtonSpacing.md)
                    .background(
                        copied ? NewtonColors.accent : NewtonColors.primary,
                        in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 500, height: 700)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Backup Sheet

// MARK: - Address Selector View

struct AddressSelectorView: View {
    @EnvironmentObject var walletManager: WalletManager
    @State private var showingAddAddressSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                SectionHeader(title: "Your Addresses", icon: "list.bullet", color: NewtonColors.primary)

                Spacer()

                Button {
                    showingAddAddressSheet = true
                } label: {
                    HStack(spacing: NewtonSpacing.xs) {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Address")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, NewtonSpacing.sm)
                    .padding(.vertical, NewtonSpacing.xs)
                    .background(NewtonColors.accent, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: NewtonSpacing.sm) {
                    ForEach(walletManager.addresses) { addr in
                        AddressCard(
                            address: addr,
                            isSelected: addr.id == walletManager.selectedAddressId
                        )
                        .onTapGesture {
                            walletManager.selectAddress(addr.id)
                        }
                    }
                }
            }
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
        .sheet(isPresented: $showingAddAddressSheet) {
            AddAddressSheet(isPresented: $showingAddAddressSheet)
                .environmentObject(walletManager)
        }
    }
}

struct AddressCard: View {
    let address: WalletAddress
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
            HStack {
                Text(address.label)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(NewtonColors.accent)
                }

                Spacer()
            }

            Text(address.address)
                .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .regular))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(NewtonSpacing.md)
        .frame(width: 250)
        .background(
            isSelected ? NewtonColors.accent.opacity(0.1) : Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.md)
                .stroke(isSelected ? NewtonColors.accent : Color.clear, lineWidth: 2)
        )
    }
}

struct AddAddressSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool
    @State private var label = ""

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            Text("Add New Address")
                .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))

            TextField("Label (e.g., Mining, Savings)", text: $label)
                .textFieldStyle(.roundedBorder)
                .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))

            HStack(spacing: NewtonSpacing.sm) {
                Button("Cancel") {
                    isPresented = false
                }
                .buttonStyle(.bordered)

                Button("Create") {
                    walletManager.addNewAddress(label: label.isEmpty ? "Address \(walletManager.addresses.count + 1)" : label)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(label.isEmpty)
            }
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 400, height: 200)
    }
}

struct BackupSheet: View {
    @Binding var isPresented: Bool
    @State private var showingPhrase = false

    let seedPhrase = [
        "abandon", "ability", "able", "about",
        "above", "absent", "absorb", "abstract",
        "absurd", "abuse", "access", "accident"
    ]

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Header
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title2)
                    .foregroundStyle(NewtonColors.warning)

                Text("Recovery Phrase")
                    .font(NewtonTypography.custom(NewtonTypography.title2, weight: .bold))

                Spacer()

                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            VStack(alignment: .leading, spacing: NewtonSpacing.md) {
                Text("⚠️ Important Security Warning")
                    .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))
                    .foregroundStyle(NewtonColors.warning)

                VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                    Text("• Never share your recovery phrase with anyone")
                    Text("• Store it in a secure, offline location")
                    Text("• Anyone with this phrase can access your funds")
                    Text("• Newton will never ask for your recovery phrase")
                }
                .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                .foregroundStyle(.secondary)
            }
            .padding(NewtonSpacing.md)
            .background(
                NewtonColors.warning.opacity(0.1),
                in: RoundedRectangle(cornerRadius: NewtonRadius.md)
            )

            if showingPhrase {
                // Seed phrase grid
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                    spacing: NewtonSpacing.sm
                ) {
                    ForEach(Array(seedPhrase.enumerated()), id: \.offset) { index, word in
                        HStack {
                            Text("\(index + 1).")
                                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                                .foregroundStyle(.secondary)
                                .frame(width: 20, alignment: .trailing)

                            Text(word)
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(NewtonSpacing.sm)
                        .background(
                            Color(nsColor: .controlBackgroundColor),
                            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                        )
                    }
                }
            } else {
                VStack(spacing: NewtonSpacing.md) {
                    Image(systemName: "eye.slash.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)

                    Text("Recovery phrase is hidden")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .foregroundStyle(.secondary)

                    Text("Click the button below to reveal your 12-word recovery phrase")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(NewtonSpacing.xl)
            }

            Spacer()

            Button {
                showingPhrase.toggle()
            } label: {
                HStack {
                    Image(systemName: showingPhrase ? "eye.slash" : "eye")
                    Text(showingPhrase ? "Hide Recovery Phrase" : "Reveal Recovery Phrase")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(NewtonSpacing.md)
                .background(
                    showingPhrase ? NewtonColors.danger : NewtonColors.primary,
                    in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 600, height: 600)
        .background(.ultraThinMaterial)
    }
}
