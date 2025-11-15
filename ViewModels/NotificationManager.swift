import Foundation
import UserNotifications
import SwiftUI

@MainActor
class NotificationManager: ObservableObject {
    @Published var notificationsEnabled = false
    @Published var blockFoundNotifications = true
    @Published var peerConnectNotifications = true
    @Published var transactionNotifications = true

    init() {
        checkAuthorization()
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, error in
            Task { @MainActor in
                self?.notificationsEnabled = granted
                if granted {
                    print("✅ Notification permission granted")
                } else if let error = error {
                    print("❌ Notification permission error: \(error)")
                }
            }
        }
    }

    private func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            Task { @MainActor in
                self?.notificationsEnabled = settings.authorizationStatus == .authorized
            }
        }
    }

    // MARK: - Send Notifications

    func notifyBlockFound(blockNumber: UInt64, reward: Double) {
        guard notificationsEnabled && blockFoundNotifications else { return }

        let content = UNMutableNotificationContent()
        content.title = "Block Mined! 🎉"
        content.body = "Block #\(blockNumber) found! Earned \(String(format: "%.2f", reward)) NEWT"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to send notification: \(error)")
            }
        }
    }

    func notifyPeerConnected(peerCount: Int) {
        guard notificationsEnabled && peerConnectNotifications else { return }

        let content = UNMutableNotificationContent()
        content.title = "Peer Connected"
        content.body = "Now connected to \(peerCount) peer\(peerCount == 1 ? "" : "s")"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    func notifyTransactionReceived(amount: Double) {
        guard notificationsEnabled && transactionNotifications else { return }

        let content = UNMutableNotificationContent()
        content.title = "Transaction Received"
        content.body = "Received \(String(format: "%.2f", amount)) NEWT"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    func notifyNetworkStatus(isOnline: Bool) {
        guard notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = isOnline ? "Network Online" : "Network Offline"
        content.body = isOnline ? "P2P network is now active" : "P2P network has been disabled"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    func notifyPruningComplete(blocksPruned: Int) {
        guard notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Blockchain Pruned"
        content.body = "Pruned \(blocksPruned) old blocks to save storage"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    func notifyPoolConnected(poolAddress: String) {
        guard notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Pool Connected"
        content.body = "Connected to mining pool: \(poolAddress)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}
