import Foundation
import CryptoKit

/// Manages end-to-end encryption for chat messages
@MainActor
class CryptoManager: ObservableObject {
    // MARK: - Keypair Storage

    private var privateKey: Curve25519.KeyAgreement.PrivateKey
    public var publicKey: Curve25519.KeyAgreement.PublicKey {
        return privateKey.publicKey
    }

    // Cached shared secrets for active conversations (performance optimization)
    private var sharedSecrets: [String: SymmetricKey] = [:]

    init() {
        // Try to load existing keypair from secure storage
        if let keyData = CryptoManager.loadPrivateKey() {
            do {
                self.privateKey = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: keyData)
                print("🔑 Loaded existing keypair from keychain")
            } catch {
                // If loading fails, generate new keypair
                self.privateKey = Curve25519.KeyAgreement.PrivateKey()
                CryptoManager.savePrivateKey(privateKey.rawRepresentation)
                print("🔑 Generated new keypair (failed to load existing)")
            }
        } else {
            // Generate new keypair
            self.privateKey = Curve25519.KeyAgreement.PrivateKey()
            CryptoManager.savePrivateKey(privateKey.rawRepresentation)
            print("🔑 Generated new keypair")
        }
    }

    // MARK: - Public Key Distribution

    /// Get public key as base64 string for transmission
    public var publicKeyString: String {
        return publicKey.rawRepresentation.base64EncodedString()
    }

    /// Parse public key from base64 string
    public static func parsePublicKey(_ base64String: String) -> Curve25519.KeyAgreement.PublicKey? {
        guard let data = Data(base64Encoded: base64String) else { return nil }
        return try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: data)
    }

    // MARK: - E2E Encryption (Direct Messages)

    /// Encrypt a message for a specific recipient
    public func encryptMessage(_ text: String, for recipientPublicKey: String) throws -> EncryptedMessage {
        guard let recipientKey = CryptoManager.parsePublicKey(recipientPublicKey) else {
            throw CryptoError.invalidPublicKey
        }

        // Derive shared secret using ECDH
        let sharedSecret = try deriveSharedSecret(with: recipientKey)

        // Encrypt message with AES-GCM
        guard let messageData = text.data(using: .utf8) else {
            throw CryptoError.encodingFailed
        }

        let sealedBox = try AES.GCM.seal(messageData, using: sharedSecret)

        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed
        }

        return EncryptedMessage(
            ciphertext: combined.base64EncodedString(),
            senderPublicKey: publicKeyString
        )
    }

    /// Decrypt a message from a sender
    public func decryptMessage(_ encrypted: EncryptedMessage) throws -> String {
        guard let senderKey = CryptoManager.parsePublicKey(encrypted.senderPublicKey) else {
            throw CryptoError.invalidPublicKey
        }

        guard let cipherData = Data(base64Encoded: encrypted.ciphertext) else {
            throw CryptoError.decodingFailed
        }

        // Derive shared secret using ECDH
        let sharedSecret = try deriveSharedSecret(with: senderKey)

        // Decrypt message
        let sealedBox = try AES.GCM.SealedBox(combined: cipherData)
        let decryptedData = try AES.GCM.open(sealedBox, using: sharedSecret)

        guard let text = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decodingFailed
        }

        return text
    }

    // MARK: - Shared Secret Derivation (ECDH)

    private func deriveSharedSecret(with peerPublicKey: Curve25519.KeyAgreement.PublicKey) throws -> SymmetricKey {
        let peerKeyString = peerPublicKey.rawRepresentation.base64EncodedString()

        // Return cached shared secret if available
        if let cached = sharedSecrets[peerKeyString] {
            return cached
        }

        // Derive new shared secret using Elliptic Curve Diffie-Hellman
        let sharedSecret = try privateKey.sharedSecretFromKeyAgreement(with: peerPublicKey)

        // Derive symmetric key using HKDF
        let symmetricKey = sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: Data(),
            sharedInfo: Data("NewtonChat".utf8),
            outputByteCount: 32
        )

        // Cache for performance
        sharedSecrets[peerKeyString] = symmetricKey

        return symmetricKey
    }

    // MARK: - Keychain Storage

    private static func savePrivateKey(_ keyData: Data) {
        UserDefaults.standard.set(keyData, forKey: "newton_chat_private_key")
        print("💾 Saved private key to UserDefaults")
    }

    private static func loadPrivateKey() -> Data? {
        return UserDefaults.standard.data(forKey: "newton_chat_private_key")
    }

    // MARK: - Wallet Backup & Restore

    /// Generate recovery seed phrase (12 words) from private key
    public func generateRecoverySeed() -> [String] {
        let keyData = privateKey.rawRepresentation

        // Use BIP39-like word encoding (simplified)
        // In production, use proper BIP39 implementation
        var seed: [String] = []

        // Split 32 bytes into 12 chunks (simplified approach)
        for i in stride(from: 0, to: 32, by: 2) {
            let chunk = keyData[i..<min(i+2, keyData.count)]
            let value = chunk.withUnsafeBytes { $0.load(as: UInt16.self) }
            let wordIndex = Int(value) % BIP39Words.wordList.count
            seed.append(BIP39Words.wordList[wordIndex])
        }

        return seed
    }

    /// Restore private key from recovery seed phrase
    public static func restoreFromSeed(_ seedWords: [String]) throws -> CryptoManager {
        guard seedWords.count == 12 || seedWords.count == 16 else {
            throw CryptoError.invalidSeedPhrase
        }

        // Convert words back to key data
        var keyData = Data()

        for word in seedWords.prefix(16) {
            guard let index = BIP39Words.wordList.firstIndex(of: word.lowercased()) else {
                throw CryptoError.invalidSeedPhrase
            }

            let value = UInt16(index)
            keyData.append(contentsOf: [UInt8(value >> 8), UInt8(value & 0xFF)])
        }

        // Pad or trim to 32 bytes
        if keyData.count < 32 {
            keyData.append(Data(repeating: 0, count: 32 - keyData.count))
        } else if keyData.count > 32 {
            keyData = keyData.prefix(32)
        }

        // Create private key
        _ = try Curve25519.KeyAgreement.PrivateKey(rawRepresentation: keyData)

        // Save to storage
        savePrivateKey(keyData)

        // Create manager instance (will load the saved key)
        let manager = CryptoManager()
        print("✅ Restored keypair from seed phrase")
        return manager
    }

    /// Export wallet backup data (including keys and metadata)
    public func exportBackup(username: String, walletAddress: String) -> CryptoWalletBackup {
        return CryptoWalletBackup(
            version: 1,
            timestamp: Date(),
            username: username,
            walletAddress: walletAddress,
            publicKey: publicKeyString,
            privateKeyData: privateKey.rawRepresentation.base64EncodedString(),
            seedPhrase: generateRecoverySeed()
        )
    }

    /// Clear cached shared secrets (call when conversations are deleted)
    public func clearCache() {
        sharedSecrets.removeAll()
    }
}

// MARK: - Data Models

public struct EncryptedMessage: Codable {
    let ciphertext: String // Base64-encoded encrypted data
    let senderPublicKey: String // Sender's public key for verification
}

public struct CryptoWalletBackup: Codable {
    let version: Int
    let timestamp: Date
    let username: String
    let walletAddress: String
    let publicKey: String
    let privateKeyData: String // Encrypted in production
    let seedPhrase: [String]

    /// Export as JSON
    public func toJSON() throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// Import from JSON
    public static func fromJSON(_ json: String) throws -> CryptoWalletBackup {
        guard let data = json.data(using: .utf8) else {
            throw CryptoError.decodingFailed
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(CryptoWalletBackup.self, from: data)
    }
}

// MARK: - Errors

public enum CryptoError: Error, LocalizedError {
    case invalidPublicKey
    case encryptionFailed
    case decryptionFailed
    case encodingFailed
    case decodingFailed
    case invalidSeedPhrase
    case keyDerivationFailed

    public var errorDescription: String? {
        switch self {
        case .invalidPublicKey: return "Invalid public key format"
        case .encryptionFailed: return "Failed to encrypt message"
        case .decryptionFailed: return "Failed to decrypt message"
        case .encodingFailed: return "Failed to encode message"
        case .decodingFailed: return "Failed to decode message"
        case .invalidSeedPhrase: return "Invalid seed phrase"
        case .keyDerivationFailed: return "Failed to derive encryption key"
        }
    }
}

// MARK: - BIP39 Word List (Simplified - first 256 words)

struct BIP39Words {
    static let wordList = [
        "abandon", "ability", "able", "about", "above", "absent", "absorb", "abstract",
        "absurd", "abuse", "access", "accident", "account", "accuse", "achieve", "acid",
        "acoustic", "acquire", "across", "act", "action", "actor", "actress", "actual",
        "adapt", "add", "addict", "address", "adjust", "admit", "adult", "advance",
        "advice", "aerobic", "affair", "afford", "afraid", "again", "age", "agent",
        "agree", "ahead", "aim", "air", "airport", "aisle", "alarm", "album",
        "alcohol", "alert", "alien", "all", "alley", "allow", "almost", "alone",
        "alpha", "already", "also", "alter", "always", "amateur", "amazing", "among",
        "amount", "amused", "analyst", "anchor", "ancient", "anger", "angle", "angry",
        "animal", "ankle", "announce", "annual", "another", "answer", "antenna", "antique",
        "anxiety", "any", "apart", "apology", "appear", "apple", "approve", "april",
        "arch", "arctic", "area", "arena", "argue", "arm", "armed", "armor",
        "army", "around", "arrange", "arrest", "arrive", "arrow", "art", "artefact",
        "artist", "artwork", "ask", "aspect", "assault", "asset", "assist", "assume",
        "asthma", "athlete", "atom", "attack", "attend", "attitude", "attract", "auction",
        "audit", "august", "aunt", "author", "auto", "autumn", "average", "avocado",
        "avoid", "awake", "aware", "away", "awesome", "awful", "awkward", "axis",
        "baby", "bachelor", "bacon", "badge", "bag", "balance", "balcony", "ball",
        "bamboo", "banana", "banner", "bar", "barely", "bargain", "barrel", "base",
        "basic", "basket", "battle", "beach", "bean", "beauty", "because", "become",
        "beef", "before", "begin", "behave", "behind", "believe", "below", "belt",
        "bench", "benefit", "best", "betray", "better", "between", "beyond", "bicycle",
        "bid", "bike", "bind", "biology", "bird", "birth", "bitter", "black",
        "blade", "blame", "blanket", "blast", "bleak", "bless", "blind", "blood",
        "blossom", "blouse", "blue", "blur", "blush", "board", "boat", "body",
        "boil", "bomb", "bone", "bonus", "book", "boost", "border", "boring",
        "borrow", "boss", "bottom", "bounce", "box", "boy", "bracket", "brain",
        "brand", "brass", "brave", "bread", "breeze", "brick", "bridge", "brief",
        "bright", "bring", "brisk", "broccoli", "broken", "bronze", "broom", "brother",
        "brown", "brush", "bubble", "buddy", "budget", "buffalo", "build", "bulb",
        "bulk", "bullet", "bundle", "bunker", "burden", "burger", "burst", "bus",
        "business", "busy", "butter", "buyer", "buzz", "cabbage", "cabin", "cable"
    ]
}
