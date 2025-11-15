# Newton Wallet - Installation Guide

Quick installation instructions for Newton Wallet v1.0

---

## 📥 Download

**Latest Release**: v1.0.0
**File**: `NewtonWallet-1.0.0.dmg`
**Size**: ~50 MB
**Platform**: macOS 15.3+

[Download from GitHub Releases](https://github.com/magnacollective/newton-wallet/releases/latest)

---

## ✅ System Requirements

- **macOS**: 15.3 (Sequoia) or later
- **Processor**: Apple Silicon (M1/M2/M3/M4) or Intel Mac
- **RAM**: 4 GB minimum, 8 GB recommended
- **Storage**: 100 MB free space
- **Network**: Internet connection for P2P sync

---

## 🚀 Installation Steps

### 1. Download the DMG

Click the download link above to get `NewtonWallet-1.0.0.dmg`

### 2. Verify Download (Optional)

```bash
# Check SHA-256 checksum
shasum -a 256 ~/Downloads/NewtonWallet-1.0.0.dmg

# Should match:
# [checksum will be added here]
```

### 3. Open the DMG

Double-click `NewtonWallet-1.0.0.dmg` in your Downloads folder

### 4. Install to Applications

Drag **Newton Wallet** icon to the **Applications** folder

### 5. First Launch

#### ⚠️ Important: Security Notice

Since the app is not notarized, macOS will show a security warning.

**To open the app:**

1. Open **Applications** folder
2. **Right-click** on Newton Wallet (⌃ + Click)
3. Select **"Open"** from the menu
4. Click **"Open"** in the dialog

**Alternative method:**
```bash
xattr -cr /Applications/Newton\ Wallet.app
open /Applications/Newton\ Wallet.app
```

---

## ✨ First Run

On first launch, Newton Wallet will:

1. ✅ Generate a new wallet address
2. ✅ Create the genesis blockchain
3. ✅ Initialize P2P network
4. ✅ Create default chat channels

**Your wallet is ready to use!**

---

## 🎯 Quick Start

### Start Mining

1. Click **Mining** tab
2. Adjust threads (recommended: 8-10)
3. Enable Neural Engine (if available)
4. Click **Start Mining**

### View Balance

1. Click **Wallet** tab
2. See your balance update as you mine
3. View transaction history

### Create Additional Wallets

1. Click **Wallet** tab
2. Click **+ Add Address**
3. Name it (e.g., "Savings")
4. Click **Create**

---

## 🔐 Backup Your Wallet

**CRITICAL: Backup your recovery phrase immediately!**

1. Go to **Wallet** tab
2. Click **Security & Backup**
3. Click **View Recovery Phrase**
4. Write down all 12 words
5. Store in a safe place

**⚠️ Anyone with your recovery phrase can access your funds!**

---

## 🗑️ Uninstallation

### Remove App Only

```bash
rm -rf /Applications/Newton\ Wallet.app
```

### Complete Removal (⚠️ Deletes Wallet!)

```bash
# Remove app
rm -rf /Applications/Newton\ Wallet.app

# Remove all data
rm -rf ~/Library/Application\ Support/Newton
rm -rf ~/Library/Containers/com.magna.NewtonWallet
rm ~/Library/Preferences/com.magna.NewtonWallet.plist
```

---

## 🐛 Troubleshooting

### "Cannot open because from unidentified developer"

**Solution**: Right-click → Open (don't double-click)

### "App is damaged"

```bash
xattr -cr /Applications/Newton\ Wallet.app
```

### App won't launch

1. Check macOS version (15.3+ required)
2. Restart Mac
3. Try reinstalling

### Mining not working

1. Check CPU thread count
2. Disable battery auto-pause
3. Check Activity Monitor

### Balance not updating

1. Let blockchain sync complete
2. Restart the app
3. Check you're on the correct wallet address

---

## 📞 Support

**Issues**: https://github.com/magnacollective/newton-wallet/issues
**Documentation**: See README.md

---

## 🎉 Enjoy Newton Wallet!

Start mining and earning NEWT tokens today!
