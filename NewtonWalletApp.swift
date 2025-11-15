import SwiftUI

@main
struct NewtonWalletApp: App {
    @StateObject private var miningEngine = MiningEngine()
    @StateObject private var walletManager = WalletManager()
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var networkManager = ChatNetworkManager()
    @StateObject private var chatManager = ChatManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(miningEngine)
                .environmentObject(walletManager)
                .environmentObject(themeManager)
                .environmentObject(notificationManager)
                .environmentObject(networkManager)
                .environmentObject(chatManager)
                .frame(minWidth: 900, minHeight: 600)
                .preferredColorScheme(themeManager.currentTheme.colorScheme)
                .onAppear {
                    miningEngine.connectWallet(walletManager)
                    miningEngine.connectNotifications(notificationManager)
                    chatManager.userAddress = walletManager.address

                    // Connect chat to network and start P2P service
                    chatManager.connectToNetwork(networkManager)
                    networkManager.connect()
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
        }
        #endif
    }
}
