import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @EnvironmentObject var walletManager: WalletManager
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var selectedTab: SettingsTab = .general

    enum SettingsTab: String, CaseIterable {
        case general = "General"
        case mining = "Mining"
        case wallet = "Wallet"
        case network = "Network"
        case pool = "Pool"
        case storage = "Storage"
        case spv = "SPV"
        case about = "About"

        var icon: String {
            switch self {
            case .general: return "gearshape.fill"
            case .mining: return "cpu"
            case .wallet: return "wallet.pass.fill"
            case .network: return "network"
            case .pool: return "person.3.fill"
            case .storage: return "internaldrive.fill"
            case .spv: return "arrow.down.circle.fill"
            case .about: return "info.circle.fill"
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(SettingsTab.allCases, id: \.self, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationTitle("Settings")
        } detail: {
            ScrollView {
                VStack(spacing: NewtonSpacing.lg) {
                    // Header
                    SettingsHeader(selectedTab: selectedTab)

                    // Content
                    switch selectedTab {
                    case .general:
                        GeneralSettings()
                    case .mining:
                        MiningSettings()
                    case .wallet:
                        WalletSettings()
                    case .network:
                        NetworkSettings()
                    case .pool:
                        PoolSettings()
                    case .storage:
                        StorageSettings()
                    case .spv:
                        SPVSettings()
                    case .about:
                        AboutSettings()
                    }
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
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

// MARK: - Settings Header

struct SettingsHeader: View {
    let selectedTab: SettingsView.SettingsTab

    var body: some View {
        HStack(alignment: .top) {
            Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text(selectedTab.rawValue.uppercased())
                    .font(NewtonTypography.display(NewtonTypography.title2, weight: .black))
                    .foregroundStyle(NewtonColors.primaryGradient)
                    .tracking(1)

                Text(headerDescription)
                    .font(NewtonTypography.custom(NewtonTypography.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }

    private var headerDescription: String {
        switch selectedTab {
        case .general: return "Appearance & System Preferences"
        case .mining: return "Mining Performance & Safety"
        case .wallet: return "Wallet Addresses & Security"
        case .network: return "P2P Network Configuration"
        case .pool: return "Mining Pool Settings"
        case .storage: return "Blockchain Data & Pruning"
        case .spv: return "Simplified Payment Verification"
        case .about: return "App Information & Links"
        }
    }
}

// MARK: - General Settings

struct GeneralSettings: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var notificationManager: NotificationManager
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Appearance
            SettingsSection(icon: "paintpalette.fill", title: "Appearance") {
                HStack {
                    Text("Theme")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                    Spacer()

                    Picker("", selection: $themeManager.currentTheme) {
                        ForEach(ThemeManager.Theme.allCases, id: \.self) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 250)
                }
            }

            // Notifications
            SettingsSection(icon: "bell.fill", title: "Notifications") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle(isOn: Binding(
                        get: { notificationManager.notificationsEnabled },
                        set: { enabled in
                            if enabled {
                                notificationManager.requestAuthorization()
                            }
                        }
                    )) {
                        HStack {
                            Text("Enable Notifications")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()
                        }
                    }
                    .toggleStyle(.switch)

                    if notificationManager.notificationsEnabled {
                        Divider()

                        Toggle("Block Found Alerts", isOn: $notificationManager.blockFoundNotifications)
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                            .toggleStyle(.switch)

                        Toggle("Peer Connection Alerts", isOn: $notificationManager.peerConnectNotifications)
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                            .toggleStyle(.switch)

                        Toggle("Transaction Alerts", isOn: $notificationManager.transactionNotifications)
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                            .toggleStyle(.switch)
                    }
                }
            }

            // System
            SettingsSection(icon: "macwindow", title: "System") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle("Launch at Login", isOn: $launchAtLogin)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)

                    Toggle("Show Menu Bar Icon", isOn: $showMenuBarIcon)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)
                }
            }
        }
    }
}

// MARK: - Mining Settings

struct MiningSettings: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Performance
            SettingsSection(icon: "bolt.fill", title: "Performance") {
                VStack(spacing: NewtonSpacing.md) {
                    HStack {
                        Text("CPU Threads")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        Stepper(value: $miningEngine.cpuThreads, in: 1...ProcessInfo.processInfo.processorCount) {
                            Text("\(miningEngine.cpuThreads) / \(ProcessInfo.processInfo.processorCount)")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(NewtonColors.primary)
                        }
                    }

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            Text("Use Neural Engine")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Text("Leverage Apple Silicon ANE for 2-3x performance boost")
                                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Toggle("", isOn: $miningEngine.useNeuralEngine)
                            .toggleStyle(.switch)
                    }
                }
            }

            // Safety
            SettingsSection(icon: "shield.fill", title: "Safety") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle("Auto-Pause on Battery", isOn: $miningEngine.autoPauseOnBattery)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)

                    Toggle("Enable Thermal Throttling", isOn: $miningEngine.enableThermalThrottling)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)

                    Divider()

                    HStack {
                        Text("Max Temperature")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        Stepper(value: $miningEngine.maxTemperature, in: 60...90, step: 5) {
                            Text("\(Int(miningEngine.maxTemperature))°C")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(miningEngine.maxTemperature > 80 ? NewtonColors.danger : NewtonColors.accent)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Wallet Settings

struct WalletSettings: View {
    @EnvironmentObject var walletManager: WalletManager
    @State private var showingBackupSheet = false
    @State private var showingImportSheet = false
    @State private var showingNewAddressSheet = false

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Addresses
            SettingsSection(icon: "rectangle.stack.fill", title: "Wallet Addresses") {
                VStack(spacing: NewtonSpacing.sm) {
                    ForEach(walletManager.addresses) { walletAddress in
                        addressRow(for: walletAddress)
                    }

                    newAddressButton
                }
            }

            // Backup & Security
            SettingsSection(icon: "lock.shield.fill", title: "Backup & Security") {
                backupSecurityButtons
            }

            // Network
            SettingsSection(icon: "network", title: "Network") {
                networkPicker
            }
        }
        .sheet(isPresented: $showingNewAddressSheet) {
            NewAddressSheet(isPresented: $showingNewAddressSheet)
                .environmentObject(walletManager)
        }
        .sheet(isPresented: $showingBackupSheet) {
            WalletBackupSheet(isPresented: $showingBackupSheet)
                .environmentObject(walletManager)
        }
        .sheet(isPresented: $showingImportSheet) {
            WalletImportSheet(isPresented: $showingImportSheet)
                .environmentObject(walletManager)
        }
    }

    private func addressRow(for walletAddress: WalletAddress) -> some View {
        HStack(spacing: NewtonSpacing.md) {
            VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                Text(walletAddress.label)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                Text(String(walletAddress.address.prefix(32)) + "...")
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if walletManager.selectedAddressId == walletAddress.id {
                HStack(spacing: NewtonSpacing.xs) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(NewtonColors.accent)
                    Text("Active")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.accent)
                }
            } else {
                Button {
                    walletManager.selectAddress(walletAddress.id)
                } label: {
                    Text("Use")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, NewtonSpacing.sm)
                        .padding(.vertical, NewtonSpacing.xs)
                        .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NewtonSpacing.md)
        .background(
            walletManager.selectedAddressId == walletAddress.id
                ? NewtonColors.accent.opacity(0.1)
                : Color(nsColor: .controlBackgroundColor).opacity(0.3),
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
    }

    private var newAddressButton: some View {
        Button {
            showingNewAddressSheet = true
        } label: {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Add New Address")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
            }
            .foregroundStyle(NewtonColors.primary)
            .frame(maxWidth: .infinity)
            .padding(NewtonSpacing.md)
            .background(
                NewtonColors.primary.opacity(0.1),
                in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
            )
        }
        .buttonStyle(.plain)
    }

    private var backupSecurityButtons: some View {
        HStack(spacing: NewtonSpacing.md) {
            Button {
                showingBackupSheet = true
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.up.fill")
                    Text("Backup Wallet")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(NewtonSpacing.md)
                .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
            }
            .buttonStyle(.plain)

            Button {
                showingImportSheet = true
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.down.fill")
                    Text("Import Wallet")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                }
                .foregroundStyle(NewtonColors.primary)
                .frame(maxWidth: .infinity)
                .padding(NewtonSpacing.md)
                .background(
                    NewtonColors.primary.opacity(0.1),
                    in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var networkPicker: some View {
        HStack {
            Text("Network")
                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

            Spacer()

            Picker("", selection: .constant("Mainnet")) {
                Text("Mainnet").tag("Mainnet")
                Text("Testnet").tag("Testnet")
            }
            .pickerStyle(.segmented)
            .frame(width: 200)
            .disabled(true)
        }
    }
}

// MARK: - Network Settings

struct NetworkSettings: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var peerHost = ""
    @State private var peerPort = "8333"

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // P2P Network
            SettingsSection(icon: "network", title: "P2P Network") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle(isOn: Binding(
                        get: { miningEngine.isNetworkEnabled },
                        set: { enabled in
                            if enabled {
                                miningEngine.startNetwork()
                            } else {
                                miningEngine.stopNetwork()
                            }
                        }
                    )) {
                        HStack {
                            Text("Enable P2P Network")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()
                        }
                    }
                    .toggleStyle(.switch)

                    Toggle(isOn: Binding(
                        get: { miningEngine.autoStartNetwork },
                        set: { enabled in
                            miningEngine.toggleAutoStartNetwork(enabled: enabled)
                        }
                    )) {
                        HStack {
                            Text("Auto-Start Network on Launch")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()

                            Text("Port \(miningEngine.networkPort) will open automatically")
                                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)

                    Divider()

                    HStack {
                        Text("Listening Port")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        Text("\(miningEngine.networkPort)")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                            .foregroundStyle(NewtonColors.primary)
                    }

                    HStack {
                        Text("Connected Peers")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        HStack(spacing: NewtonSpacing.xs) {
                            Circle()
                                .fill(miningEngine.peerCount > 0 ? NewtonColors.accent : Color.gray)
                                .frame(width: 8, height: 8)

                            Text("\(miningEngine.peerCount)")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(miningEngine.peerCount > 0 ? NewtonColors.accent : .secondary)
                        }
                    }
                }
            }

            // Connect to Peer
            SettingsSection(icon: "person.badge.plus.fill", title: "Connect to Peer") {
                VStack(spacing: NewtonSpacing.md) {
                    VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                        Text("PEER IP ADDRESS")
                            .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)

                        TextField("192.168.1.100", text: $peerHost)
                            .textFieldStyle(.plain)
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                            .padding(NewtonSpacing.sm)
                            .background(
                                Color(nsColor: .controlBackgroundColor),
                                in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                            )
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            Text("PORT")
                                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                                .foregroundStyle(.secondary)
                                .tracking(1)

                            TextField("8333", text: $peerPort)
                                .textFieldStyle(.plain)
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                                .padding(NewtonSpacing.sm)
                                .background(
                                    Color(nsColor: .controlBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                )
                        }
                        .frame(width: 120)

                        Spacer()

                        Button {
                            if !peerHost.isEmpty, let port = UInt16(peerPort) {
                                miningEngine.connectToPeer(host: peerHost, port: port)
                                peerHost = ""
                            }
                        } label: {
                            Text("Connect")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, NewtonSpacing.lg)
                                .padding(.vertical, NewtonSpacing.sm)
                                .background(
                                    (peerHost.isEmpty || !miningEngine.isNetworkEnabled) ? Color.gray : NewtonColors.accent,
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(peerHost.isEmpty || !miningEngine.isNetworkEnabled)
                    }

                    if miningEngine.peerCount > 0 {
                        Button {
                            miningEngine.disconnectAllPeers()
                        } label: {
                            Text("Disconnect All Peers")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                                .foregroundStyle(NewtonColors.danger)
                                .frame(maxWidth: .infinity)
                                .padding(NewtonSpacing.sm)
                                .background(
                                    NewtonColors.danger.opacity(0.1),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Peer Discovery
            SettingsSection(icon: "antenna.radiowaves.left.and.right", title: "Peer Discovery") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle(isOn: Binding(
                        get: { miningEngine.isPeerDiscoveryEnabled },
                        set: { enabled in
                            miningEngine.togglePeerDiscovery(enabled: enabled)
                        }
                    )) {
                        HStack {
                            Text("Enable Peer Discovery")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()
                        }
                    }
                    .toggleStyle(.switch)

                    Divider()

                    VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                        Text("DISCOVERY SERVER URL")
                            .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)

                        TextField("https://your-server.com", text: Binding(
                            get: { miningEngine.discoveryServerURL },
                            set: { miningEngine.discoveryServerURL = $0 }
                        ))
                            .textFieldStyle(.plain)
                            .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                            .padding(NewtonSpacing.sm)
                            .background(
                                Color(nsColor: .controlBackgroundColor),
                                in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                            )
                            .disabled(!miningEngine.isPeerDiscoveryEnabled)
                    }

                    Button {
                        miningEngine.updateDiscoveryServer(url: miningEngine.discoveryServerURL)
                    } label: {
                        Text("Apply Changes")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, NewtonSpacing.sm)
                            .background(
                                miningEngine.isPeerDiscoveryEnabled ? NewtonColors.accent : Color.gray,
                                in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!miningEngine.isPeerDiscoveryEnabled)

                    HStack {
                        Text("Discovery Status")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        HStack(spacing: NewtonSpacing.xs) {
                            Circle()
                                .fill(miningEngine.isPeerDiscoveryActive ? NewtonColors.accent : Color.gray)
                                .frame(width: 8, height: 8)

                            Text(miningEngine.isPeerDiscoveryActive ? "Active" : "Inactive")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(miningEngine.isPeerDiscoveryActive ? NewtonColors.accent : .secondary)
                        }
                    }

                    if miningEngine.discoveredPeersCount > 0 {
                        HStack {
                            Text("Discovered Peers")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()

                            Text("\(miningEngine.discoveredPeersCount)")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(NewtonColors.primary)
                        }
                    }

                    // Default servers
                    VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                        Text("QUICK SELECT")
                            .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.secondary)
                            .tracking(1)

                        VStack(spacing: 4) {
                            Button {
                                miningEngine.updateDiscoveryServer(url: "https://diplomatic-growth-production.up.railway.app")
                            } label: {
                                HStack {
                                    Text("Railway (Default)")
                                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .medium))
                                    Spacer()
                                    if miningEngine.discoveryServerURL == "https://diplomatic-growth-production.up.railway.app" {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(NewtonColors.accent)
                                    }
                                }
                                .padding(NewtonSpacing.xs)
                            }
                            .buttonStyle(.plain)
                            .disabled(!miningEngine.isPeerDiscoveryEnabled)

                            Button {
                                miningEngine.updateDiscoveryServer(url: "http://localhost:5001")
                            } label: {
                                HStack {
                                    Text("Local Server (Development)")
                                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .medium))
                                    Spacer()
                                    if miningEngine.discoveryServerURL == "http://localhost:5001" {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(NewtonColors.accent)
                                    }
                                }
                                .padding(NewtonSpacing.xs)
                            }
                            .buttonStyle(.plain)
                            .disabled(!miningEngine.isPeerDiscoveryEnabled)
                        }
                        .padding(NewtonSpacing.sm)
                        .background(
                            Color(nsColor: .controlBackgroundColor).opacity(0.5),
                            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Pool Settings

struct PoolSettings: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Pool Mining
            SettingsSection(icon: "person.3.fill", title: "Mining Pool") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle(isOn: $miningEngine.poolMiningEnabled) {
                        HStack {
                            Text("Enable Pool Mining")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()
                        }
                    }
                    .toggleStyle(.switch)
                    .onChange(of: miningEngine.poolMiningEnabled) {
                        if miningEngine.poolMiningEnabled {
                            miningEngine.connectToPool()
                        } else {
                            miningEngine.disconnectFromPool()
                        }
                    }

                    if miningEngine.poolMiningEnabled {
                        Divider()

                        HStack {
                            Text("Status")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()

                            HStack(spacing: NewtonSpacing.xs) {
                                Circle()
                                    .fill(miningEngine.poolConnected ? NewtonColors.accent : Color.gray)
                                    .frame(width: 8, height: 8)

                                Text(miningEngine.poolConnected ? "Connected" : "Disconnected")
                                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                    .foregroundStyle(miningEngine.poolConnected ? NewtonColors.accent : .secondary)
                            }
                        }
                    }
                }
            }

            if miningEngine.poolMiningEnabled {
                // Pool Configuration
                SettingsSection(icon: "gearshape.fill", title: "Pool Configuration") {
                    VStack(spacing: NewtonSpacing.md) {
                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            Text("POOL ADDRESS")
                                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                                .foregroundStyle(.secondary)
                                .tracking(1)

                            TextField("pool.newton.network", text: $miningEngine.poolAddress)
                                .textFieldStyle(.plain)
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                                .padding(NewtonSpacing.sm)
                                .background(
                                    Color(nsColor: .controlBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                )
                        }

                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            Text("POOL PORT")
                                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                                .foregroundStyle(.secondary)
                                .tracking(1)

                            TextField("8334", value: $miningEngine.poolPort, format: .number)
                                .textFieldStyle(.plain)
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .regular))
                                .padding(NewtonSpacing.sm)
                                .background(
                                    Color(nsColor: .controlBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                )
                                .frame(width: 120)
                        }
                    }
                }

                // Pool Statistics
                SettingsSection(icon: "chart.bar.fill", title: "Pool Statistics") {
                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible())],
                        spacing: NewtonSpacing.md
                    ) {
                        PoolStatCard(
                            label: "Balance",
                            value: String(format: "%.4f NEWT", miningEngine.poolBalance),
                            color: NewtonColors.warning
                        )

                        PoolStatCard(
                            label: "Shares Submitted",
                            value: String(miningEngine.sharesSubmitted),
                            color: NewtonColors.primary
                        )

                        PoolStatCard(
                            label: "Shares Accepted",
                            value: String(miningEngine.sharesAccepted),
                            color: NewtonColors.accent
                        )

                        if miningEngine.sharesSubmitted > 0 {
                            let rate = Double(miningEngine.sharesAccepted) / Double(miningEngine.sharesSubmitted) * 100
                            PoolStatCard(
                                label: "Accept Rate",
                                value: String(format: "%.1f%%", rate),
                                color: rate > 95 ? NewtonColors.accent : NewtonColors.warning
                            )
                        }
                    }
                }
            }
        }
    }
}

struct PoolStatCard: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
            Text(label)
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                .foregroundStyle(.secondary)

            Text(value)
                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NewtonSpacing.md)
        .background(
            color.opacity(0.1),
            in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
        )
    }
}

// MARK: - Storage Settings

struct StorageSettings: View {
    @EnvironmentObject var miningEngine: MiningEngine
    @State private var showClearBlockchainAlert = false

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // Blockchain Storage
            SettingsSection(icon: "internaldrive.fill", title: "Blockchain Storage") {
                VStack(spacing: NewtonSpacing.md) {
                    HStack {
                        Text("Storage Used")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        Text(ByteCountFormatter.string(fromByteCount: Int64(miningEngine.storageSize), countStyle: .file))
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                            .foregroundStyle(NewtonColors.primary)
                    }

                    HStack {
                        Text("Total Blocks")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        Text("\(miningEngine.allBlocks.count)")
                            .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                            .foregroundStyle(NewtonColors.accent)
                    }

                    Divider()

                    Toggle("Use Custom Storage Location", isOn: $miningEngine.useCustomStorage)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)

                    if miningEngine.useCustomStorage {
                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            Text("STORAGE PATH")
                                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .bold))
                                .foregroundStyle(.secondary)
                                .tracking(1)

                            HStack {
                                TextField("/Volumes/SSD/NewtonData", text: $miningEngine.customStoragePath)
                                    .textFieldStyle(.plain)
                                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                                    .padding(NewtonSpacing.sm)
                                    .background(
                                        Color(nsColor: .controlBackgroundColor),
                                        in: RoundedRectangle(cornerRadius: NewtonRadius.sm)
                                    )

                                Button {
                                    selectStoragePath()
                                } label: {
                                    Text("Choose...")
                                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, NewtonSpacing.sm)
                                        .padding(.vertical, NewtonSpacing.xs)
                                        .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: NewtonSpacing.xs) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(NewtonColors.warning)
                                Text("Changing storage location requires app restart")
                                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Divider()

                    // Clear Blockchain Data Button
                    VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                        HStack(spacing: NewtonSpacing.xs) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(NewtonColors.danger)
                            Text("Danger Zone")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(NewtonColors.danger)
                        }

                        Text("Clear all blockchain data and reset to genesis block. Your wallet address will be preserved.")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                            .foregroundStyle(.secondary)

                        Button {
                            showClearBlockchainAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash.fill")
                                Text("Clear Blockchain Data")
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, NewtonSpacing.sm)
                            .background(NewtonColors.danger, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Blockchain Pruning
            SettingsSection(icon: "scissors", title: "Blockchain Pruning") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle("Enable Automatic Pruning", isOn: $miningEngine.pruningEnabled)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                        .toggleStyle(.switch)

                    if miningEngine.pruningEnabled {
                        Divider()

                        HStack {
                            Text("Keep Recent Blocks")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()

                            Stepper(value: $miningEngine.pruneKeepBlocks, in: 1000...10000, step: 500) {
                                Text("\(miningEngine.pruneKeepBlocks) blocks")
                                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                    .foregroundStyle(NewtonColors.primary)
                            }
                        }

                        if let lastPrune = miningEngine.lastPruneDate {
                            HStack {
                                Text("Last Pruned")
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                                Spacer()

                                Text(lastPrune, style: .relative)
                                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .regular))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {
                            miningEngine.pruneBlockchain()
                        } label: {
                            Text("Prune Now")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(NewtonSpacing.md)
                                .background(
                                    miningEngine.allBlocks.count < miningEngine.pruneKeepBlocks ? Color.gray : NewtonColors.danger,
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(miningEngine.allBlocks.count < miningEngine.pruneKeepBlocks)
                    }
                }
            }
        }
        .onAppear {
            miningEngine.updateStorageStats()
        }
        .alert("Clear Blockchain Data?", isPresented: $showClearBlockchainAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear Data", role: .destructive) {
                miningEngine.clearBlockchainData()
            }
        } message: {
            Text("This will delete all blockchain data and reset to the genesis block. Your wallet address and keys will be preserved. This action cannot be undone.")
        }
    }

    private func selectStoragePath() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select Storage Location"
        panel.message = "Choose where to store blockchain data (preferably on SSD)"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                miningEngine.customStoragePath = url.path
            }
        }
    }
}

// MARK: - SPV Settings

struct SPVSettings: View {
    @EnvironmentObject var miningEngine: MiningEngine

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            // SPV Mode
            SettingsSection(icon: "bolt.horizontal.fill", title: "SPV Mode") {
                VStack(spacing: NewtonSpacing.md) {
                    Toggle(isOn: $miningEngine.spvModeEnabled) {
                        HStack {
                            Text("Enable SPV (Lightweight) Mode")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()
                        }
                    }
                    .toggleStyle(.switch)
                    .onChange(of: miningEngine.spvModeEnabled) {
                        if miningEngine.spvModeEnabled {
                            miningEngine.enableSPVMode()
                        } else {
                            miningEngine.disableSPVMode()
                        }
                    }

                    Divider()

                    HStack {
                        Text("Mode")
                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                        Spacer()

                        HStack(spacing: NewtonSpacing.xs) {
                            Circle()
                                .fill(miningEngine.spvModeEnabled ? NewtonColors.primary : NewtonColors.accent)
                                .frame(width: 8, height: 8)

                            Text(miningEngine.spvModeEnabled ? "SPV Client" : "Full Node")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(miningEngine.spvModeEnabled ? NewtonColors.primary : NewtonColors.accent)
                        }
                    }

                    if miningEngine.spvModeEnabled && miningEngine.spvSyncProgress < 1.0 {
                        VStack(alignment: .leading, spacing: NewtonSpacing.xs) {
                            HStack {
                                Text("Syncing Headers...")
                                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                                    .foregroundStyle(.secondary)

                                Spacer()

                                Text("\(Int(miningEngine.spvSyncProgress * 100))%")
                                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .bold))
                                    .foregroundStyle(NewtonColors.primary)
                            }

                            ProgressView(value: miningEngine.spvSyncProgress)
                                .tint(NewtonColors.primary)
                        }
                    } else if miningEngine.spvModeEnabled {
                        HStack {
                            Text("Headers Synced")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                            Spacer()

                            Text("\(miningEngine.spvHeaderCount)")
                                .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                                .foregroundStyle(NewtonColors.accent)
                        }
                    }
                }
            }

            // Comparison
            SettingsSection(icon: "scale.3d", title: "Full Node vs SPV") {
                HStack(spacing: NewtonSpacing.xl) {
                    // Full Node
                    VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                        HStack(spacing: NewtonSpacing.xs) {
                            Image(systemName: "server.rack")
                                .foregroundStyle(NewtonColors.accent)
                            Text("Full Node")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        }

                        Divider()

                        FeatureRow(icon: "checkmark.circle.fill", text: "Can mine blocks", isEnabled: true)
                        FeatureRow(icon: "checkmark.circle.fill", text: "Full verification", isEnabled: true)
                        FeatureRow(icon: "xmark.circle.fill", text: "Large storage", isEnabled: false)
                        FeatureRow(icon: "xmark.circle.fill", text: "Slow initial sync", isEnabled: false)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NewtonSpacing.md)
                    .background(
                        NewtonColors.accent.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                    )

                    // SPV Mode
                    VStack(alignment: .leading, spacing: NewtonSpacing.sm) {
                        HStack(spacing: NewtonSpacing.xs) {
                            Image(systemName: "bolt.fill")
                                .foregroundStyle(NewtonColors.primary)
                            Text("SPV Mode")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        }

                        Divider()

                        FeatureRow(icon: "xmark.circle.fill", text: "Cannot mine", isEnabled: false)
                        FeatureRow(icon: "checkmark.circle.fill", text: "Fast sync", isEnabled: true)
                        FeatureRow(icon: "checkmark.circle.fill", text: "Minimal storage", isEnabled: true)
                        FeatureRow(icon: "checkmark.circle.fill", text: "Low bandwidth", isEnabled: true)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(NewtonSpacing.md)
                    .background(
                        NewtonColors.primary.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                    )
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String
    let isEnabled: Bool

    var body: some View {
        HStack(spacing: NewtonSpacing.xs) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(isEnabled ? NewtonColors.accent : NewtonColors.danger)

            Text(text)
                .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - About Settings

struct AboutSettings: View {
    @EnvironmentObject var updateManager: UpdateManager

    var body: some View {
        VStack(spacing: NewtonSpacing.xl) {
            VStack(spacing: NewtonSpacing.lg) {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 100)

                VStack(spacing: NewtonSpacing.sm) {
                    Text("NEWTON WALLET")
                        .font(NewtonTypography.display(NewtonTypography.largeTitle, weight: .black))
                        .foregroundStyle(NewtonColors.primaryGradient)
                        .tracking(1)

                    Text("Version \(updateManager.currentVersion)")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                Divider()

                VStack(spacing: NewtonSpacing.xs) {
                    Text("M-Chip Optimized PoW Blockchain")
                        .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))

                    Text("Built with SwiftUI for macOS")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(NewtonSpacing.xl)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))

            // Software Update
            SettingsSection(icon: "arrow.down.circle.fill", title: "Software Update") {
                VStack(spacing: NewtonSpacing.md) {
                    if updateManager.updateAvailable {
                        HStack(spacing: NewtonSpacing.xs) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(NewtonColors.accent)
                            Text("Update Available: v\(updateManager.latestVersion)")
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                                .foregroundStyle(NewtonColors.accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else if !updateManager.errorMessage.isEmpty {
                        HStack(spacing: NewtonSpacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(NewtonColors.accent)
                            Text(updateManager.errorMessage)
                                .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        updateManager.checkForUpdates(manual: true)
                    } label: {
                        HStack {
                            if updateManager.isCheckingForUpdates {
                                ProgressView()
                                    .scaleEffect(0.7)
                                    .frame(width: 16, height: 16)
                                Text("Checking...")
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                            } else {
                                Image(systemName: "arrow.clockwise")
                                Text("Check for Updates")
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(
                            updateManager.isCheckingForUpdates ? Color.gray : NewtonColors.primary,
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(updateManager.isCheckingForUpdates)

                    if updateManager.updateAvailable {
                        Button {
                            updateManager.downloadUpdate()
                        } label: {
                            HStack {
                                Image(systemName: "arrow.down.circle.fill")
                                Text("Download v\(updateManager.latestVersion)")
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(NewtonSpacing.md)
                            .background(NewtonColors.accent, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(spacing: NewtonSpacing.md) {
                LinkButton(title: "View on GitHub", icon: "link", url: "https://github.com/magnacollective/newton-wallet")
                LinkButton(title: "Documentation", icon: "book.fill", url: "https://github.com/magnacollective/newton-wallet#readme")
                LinkButton(title: "Report an Issue", icon: "exclamationmark.bubble.fill", url: "https://github.com/magnacollective/newton-wallet/issues")
            }

            Text("© 2025 Newton Project")
                .font(NewtonTypography.custom(NewtonTypography.caption2, weight: .regular))
                .foregroundStyle(.tertiary)
        }
    }
}

struct LinkButton: View {
    let title: String
    let icon: String
    let url: String

    var body: some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Image(systemName: icon)
                Text(title)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.caption)
            }
            .foregroundStyle(NewtonColors.primary)
            .padding(NewtonSpacing.md)
            .background(
                NewtonColors.primary.opacity(0.1),
                in: RoundedRectangle(cornerRadius: NewtonRadius.md)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings Section

struct SettingsSection<Content: View>: View {
    let icon: String
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack(spacing: NewtonSpacing.sm) {
                Image(systemName: icon)
                    .foregroundStyle(NewtonColors.primary)

                Text(title)
                    .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))
            }

            content
        }
        .padding(NewtonSpacing.lg)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
    }
}

// MARK: - Sheets (keep existing implementations with minor styling updates)

struct WalletBackupSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showingSuccess = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            HStack {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)

                Text("Backup Wallet")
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
                Text("Create a secure backup of your wallet")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .foregroundStyle(.secondary)

                SecureField("Password", text: $password)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .padding(NewtonSpacing.sm)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                SecureField("Confirm Password", text: $confirmPassword)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .padding(NewtonSpacing.sm)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                HStack(spacing: NewtonSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(NewtonColors.warning)
                    Text("Keep your backup file and password safe!")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            HStack(spacing: NewtonSpacing.sm) {
                Button {
                    isPresented = false
                } label: {
                    Text("Cancel")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                }
                .buttonStyle(.plain)

                Button {
                    exportWallet()
                } label: {
                    Text("Export")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(
                            (password.isEmpty || password != confirmPassword) ? Color.gray : NewtonColors.primary,
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )
                }
                .buttonStyle(.plain)
                .disabled(password.isEmpty || password != confirmPassword)
            }
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 500, height: 400)
        .background(.ultraThinMaterial)
        .alert("Success!", isPresented: $showingSuccess) {
            Button("OK") {
                isPresented = false
            }
        } message: {
            Text("Wallet backup saved successfully")
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    private func exportWallet() {
        do {
            let data = try walletManager.exportWallet(password: password)

            let panel = NSSavePanel()
            panel.allowedContentTypes = [.data]
            panel.nameFieldStringValue = "newton-wallet-backup.dat"

            panel.begin { [self] response in
                Task { @MainActor in
                    if response == .OK, let url = panel.url {
                        do {
                            try data.write(to: url)
                            self.showingSuccess = true
                        } catch {
                            self.errorMessage = "Failed to save file"
                            self.showingError = true
                        }
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }
}

struct WalletImportSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool
    @State private var password = ""
    @State private var selectedFileURL: URL?
    @State private var showingSuccess = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            HStack {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)

                Text("Import Wallet")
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
                Text("Import a wallet from backup file")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .foregroundStyle(.secondary)

                Button {
                    selectFile()
                } label: {
                    HStack {
                        Image(systemName: "doc.fill")
                        Text(selectedFileURL?.lastPathComponent ?? "Choose backup file...")
                            .lineLimit(1)
                    }
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(NewtonSpacing.sm)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))
                }
                .buttonStyle(.plain)

                SecureField("Password", text: $password)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .padding(NewtonSpacing.sm)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                HStack(spacing: NewtonSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(NewtonColors.danger)
                    Text("This will replace your current wallet!")
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            HStack(spacing: NewtonSpacing.sm) {
                Button {
                    isPresented = false
                } label: {
                    Text("Cancel")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                }
                .buttonStyle(.plain)

                Button {
                    importWallet()
                } label: {
                    Text("Import")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(
                            (password.isEmpty || selectedFileURL == nil) ? Color.gray : NewtonColors.primary,
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )
                }
                .buttonStyle(.plain)
                .disabled(password.isEmpty || selectedFileURL == nil)
            }
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 500, height: 400)
        .background(.ultraThinMaterial)
        .alert("Success!", isPresented: $showingSuccess) {
            Button("OK") {
                isPresented = false
            }
        } message: {
            Text("Wallet imported successfully")
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    private func selectFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.data]
        panel.allowsMultipleSelection = false

        panel.begin { response in
            if response == .OK {
                selectedFileURL = panel.url
            }
        }
    }

    private func importWallet() {
        guard let url = selectedFileURL else { return }

        do {
            let data = try Data(contentsOf: url)
            try walletManager.importWallet(from: data, password: password)
            showingSuccess = true
        } catch {
            errorMessage = "Failed to import wallet. Check password and file."
            showingError = true
        }
    }
}

struct NewAddressSheet: View {
    @EnvironmentObject var walletManager: WalletManager
    @Binding var isPresented: Bool
    @State private var label = ""

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            HStack {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)

                Text("New Address")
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
                Text("Create a new wallet address")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .foregroundStyle(.secondary)

                TextField("Address Label", text: $label)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .regular))
                    .padding(NewtonSpacing.sm)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.sm))

                Text("You can use multiple addresses for organizing your funds")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .regular))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: NewtonSpacing.sm) {
                Button {
                    isPresented = false
                } label: {
                    Text("Cancel")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                }
                .buttonStyle(.plain)

                Button {
                    walletManager.addNewAddress(label: label.isEmpty ? "Address \(walletManager.addresses.count + 1)" : label)
                    isPresented = false
                } label: {
                    Text("Create")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(NewtonColors.primary, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 500, height: 350)
        .background(.ultraThinMaterial)
    }
}
