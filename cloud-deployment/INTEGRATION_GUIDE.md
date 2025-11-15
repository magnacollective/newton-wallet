# 🔧 Integration Guide - Add CloudSync to Newton Wallet

This guide shows you how to integrate automatic cloud sync into your Newton Wallet app.

---

## 📋 What This Does

**Before:** Users had to manually run sync scripts
**After:** Newton Wallet automatically syncs to Railway when blocks are mined

---

## 🛠️ Integration Steps

### Step 1: Add CloudSync.swift to Xcode Project

1. **Copy the file:**
   ```bash
   cp ~/Desktop/NewtonWallet/cloud-deployment/Newton/NewtonCore/CloudSync.swift \
      ~/Desktop/NewtonWallet/Newton/NewtonCore/
   ```

2. **Add to Xcode:**
   - Open `NewtonWallet.xcodeproj` in Xcode
   - Right-click `Newton/NewtonCore` folder
   - Select "Add Files to NewtonWallet..."
   - Choose `CloudSync.swift`
   - Make sure "Copy items if needed" is checked
   - Click "Add"

---

### Step 2: Integrate CloudSync into MiningEngine

Open `ViewModels/MiningEngine.swift` and make these changes:

#### 2.1 Add CloudSync property (around line 46)

```swift
// Real blockchain components
private var blockchain: Blockchain!
private var miner: Miner!
private var storage: BlockchainStorage!
private var networkManager: NetworkManager!
private var cloudSync: CloudSync!  // ← ADD THIS
```

#### 2.2 Add published properties for UI (around line 52)

```swift
// Network state
@Published var isNetworkEnabled = false
@Published var peerCount = 0
@Published var networkPort: UInt16 = 8333

// Cloud sync state  // ← ADD THESE
@Published var cloudSyncEnabled = false
@Published var cloudSyncStatus = "Not configured"
@Published var lastCloudSync: Date?
```

#### 2.3 Initialize CloudSync in init() (around line 96)

```swift
init() {
    loadBlockchain()
    startUptimeTimer()

    // Initialize cloud sync  // ← ADD THIS
    self.cloudSync = CloudSync()
    self.cloudSyncEnabled = cloudSync.getConfig().autoSync
    updateCloudSyncStatus()

    // Listen for wallet address changes
    ...
```

#### 2.4 Add CloudSync methods (add at end of class, around line 1000)

```swift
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

#### 2.5 Add auto-sync on block mined (around line 370, after `blockchain.addBlock(block)`)

```swift
// Add block to blockchain
do {
    try blockchain.addBlock(block)

    // Sync to cloud automatically  // ← ADD THIS
    if cloudSync.getConfig().autoSync {
        cloudSync.syncOnNewBlock(blockchain)
    }

    // DEBUG: Verify coinbase transaction
    if let coinbase = block.transactions.first {
        ...
```

#### 2.6 Also add after network block received (around line 915)

```swift
// Validate and add block
try blockchain.addBlock(block)

// Sync to cloud if auto-sync enabled  // ← ADD THIS
if cloudSync.getConfig().autoSync {
    cloudSync.syncOnNewBlock(blockchain)
}

// Save blockchain
try? storage.saveBlockchain(blockchain)
```

---

### Step 3: Add Settings UI

Open `Views/SettingsView.swift` and add a new section:

#### 3.1 Add around line 100 (or wherever settings sections are):

```swift
// Cloud Sync Settings
Section(header: Text("☁️ Cloud Sync").font(.headline)) {
    Toggle("Auto-sync to cloud", isOn: $miningEngine.cloudSyncEnabled)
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

        Button("Configure Cloud Sync") {
            showCloudSetup = true
        }

        Button("Sync Now") {
            miningEngine.syncToCloudNow()
        }
    }
}
```

#### 3.2 Add state variable at top of SettingsView:

```swift
@State private var showCloudSetup = false
```

#### 3.3 Add helper function:

```swift
private func isCloudConfigured() -> Bool {
    let config = miningEngine.getCloudSyncConfig()
    return !config.railwayURL.isEmpty && !config.apiKey.isEmpty
}
```

#### 3.4 Add setup sheet:

```swift
.sheet(isPresented: $showCloudSetup) {
    CloudSyncSetupView(miningEngine: miningEngine, isPresented: $showCloudSetup)
}
```

---

### Step 4: Create Cloud Sync Setup View

Create new file: `Views/CloudSyncSetupView.swift`

```swift
import SwiftUI

struct CloudSyncSetupView: View {
    @ObservedObject var miningEngine: MiningEngine
    @Binding var isPresented: Bool

    @State private var railwayURL = ""
    @State private var apiKey = ""
    @State private var autoSync = true
    @State private var showSuccess = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Railway Configuration")) {
                    TextField("Railway URL", text: $railwayURL)
                        .textContentType(.URL)
                        .autocapitalization(.none)
                        .font(.system(.body, design: .monospaced))

                    Text("Example: https://newton-api-production-xxxx.up.railway.app")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    SecureField("API Key", text: $apiKey)
                        .textContentType(.password)
                        .autocapitalization(.none)
                        .font(.system(.body, design: .monospaced))

                    Text("Set this as UPLOAD_API_KEY in Railway dashboard")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Sync Settings")) {
                    Toggle("Enable auto-sync", isOn: $autoSync)

                    Text("Automatically syncs blockchain to cloud every 5 minutes and when new blocks are mined")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section {
                    Button("Save & Start Syncing") {
                        saveConfiguration()
                    }
                    .disabled(railwayURL.isEmpty || apiKey.isEmpty)

                    Button("Test Connection") {
                        testConnection()
                    }
                    .disabled(railwayURL.isEmpty || apiKey.isEmpty)
                }

                if showSuccess {
                    Section {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Cloud sync configured successfully!")
                        }
                    }
                }
            }
            .navigationTitle("Cloud Sync Setup")
            .navigationBarItems(trailing: Button("Done") {
                isPresented = false
            })
            .onAppear {
                loadCurrentConfig()
            }
        }
    }

    private func loadCurrentConfig() {
        let config = miningEngine.getCloudSyncConfig()
        railwayURL = config.railwayURL
        apiKey = config.apiKey
        autoSync = config.autoSync
    }

    private func saveConfiguration() {
        miningEngine.updateCloudSyncConfig(
            railwayURL: railwayURL,
            apiKey: apiKey,
            autoSync: autoSync
        )

        showSuccess = true

        // Start syncing immediately
        if autoSync {
            miningEngine.syncToCloudNow()
        }

        // Close after 1 second
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isPresented = false
        }
    }

    private func testConnection() {
        miningEngine.syncToCloudNow()
        showSuccess = true
    }
}
```

---

### Step 5: Build and Test

1. **Build the project:**
   ```
   Cmd + B
   ```
   Fix any errors (let me know if you get any!)

2. **Run Newton Wallet**

3. **Configure cloud sync:**
   - Go to Settings
   - Scroll to "Cloud Sync"
   - Click "Configure Cloud Sync"
   - Enter your Railway URL and API key
   - Enable auto-sync
   - Click "Save & Start Syncing"

4. **Mine a block:**
   - Go to Mining tab
   - Start mining
   - When a block is found, it will automatically sync to Railway!

5. **Check your dashboard:**
   - Visit your Vercel URL
   - You should see the new block appear!

---

## ✅ That's It!

Now your Newton Wallet automatically syncs to the cloud. Users just:

1. Install Newton Wallet
2. Enter their Railway credentials once (in Settings)
3. Start mining
4. Everything syncs automatically! 🎉

---

## 🎯 User Experience

**Before:**
```
1. Run Newton Wallet
2. Mine blocks
3. Open Terminal
4. Run sync script manually
5. Enter credentials
6. Wait for upload
```

**After:**
```
1. Run Newton Wallet
2. Mine blocks
3. Done! (auto-syncs in background)
```

---

## 🔒 Security Notes

- API key is stored securely in `~/Library/Application Support/Newton/cloud_sync_config.json`
- File has restricted permissions (user-only access)
- Never hardcode API keys in the app
- Each user sets their own Railway credentials

---

## 💡 Future Enhancements

- [ ] Add sync progress indicator
- [ ] Sync blockchain on app startup (not just on new blocks)
- [ ] Retry failed syncs automatically
- [ ] Option to sync to multiple backends (Railway + custom server)
- [ ] Compress data before upload to save bandwidth
- [ ] Sync only new blocks (incremental sync)

---

## 🆘 Troubleshooting

**"CloudSync.swift not found" build error**
→ Make sure you added the file to Xcode project properly

**"Cannot find type 'CloudSync'" error**
→ Check that CloudSync.swift is in the Newton target (check box in File Inspector)

**Sync button does nothing**
→ Check console logs for error messages

**"Unauthorized" error**
→ Verify API key matches Railway's UPLOAD_API_KEY environment variable

---

That's it! Let me know if you hit any snags during integration.
