import Foundation
import SwiftUI

// MARK: - Notification Names

extension Notification.Name {
    static let walletAddressChanged = Notification.Name("walletAddressChanged")
}

@MainActor
class WalletManager: ObservableObject {
    @Published var addresses: [WalletAddress] = []
    @Published var selectedAddressId: UUID?
    @Published var balance: Double = 0
    @Published var recentEarnings: Double = 0
    @Published var usdValue: Double = 0
    @Published var transactions: [TransactionInfo] = []

    private var blockchain: Blockchain?

    var address: String {
        selectedAddress?.address ?? ""
    }

    var selectedAddress: WalletAddress? {
        addresses.first { $0.id == selectedAddressId }
    }

    init() {
        // Generate initial wallet address
        let initialAddress = WalletAddress(
            address: Self.generateAddress(),
            label: "Primary",
            createdAt: Date()
        )
        addresses.append(initialAddress)
        selectedAddressId = initialAddress.id

        // Load saved addresses from UserDefaults
        loadAddresses()
    }

    func connectToBlockchain(_ blockchain: Blockchain) {
        self.blockchain = blockchain
        refreshBalance()
    }

    func refreshBalance() {
        guard let blockchain = blockchain else {
            balance = 0
            transactions = []
            print("⚠️  WalletManager: No blockchain connected!")
            return
        }

        // Calculate real balance from blockchain
        let oldBalance = balance
        balance = blockchain.balance(for: address)

        // Also try legacy method for comparison
        let legacyBalance = blockchain.balanceLegacy(for: address)

        // DEBUG: Log balance calculation
        print("🔍 WalletManager.refreshBalance()")
        print("   Address: \(address)")
        print("   Old Balance: \(String(format: "%.2f", oldBalance)) NEWT")
        print("   New Balance (UTXO): \(String(format: "%.2f", balance)) NEWT")
        print("   Legacy Balance: \(String(format: "%.2f", legacyBalance)) NEWT")
        print("   Blockchain Height: \(blockchain.chain.count)")
        print("   Total Blocks: \(blockchain.chain.count)")

        // Use legacy balance if UTXO balance is zero but legacy shows funds
        if balance == 0 && legacyBalance > 0 {
            print("⚠️  UTXO balance is 0 but legacy shows \(legacyBalance) - using legacy")
            balance = legacyBalance
        }

        // Extract transactions from blockchain
        var txList: [TransactionInfo] = []

        for block in blockchain.chain {
            for tx in block.transactions {
                // Check if this transaction involves our address
                if tx.to == address {
                    txList.append(TransactionInfo(
                        type: tx.from == "COINBASE" ? "Mining Reward" : "Received",
                        fromAddress: tx.from,
                        toAddress: tx.to,
                        amount: tx.amount,
                        isIncoming: true,
                        timestamp: Date(timeIntervalSince1970: block.timestamp),
                        relativeTime: formatRelativeTime(block.timestamp)
                    ))
                }
                if tx.from == address && tx.from != "COINBASE" {
                    txList.append(TransactionInfo(
                        type: "Sent",
                        fromAddress: tx.from,
                        toAddress: tx.to,
                        amount: tx.amount,
                        isIncoming: false,
                        timestamp: Date(timeIntervalSince1970: block.timestamp),
                        relativeTime: formatRelativeTime(block.timestamp)
                    ))
                }
            }
        }

        // Sort by timestamp (newest first)
        transactions = txList.sorted { $0.timestamp > $1.timestamp }

        // Calculate recent earnings (last block)
        if let lastTx = txList.first(where: { $0.type == "Mining Reward" }) {
            recentEarnings = lastTx.amount
        }
    }

    private func formatRelativeTime(_ timestamp: TimeInterval) -> String {
        let interval = Date().timeIntervalSince1970 - timestamp
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            return "\(Int(interval / 60))m ago"
        } else if interval < 86400 {
            return "\(Int(interval / 3600))h ago"
        } else {
            return "\(Int(interval / 86400))d ago"
        }
    }

    // MARK: - Address Management

    func addNewAddress(label: String) {
        let newAddress = WalletAddress(
            address: Self.generateAddress(),
            label: label,
            createdAt: Date()
        )
        addresses.append(newAddress)
        saveAddresses()
        print("✅ New address created: \(label)")
    }

    func selectAddress(_ id: UUID) {
        selectedAddressId = id
        refreshBalance()

        // Notify mining engine to update miner address
        NotificationCenter.default.post(
            name: .walletAddressChanged,
            object: nil,
            userInfo: ["address": address]
        )

        print("✅ Switched to address: \(selectedAddress?.label ?? "Unknown")")
        print("   Address: \(address)")
    }

    func deleteAddress(_ id: UUID) {
        guard addresses.count > 1 else {
            print("⚠️  Cannot delete last address")
            return
        }

        addresses.removeAll { $0.id == id }

        if selectedAddressId == id {
            selectedAddressId = addresses.first?.id
            refreshBalance()
        }

        saveAddresses()
    }

    func getTotalBalance() -> Double {
        guard let blockchain = blockchain else { return 0 }

        return addresses.reduce(0) { total, walletAddress in
            total + blockchain.balance(for: walletAddress.address)
        }
    }

    private func saveAddresses() {
        if let encoded = try? JSONEncoder().encode(addresses) {
            UserDefaults.standard.set(encoded, forKey: "walletAddresses")
        }
    }

    private func loadAddresses() {
        if let data = UserDefaults.standard.data(forKey: "walletAddresses"),
           let decoded = try? JSONDecoder().decode([WalletAddress].self, from: data) {
            // Don't replace initial address, merge instead
            for address in decoded {
                if !addresses.contains(where: { $0.id == address.id }) {
                    addresses.append(address)
                }
            }
        }
    }

    static func generateAddress() -> String {
        let chars = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
        let prefix = "newt"
        let randomPart = String((0..<32).map { _ in chars.randomElement()! })
        return prefix + randomPart
    }

    // MARK: - Wallet Backup/Export

    func exportWallet(password: String) throws -> Data {
        let walletData = WalletBackup(
            address: address,
            creationDate: Date(),
            version: "1.0"
        )

        let jsonData = try JSONEncoder().encode(walletData)

        // Simple encryption with password (in production, use proper encryption)
        let encrypted = encrypt(data: jsonData, password: password)

        return encrypted
    }

    func importWallet(from data: Data, password: String) throws {
        let decrypted = decrypt(data: data, password: password)
        let walletData = try JSONDecoder().decode(WalletBackup.self, from: decrypted)

        // Restore wallet by adding imported address
        let importedAddress = WalletAddress(
            address: walletData.address,
            label: "Imported",
            createdAt: Date()
        )
        addresses.append(importedAddress)
        selectedAddressId = importedAddress.id
        saveAddresses()
        refreshBalance()

        print("✅ Wallet imported successfully")
    }

    private func encrypt(data: Data, password: String) -> Data {
        // Simple XOR encryption (for demo - use CryptoKit in production!)
        let passwordData = password.data(using: .utf8)!
        var encrypted = Data()

        for (index, byte) in data.enumerated() {
            let passwordByte = passwordData[index % passwordData.count]
            encrypted.append(byte ^ passwordByte)
        }

        return encrypted
    }

    private func decrypt(data: Data, password: String) -> Data {
        // XOR encryption is symmetric
        return encrypt(data: data, password: password)
    }
}

struct WalletBackup: Codable {
    let address: String
    let creationDate: Date
    let version: String
}

// MARK: - Transaction Info

struct TransactionInfo: Identifiable {
    let id = UUID()
    let type: String
    let fromAddress: String
    let toAddress: String
    let amount: Double
    let isIncoming: Bool
    let timestamp: Date
    let relativeTime: String
}

// MARK: - Wallet Address

struct WalletAddress: Identifiable, Codable {
    let id: UUID
    let address: String
    var label: String
    let createdAt: Date

    init(address: String, label: String, createdAt: Date) {
        self.id = UUID()
        self.address = address
        self.label = label
        self.createdAt = createdAt
    }
}
