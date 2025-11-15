import Foundation
import SwiftUI
import Combine
import Crypto

// MARK: - Chat Manager

@MainActor
class ChatManager: ObservableObject {
    // User profile
    @Published var username: String = ""
    @Published var userAddress: String = ""
    @Published var isOnline: Bool = false

    // Chat lists
    @Published var directMessages: [ChatConversation] = []
    @Published var groupChats: [ChatConversation] = []
    @Published var activeConversation: ChatConversation?

    // Unread counts
    @Published var totalUnreadCount: Int = 0

    // Network peers (online users)
    @Published var onlineUsers: [ChatUser] = []

    // Connection to Newton network
    private weak var networkManager: ChatNetworkManager?

    // Encryption key for local storage
    private var storageKey: SymmetricKey

    // E2E encryption manager
    private var cryptoManager: CryptoManager

    // Public key directory (maps user addresses to their public keys)
    private var publicKeys: [String: String] = [:] // [userAddress: publicKeyBase64]

    // Message retention policy (7 days)
    private let messageRetentionDays: TimeInterval = 7 * 24 * 60 * 60

    // Storage paths
    private let chatStorageURL: URL
    private let publicKeysURL: URL

    init() {
        // Initialize encryption key for local storage
        if let keyData = UserDefaults.standard.data(forKey: "newton_chat_storage_key") {
            self.storageKey = SymmetricKey(data: keyData)
        } else {
            self.storageKey = SymmetricKey(size: .bits256)
            UserDefaults.standard.set(storageKey.withUnsafeBytes { Data($0) }, forKey: "newton_chat_storage_key")
        }

        // Initialize E2E encryption manager
        self.cryptoManager = CryptoManager()

        // Setup storage directory
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let chatDir = appSupport.appendingPathComponent("NewtonWallet/chat", isDirectory: true)
        try? FileManager.default.createDirectory(at: chatDir, withIntermediateDirectories: true)
        self.chatStorageURL = chatDir.appendingPathComponent("conversations.encrypted")
        self.publicKeysURL = chatDir.appendingPathComponent("public_keys.json")

        loadUserProfile()
        loadPersistedConversations()
        loadPublicKeys()
        cleanupOldMessages()

        // Only load demo data if no persisted data exists
        if directMessages.isEmpty && groupChats.isEmpty {
            loadDefaultChannels()
        }

        // Start periodic cleanup timer
        startCleanupTimer()

        print("🔑 Chat public key: \(cryptoManager.publicKeyString)")
    }

    // MARK: - Demo Data (Deprecated - Kept for Initial Setup Only)

    private func loadDemoData() {
        // Add demo online users
        onlineUsers = [
            ChatUser(id: "demo1", username: "CryptoMiner99", isOnline: true, lastSeen: Date()),
            ChatUser(id: "demo2", username: "HashMaster", isOnline: true, lastSeen: Date()),
            ChatUser(id: "demo3", username: "BlockExplorer", isOnline: true, lastSeen: Date()),
            ChatUser(id: "demo4", username: "PoolOperator", isOnline: false, lastSeen: Date().addingTimeInterval(-3600)),
            ChatUser(id: "demo5", username: "NewtonDev", isOnline: true, lastSeen: Date())
        ]

        // Add some demo DM conversations
        let dm1 = ChatConversation(
            id: "dm_cryptominer",
            type: .direct,
            name: "CryptoMiner99",
            participants: ["demo1"],
            messages: [
                ChatMessage(
                    id: UUID().uuidString,
                    senderId: "demo1",
                    senderUsername: "CryptoMiner99",
                    text: "Hey! What's your current hash rate?",
                    timestamp: Date().addingTimeInterval(-7200),
                    attachment: nil,
                    reactions: [],
                    isEncrypted: true
                ),
                ChatMessage(
                    id: UUID().uuidString,
                    senderId: userAddress,
                    senderUsername: username,
                    text: "Running at 2.5 MH/s on my M3 Max! How about you?",
                    timestamp: Date().addingTimeInterval(-7000),
                    attachment: nil,
                    reactions: [MessageReaction(emoji: "👍", userIds: ["demo1"])],
                    isEncrypted: true
                ),
                ChatMessage(
                    id: UUID().uuidString,
                    senderId: "demo1",
                    senderUsername: "CryptoMiner99",
                    text: "Nice! I'm at 1.8 MH/s on M2 Pro. Want to join my pool?",
                    timestamp: Date().addingTimeInterval(-6800),
                    attachment: nil,
                    reactions: [],
                    isEncrypted: true
                )
            ],
            lastMessage: nil,
            unreadCount: 1
        )

        let dm2 = ChatConversation(
            id: "dm_hashmaster",
            type: .direct,
            name: "HashMaster",
            participants: ["demo2"],
            messages: [
                ChatMessage(
                    id: UUID().uuidString,
                    senderId: "demo2",
                    senderUsername: "HashMaster",
                    text: "Thanks for the mining tips! 🙏",
                    timestamp: Date().addingTimeInterval(-3600),
                    attachment: nil,
                    reactions: [MessageReaction(emoji: "❤️", userIds: [userAddress])],
                    isEncrypted: true
                ),
                ChatMessage(
                    id: UUID().uuidString,
                    senderId: userAddress,
                    senderUsername: username,
                    text: "No problem! Here's 10 NEWT to get started",
                    timestamp: Date().addingTimeInterval(-3500),
                    attachment: ChatAttachment(
                        type: .transaction,
                        content: "10.0|newt1q...",
                        metadata: ["amount": "10.0", "recipient": "newt1q...abc123"]
                    ),
                    reactions: [MessageReaction(emoji: "🎉", userIds: ["demo2"])],
                    isEncrypted: true
                )
            ],
            lastMessage: nil,
            unreadCount: 0
        )

        directMessages = [dm1, dm2]
        directMessages[0].lastMessage = dm1.messages.last
        directMessages[1].lastMessage = dm2.messages.last
    }

    // MARK: - Default Channels

    func loadDefaultChannels() {
        let defaultChannels = ["#general", "#mining", "#pools", "#trading", "#help"]
        for channel in defaultChannels {
            joinChannel(channel)
        }
    }

    func connectToNetwork(_ networkManager: ChatNetworkManager) {
        self.networkManager = networkManager
        isOnline = true
        broadcastPresence()
    }

    // MARK: - Public Key Management

    /// Get our public key for sharing
    public var myPublicKey: String {
        return cryptoManager.publicKeyString
    }

    /// Register a user's public key
    public func registerPublicKey(_ publicKey: String, for userAddress: String) {
        publicKeys[userAddress] = publicKey
        savePublicKeys()
        print("🔑 Registered public key for \(userAddress)")
    }

    /// Get a user's public key
    public func getPublicKey(for userAddress: String) -> String? {
        return publicKeys[userAddress]
    }

    private func loadPublicKeys() {
        guard FileManager.default.fileExists(atPath: publicKeysURL.path) else { return }

        do {
            let data = try Data(contentsOf: publicKeysURL)
            publicKeys = try JSONDecoder().decode([String: String].self, from: data)
            print("🔑 Loaded \(publicKeys.count) public keys")
        } catch {
            print("⚠️  Failed to load public keys: \(error)")
        }
    }

    private func savePublicKeys() {
        do {
            let data = try JSONEncoder().encode(publicKeys)
            try data.write(to: publicKeysURL)
        } catch {
            print("⚠️  Failed to save public keys: \(error)")
        }
    }

    // MARK: - Encrypted Persistence

    private func loadPersistedConversations() {
        guard FileManager.default.fileExists(atPath: chatStorageURL.path) else { return }

        do {
            let encryptedData = try Data(contentsOf: chatStorageURL)
            let decryptedData = try decryptData(encryptedData)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601

            let storage = try decoder.decode(ChatStorage.self, from: decryptedData)
            self.directMessages = storage.directMessages
            self.groupChats = storage.groupChats

            print("✅ Loaded \(directMessages.count) DMs and \(groupChats.count) group chats from encrypted storage")
        } catch {
            print("❌ Failed to load persisted conversations: \(error)")
        }
    }

    private func saveConversations() {
        do {
            let storage = ChatStorage(
                directMessages: directMessages,
                groupChats: groupChats
            )

            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let jsonData = try encoder.encode(storage)

            let encryptedData = try encryptData(jsonData)
            try encryptedData.write(to: chatStorageURL)

            print("💾 Saved \(directMessages.count) DMs and \(groupChats.count) group chats to encrypted storage")
        } catch {
            print("❌ Failed to save conversations: \(error)")
        }
    }

    private func encryptData(_ data: Data) throws -> Data {
        let sealedBox = try AES.GCM.seal(data, using: storageKey)
        return sealedBox.combined!
    }

    private func decryptData(_ data: Data) throws -> Data {
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(sealedBox, using: storageKey)
    }

    // MARK: - Message Cleanup (7-Day Retention)

    private func cleanupOldMessages() {
        let cutoffDate = Date().addingTimeInterval(-messageRetentionDays)
        var cleaned = false

        // Clean DMs
        for i in 0..<directMessages.count {
            let oldCount = directMessages[i].messages.count
            directMessages[i].messages.removeAll { $0.timestamp < cutoffDate }
            if directMessages[i].messages.count != oldCount {
                cleaned = true
                directMessages[i].lastMessage = directMessages[i].messages.last
            }
        }

        // Clean group chats
        for i in 0..<groupChats.count {
            let oldCount = groupChats[i].messages.count
            groupChats[i].messages.removeAll { $0.timestamp < cutoffDate }
            if groupChats[i].messages.count != oldCount {
                cleaned = true
                groupChats[i].lastMessage = groupChats[i].messages.last
            }
        }

        if cleaned {
            print("🧹 Cleaned messages older than 7 days")
            saveConversations()
        }
    }

    private func startCleanupTimer() {
        // Run cleanup every hour
        Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.cleanupOldMessages()
            }
        }
    }

    // MARK: - User Profile & Identity

    func loadUserProfile() {
        // Load from UserDefaults
        if let savedUsername = UserDefaults.standard.string(forKey: "newton_chat_username") {
            username = savedUsername
        } else {
            username = "User\(Int.random(in: 1000...9999))"
        }

        if let savedAddress = UserDefaults.standard.string(forKey: "newton_wallet_address") {
            userAddress = savedAddress
        }
    }

    func updateUsername(_ newUsername: String) {
        username = newUsername
        UserDefaults.standard.set(newUsername, forKey: "newton_chat_username")
        // Broadcast username update to network
        broadcastPresence()
        print("✅ Username updated to: \(newUsername)")
        print("   Your unique ID: \(myFullDisplayName)")
    }

    /// Get our own display name with discriminator
    var myDisplayName: String {
        let discriminator = generateDiscriminator(from: userAddress)
        return "\(username)#\(discriminator)"
    }

    /// Get our full display name with address
    var myFullDisplayName: String {
        let shortAddr = userAddress.count > 8 ? String(userAddress.prefix(8)) + "..." : userAddress
        return "\(myDisplayName) (\(shortAddr))"
    }

    /// Find user by wallet address (unique ID)
    func findUser(byAddress address: String) -> ChatUser? {
        return onlineUsers.first(where: { $0.id == address })
    }

    /// Find users by username (may return multiple results due to collisions)
    func findUsers(byUsername username: String) -> [ChatUser] {
        return onlineUsers.filter { $0.username.lowercased() == username.lowercased() }
    }

    /// Get all users with duplicate usernames
    func getUsersWithDuplicateNames() -> [String: [ChatUser]] {
        var grouped = [String: [ChatUser]]()
        for user in onlineUsers {
            let key = user.username.lowercased()
            if grouped[key] == nil {
                grouped[key] = []
            }
            grouped[key]?.append(user)
        }
        return grouped.filter { $0.value.count > 1 }
    }

    /// Generate discriminator from wallet address (shared with ChatUser)
    private func generateDiscriminator(from address: String) -> String {
        let hash = address.hashValue
        let discriminator = abs(hash) % 10000
        return String(format: "%04d", discriminator)
    }

    // MARK: - Conversations

    func createDirectMessage(with user: ChatUser) -> ChatConversation {
        // Check if conversation already exists (by wallet address, not username!)
        if let existing = directMessages.first(where: { $0.participants.contains(user.id) }) {
            return existing
        }

        let conversation = ChatConversation(
            id: UUID().uuidString,
            type: .direct,
            name: user.displayName, // Use full display name with discriminator
            participants: [user.id], // Store wallet address, not username
            messages: [],
            lastMessage: nil,
            unreadCount: 0
        )

        directMessages.append(conversation)
        saveConversations()
        print("💬 Created DM with \(user.displayName) (\(user.id))")
        return conversation
    }

    func createGroupChat(name: String, participants: [String]) -> ChatConversation {
        let conversation = ChatConversation(
            id: UUID().uuidString,
            type: .group,
            name: name,
            participants: participants,
            messages: [],
            lastMessage: nil,
            unreadCount: 0
        )

        groupChats.append(conversation)
        return conversation
    }

    func joinChannel(_ channelName: String) {
        // Predefined channels
        if !groupChats.contains(where: { $0.name == channelName }) {
            let channel = ChatConversation(
                id: channelName,
                type: .channel,
                name: channelName,
                participants: [],
                messages: [],
                lastMessage: nil,
                unreadCount: 0
            )
            groupChats.append(channel)
        }
    }

    // MARK: - Messaging

    func sendMessage(to conversation: ChatConversation, text: String, attachment: ChatAttachment? = nil) {
        let message = ChatMessage(
            id: UUID().uuidString,
            senderId: userAddress,
            senderUsername: username,
            text: text,
            timestamp: Date(),
            attachment: attachment,
            reactions: [],
            isEncrypted: true
        )

        // Add to local conversation
        if let index = allConversations.firstIndex(where: { $0.id == conversation.id }) {
            var updatedConversation = allConversations[index]
            updatedConversation.messages.append(message)
            updatedConversation.lastMessage = message

            if conversation.type == .direct {
                directMessages[directMessages.firstIndex(where: { $0.id == conversation.id })!] = updatedConversation
            } else {
                groupChats[groupChats.firstIndex(where: { $0.id == conversation.id })!] = updatedConversation
            }

            // Save to encrypted storage
            saveConversations()
        }

        // Encrypt and send over network
        Task {
            await sendMessageToNetwork(message, conversation: conversation)
        }
    }

    func sendTransaction(to conversation: ChatConversation, amount: Double, recipient: String) {
        let attachment = ChatAttachment(
            type: .transaction,
            content: "\(amount)|\(recipient)",
            metadata: ["amount": "\(amount)", "recipient": recipient]
        )

        sendMessage(
            to: conversation,
            text: "💸 Sent \(amount) NEWT",
            attachment: attachment
        )
    }

    func addReaction(to messageId: String, emoji: String, in conversationId: String) {
        // Find and update message
        if let convIndex = allConversations.firstIndex(where: { $0.id == conversationId }),
           let msgIndex = allConversations[convIndex].messages.firstIndex(where: { $0.id == messageId }) {

            var conversation = allConversations[convIndex]
            var message = conversation.messages[msgIndex]

            if let reactionIndex = message.reactions.firstIndex(where: { $0.emoji == emoji }) {
                // Toggle reaction
                var reaction = message.reactions[reactionIndex]
                if reaction.userIds.contains(userAddress) {
                    reaction.userIds.removeAll { $0 == userAddress }
                } else {
                    reaction.userIds.append(userAddress)
                }
                message.reactions[reactionIndex] = reaction
            } else {
                // Add new reaction
                message.reactions.append(MessageReaction(emoji: emoji, userIds: [userAddress]))
            }

            conversation.messages[msgIndex] = message

            if conversation.type == .direct {
                directMessages[directMessages.firstIndex(where: { $0.id == conversationId })!] = conversation
            } else {
                groupChats[groupChats.firstIndex(where: { $0.id == conversationId })!] = conversation
            }

            // Save to encrypted storage
            saveConversations()
        }
    }

    // MARK: - Network Integration

    private func sendMessageToNetwork(_ message: ChatMessage, conversation: ChatConversation) async {
        guard let networkManager = networkManager else {
            print("⚠️  Network manager not connected")
            return
        }

        do {
            var packet: [String: Any] = [
                "type": "chat_message",
                "conversation_id": conversation.id,
                "timestamp": Date().timeIntervalSince1970,
                "sender_address": userAddress,
                "sender_username": username
            ]

            // Handle encryption based on conversation type
            if conversation.type == .channel {
                // PUBLIC CHANNELS - Send plaintext (anyone can read)
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                let messageData = try encoder.encode(message)

                packet["message"] = String(data: messageData, encoding: .utf8) ?? ""
                packet["encrypted"] = false

                // Broadcast to all peers in channel
                networkManager.broadcastChatMessage(packet, channel: conversation.name)
                print("📢 Broadcast plaintext message to channel \(conversation.name)")

            } else {
                // DIRECT MESSAGES - E2E encrypted (only recipient can read)
                guard let recipient = conversation.participants.first else {
                    print("⚠️  No recipient found for DM")
                    return
                }

                guard let recipientPublicKey = publicKeys[recipient] else {
                    print("⚠️  No public key for recipient \(recipient)")
                    print("💡 Requesting public key exchange...")
                    requestPublicKey(from: recipient)
                    return
                }

                // Encrypt message text with recipient's public key
                let encrypted = try cryptoManager.encryptMessage(message.text, for: recipientPublicKey)

                packet["encrypted_message"] = [
                    "ciphertext": encrypted.ciphertext,
                    "sender_public_key": encrypted.senderPublicKey
                ]
                packet["encrypted"] = true
                packet["message_id"] = message.id

                // Include attachment metadata (encrypted separately if needed)
                if let attachment = message.attachment {
                    let attachmentJSON = try JSONEncoder().encode(attachment)
                    packet["attachment"] = String(data: attachmentJSON, encoding: .utf8) ?? ""
                }

                // Send to specific participant
                networkManager.sendChatMessage(packet, to: recipient)
                print("🔒 Sent E2E encrypted message to \(recipient)")
            }

        } catch {
            print("❌ Failed to send message: \(error)")
        }
    }

    private func broadcastPresence() {
        guard let networkManager = networkManager else { return }

        let presence: [String: Any] = [
            "type": "presence",
            "username": username,
            "address": userAddress,
            "online": isOnline,
            "public_key": cryptoManager.publicKeyString, // Include public key for E2E
            "timestamp": Date().timeIntervalSince1970
        ]

        networkManager.broadcastPresence(presence)
        print("👋 Broadcasting presence: \(username)")
    }

    /// Request public key from a peer
    private func requestPublicKey(from userAddress: String) {
        guard let networkManager = networkManager else { return }

        let request: [String: Any] = [
            "type": "request_public_key",
            "requester": self.userAddress,
            "target": userAddress,
            "timestamp": Date().timeIntervalSince1970
        ]

        // Broadcast request (in production, send directly to peer)
        networkManager.broadcastPresence(request)
        print("📨 Requested public key from \(userAddress)")
    }

    func receiveMessage(_ message: ChatMessage, from conversationId: String) {
        // Called when network receives a message
        if let index = allConversations.firstIndex(where: { $0.id == conversationId }) {
            var conversation = allConversations[index]
            conversation.messages.append(message)
            conversation.lastMessage = message
            conversation.unreadCount += 1

            if conversation.type == .direct {
                directMessages[directMessages.firstIndex(where: { $0.id == conversationId })!] = conversation
            } else {
                groupChats[groupChats.firstIndex(where: { $0.id == conversationId })!] = conversation
            }

            // Save to encrypted storage
            saveConversations()
            updateUnreadCount()
        }
    }

    /// Receive and decrypt encrypted message from network
    func receiveEncryptedMessage(packet: [String: Any]) {
        // Extract packet data
        guard let encrypted = packet["encrypted"] as? Bool,
              let conversationId = packet["conversation_id"] as? String,
              let senderAddress = packet["sender_address"] as? String,
              let senderUsername = packet["sender_username"] as? String,
              let timestamp = packet["timestamp"] as? TimeInterval else {
            print("⚠️  Invalid message packet format")
            return
        }

        do {
            var messageText: String

            if encrypted {
                // Decrypt E2E encrypted direct message
                guard let encryptedData = packet["encrypted_message"] as? [String: String],
                      let ciphertext = encryptedData["ciphertext"],
                      let senderPublicKey = encryptedData["sender_public_key"] else {
                    print("⚠️  Missing encrypted message data")
                    return
                }

                let encryptedMessage = EncryptedMessage(
                    ciphertext: ciphertext,
                    senderPublicKey: senderPublicKey
                )

                messageText = try cryptoManager.decryptMessage(encryptedMessage)
                print("🔓 Decrypted message from \(senderUsername)")

                // Store sender's public key for future messages
                registerPublicKey(senderPublicKey, for: senderAddress)

            } else {
                // Plain text channel message
                guard let messageJSON = packet["message"] as? String,
                      let messageData = messageJSON.data(using: .utf8) else {
                    print("⚠️  Invalid plaintext message format")
                    return
                }

                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                let message = try decoder.decode(ChatMessage.self, from: messageData)
                messageText = message.text
                print("📢 Received plaintext channel message from \(senderUsername)")
            }

            // Create message object
            let message = ChatMessage(
                id: packet["message_id"] as? String ?? UUID().uuidString,
                senderId: senderAddress,
                senderUsername: senderUsername,
                text: messageText,
                timestamp: Date(timeIntervalSince1970: timestamp),
                attachment: nil, // TODO: Decrypt attachment if present
                reactions: [],
                isEncrypted: encrypted
            )

            // Add to conversation
            receiveMessage(message, from: conversationId)

        } catch {
            print("❌ Failed to decrypt message: \(error)")
        }
    }

    /// Handle presence broadcast (includes public key exchange)
    func handlePresence(packet: [String: Any]) {
        guard let username = packet["username"] as? String,
              let address = packet["address"] as? String,
              let isOnline = packet["online"] as? Bool else {
            return
        }

        // Register public key if included
        if let publicKey = packet["public_key"] as? String {
            registerPublicKey(publicKey, for: address)
        }

        // Update online users list
        if let index = onlineUsers.firstIndex(where: { $0.id == address }) {
            onlineUsers[index].isOnline = isOnline
            onlineUsers[index].lastSeen = Date()
        } else if isOnline {
            let user = ChatUser(
                id: address,
                username: username,
                isOnline: isOnline,
                lastSeen: Date()
            )
            onlineUsers.append(user)
        }

        print("👤 User presence updated: \(username) (\(isOnline ? "online" : "offline"))")
    }

    // MARK: - Helpers

    private var allConversations: [ChatConversation] {
        directMessages + groupChats
    }

    private func updateUnreadCount() {
        totalUnreadCount = allConversations.reduce(0) { $0 + $1.unreadCount }
    }

    func markAsRead(_ conversation: ChatConversation) {
        if let index = allConversations.firstIndex(where: { $0.id == conversation.id }) {
            var updated = allConversations[index]
            updated.unreadCount = 0

            if updated.type == .direct {
                directMessages[directMessages.firstIndex(where: { $0.id == conversation.id })!] = updated
            } else {
                groupChats[groupChats.firstIndex(where: { $0.id == conversation.id })!] = updated
            }

            updateUnreadCount()
        }
    }

    // MARK: - Wallet Backup & Restore

    /// Generate wallet backup with encryption keys
    public func generateBackup() -> CryptoWalletBackup {
        return cryptoManager.exportBackup(
            username: username,
            walletAddress: userAddress
        )
    }

    /// Export backup as JSON string
    public func exportBackupJSON() throws -> String {
        let backup = generateBackup()
        return try backup.toJSON()
    }

    /// Get recovery seed phrase (12 words)
    public func getRecoverySeed() -> [String] {
        return cryptoManager.generateRecoverySeed()
    }

    /// Restore wallet from backup JSON
    public func restoreFromBackup(_ json: String) throws {
        let backup = try CryptoWalletBackup.fromJSON(json)

        // Restore user profile
        username = backup.username
        userAddress = backup.walletAddress

        // Save to UserDefaults
        UserDefaults.standard.set(username, forKey: "newton_chat_username")
        UserDefaults.standard.set(userAddress, forKey: "newton_wallet_address")

        // Restore crypto manager (this creates new instance)
        cryptoManager = try CryptoManager.restoreFromSeed(backup.seedPhrase)

        print("✅ Wallet restored from backup")
        print("   Username: \(username)")
        print("   Address: \(userAddress)")
        print("   Public Key: \(cryptoManager.publicKeyString)")
    }

    /// Restore from seed phrase only
    public func restoreFromSeed(_ seedWords: [String]) throws {
        cryptoManager = try CryptoManager.restoreFromSeed(seedWords)
        print("✅ Encryption keys restored from seed phrase")
        print("   Public Key: \(cryptoManager.publicKeyString)")
    }

}

// MARK: - Data Models

struct ChatUser: Identifiable, Codable {
    let id: String // Wallet address (UNIQUE identifier)
    var username: String // Display name (can be duplicate)
    var isOnline: Bool
    var lastSeen: Date

    /// Display name with discriminator (like Discord: "Alice#1234")
    var displayName: String {
        let discriminator = generateDiscriminator(from: id)
        return "\(username)#\(discriminator)"
    }

    /// Simple display name without discriminator
    var simpleDisplayName: String {
        return username
    }

    /// Short address for display (first 8 chars)
    var shortAddress: String {
        if id.count > 8 {
            return String(id.prefix(8)) + "..."
        }
        return id
    }

    /// Full display with address: "Alice#1234 (newt1q2w...)"
    var fullDisplayName: String {
        return "\(displayName) (\(shortAddress))"
    }

    /// Generate 4-digit discriminator from wallet address (deterministic)
    private func generateDiscriminator(from address: String) -> String {
        // Hash the address to get a consistent 4-digit number
        let hash = address.hashValue
        let discriminator = abs(hash) % 10000
        return String(format: "%04d", discriminator)
    }
}

struct ChatConversation: Identifiable, Codable {
    let id: String
    let type: ConversationType
    var name: String
    var participants: [String] // User wallet addresses (UNIQUE IDs)
    var messages: [ChatMessage]
    var lastMessage: ChatMessage?
    var unreadCount: Int

    enum ConversationType: String, Codable {
        case direct
        case group
        case channel
        case poolOperator
    }

    /// Display name for conversation
    var displayName: String {
        switch type {
        case .channel:
            return name // "#general", "#mining", etc.
        case .direct, .group, .poolOperator:
            return name // Will be set to other user's display name
        }
    }
}

struct ChatMessage: Identifiable, Codable {
    let id: String
    let senderId: String
    let senderUsername: String
    var text: String
    let timestamp: Date
    var attachment: ChatAttachment?
    var reactions: [MessageReaction]
    let isEncrypted: Bool

    var isFromCurrentUser: Bool {
        // Will compare with ChatManager's userAddress
        false
    }
}

struct ChatAttachment: Codable {
    let type: AttachmentType
    let content: String // File path, URL, or data
    var metadata: [String: String]

    enum AttachmentType: String, Codable {
        case image
        case file
        case transaction
    }
}

struct MessageReaction: Codable {
    let emoji: String
    var userIds: [String]

    var count: Int {
        userIds.count
    }
}

// MARK: - Storage Structure

struct ChatStorage: Codable {
    let directMessages: [ChatConversation]
    let groupChats: [ChatConversation]
}
