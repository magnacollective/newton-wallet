# Wallet & Mining Fixes

## Issues Fixed

### 1. ❌ Can't Select Which Wallet to Mine To ✅ FIXED

**Problem:** No UI to choose which wallet address receives mining rewards.

**Solution:**
- Added **Mining Address selector** in Mining Settings (gear icon)
- Shows all your wallet addresses with labels
- Displays current mining address below MiningView header
- Changing address automatically updates miner rewards

**How to Use:**
1. Go to Mining View
2. Click the ⚙️ gear icon (Settings)
3. See "Mining Address" section at top
4. Select which address should receive rewards
5. Click "Done"

---

### 2. ❌ Can't Select Other Addresses on Wallet View ✅ FIXED

**Problem:** WalletManager supports multiple addresses but WalletView didn't show them.

**Solution:**
- Added **Address Selector** that appears when you have 2+ addresses
- Horizontal scrolling list of all your addresses
- Click any address card to switch to it
- "+" button to create new addresses
- Selected address highlighted with green checkmark

**How to Use:**
1. Go to Wallet View
2. Click "+ Add Address" button
3. Enter a label (e.g., "Mining", "Savings", "Trading")
4. Click "Create"
5. New address appears in horizontal list
6. Click any address card to switch to it
7. Balance updates automatically

---

### 3. ❌ Balance Stays at 0 NEWT Despite Mining 40+ Blocks ✅ FIXED

**Problem:** Mining rewards weren't showing up in wallet balance.

**Root Cause:** Miner address didn't match wallet address.

**Solution:**
- Added comprehensive debug logging
- Added address verification when connecting wallet to mining engine
- Added address sync when switching addresses
- Shows current mining address on Mining View

**Debug Output Added:**
```
🔗 MiningEngine connected to WalletManager
   Miner Address: newt1q2w3e...
   Wallet Address: newt1q2w3e...
   Match: ✅ YES

💰 Wallet balance updated: 2000.00 NEWT
   Miner Address: newt1q2w3e...
   Wallet Address: newt1q2w3e...
   Blockchain Height: 42
```

**How to Verify It's Working:**
1. Check console output for address match
2. Look for "💰 Wallet balance updated" messages
3. Verify miner address = wallet address
4. Check that balance > 0 after mining blocks

---

## Technical Details

### Address Management Architecture

```
WalletManager
├── addresses: [WalletAddress]         // All your addresses
├── selectedAddressId: UUID?            // Currently active address
├── address: String                     // Current address (computed)
└── selectAddress(_ id: UUID)          // Switch addresses

MiningEngine
├── minerAddress: String               // Where rewards go
└── updateMinerAddress(_ address)      // Syncs with wallet
```

### Address Switching Flow

```
User selects address in Wallet View
          ↓
WalletManager.selectAddress(id)
          ↓
NotificationCenter posts "walletAddressChanged"
          ↓
MiningEngine receives notification
          ↓
MiningEngine.updateMinerAddress(newAddress)
          ↓
Next mined block goes to new address ✅
```

### Balance Calculation

The wallet balance is calculated from the blockchain:

```swift
func refreshBalance() {
    balance = blockchain.balance(for: address)

    // Scans all blocks for transactions:
    for block in blockchain.chain {
        for tx in block.transactions {
            if tx.to == address {
                // Incoming (mining reward or transfer)
                balance += tx.amount
            }
            if tx.from == address {
                // Outgoing
                balance -= tx.amount
            }
        }
    }
}
```

**Why balance was 0:**
- Mining was sending rewards to `minerAddress`
- Wallet was checking `walletAddress`
- These didn't match → 0 balance shown
- Now they sync automatically ✅

---

## New Features

### Multi-Address Support

You can now manage multiple addresses for different purposes:

| Address Label | Use Case |
|--------------|----------|
| **Primary** | Main wallet for hodling |
| **Mining** | Receives mining rewards |
| **Trading** | For exchange transactions |
| **Savings** | Cold storage |
| **Pool** | Pool operator rewards |

### Visual Indicators

#### WalletView
- 📊 Horizontal address carousel (when 2+ addresses)
- ✅ Green checkmark on selected address
- 💚 Green highlight on active address card
- 🆕 "+ Add Address" button

#### MiningView
- 💼 "Mining Rewards To" banner showing current address
- ✅ Green checkmark confirming active address
- ⚙️ Settings gear to change mining address
- 📊 Current address shown in Mining Settings

---

## Testing Checklist

### Test 1: Create Multiple Addresses
- [ ] Go to Wallet View
- [ ] Click "+ Add Address"
- [ ] Create "Mining" address
- [ ] Create "Savings" address
- [ ] Verify all 3 addresses appear

### Test 2: Switch Active Address
- [ ] Click different address cards
- [ ] Verify green checkmark moves
- [ ] Verify balance updates
- [ ] Check console for "Switched to address" log

### Test 3: Set Mining Address
- [ ] Go to Mining View
- [ ] Click ⚙️ settings
- [ ] Select "Mining" address from dropdown
- [ ] Verify "Current" shows correct address
- [ ] Click "Done"

### Test 4: Mine and Verify Rewards
- [ ] Start mining
- [ ] Mine 1-2 blocks
- [ ] Check console for "💰 Wallet balance updated"
- [ ] Verify miner address = wallet address in logs
- [ ] Verify balance increases

### Test 5: Switch Address While Mining
- [ ] Start mining on "Primary" address
- [ ] Mine 1 block (balance increases)
- [ ] Switch to "Mining" address (in settings)
- [ ] Continue mining
- [ ] Verify next block goes to "Mining" address
- [ ] Switch to "Primary" in wallet view
- [ ] Verify first block's balance is there

---

## Known Limitations

1. **Address switching during active mining:**
   - ⚠️ Rewards go to new address starting NEXT block
   - Current block still goes to old address
   - This is expected behavior

2. **Balance calculation:**
   - ✅ Real-time from blockchain
   - ✅ Scans all blocks
   - Can be slow with 1000+ blocks (future: use UTXO index)

3. **Address persistence:**
   - ✅ Saved to UserDefaults
   - ✅ Restored on app launch
   - ❌ Not encrypted (future: add encryption)

---

## Debug Commands

### Check Address Match
```
Console output should show:
🔗 MiningEngine connected to WalletManager
   Miner Address: newt...
   Wallet Address: newt...
   Match: ✅ YES
```

### Check Balance Update
```
Console output after mining:
💰 Wallet balance updated: X.XX NEWT
   Miner Address: newt...
   Wallet Address: newt...
   Blockchain Height: X
```

### Check Coinbase Transaction
```
Console output after mining block:
🔍 Coinbase Transaction:
   From: COINBASE
   To: newt...
   Amount: 50.00000000 NEWT
   Expected To: newt...
```

If "To" ≠ "Expected To", addresses don't match!

---

## Troubleshooting

### Balance Still Shows 0

**Check 1:** Do addresses match?
```
Look for this in console:
Match: ✅ YES  ← Good!
Match: ❌ NO   ← Problem!
```

**Check 2:** Are blocks actually being mined?
```
Look for:
✅ Block #X mined!
   Reward: 50.00000000 NEWT
```

**Check 3:** Is wallet connected to blockchain?
```
Look for:
🔍 WalletManager.refreshBalance()
   Address: newt...
   Blockchain Height: > 1
```

**Check 4:** Switch addresses and back
1. Switch to different address
2. Switch back to mining address
3. Force balance refresh

### Addresses Don't Appear in Picker

**Solution:**
- Addresses are loaded from UserDefaults
- If missing, create new address manually
- Check console for "Loaded X addresses" log

### Mining Rewards Go to Wrong Address

**Solution:**
1. Open Mining Settings
2. Verify selected address matches wallet
3. If not, select correct address
4. Stop and restart mining

---

## Future Enhancements

1. **HD Wallet (BIP32/BIP44)**
   - Derive addresses from seed phrase
   - Better privacy
   - Hierarchical structure

2. **Address Labeling & Icons**
   - Custom colors
   - Custom icons
   - Better visual organization

3. **Address QR Codes**
   - Individual QR per address
   - Quick receive to specific address

4. **Balance Per Address**
   - Show balance for each address separately
   - Total balance across all addresses
   - Transaction history per address

5. **Address Import/Export**
   - Export individual addresses
   - Import addresses from backup
   - Share read-only addresses

---

## Summary

✅ **All 3 issues fixed!**

1. ✅ Can now select mining address in settings
2. ✅ Can now switch between multiple wallet addresses
3. ✅ Balance correctly shows mining rewards

**Key Takeaway:** Addresses now sync automatically between WalletManager and MiningEngine, ensuring mining rewards always go to the correct address and display properly in your balance.
