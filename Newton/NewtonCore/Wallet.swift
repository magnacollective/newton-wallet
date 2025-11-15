import Foundation
import Crypto

/// A wallet for managing keys and signing transactions
public class Wallet {
    public let privateKey: Curve25519.Signing.PrivateKey
    public let publicKey: Curve25519.Signing.PublicKey
    public let address: String

    /// Create a new wallet with random keys
    public init() {
        self.privateKey = Curve25519.Signing.PrivateKey()
        self.publicKey = privateKey.publicKey
        self.address = Wallet.deriveAddress(from: publicKey)
    }

    /// Restore wallet from private key data
    public init(privateKeyData: Data) throws {
        self.privateKey = try Curve25519.Signing.PrivateKey(rawRepresentation: privateKeyData)
        self.publicKey = privateKey.publicKey
        self.address = Wallet.deriveAddress(from: publicKey)
    }

    /// Sign a transaction
    public func sign(transaction: Transaction) throws -> SignedTransaction {
        let txData = transaction.data()
        let signature = try privateKey.signature(for: txData)

        return SignedTransaction(
            from: address,
            to: transaction.to,
            amount: transaction.amount,
            timestamp: transaction.timestamp,
            signature: Data(signature)
        )
    }

    /// Verify a signed transaction
    public static func verify(signedTransaction: SignedTransaction, publicKey: Curve25519.Signing.PublicKey) -> Bool {
        let tx = Transaction(
            from: signedTransaction.from,
            to: signedTransaction.to,
            amount: signedTransaction.amount,
            timestamp: signedTransaction.timestamp,
            signature: nil
        )

        return publicKey.isValidSignature(signedTransaction.signature, for: tx.data())
    }

    /// Export private key for backup
    public func exportPrivateKey() -> Data {
        return privateKey.rawRepresentation
    }

    /// Derive address from public key (base58-like encoding)
    private static func deriveAddress(from publicKey: Curve25519.Signing.PublicKey) -> String {
        let pubKeyData = publicKey.rawRepresentation
        let hash = SHA256.hash(data: pubKeyData)
        let hashData = Data(hash)

        // Take first 20 bytes
        let addressBytes = hashData.prefix(20)

        // Convert to base58-style string (simplified)
        return "newt" + addressBytes.map { String(format: "%02x", $0) }.joined()
    }
}

/// A signed transaction with cryptographic proof
public struct SignedTransaction: Codable {
    public let from: String
    public let to: String
    public let amount: Double
    public let timestamp: TimeInterval
    public let signature: Data

    public init(from: String, to: String, amount: Double, timestamp: TimeInterval, signature: Data) {
        self.from = from
        self.to = to
        self.amount = amount
        self.timestamp = timestamp
        self.signature = signature
    }

    /// Convert to unsigned transaction for verification
    public func toTransaction() -> Transaction {
        return Transaction(
            from: from,
            to: to,
            amount: amount,
            timestamp: timestamp,
            signature: signature
        )
    }
}

/// Wallet storage for saving/loading keys
public class WalletStorage {
    private let keychainService = "com.newton.wallet"

    /// Save wallet to keychain (macOS)
    public func saveWallet(_ wallet: Wallet, identifier: String = "default") throws {
        let privateKeyData = wallet.exportPrivateKey()

        #if os(macOS)
        // Save to keychain
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: identifier,
            kSecValueData as String: privateKeyData
        ]

        // Delete existing
        SecItemDelete(query as CFDictionary)

        // Add new
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw WalletError.keychainError(status)
        }
        #else
        // For iOS/other platforms, would use same keychain API
        throw WalletError.unsupportedPlatform
        #endif
    }

    /// Load wallet from keychain
    public func loadWallet(identifier: String = "default") throws -> Wallet {
        #if os(macOS)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: identifier,
            kSecReturnData as String: true
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess, let privateKeyData = result as? Data else {
            throw WalletError.walletNotFound
        }

        return try Wallet(privateKeyData: privateKeyData)
        #else
        throw WalletError.unsupportedPlatform
        #endif
    }

    /// Check if wallet exists
    public func hasWallet(identifier: String = "default") -> Bool {
        do {
            _ = try loadWallet(identifier: identifier)
            return true
        } catch {
            return false
        }
    }

    /// Delete wallet
    public func deleteWallet(identifier: String = "default") throws {
        #if os(macOS)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: identifier
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw WalletError.keychainError(status)
        }
        #else
        throw WalletError.unsupportedPlatform
        #endif
    }
}

// MARK: - Errors

public enum WalletError: Error {
    case keychainError(OSStatus)
    case walletNotFound
    case invalidPrivateKey
    case unsupportedPlatform
}
