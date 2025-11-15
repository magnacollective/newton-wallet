import SwiftUI

struct ChatView: View {
    @EnvironmentObject var chatManager: ChatManager
    @State private var selectedTab: ChatTab = .dms
    @State private var showNewChat = false
    @State private var showUserProfile = false

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar with conversation list
            VStack(spacing: 0) {
                // Header with username
                ChatSidebarHeader(
                    username: chatManager.username,
                    showUserProfile: $showUserProfile
                )

                // Tab selector
                Picker("", selection: $selectedTab) {
                    Label("DMs", systemImage: "bubble.left.and.bubble.right.fill")
                        .tag(ChatTab.dms)
                    Label("Channels", systemImage: "number")
                        .tag(ChatTab.channels)
                }
                .pickerStyle(.segmented)
                .padding(NewtonSpacing.md)

                // Conversation list
                ScrollView {
                    LazyVStack(spacing: NewtonSpacing.xs) {
                        if selectedTab == .dms {
                            if chatManager.directMessages.isEmpty {
                                NewtonEmptyState(
                                    icon: "bubble.left.and.bubble.right",
                                    title: "No Conversations",
                                    message: "Start a DM with another miner",
                                    showLogo: false
                                )
                                .padding(.top, NewtonSpacing.xl)
                            } else {
                                ForEach(chatManager.directMessages) { conversation in
                                    ConversationRow(conversation: conversation)
                                        .onTapGesture {
                                            chatManager.activeConversation = conversation
                                            chatManager.markAsRead(conversation)
                                        }
                                }
                            }
                        } else {
                            ForEach(chatManager.groupChats) { conversation in
                                ConversationRow(conversation: conversation)
                                    .onTapGesture {
                                        chatManager.activeConversation = conversation
                                        chatManager.markAsRead(conversation)
                                    }
                            }
                        }
                    }
                    .padding(NewtonSpacing.sm)
                }

                // New chat button
                Button {
                    showNewChat = true
                } label: {
                    Label(selectedTab == .dms ? "New DM" : "Join Channel", systemImage: "plus.circle.fill")
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(NewtonSpacing.md)
                        .background(NewtonColors.primary.gradient, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .padding(NewtonSpacing.md)
            }
            .frame(width: 280)
            .background(.ultraThinMaterial)

            Divider()

            // Main chat area
            if let conversation = chatManager.activeConversation {
                ChatConversationView(conversation: conversation)
            } else {
                // Empty state
                NewtonEmptyState(
                    icon: "bubble.left.and.bubble.right",
                    title: "Welcome to Newton Chat",
                    message: "Select a conversation or start a new one to begin chatting with miners"
                )
            }
        }
        .background(NewtonColors.background)
        .sheet(isPresented: $showNewChat) {
            if selectedTab == .dms {
                NewDMSheet()
            } else {
                JoinChannelSheet()
            }
        }
        .sheet(isPresented: $showUserProfile) {
            UserProfileSheet()
        }
    }
}

// MARK: - Sidebar Header

struct ChatSidebarHeader: View {
    let username: String
    @Binding var showUserProfile: Bool

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            // Avatar
            ZStack {
                Circle()
                    .fill(NewtonColors.primaryGradient)
                    .frame(width: 40, height: 40)

                Text(username.prefix(1).uppercased())
                    .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("@\(username)")
                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                HStack(spacing: 4) {
                    Circle()
                        .fill(NewtonColors.accent)
                        .frame(width: 8, height: 8)
                    Text("Online")
                        .font(NewtonTypography.custom(NewtonTypography.caption1))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                showUserProfile = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(NewtonSpacing.md)
        .background(NewtonColors.surface.opacity(0.5))
    }
}

// MARK: - Conversation Row

struct ConversationRow: View {
    let conversation: ChatConversation

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            // Avatar/Icon
            ZStack {
                Circle()
                    .fill(conversation.type == .channel ? NewtonColors.secondary.opacity(0.2) : NewtonColors.primary.opacity(0.2))
                    .frame(width: 44, height: 44)

                if conversation.type == .channel {
                    Image(systemName: "number")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(NewtonColors.secondary)
                } else {
                    Text(conversation.name.prefix(1).uppercased())
                        .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))
                        .foregroundStyle(NewtonColors.primary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(conversation.name)
                        .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                        .lineLimit(1)

                    if conversation.unreadCount > 0 {
                        Spacer()
                        Text("\(conversation.unreadCount)")
                            .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(NewtonColors.primary, in: Capsule())
                    }
                }

                if let lastMessage = conversation.lastMessage {
                    Text(lastMessage.text)
                        .font(NewtonTypography.custom(NewtonTypography.caption1))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(NewtonSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: NewtonRadius.md)
                .fill(conversation.unreadCount > 0 ? NewtonColors.primary.opacity(0.1) : Color.clear)
        )
    }
}

// MARK: - Chat Conversation View

struct ChatConversationView: View {
    @EnvironmentObject var chatManager: ChatManager
    let conversation: ChatConversation
    @State private var messageText = ""
    @State private var showAttachmentPicker = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(conversation.name)
                        .font(NewtonTypography.display(NewtonTypography.title3, weight: .bold))

                    if conversation.type == .channel {
                        Text("\(conversation.messages.count) messages")
                            .font(NewtonTypography.custom(NewtonTypography.caption1))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                // Actions
                HStack(spacing: NewtonSpacing.md) {
                    Button {
                        // Video call
                    } label: {
                        Image(systemName: "video.fill")
                            .font(.system(size: 18))
                    }
                    .buttonStyle(.plain)

                    Button {
                        // Voice call
                    } label: {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 18))
                    }
                    .buttonStyle(.plain)

                    Button {
                        // Info
                    } label: {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 18))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(.secondary)
            }
            .padding(NewtonSpacing.lg)
            .background(.ultraThinMaterial)

            Divider()

            // Messages
            ScrollView {
                ScrollViewReader { proxy in
                    LazyVStack(spacing: NewtonSpacing.md) {
                        if conversation.messages.isEmpty {
                            NewtonEmptyState(
                                icon: "bubble.left",
                                title: "Start Chatting",
                                message: "Send a message to begin the conversation",
                                showLogo: false
                            )
                            .padding(.top, NewtonSpacing.xxl)
                        } else {
                            ForEach(conversation.messages) { message in
                                MessageBubble(message: message, conversationId: conversation.id)
                                    .id(message.id)
                            }
                        }
                    }
                    .padding(NewtonSpacing.lg)
                    .onChange(of: conversation.messages.count) {
                        if let lastMessage = conversation.messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }

            Divider()

            // Message input
            HStack(spacing: NewtonSpacing.md) {
                Button {
                    showAttachmentPicker = true
                } label: {
                    Image(systemName: "paperclip.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(NewtonColors.secondary)
                }
                .buttonStyle(.plain)

                TextField("Message @\(conversation.name)...", text: $messageText)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body))
                    .padding(NewtonSpacing.md)
                    .background(NewtonColors.surface, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                    .onSubmit {
                        sendMessage()
                    }

                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(messageText.isEmpty ? Color.secondary : NewtonColors.primary)
                }
                .buttonStyle(.plain)
                .disabled(messageText.isEmpty)
            }
            .padding(NewtonSpacing.lg)
            .background(.ultraThinMaterial)
        }
    }

    private func sendMessage() {
        guard !messageText.isEmpty else { return }

        chatManager.sendMessage(to: conversation, text: messageText)
        messageText = ""
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    @EnvironmentObject var chatManager: ChatManager
    let message: ChatMessage
    let conversationId: String

    private var isFromCurrentUser: Bool {
        message.senderId == chatManager.userAddress
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: NewtonSpacing.sm) {
            if isFromCurrentUser {
                Spacer()
            } else {
                // Avatar
                ZStack {
                    Circle()
                        .fill(NewtonColors.primary.opacity(0.2))
                        .frame(width: 32, height: 32)

                    Text(message.senderUsername.prefix(1).uppercased())
                        .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .bold))
                        .foregroundStyle(NewtonColors.primary)
                }
            }

            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 4) {
                if !isFromCurrentUser {
                    Text("@\(message.senderUsername)")
                        .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                // Message content
                VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: NewtonSpacing.sm) {
                    Text(message.text)
                        .font(NewtonTypography.custom(NewtonTypography.body))
                        .foregroundStyle(isFromCurrentUser ? .white : .primary)
                        .padding(NewtonSpacing.md)
                        .background(
                            isFromCurrentUser ? NewtonColors.primary : Color(nsColor: .controlBackgroundColor),
                            in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                        )

                    // Attachment (if any)
                    if let attachment = message.attachment {
                        AttachmentView(attachment: attachment)
                    }

                    // Reactions
                    if !message.reactions.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(message.reactions, id: \.emoji) { reaction in
                                ReactionChip(
                                    reaction: reaction,
                                    isActive: reaction.userIds.contains(chatManager.userAddress)
                                )
                                .onTapGesture {
                                    chatManager.addReaction(
                                        to: message.id,
                                        emoji: reaction.emoji,
                                        in: conversationId
                                    )
                                }
                            }

                            // Add reaction button
                            Button {
                                // Show emoji picker
                            } label: {
                                Image(systemName: "face.smiling")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.secondary)
                                    .padding(4)
                                    .background(NewtonColors.surface, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text(message.timestamp, style: .time)
                    .font(NewtonTypography.mono(NewtonTypography.caption2))
                    .foregroundStyle(.tertiary)
            }

            if !isFromCurrentUser {
                Spacer()
            }
        }
        .contextMenu {
            Button {
                chatManager.addReaction(to: message.id, emoji: "👍", in: conversationId)
            } label: {
                Label("👍", systemImage: "hand.thumbsup")
            }

            Button {
                chatManager.addReaction(to: message.id, emoji: "❤️", in: conversationId)
            } label: {
                Label("❤️", systemImage: "heart")
            }

            Button {
                chatManager.addReaction(to: message.id, emoji: "🎉", in: conversationId)
            } label: {
                Label("🎉", systemImage: "party.popper")
            }

            Divider()

            Button {
                // Copy message
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(message.text, forType: .string)
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
        }
    }
}

// MARK: - Reaction Chip

struct ReactionChip: View {
    let reaction: MessageReaction
    let isActive: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(reaction.emoji)
                .font(.system(size: 14))

            Text("\(reaction.count)")
                .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .semibold))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            isActive ? NewtonColors.primary.opacity(0.2) : NewtonColors.surface,
            in: Capsule()
        )
        .overlay(
            Capsule()
                .stroke(isActive ? NewtonColors.primary : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Attachment View

struct AttachmentView: View {
    let attachment: ChatAttachment

    var body: some View {
        switch attachment.type {
        case .transaction:
            TransactionAttachment(attachment: attachment)
        case .image:
            ImageAttachment(attachment: attachment)
        case .file:
            FileAttachment(attachment: attachment)
        }
    }
}

struct TransactionAttachment: View {
    let attachment: ChatAttachment

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            Image(systemName: "dollarsign.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(NewtonColors.accent.gradient)

            VStack(alignment: .leading, spacing: 4) {
                Text("Transaction")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                    .foregroundStyle(.secondary)

                if let amount = attachment.metadata["amount"] {
                    Text("\(amount) NEWT")
                        .font(NewtonTypography.mono(NewtonTypography.body, weight: .bold))
                        .foregroundStyle(NewtonColors.accent)
                }
            }

            Spacer()

            Button("View") {
                // View transaction
            }
            .buttonStyle(.bordered)
        }
        .padding(NewtonSpacing.md)
        .background(NewtonColors.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: NewtonRadius.md))
    }
}

struct ImageAttachment: View {
    let attachment: ChatAttachment

    var body: some View {
        // Placeholder for image
        RoundedRectangle(cornerRadius: NewtonRadius.md)
            .fill(NewtonColors.surface)
            .frame(height: 200)
            .overlay(
                Image(systemName: "photo")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
            )
    }
}

struct FileAttachment: View {
    let attachment: ChatAttachment

    var body: some View {
        HStack {
            Image(systemName: "doc.fill")
                .font(.system(size: 24))
                .foregroundStyle(NewtonColors.secondary)

            Text(attachment.metadata["filename"] ?? "File")
                .font(NewtonTypography.custom(NewtonTypography.body))

            Spacer()

            Button("Download") {
                // Download file
            }
            .buttonStyle(.bordered)
        }
        .padding(NewtonSpacing.md)
        .background(NewtonColors.surface, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
    }
}

// MARK: - Sheets

struct NewDMSheet: View {
    @EnvironmentObject var chatManager: ChatManager
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""

    var filteredUsers: [ChatUser] {
        if searchText.isEmpty {
            return chatManager.onlineUsers
        } else {
            return chatManager.onlineUsers.filter { user in
                user.username.lowercased().contains(searchText.lowercased())
            }
        }
    }

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            Text("Start New DM")
                .font(NewtonTypography.display(NewtonTypography.title2, weight: .bold))

            Text("Select a user to message")
                .font(NewtonTypography.custom(NewtonTypography.callout))
                .foregroundStyle(.secondary)

            // Search bar
            HStack(spacing: NewtonSpacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Search users...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body))

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(NewtonSpacing.md)
            .background(
                Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: NewtonRadius.md)
            )

            // User list (online users)
            if chatManager.onlineUsers.isEmpty {
                VStack(spacing: NewtonSpacing.md) {
                    Image(systemName: "person.2.slash")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)

                    Text("No Online Users")
                        .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))

                    Text("Connect to peers via P2P network to see online users")
                        .font(NewtonTypography.custom(NewtonTypography.callout))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .frame(maxHeight: .infinity)
            } else if filteredUsers.isEmpty {
                VStack(spacing: NewtonSpacing.md) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)

                    Text("No Results")
                        .font(NewtonTypography.custom(NewtonTypography.headline, weight: .bold))

                    Text("No users found matching '\(searchText)'")
                        .font(NewtonTypography.custom(NewtonTypography.callout))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: NewtonSpacing.sm) {
                        Text("\(filteredUsers.count) user(s) online")
                            .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, NewtonSpacing.sm)

                        ForEach(filteredUsers) { user in
                            Button {
                                let conversation = chatManager.createDirectMessage(with: user)
                                chatManager.activeConversation = conversation
                                dismiss()
                            } label: {
                                HStack(spacing: NewtonSpacing.md) {
                                    // Avatar
                                    ZStack {
                                        Circle()
                                            .fill(NewtonColors.primaryGradient)
                                            .frame(width: 36, height: 36)

                                        Text(user.username.prefix(1).uppercased())
                                            .font(NewtonTypography.custom(NewtonTypography.callout, weight: .bold))
                                            .foregroundStyle(.white)
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("@\(user.username)")
                                            .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))
                                            .foregroundStyle(.primary)

                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(NewtonColors.accent)
                                                .frame(width: 6, height: 6)

                                            Text("Online")
                                                .font(NewtonTypography.custom(NewtonTypography.caption2))
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(NewtonSpacing.md)
                                .background(
                                    Color(nsColor: .controlBackgroundColor).opacity(0.5),
                                    in: RoundedRectangle(cornerRadius: NewtonRadius.md)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, NewtonSpacing.sm)
                }
            }

            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 450, height: 550)
    }
}

struct JoinChannelSheet: View {
    @EnvironmentObject var chatManager: ChatManager
    @Environment(\.dismiss) var dismiss

    private let channels = ["#general", "#mining", "#pools", "#trading", "#help", "#dev"]

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            Text("Join Channel")
                .font(NewtonTypography.display(NewtonTypography.title2, weight: .bold))

            ScrollView {
                LazyVStack(spacing: NewtonSpacing.sm) {
                    ForEach(channels, id: \.self) { channel in
                        Button {
                            chatManager.joinChannel(channel)
                            dismiss()
                        } label: {
                            HStack {
                                Text(channel)
                                    .font(NewtonTypography.custom(NewtonTypography.body, weight: .semibold))

                                Spacer()

                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(NewtonColors.primary)
                            }
                            .padding(NewtonSpacing.md)
                            .background(NewtonColors.surface, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 400, height: 500)
    }
}

struct UserProfileSheet: View {
    @EnvironmentObject var chatManager: ChatManager
    @Environment(\.dismiss) var dismiss
    @State private var newUsername = ""

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            Text("User Profile")
                .font(NewtonTypography.display(NewtonTypography.title2, weight: .bold))

            VStack(spacing: NewtonSpacing.md) {
                Text("Username")
                    .font(NewtonTypography.custom(NewtonTypography.caption1, weight: .semibold))
                    .foregroundStyle(.secondary)

                TextField("Username", text: $newUsername)
                    .textFieldStyle(.plain)
                    .font(NewtonTypography.custom(NewtonTypography.body))
                    .padding(NewtonSpacing.md)
                    .background(NewtonColors.surface, in: RoundedRectangle(cornerRadius: NewtonRadius.md))

                Button("Update Username") {
                    chatManager.updateUsername(newUsername)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(newUsername.isEmpty)
            }

            Spacer()

            Button("Close") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding(NewtonSpacing.xl)
        .frame(width: 400, height: 300)
        .onAppear {
            newUsername = chatManager.username
        }
    }
}

// MARK: - Chat Tab

enum ChatTab {
    case dms
    case channels
}
