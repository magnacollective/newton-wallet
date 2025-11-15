import SwiftUI

/// Cloud Sync Setup View
/// Allows users to configure automatic syncing to Railway
struct CloudSyncSetupView: View {
    @ObservedObject var miningEngine: MiningEngine
    @Binding var isPresented: Bool

    @State private var railwayURL = ""
    @State private var apiKey = ""
    @State private var autoSync = true
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("☁️ Railway Configuration")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Railway API URL")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        TextField("https://your-app.up.railway.app", text: $railwayURL)
                            .textContentType(.URL)
                            .autocapitalization(.none)
                            .font(.system(.body, design: .monospaced))
                            .padding(8)
                            .background(Color(.textBackgroundColor))
                            .cornerRadius(6)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        SecureField("Enter your UPLOAD_API_KEY", text: $apiKey)
                            .textContentType(.password)
                            .autocapitalization(.none)
                            .font(.system(.body, design: .monospaced))
                            .padding(8)
                            .background(Color(.textBackgroundColor))
                            .cornerRadius(6)

                        Text("Set this in Railway → Variables → UPLOAD_API_KEY")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }

                Section(header: Text("⚙️ Sync Settings")) {
                    Toggle("Enable automatic sync", isOn: $autoSync)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("When enabled:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("• Syncs every 5 minutes")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("• Syncs when new blocks are mined")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text("• Dashboard updates automatically")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button(action: saveConfiguration) {
                        HStack {
                            Spacer()
                            if showSuccess {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                            Text(showSuccess ? "Saved!" : "Save & Enable Sync")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(railwayURL.isEmpty || apiKey.isEmpty)

                    if !railwayURL.isEmpty && !apiKey.isEmpty && !showSuccess {
                        Button(action: testConnection) {
                            HStack {
                                Spacer()
                                Image(systemName: "network")
                                Text("Test Connection")
                                Spacer()
                            }
                        }
                    }
                }

                if showSuccess {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text("Cloud sync configured!")
                                    .fontWeight(.semibold)
                                Text("Blockchain will sync automatically")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }

                if showError {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text("Connection failed")
                                    .fontWeight(.semibold)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }

                Section(header: Text("ℹ️ Help")) {
                    Link(destination: URL(string: "https://railway.app/docs")!) {
                        HStack {
                            Image(systemName: "book.fill")
                            Text("Railway Documentation")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                        }
                    }

                    Link(destination: URL(string: "https://vercel.com/docs")!) {
                        HStack {
                            Image(systemName: "book.fill")
                            Text("Vercel Documentation")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                        }
                    }

                    Button(action: {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString("""
                        1. Deploy Railway API
                        2. Set UPLOAD_API_KEY in Railway dashboard
                        3. Copy Railway URL here
                        4. Enable auto-sync
                        5. Mine blocks - they sync automatically!
                        """, forType: .string)
                    }) {
                        HStack {
                            Image(systemName: "doc.on.doc")
                            Text("Copy Quick Start Steps")
                        }
                    }
                }
            }
            .navigationTitle("Cloud Sync Setup")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
            .onAppear {
                loadCurrentConfig()
            }
        }
        .frame(minWidth: 500, minHeight: 600)
    }

    private func loadCurrentConfig() {
        let config = miningEngine.getCloudSyncConfig()
        railwayURL = config.railwayURL
        apiKey = config.apiKey
        autoSync = config.autoSync
    }

    private func saveConfiguration() {
        // Validate URL format
        guard railwayURL.starts(with: "http://") || railwayURL.starts(with: "https://") else {
            showError = true
            errorMessage = "URL must start with http:// or https://"
            return
        }

        // Update configuration
        miningEngine.updateCloudSyncConfig(
            railwayURL: railwayURL.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            autoSync: autoSync
        )

        showSuccess = true
        showError = false

        // Start syncing immediately if auto-sync is enabled
        if autoSync {
            miningEngine.syncToCloudNow()
        }

        // Close after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isPresented = false
        }
    }

    private func testConnection() {
        showError = false
        errorMessage = ""

        // Temporarily update config for test
        miningEngine.updateCloudSyncConfig(
            railwayURL: railwayURL.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            autoSync: false  // Don't enable auto-sync yet
        )

        // Trigger a test sync
        miningEngine.syncToCloudNow()

        // Check result after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            let status = miningEngine.cloudSyncStatus

            if status.contains("✅") {
                showSuccess = true
                showError = false
            } else if status.contains("❌") {
                showError = true
                errorMessage = status.replacingOccurrences(of: "❌", with: "").trimmingCharacters(in: .whitespaces)
                showSuccess = false
            }
        }
    }
}

// Preview for SwiftUI Canvas
#if DEBUG
struct CloudSyncSetupView_Previews: PreviewProvider {
    static var previews: some View {
        CloudSyncSetupView(
            miningEngine: MiningEngine(),
            isPresented: .constant(true)
        )
    }
}
#endif
