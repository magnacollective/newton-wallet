# 🎯 ALL THREE Options - Complete Integration Guide

**Implement all three approaches for maximum flexibility!**

Users can choose:
- ✅ P2P only (100% decentralized)
- ✅ + Local web server (100% decentralized + web)
- ✅ + Railway (centralized convenience viewer)

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Newton Wallet                             │
│                                                               │
│  ┌────────────────────────────────────────────────────┐     │
│  │  Core: P2P Network + Blockchain (Always On)        │     │
│  │  - Mining                                           │     │
│  │  - Block validation                                 │     │
│  │  - Peer discovery                                   │     │
│  │  - Consensus                                        │     │
│  └────────────────┬───────────────────────────────────┘     │
│                   │                                           │
│  ┌────────────────┴───────────────────────────────────┐     │
│  │  Optional Layer 1: Local Web Server                │     │
│  │  - Serves dashboard at :8080                        │     │
│  │  - Reads from local blockchain                      │     │
│  │  - 100% decentralized                               │     │
│  │  Toggle: ON/OFF in Settings                         │     │
│  └────────────────┬───────────────────────────────────┘     │
│                   │                                           │
│  ┌────────────────┴───────────────────────────────────┐     │
│  │  Optional Layer 2: Cloud Sync to Railway           │     │
│  │  - Uploads blockchain every 5 min                   │     │
│  │  - Syncs on new blocks                              │     │
│  │  - Centralized but optional                         │     │
│  │  Toggle: ON/OFF in Settings                         │     │
│  └─────────────────────────────────────────────────────┘     │
└─────────────────────────────────────────────────────────────┘

Friend can access via:
1. Newton Wallet app (P2P connection)
2. http://your-ip:8080 (local web server)
3. https://yourdomain.com (Railway dashboard)
```

---

## 📋 Integration Steps

### Step 1: Add LocalWebServer to Xcode (5 min)

1. **Copy file to Newton/NewtonCore:**
   ```bash
   cp ~/Desktop/NewtonWallet/cloud-deployment/Newton/NewtonCore/LocalWebServer.swift \
      ~/Desktop/NewtonWallet/Newton/NewtonCore/
   ```

2. **Add to Xcode project:**
   - Open `NewtonWallet.xcodeproj`
   - Right-click `Newton/NewtonCore` folder
   - "Add Files to NewtonWallet..."
   - Select `LocalWebServer.swift`
   - Check "Copy items if needed"
   - Check "NewtonWallet" target
   - Click "Add"

---

### Step 2: Update MiningEngine.swift (10 min)

#### 2.1 Add Properties (around line 46)

```swift
// Real blockchain components
private var blockchain: Blockchain!
private var miner: Miner!
private var storage: BlockchainStorage!
private var networkManager: NetworkManager!
private var cloudSync: CloudSync!          // ← ADD
private var localWebServer: LocalWebServer! // ← ADD
```

#### 2.2 Add Published Properties (around line 52)

```swift
// Network state
@Published var isNetworkEnabled = false
@Published var peerCount = 0
@Published var networkPort: UInt16 = 8333

// Local web server state  // ← ADD THESE
@Published var webServerEnabled = false
@Published var webServerPort: UInt16 = 8080
@Published var webServerRunning = false

// Cloud sync state
@Published var cloudSyncEnabled = false
@Published var cloudSyncStatus = "Not configured"
@Published var lastCloudSync: Date?
```

#### 2.3 Initialize in init() (around line 96)

```swift
init() {
    loadBlockchain()
    startUptimeTimer()

    // Initialize cloud sync  // ← ADD
    self.cloudSync = CloudSync()
    self.cloudSyncEnabled = cloudSync.getConfig().autoSync
    updateCloudSyncStatus()

    // Initialize local web server  // ← ADD
    self.localWebServer = LocalWebServer(port: webServerPort, blockchain: blockchain)

    // Listen for wallet address changes
    ...
}
```

#### 2.4 Add Methods (add at end of class, around line 1000)

```swift
// MARK: - Local Web Server

func startWebServer() {
    guard !webServerRunning else {
        print("⚠️  Web server already running")
        return
    }

    do {
        try localWebServer.start()
        webServerRunning = true
        webServerEnabled = true

        print("🌐 Local web server started")
        print("   Dashboard: http://localhost:\(webServerPort)")

        // Get local IP for sharing
        if let localIP = getLocalIP() {
            print("   Share: http://\(localIP):\(webServerPort)")
        }
    } catch {
        print("❌ Failed to start web server: \(error)")
        webServerEnabled = false
        webServerRunning = false
    }
}

func stopWebServer() {
    localWebServer.stop()
    webServerRunning = false
    webServerEnabled = false
    print("⏸️  Local web server stopped")
}

private func getLocalIP() -> String? {
    var address: String?

    var ifaddr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifaddr) == 0 else { return nil }
    guard let firstAddr = ifaddr else { return nil }

    for ifptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
        let interface = ifptr.pointee

        let addrFamily = interface.ifa_addr.pointee.sa_family
        if addrFamily == UInt8(AF_INET) {
            let name = String(cString: interface.ifa_name)
            if name == "en0" {  // WiFi interface
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                           &hostname, socklen_t(hostname.count),
                           nil, socklen_t(0), NI_NUMERICHOST)
                address = String(cString: hostname)
            }
        }
    }
    freeifaddrs(ifaddr)

    return address
}

// MARK: - Cloud Sync

func updateCloudSyncConfig(railwayURL: String, apiKey: String, autoSync: Bool) {
    cloudSync.updateConfig(railwayURL: railwayURL, apiKey: apiKey, autoSync: autoSync)
    cloudSyncEnabled = autoSync

    if autoSync {
        cloudSync.startAutoSync()
    }

    updateCloudSyncStatus()
    print("☁️  Cloud sync configured")
}

func syncToCloudNow() {
    Task {
        await cloudSync.syncNow(blockchain: blockchain)
        await MainActor.run {
            updateCloudSyncStatus()
        }
    }
}

private func updateCloudSyncStatus() {
    cloudSyncStatus = cloudSync.getStatusString()
    lastCloudSync = cloudSync.lastSyncTime
}

func getCloudSyncConfig() -> CloudSync.Config {
    return cloudSync.getConfig()
}
```

#### 2.5 Update Blockchain After New Block (around line 370)

```swift
// Add block to blockchain
do {
    try blockchain.addBlock(block)

    // Update local web server  // ← ADD
    if webServerEnabled {
        localWebServer.updateBlockchain(blockchain)
    }

    // Sync to cloud automatically  // ← ADD
    if cloudSync.getConfig().autoSync {
        cloudSync.syncOnNewBlock(blockchain)
    }

    // DEBUG: Verify coinbase transaction
    if let coinbase = block.transactions.first {
        ...
```

#### 2.6 Also Update After Network Block (around line 915)

```swift
// Validate and add block
try blockchain.addBlock(block)

// Update local web server  // ← ADD
if webServerEnabled {
    localWebServer.updateBlockchain(blockchain)
}

// Sync to cloud if auto-sync enabled  // ← ADD
if cloudSync.getConfig().autoSync {
    cloudSync.syncOnNewBlock(blockchain)
}

// Save blockchain
try? storage.saveBlockchain(blockchain)
```

---

### Step 3: Create Unified Settings View (15 min)

Create or update `Views/NetworkSettingsView.swift`:

```swift
import SwiftUI

struct NetworkSettingsView: View {
    @ObservedObject var miningEngine: MiningEngine

    @State private var showCloudSetup = false
    @State private var showWebServerInfo = false

    var body: some View {
        Form {
            // Section 1: P2P Network (Always On)
            Section(header: Text("🌐 P2P Network (Decentralized)").font(.headline)) {
                HStack {
                    Image(systemName: "network")
                        .foregroundColor(.green)
                    VStack(alignment: .leading) {
                        Text("Status: Active")
                            .font(.subheadline)
                        Text("\(miningEngine.peerCount) peers connected")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                HStack {
                    Text("Port")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(miningEngine.networkPort)")
                        .font(.system(.body, design: .monospaced))
                }

                Text("Core blockchain network. Always enabled. Friends can connect via Newton Wallet app.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Section 2: Local Web Server (Optional - Decentralized)
            Section(header: Text("💻 Local Web Server (Decentralized)").font(.headline)) {
                Toggle("Enable web dashboard", isOn: $miningEngine.webServerEnabled)
                    .onChange(of: miningEngine.webServerEnabled) { enabled in
                        if enabled {
                            miningEngine.startWebServer()
                        } else {
                            miningEngine.stopWebServer()
                        }
                    }

                if miningEngine.webServerRunning {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Server running")
                        }

                        HStack {
                            Text("Local:")
                                .foregroundColor(.secondary)
                            Text("http://localhost:\(miningEngine.webServerPort)")
                                .font(.system(.caption, design: .monospaced))
                        }

                        if let localIP = getLocalIPAddress() {
                            HStack {
                                Text("Share:")
                                    .foregroundColor(.secondary)
                                Text("http://\(localIP):\(miningEngine.webServerPort)")
                                    .font(.system(.caption, design: .monospaced))
                            }

                            Button("Copy Share Link") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString("http://\(localIP):\(miningEngine.webServerPort)", forType: .string)
                            }
                            .buttonStyle(.bordered)
                        }

                        Button("Open in Browser") {
                            if let url = URL(string: "http://localhost:\(miningEngine.webServerPort)") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.vertical, 8)
                }

                Text("Serves dashboard from YOUR node. 100% decentralized. Requires port forwarding for external access.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Button("Setup Instructions") {
                    showWebServerInfo = true
                }
            }

            // Section 3: Cloud Sync (Optional - Centralized)
            Section(header: Text("☁️ Cloud Sync to Railway (Centralized)").font(.headline)) {
                Toggle("Auto-sync to Railway", isOn: $miningEngine.cloudSyncEnabled)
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
                    HStack {
                        Text("Status")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(miningEngine.cloudSyncStatus)
                            .font(.caption)
                            .foregroundColor(.green)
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

                    Button("Configure Railway") {
                        showCloudSetup = true
                    }

                    Button("Sync Now") {
                        miningEngine.syncToCloudNow()
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("⚠️ This is centralized (uses Railway server)")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text("Optional convenience viewer. Network works without it.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Comparison
            Section(header: Text("📊 Comparison")) {
                ComparisonRow(
                    option: "P2P Network",
                    decentralized: true,
                    cost: "$0",
                    access: "Newton Wallet app"
                )

                ComparisonRow(
                    option: "Local Web Server",
                    decentralized: true,
                    cost: "$0",
                    access: "http://your-ip:8080"
                )

                ComparisonRow(
                    option: "Railway Sync",
                    decentralized: false,
                    cost: "$5/month",
                    access: "https://yourdomain.com"
                )
            }
        }
        .navigationTitle("Network Options")
        .sheet(isPresented: $showCloudSetup) {
            CloudSyncSetupView(miningEngine: miningEngine, isPresented: $showCloudSetup)
        }
        .sheet(isPresented: $showWebServerInfo) {
            WebServerSetupView(isPresented: $showWebServerInfo)
        }
    }

    private func isCloudConfigured() -> Bool {
        let config = miningEngine.getCloudSyncConfig()
        return !config.railwayURL.isEmpty && !config.apiKey.isEmpty
    }

    private func getLocalIPAddress() -> String? {
        // Implementation to get local IP
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddr) == 0 else { return nil }
        guard let firstAddr = ifaddr else { return nil }

        for ifptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ifptr.pointee
            let addrFamily = interface.ifa_addr.pointee.sa_family

            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                if name == "en0" {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                               &hostname, socklen_t(hostname.count),
                               nil, socklen_t(0), NI_NUMERICHOST)
                    address = String(cString: hostname)
                }
            }
        }
        freeifaddrs(ifaddr)
        return address
    }
}

struct ComparisonRow: View {
    let option: String
    let decentralized: Bool
    let cost: String
    let access: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(option)
                    .fontWeight(.semibold)
                Spacer()
                Image(systemName: decentralized ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(decentralized ? .green : .orange)
                Text(decentralized ? "Decentralized" : "Centralized")
                    .font(.caption)
                    .foregroundColor(decentralized ? .green : .orange)
            }

            HStack {
                Text("Cost:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(cost)
                    .font(.caption)
            }

            HStack {
                Text("Access:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(access)
                    .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

struct WebServerSetupView: View {
    @Binding var isPresented: Bool

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Local Web Server Setup")
                        .font(.title)
                        .fontWeight(.bold)

                    Group {
                        Text("Step 1: Enable Server")
                            .font(.headline)
                        Text("Toggle 'Enable web dashboard' in settings")
                            .foregroundColor(.secondary)
                    }

                    Group {
                        Text("Step 2: Port Forwarding (Optional)")
                            .font(.headline)
                        Text("To share with friends outside your network:")
                            .foregroundColor(.secondary)
                        Text("1. Open router settings (192.168.1.1)")
                        Text("2. Port Forward: External 8080 → Internal 8080")
                        Text("3. Point to your Mac's IP")
                    }

                    Group {
                        Text("Step 3: Share")
                            .font(.headline)
                        Text("Friends visit: http://your-public-ip:8080")
                            .foregroundColor(.secondary)
                    }

                    Divider()

                    Text("✅ 100% Decentralized")
                        .foregroundColor(.green)
                        .fontWeight(.bold)
                    Text("Dashboard reads from YOUR local node")
                        .foregroundColor(.secondary)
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
        .frame(width: 500, height: 600)
    }
}
```

---

### Step 4: Add to SettingsView.swift

In your existing `Views/SettingsView.swift`, add navigation link:

```swift
NavigationLink(destination: NetworkSettingsView(miningEngine: miningEngine)) {
    Label("Network Options", systemImage: "network")
}
```

---

### Step 5: Copy CloudSync Files

If you haven't already:

```bash
# Copy CloudSync
cp ~/Desktop/NewtonWallet/cloud-deployment/Newton/NewtonCore/CloudSync.swift \
   ~/Desktop/NewtonWallet/Newton/NewtonCore/

# Copy CloudSyncSetupView
cp ~/Desktop/NewtonWallet/cloud-deployment/Views/CloudSyncSetupView.swift \
   ~/Desktop/NewtonWallet/Views/

# Add both to Xcode project
```

---

## ✅ Build and Test

1. **Build project:**
   ```
   Cmd + B
   ```

2. **Run Newton Wallet**

3. **Go to Settings → Network Options**

4. **You'll see three toggles:**
   - ✅ P2P Network (always on)
   - ☑️ Local Web Server (toggle on/off)
   - ☑️ Railway Sync (toggle on/off)

---

## 🎯 How Friends Access Your Network

### Option 1: P2P (Decentralized)
```
Friend installs Newton Wallet
App auto-discovers your node
Blockchain syncs via P2P
✅ 100% decentralized
```

### Option 2: Local Web (Decentralized)
```
You: Enable web server in Settings
You: Port forward 8080
Friend: Visit http://your-ip:8080
✅ 100% decentralized
```

### Option 3: Railway (Centralized)
```
You: Enable Railway sync in Settings
You: Deploy Railway + Vercel (see QUICK_START.md)
Friend: Visit https://yourdomain.com
⚠️ Centralized but convenient
```

### Option 4: All Three! (Recommended)
```
Primary: P2P network (decentralized)
Backup: Local web server (decentralized)
Marketing: Railway (centralized)

If one fails, others still work!
```

---

## 🎨 User Interface Preview

```
Settings → Network Options

┌─────────────────────────────────────────┐
│ 🌐 P2P Network (Decentralized)          │
│ ✅ Status: Active                        │
│ 👥 5 peers connected                     │
│ 🔌 Port: 8333                            │
│ ℹ️  Core network. Always enabled.        │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 💻 Local Web Server (Decentralized)     │
│ ☑️  Enable web dashboard                 │
│ ✅ Server running                        │
│ 📍 Local: http://localhost:8080         │
│ 🌐 Share: http://192.168.1.100:8080    │
│ [Copy Share Link] [Open in Browser]     │
│ ℹ️  100% decentralized. $0 cost.         │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ ☁️ Cloud Sync to Railway (Centralized)  │
│ ☑️  Auto-sync to Railway                 │
│ ✅ Status: Synced 234 blocks • 2m ago   │
│ [Configure Railway] [Sync Now]          │
│ ⚠️  Centralized. Optional. $5/month.     │
└─────────────────────────────────────────┘

📊 Comparison
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
P2P Network
  ✅ Decentralized | $0 | Newton Wallet app
Local Web Server
  ✅ Decentralized | $0 | http://your-ip:8080
Railway Sync
  ⚠️  Centralized | $5/mo | https://yourdomain.com
```

---

## 📚 Next Steps

1. **Build and test locally**
2. **Enable local web server** → test at localhost:8080
3. **Deploy Railway** (optional) → follow QUICK_START.md
4. **Port forward 8080** (optional) → share with friends

---

## 🎉 Result

**You now have ALL THREE options!**

Users can:
- ✅ Connect via P2P (decentralized)
- ✅ Visit local web server (decentralized)
- ✅ Visit Railway dashboard (centralized, optional)

**Maximum flexibility. Maximum decentralization. Maximum awesomeness! 🚀**
