# Newton Wallet Identity System

## Overview

Newton Wallet uses a **Discord-style identity system** where usernames can be duplicated, but each user has a unique identifier.

## Identity Components

### 1. **Wallet Address** (Unique Identifier)
- **Purpose**: Cryptographic unique ID for each user
- **Example**: `newt1q2w3e4r5t6y7u8i9o0p`
- **Properties**:
  - ✅ Guaranteed unique (cryptographically generated)
  - ✅ Never changes
  - ✅ Used for all lookups, routing, and encryption
- **Storage**: `userAddress` in ChatManager

### 2. **Username** (Display Name)
- **Purpose**: Human-readable name chosen by user
- **Example**: `Alice`, `Bob`, `CryptoMiner99`
- **Properties**:
  - ❌ NOT unique (multiple users can have same username)
  - ✅ Can be changed anytime
  - ✅ Persisted in UserDefaults
- **Storage**: `username` in ChatManager

### 3. **Discriminator** (4-digit number)
- **Purpose**: Differentiate users with same username
- **Example**: `#1234`, `#5678`
- **Properties**:
  - ✅ Deterministically generated from wallet address
  - ✅ Always the same for a given wallet address
  - ✅ Creates unique display name
- **Algorithm**: `hash(walletAddress) % 10000`

## Display Name Formats

### Standard Display: `Username#Discriminator`
```swift
"Alice#1234"
"Bob#5678"
"CryptoMiner99#0042"
```

### Full Display: `Username#Discriminator (address...)`
```swift
"Alice#1234 (newt1q2w...)"
"Bob#5678 (newt1q9i8...)"
```

### Simple Display: `Username` (no discriminator)
```swift
"Alice"
"Bob"
```
⚠️ Use only when context is clear (single conversation)

## Example Scenarios

### Scenario 1: Two Users Named "Alice"

```
User A:
  - Wallet Address: newt1q2w3e4r5t6y7u8i9o0p
  - Username: Alice
  - Discriminator: #1234
  - Display: "Alice#1234"

User B:
  - Wallet Address: newt1q9i8u7y6t5r4e3w2q1p
  - Username: Alice
  - Discriminator: #5678
  - Display: "Alice#5678"

✅ Users can tell them apart!
✅ System uses wallet address for routing
```

### Scenario 2: User Changes Username

```
Before:
  - Username: "OldName"
  - Display: "OldName#1234"
  - Wallet: newt1q2w3e4r5...

After:
  - Username: "NewName"
  - Display: "NewName#1234"  ← Discriminator stays same!
  - Wallet: newt1q2w3e4r5...  ← Address stays same!

✅ Conversations remain intact (linked by address)
✅ Public key mappings preserved
✅ Identity continuity maintained
```

## Technical Implementation

### ChatUser Model
```swift
struct ChatUser {
    let id: String              // Wallet address (UNIQUE)
    var username: String        // Display name (can duplicate)
    var isOnline: Bool
    var lastSeen: Date

    var displayName: String {
        "\(username)#\(discriminator)"
    }
}
```

### Conversation Participants
```swift
struct ChatConversation {
    var participants: [String]  // Array of wallet addresses (NOT usernames!)
    // ...
}
```

### User Lookup
```swift
// ✅ CORRECT: Lookup by wallet address (unique)
func findUser(byAddress: String) -> ChatUser?

// ⚠️ CAREFUL: Lookup by username (may return multiple users)
func findUsers(byUsername: String) -> [ChatUser]
```

## Best Practices

### DO ✅
1. **Store wallet addresses** in conversations and relationships
2. **Use `displayName`** in UI to show username + discriminator
3. **Lookup users by address** for routing and encryption
4. **Allow username changes** without breaking functionality

### DON'T ❌
1. **Don't use username as unique identifier**
2. **Don't assume usernames are unique**
3. **Don't break conversations when username changes**
4. **Don't route messages by username**

## UI Display Guidelines

### Chat List
```
Direct Messages:
  Alice#1234          "Hey, how are you?"
  Bob#5678            "Block mined! 🎉"
  Alice#9999          "Thanks for the coins!"
                      ↑ Different Alice!
```

### Message Headers
```
┌─────────────────────────────────────┐
│ Alice#1234                    10:30 │  ← Show discriminator
│ Hey! Want to join my mining pool?   │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Alice#9999                    10:32 │  ← Different user!
│ Sure, what's the address?           │
└─────────────────────────────────────┘
```

### User Profile
```
┌───────────────────────────────────┐
│          Alice#1234               │  ← Username + Discriminator
│      (newt1q2w3e4r5...)           │  ← Wallet Address
│                                   │
│  Public Key: AgB8m...             │
│  Online: Yes                      │
│  Last Seen: Just now              │
└───────────────────────────────────┘
```

### Search/Add User
```
Search: "Alice"

Results:
  👤 Alice#1234 (newt1q2w3...)  ← Multiple results OK
  👤 Alice#5678 (newt1q9i8...)
  👤 Alice#9999 (newt1qzxc...)

Select user to start conversation
```

## Security Implications

### Public Key Mapping
```swift
publicKeys[walletAddress] = publicKey  // ✅ Use address
```
If we used username, changing username would break encryption!

### Message Routing
```swift
// ✅ CORRECT
conversation.participants = ["newt1q2w3..."]  // Wallet address
networkManager.sendChatMessage(packet, to: walletAddress)

// ❌ WRONG
conversation.participants = ["Alice"]  // Username
networkManager.sendChatMessage(packet, to: username)  // Which Alice?!
```

### Identity Verification
```
Message from: "Alice#1234"
Sender Address: newt1q2w3e4r5...
Public Key: AgB8m...

✅ Verify: Does discriminator match address?
✅ Verify: Does public key belong to this address?
✅ Verify: Is signature valid?
```

## Comparison with Other Platforms

| Platform | Username | Unique ID | Format |
|----------|----------|-----------|--------|
| **Discord** | Can duplicate | User ID (snowflake) | `Username#1234` |
| **Telegram** | Can duplicate | User ID (integer) | `@username` |
| **Twitter** | Unique | User ID | `@username` |
| **Newton** | Can duplicate | Wallet Address | `Username#1234` |

## Migration Guide

### For Existing Code

If you have code that uses usernames as identifiers:

#### Before (❌ Wrong)
```swift
// Looking up by username
let user = users.first(where: { $0.username == "Alice" })

// Storing username in conversation
conversation.participants = ["Alice", "Bob"]

// Routing by username
sendMessage(to: "Alice")
```

#### After (✅ Correct)
```swift
// Looking up by wallet address
let user = chatManager.findUser(byAddress: "newt1q2w3...")

// Storing wallet addresses in conversation
conversation.participants = ["newt1q2w3...", "newt1q9i8..."]

// Routing by wallet address
sendMessage(to: "newt1q2w3...")
```

## FAQ

### Q: Can I hide the discriminator in the UI?
**A:** You can use `simpleDisplayName` in contexts where it's clear (like inside a DM), but always show it in lists to avoid confusion.

### Q: What if two addresses generate the same discriminator?
**A:** Extremely rare (1 in 10,000 chance) but possible. In this case, fall back to showing truncated addresses: `Alice#1234 (newt1q2w...)` vs `Alice#1234 (newt1q9i8...)`

### Q: Can users choose their discriminator?
**A:** No, it's deterministically generated from the wallet address to ensure consistency across all clients and prevent impersonation.

### Q: What happens when a user restores their wallet on a new device?
**A:** Since the wallet address is restored from the seed phrase, the discriminator will be exactly the same. Perfect continuity!

### Q: Can someone impersonate another user by copying their username?
**A:** They'll get a different discriminator (different wallet address). Plus, E2E encryption verifies the sender's identity via public keys.

## Summary

✅ **Wallet Address** = Your true identity (unique, permanent)
✅ **Username** = Your display name (changeable, can duplicate)
✅ **Discriminator** = Derived from address (makes display name unique)
✅ **Display Name** = `Username#Discriminator` (shown to users)

This system provides:
- ✅ User-friendly display names
- ✅ Guaranteed uniqueness under the hood
- ✅ Freedom to change usernames
- ✅ No username squatting issues
- ✅ Clear differentiation between duplicate names
- ✅ Cryptographic identity verification
