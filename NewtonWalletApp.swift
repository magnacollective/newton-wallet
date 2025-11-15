import SwiftUI

@main
struct NewtonWalletApp: App {
    @StateObject private var miningEngine = MiningEngine()
    @StateObject private var walletManager = WalletManager()
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var networkManager = ChatNetworkManager()
    @StateObject private var chatManager = ChatManager()
    @StateObject private var updateManager = UpdateManager()
    @StateObject private var consoleLogger = ConsoleLogger()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(miningEngine)
                .environmentObject(walletManager)
                .environmentObject(themeManager)
                .environmentObject(notificationManager)
                .environmentObject(networkManager)
                .environmentObject(chatManager)
                .environmentObject(updateManager)
                .environmentObject(consoleLogger)
                .frame(minWidth: 900, minHeight: 600)
                .preferredColorScheme(themeManager.currentTheme.colorScheme)
                .onAppear {
                    consoleLogger.log("🚀 Newton Wallet launching...")
                    miningEngine.connectWallet(walletManager)
                    miningEngine.connectNotifications(notificationManager)
                    miningEngine.connectLogger(consoleLogger)
                    miningEngine.connectChatNetwork(networkManager)
                    chatManager.userAddress = walletManager.address

                    // Connect chat to network and start P2P service
                    chatManager.connectToNetwork(networkManager)
                    networkManager.connect()
                    consoleLogger.log("✅ All systems initialized")

                    // Check for updates on launch (silent check)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        updateManager.checkForUpdates(manual: false)
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }

        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(miningEngine)
                .environmentObject(walletManager)
                .environmentObject(themeManager)
                .environmentObject(notificationManager)
                .environmentObject(networkManager)
                .environmentObject(chatManager)
                .environmentObject(updateManager)
                .environmentObject(consoleLogger)
        }
        #endif
    }
}
