# Newton Wallet - Installation Guide

## 📥 Download

Download the latest version from:
- **GitHub Releases**: https://github.com/yourname/newton-wallet/releases
- **Direct Download**: [NewtonWallet-1.0.0.dmg](download-link)

---

## 💻 System Requirements

- **macOS**: 15.3 (Sequoia) or later
- **Architecture**: Apple Silicon (M1/M2/M3/M4) or Intel
- **Storage**: 100 MB free space
- **RAM**: 4 GB minimum, 8 GB recommended

---

## 🚀 Installation Steps

### Step 1: Download the DMG
1. Download `NewtonWallet-1.0.0.dmg` from the link above
2. Wait for download to complete

### Step 2: Verify Download (Optional but Recommended)
```bash
# Check SHA-256 checksum
shasum -a 256 ~/Downloads/NewtonWallet-1.0.0.dmg
# Compare with checksum from release notes
```

### Step 3: Open the DMG
1. Double-click `NewtonWallet-1.0.0.dmg` in your Downloads folder
2. A new window will open showing the Newton Wallet app

### Step 4: Install to Applications
1. Drag the **Newton Wallet** icon to the **Applications** folder
2. Wait for the copy to complete
3. Eject the DMG by clicking the eject button or dragging it to trash

### Step 5: First Launch

#### Option A: If App is Notarized (No Warning)
1. Open **Applications** folder
2. Double-click **Newton Wallet**
3. App opens normally

#### Option B: If App is Unsigned (Gatekeeper Warning)
1. Open **Applications** folder
2. **Right-click** (or Control-click) on **Newton Wallet**
3. Select **Open** from the context menu
4. Click **Open** in the security dialog
5. App will launch and remember this choice

**Alternative Method:**
```bash
# Open Terminal and run:
xattr -cr /Applications/Newton\ Wallet.app
# Then open normally from Applications
```

### Step 6: First Run Setup
1. Newton Wallet will automatically:
   - Generate a new wallet address
   - Create the genesis blockchain
   - Initialize the P2P network
2. You're ready to start mining!

---

## 🔄 Updating

### Manual Update
1. Download the new DMG file
2. Quit Newton Wallet if running
3. Follow installation steps above
4. Replace the old app when copying to Applications
5. Your wallet data and blockchain are preserved

### Automatic Updates (Coming Soon)
Future versions will check for updates automatically.

---

## 🗑️ Uninstallation

### Complete Removal
```bash
# Remove application
rm -rf /Applications/Newton\ Wallet.app

# Remove app data (⚠️ WARNING: This deletes your wallet!)
rm -rf ~/Library/Application\ Support/Newton
rm -rf ~/Library/Containers/com.magna.NewtonWallet
rm ~/Library/Preferences/com.magna.NewtonWallet.plist

# Remove chat data
rm -rf ~/Library/Application\ Support/NewtonWallet
```

### Keep Wallet Data (Reinstall Only)
```bash
# Only remove application
rm -rf /Applications/Newton\ Wallet.app
# Your wallet and blockchain data are preserved
```

---

## 🛟 Troubleshooting

### "App is damaged and can't be opened"

This is a Gatekeeper security warning. Fix:
```bash
# Remove quarantine attribute
xattr -cr /Applications/Newton\ Wallet.app
```

### "App can't be opened because it is from an unidentified developer"

1. Right-click → Open (don't double-click)
2. Or go to **System Settings → Privacy & Security**
3. Click "Open Anyway" next to the warning about Newton Wallet

### App Won't Launch

```bash
# Reset app permissions
xattr -cr /Applications/Newton\ Wallet.app

# Check if running already
ps aux | grep "Newton Wallet"

# Force quit if needed
killall "Newton Wallet"
```

### Missing Icon in Dock/Menu Bar

1. Clean build folder in Xcode
2. Rebuild the app
3. Or wait for next release with icon fix

### Blockchain Won't Sync

1. Check network connection
2. Quit and restart the app
3. Clear blockchain data:
   ```bash
   rm -rf ~/Library/Containers/com.magna.NewtonWallet/Data/Library/Application\ Support/Newton/
   ```
4. Restart app (will resync from genesis)

### Mining Not Working

1. Check CPU thread settings in Settings
2. Ensure you're not on battery power (if auto-pause enabled)
3. Check Activity Monitor for high CPU usage
4. Try reducing thread count

---

## 🔐 Security Best Practices

### Backup Your Wallet
1. Go to **Wallet → Security & Backup**
2. Click **View Recovery Phrase**
3. Write down your 12-word recovery phrase
4. Store in a safe, offline location
5. **NEVER share with anyone**

### Regular Backups
```bash
# Backup wallet data
cp -R ~/Library/Containers/com.magna.NewtonWallet/Data/Library/Application\ Support/Newton \
     ~/Desktop/NewtonWallet-Backup-$(date +%Y%m%d)
```

### Security Tips
- ✅ Keep your recovery phrase offline
- ✅ Use strong passwords
- ✅ Keep macOS updated
- ✅ Enable FileVault disk encryption
- ❌ Never share your private key
- ❌ Don't download from unofficial sources

---

## 📞 Support

### Getting Help
- **GitHub Issues**: https://github.com/yourname/newton-wallet/issues
- **Documentation**: https://docs.newtonwallet.com
- **Discord**: https://discord.gg/newton (if available)
- **Email**: support@newtonwallet.com

### Before Reporting Issues
1. Check if the issue is already reported
2. Include:
   - macOS version
   - Newton Wallet version
   - Steps to reproduce
   - Error messages (if any)
   - Screenshots (if helpful)

---

## ✅ Post-Installation Checklist

- [ ] App installed in Applications folder
- [ ] App launches successfully
- [ ] Wallet address generated
- [ ] Blockchain initialized
- [ ] Can create additional wallet addresses
- [ ] Mining starts successfully
- [ ] Recovery phrase backed up
- [ ] Understand how to receive/send NEWT

---

## 🎉 You're Ready!

Newton Wallet is now installed and ready to use. Start mining to earn your first NEWT tokens!

**Quick Start:**
1. Go to the **Mining** tab
2. Click **Start Mining**
3. Watch your first blocks being mined
4. Check your balance in the **Wallet** tab

Happy mining! 🚀
