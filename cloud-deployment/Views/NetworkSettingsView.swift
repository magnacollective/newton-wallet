import SwiftUI

/// Unified Network Settings - All Three Options
/// 1. P2P Network (always on, decentralized)
/// 2. Local Web Server (optional, decentralized)
/// 3. Railway Cloud Sync (optional, centralized)
struct NetworkSettingsView: View {
    @ObservedObject var miningEngine: MiningEngine

    @State private var showCloudSetup = false
    @State private var showWebServerInfo = false
    @State private var showPortForwardingGuide = false

    var body: some View {
        Form {
            // Section 1: P2P Network (Always On - Decentralized)
            Section(header: Label("P2P Network", systemImage: "network").font(.headline)) {
                HStack {
                    Image(systemName: "circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                    VStack(alignment: .leading) {
                        Text("Status: Active")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("\(miningEngine.peerCount) peers connected")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(.green)
                }

                HStack {
                    Text("Port")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(miningEngine.networkPort)")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.blue)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                            .font(.caption)
                        Text("Core blockchain network")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Text("✅ 100% Decentralized • Always enabled • $0 cost")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text("Friends can connect via Newton Wallet app")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            // Section 2: Local Web Server (Optional - Decentralized)
            Section(header: Label("Local Web Server", systemImage: "desktopcomputer").font(.headline)) {
                Toggle(isOn: $miningEngine.webServerEnabled) {
                    VStack(alignment: .leading) {
                        Text("Enable web dashboard")
                            .fontWeight(.semibold)
                        Text("Serves from YOUR node • 100% decentralized")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: miningEngine.webServerEnabled) { enabled in
                    if enabled {
                        miningEngine.startWebServer()
                    } else {
                        miningEngine.stopWebServer()
                    }
                }

                if miningEngine.webServerRunning {
                    VStack(alignment: .leading, spacing: 12) {
                        // Status
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Server running")
                                .fontWeight(.semibold)
                        }

                        Divider()

                        // Local URL
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Local Access")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .textCase(.uppercase)

                            HStack {
                                Text("http://localhost:\(miningEngine.webServerPort)")
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)

                                Button(action: {
                                    if let url = URL(string: "http://localhost:\(miningEngine.webServerPort)") {
                                        NSWorkspace.shared.open(url)
                                    }
                                }) {
                                    Image(systemName: "arrow.up.right.square")
                                }
                                .buttonStyle(.borderless)
                            }
                        }

                        // Share URL
                        if let localIP = getLocalIPAddress() {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Share with Friends")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .textCase(.uppercase)

                                HStack {
                                    Text("http://\(localIP):\(miningEngine.webServerPort)")
                                        .font(.system(.body, design: .monospaced))
                                        .textSelection(.enabled)

                                    Button(action: {
                                        NSPasteboard.general.clearContents()
                                        NSPasteboard.general.setString("http://\(localIP):\(miningEngine.webServerPort)", forType: .string)
                                    }) {
                                        Image(systemName: "doc.on.doc")
                                    }
                                    .buttonStyle(.borderless)
                                }

                                Text("⚠️ Requires port forwarding for external access")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                            }

                            Button("Port Forwarding Guide") {
                                showPortForwardingGuide = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("✅ 100% Decentralized • $0 cost")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text("Dashboard reads from YOUR local blockchain")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Button("Setup Instructions") {
                    showWebServerInfo = true
                }
            }

            // Section 3: Cloud Sync to Railway (Optional - Centralized)
            Section(header: Label("Cloud Sync to Railway", systemImage: "cloud").font(.headline)) {
                Toggle(isOn: $miningEngine.cloudSyncEnabled) {
                    VStack(alignment: .leading) {
                        Text("Auto-sync to Railway")
                            .fontWeight(.semibold)
                        Text("Uploads to cloud server • Centralized")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: miningEngine.cloudSyncEnabled) { newValue in
                    if newValue && !isCloudConfigured() {
                        showCloudSetup = true
                    } else {
                        let config = miningEngine.getCloudSyncConfig()
                        miningEngine.updateCloudSyncConfig(
                            railwayURL: config.railwayURL,
                            apiKey: config.apiKey,
                            autoSync: newValue
                        )
                    }
                }

                if miningEngine.cloudSyncEnabled {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Status")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(miningEngine.cloudSyncStatus)
                                .font(.caption)
                                .fontWeight(.semibold)
                        }

                        if let lastSync = miningEngine.lastCloudSync {
                            HStack {
                                Text("Last sync")
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(lastSync, style: .relative)
                                    .font(.caption)
                            }
                        }

                        HStack {
                            Button("Configure") {
                                showCloudSetup = true
                            }
                            .buttonStyle(.bordered)

                            Button("Sync Now") {
                                miningEngine.syncToCloudNow()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding()
                    .background(Color(.controlBackgroundColor))
                    .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("⚠️ Centralized (uses Railway server)")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text("Optional convenience viewer • $5/month")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Network works fine without it")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Comparison Table
            Section(header: Text("📊 Options Comparison").font(.headline)) {
                ComparisonRow(
                    option: "P2P Network",
                    decentralized: true,
                    cost: "$0",
                    access: "Newton Wallet app",
                    status: "Always On"
                )

                ComparisonRow(
                    option: "Local Web Server",
                    decentralized: true,
                    cost: "$0",
                    access: "http://your-ip:8080",
                    status: miningEngine.webServerRunning ? "Enabled" : "Disabled"
                )

                ComparisonRow(
                    option: "Railway Sync",
                    decentralized: false,
                    cost: "$5/month",
                    access: "https://yourdomain.com",
                    status: miningEngine.cloudSyncEnabled ? "Enabled" : "Disabled"
                )
            }

            // Help Section
            Section(header: Text("ℹ️ Help & Guides").font(.headline)) {
                Link(destination: URL(string: "file:///Users/cruzflores/Desktop/NewtonWallet/cloud-deployment/ALL_THREE_INTEGRATION.md")!) {
                    Label("Integration Guide", systemImage: "doc.text")
                }

                Link(destination: URL(string: "file:///Users/cruzflores/Desktop/NewtonWallet/cloud-deployment/ARCHITECTURE_COMPARISON.md")!) {
                    Label("Architecture Comparison", systemImage: "chart.bar")
                }

                Button(action: {
                    let guide = """
                    SHARING YOUR NETWORK WITH FRIENDS

                    Option 1: P2P (Decentralized)
                    - Friend installs Newton Wallet
                    - App auto-discovers your node
                    - $0 cost

                    Option 2: Local Web (Decentralized)
                    - Enable web server in Settings
                    - Port forward 8080
                    - Share: http://your-ip:8080
                    - $0 cost

                    Option 3: Railway (Centralized)
                    - Enable Railway sync in Settings
                    - Deploy Railway + Vercel
                    - Share: https://yourdomain.com
                    - $5/month

                    Recommended: Use all three!
                    """

                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(guide, forType: .string)
                }) {
                    Label("Copy Quick Guide", systemImage: "doc.on.doc")
                }
            }
        }
        .navigationTitle("Network Options")
        .sheet(isPresented: $showCloudSetup) {
            CloudSyncSetupView(miningEngine: miningEngine, isPresented: $showCloudSetup)
        }
        .sheet(isPresented: $showWebServerInfo) {
            WebServerSetupView(isPresented: $showWebServerInfo)
        }
        .sheet(isPresented: $showPortForwardingGuide) {
            PortForwardingGuideView(isPresented: $showPortForwardingGuide)
        }
    }

    private func isCloudConfigured() -> Bool {
        let config = miningEngine.getCloudSyncConfig()
        return !config.railwayURL.isEmpty && !config.apiKey.isEmpty
    }

    private func getLocalIPAddress() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddr) == 0 else { return nil }
        guard let firstAddr = ifaddr else { return nil }

        for ifptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ifptr.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family

            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                if name == "en0" || name == "en1" {  // WiFi or Ethernet
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                               &hostname, socklen_t(hostname.count),
                               nil, socklen_t(0), NI_NUMERICHOST)
                    address = String(cString: hostname)
                    if !address!.starts(with: "127.") {
                        break
                    }
                }
            }
        }
        freeifaddrs(ifaddr)
        return address
    }
}

// MARK: - Comparison Row Component

struct ComparisonRow: View {
    let option: String
    let decentralized: Bool
    let cost: String
    let access: String
    let status: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(option)
                    .fontWeight(.semibold)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: decentralized ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(decentralized ? .green : .orange)
                        .font(.caption)
                    Text(decentralized ? "Decentralized" : "Centralized")
                        .font(.caption)
                        .foregroundColor(decentralized ? .green : .orange)
                }
            }

            HStack {
                Label(cost, systemImage: "dollarsign.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Label(status, systemImage: status.contains("On") || status.contains("Enabled") ? "checkmark.circle.fill" : "circle")
                    .font(.caption)
                    .foregroundColor(status.contains("On") || status.contains("Enabled") ? .green : .secondary)
            }

            Text("Access: \(access)")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Web Server Setup View

struct WebServerSetupView: View {
    @Binding var isPresented: Bool

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Local Web Server Setup")
                        .font(.title)
                        .fontWeight(.bold)

                    Group {
                        Label("Step 1: Enable Server", systemImage: "1.circle.fill")
                            .font(.headline)
                        Text("Toggle 'Enable web dashboard' in Network Settings")
                            .foregroundColor(.secondary)
                    }

                    Group {
                        Label("Step 2: Test Locally", systemImage: "2.circle.fill")
                            .font(.headline)
                        Text("Visit http://localhost:8080 in your browser")
                            .foregroundColor(.secondary)
                        Text("You should see the live dashboard!")
                            .foregroundColor(.green)
                    }

                    Group {
                        Label("Step 3: Share (Optional)", systemImage: "3.circle.fill")
                            .font(.headline)
                        Text("To share with friends outside your network:")
                            .foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("A. Port Forwarding:")
                                .fontWeight(.semibold)
                            Text("• Open router settings (usually 192.168.1.1)")
                            Text("• Find 'Port Forwarding' or 'Virtual Server'")
                            Text("• Add rule: External 8080 → Internal 8080")
                            Text("• Point to your Mac's local IP")
                        }
                        .font(.caption)
                        .padding()
                        .background(Color(.controlBackgroundColor))
                        .cornerRadius(8)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("B. Share Link:")
                                .fontWeight(.semibold)
                            Text("• Find your public IP: curl ifconfig.me")
                            Text("• Share: http://YOUR_PUBLIC_IP:8080")
                        }
                        .font(.caption)
                        .padding()
                        .background(Color(.controlBackgroundColor))
                        .cornerRadius(8)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(.green)
                            Text("100% Decentralized")
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                        }

                        Text("✅ Dashboard reads from YOUR local node")
                        Text("✅ No cloud servers required")
                        Text("✅ You control everything")
                        Text("✅ $0 cost")
                    }
                    .font(.caption)
                }
                .padding()
            }
            .navigationTitle("Setup Guide")
            .toolbar {
                ToolbarItem {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
        }
        .frame(width: 600, height: 700)
    }
}

// MARK: - Port Forwarding Guide

struct PortForwardingGuideView: View {
    @Binding var isPresented: Bool

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Port Forwarding Guide")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("Enable external access to your web dashboard")
                        .foregroundColor(.secondary)

                    // Step-by-step guide
                    ForEach(portForwardingSteps, id: \.step) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Step \(item.step): \(item.title)", systemImage: "\(item.step).circle.fill")
                                .font(.headline)

                            ForEach(item.instructions, id: \.self) { instruction in
                                Text("• \(instruction)")
                                    .font(.caption)
                            }
                        }
                        .padding()
                        .background(Color(.controlBackgroundColor))
                        .cornerRadius(8)
                    }

                    Divider()

                    Text("Common Router Brands")
                        .font(.headline)

                    ForEach(routerGuides, id: \.brand) { router in
                        HStack {
                            Text(router.brand)
                                .fontWeight(.semibold)
                            Spacer()
                            Text(router.defaultIP)
                                .font(.system(.caption, design: .monospaced))
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Port Forwarding")
            .toolbar {
                ToolbarItem {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
        }
        .frame(width: 600, height: 700)
    }

    let portForwardingSteps = [
        (step: 1, title: "Find Router IP", instructions: ["Open Terminal", "Run: route -n get default", "Note the 'gateway' IP (usually 192.168.1.1)"]),
        (step: 2, title: "Access Router", instructions: ["Open browser", "Go to router IP", "Login with admin credentials"]),
        (step: 3, title: "Find Port Forwarding", instructions: ["Look for: Port Forwarding, Virtual Server, NAT, or Advanced", "Different routers use different names"]),
        (step: 4, title: "Add Rule", instructions: ["Service: Newton Dashboard", "External Port: 8080", "Internal IP: Your Mac's IP", "Internal Port: 8080", "Protocol: TCP"]),
        (step: 5, title: "Save & Test", instructions: ["Save settings", "Restart router if needed", "Test: http://YOUR_PUBLIC_IP:8080"])
    ]

    let routerGuides = [
        (brand: "Netgear", defaultIP: "192.168.1.1"),
        (brand: "Linksys", defaultIP: "192.168.1.1"),
        (brand: "TP-Link", defaultIP: "192.168.0.1"),
        (brand: "Asus", defaultIP: "192.168.1.1"),
        (brand: "D-Link", defaultIP: "192.168.0.1"),
    ]
}

// MARK: - Preview

#if DEBUG
struct NetworkSettingsView_Previews: PreviewProvider {
    static var previews: some View {
        NetworkSettingsView(miningEngine: MiningEngine())
    }
}
#endif
