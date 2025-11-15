import Foundation
import SwiftUI

/// Transaction memory pool - holds pending transactions before they're mined
@MainActor
class Mempool: ObservableObject {
    @Published var pendingTransactions: [PendingTransaction] = []
    @Published var transactionCount: Int = 0

    private let maxSize = 1000 // Maximum transactions in mempool

    // MARK: - Add Transaction

    func addTransaction(_ transaction: Transaction, from address: String) -> Bool {
        // Check if mempool is full
        guard pendingTransactions.count < maxSize else {
            print("⚠️  Mempool full, transaction rejected")
            return false
        }

        // Check for RBF replacement
        if let existingIndex = pendingTransactions.firstIndex(where: {
            $0.transaction.from == transaction.from &&
            $0.transaction.to == transaction.to &&
            $0.transaction.isRBF
        }) {
            let existing = pendingTransactions[existingIndex].transaction

            // Check if replacement is valid
            if existing.canBeReplacedBy(transaction) {
                pendingTransactions.remove(at: existingIndex)
                print("🔄 RBF: Replacing transaction (old fee: \(existing.fee), new fee: \(transaction.fee))")
            } else {
                print("⚠️  RBF replacement invalid: fee must be 10% higher")
                return false
            }
        } else {
            // Check for duplicate (non-RBF)
            if pendingTransactions.contains(where: { $0.transaction.id == transaction.id }) {
                print("⚠️  Duplicate transaction, rejected")
                return false
            }
        }

        // Add to mempool
        let pending = PendingTransaction(
            transaction: transaction,
            addedAt: Date(),
            fee: transaction.fee
        )

        pendingTransactions.append(pending)
        transactionCount = pendingTransactions.count

        print("✅ Transaction added to mempool: \(transaction.amount) NEWT (fee: \(transaction.fee))")
        return true
    }

    // MARK: - RBF Support

    /// Replace a transaction with a higher fee version
    func replaceTransaction(txid: String, newFee: Double) -> Bool {
        guard let index = pendingTransactions.firstIndex(where: { $0.transaction.txid == txid }) else {
            print("⚠️  Transaction not found in mempool")
            return false
        }

        let oldTx = pendingTransactions[index].transaction

        guard oldTx.isRBF else {
            print("⚠️  Transaction does not support RBF")
            return false
        }

        guard newFee >= oldTx.fee * 1.1 else {
            print("⚠️  New fee must be at least 10% higher")
            return false
        }

        // Create replacement transaction
        let newTx = Transaction(
            from: oldTx.from,
            to: oldTx.to,
            amount: oldTx.amount,
            fee: newFee,
            timestamp: Date().timeIntervalSince1970,
            signature: oldTx.signature,
            isRBF: true
        )

        // Replace in mempool
        pendingTransactions[index] = PendingTransaction(
            transaction: newTx,
            addedAt: Date(),
            fee: newFee
        )

        print("🔄 RBF: Transaction replaced (old fee: \(oldTx.fee) → new fee: \(newFee))")
        return true
    }

    /// Get transactions that can be replaced (RBF-enabled and unconfirmed)
    func getRBFTransactions() -> [PendingTransaction] {
        return pendingTransactions.filter { $0.transaction.isRBF }
    }

    // MARK: - Get Transactions for Mining

    func getTransactionsForBlock(maxCount: Int = 100) -> [Transaction] {
        // Sort by fee (highest first) and timestamp
        let sorted = pendingTransactions.sorted { tx1, tx2 in
            if tx1.fee == tx2.fee {
                return tx1.addedAt < tx2.addedAt
            }
            return tx1.fee > tx2.fee
        }

        return Array(sorted.prefix(maxCount).map { $0.transaction })
    }

    // MARK: - Remove Mined Transactions

    func removeMinedTransactions(_ transactions: [Transaction]) {
        let txIds = Set(transactions.map { $0.id })
        pendingTransactions.removeAll { txIds.contains($0.transaction.id) }
        transactionCount = pendingTransactions.count

        print("🧹 Removed \(txIds.count) mined transactions from mempool")
    }

    // MARK: - Clear

    func clear() {
        pendingTransactions.removeAll()
        transactionCount = 0
        print("🗑️  Mempool cleared")
    }

    // MARK: - Stats

    var totalFees: Double {
        pendingTransactions.reduce(0) { $0 + $1.fee }
    }

    var oldestTransaction: Date? {
        pendingTransactions.map { $0.addedAt }.min()
    }
}

// MARK: - Pending Transaction

struct PendingTransaction: Identifiable {
    let id = UUID()
    let transaction: Transaction
    let addedAt: Date
    let fee: Double

    var age: TimeInterval {
        Date().timeIntervalSince(addedAt)
    }

    var ageString: String {
        let seconds = Int(age)
        if seconds < 60 {
            return "\(seconds)s"
        } else if seconds < 3600 {
            return "\(seconds / 60)m"
        } else {
            return "\(seconds / 3600)h"
        }
    }
}

// MARK: - Transaction Extension

extension Transaction {
    var id: String {
        return "\(from)-\(to)-\(amount)-\(Date().timeIntervalSince1970)"
    }
}
