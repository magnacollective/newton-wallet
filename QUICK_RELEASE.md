# Quick Release Guide - TL;DR

Fast guide to get Newton Wallet to users ASAP.

## 🚀 Fastest Path to Distribution (5 Minutes)

### Step 1: Build the DMG
```bash
cd /Users/cruzflores/Desktop/NewtonWallet
./build-release.sh
```

This creates: `~/Desktop/NewtonWallet-1.0.0.dmg`

### Step 2: Test It
1. Open the DMG
2. Drag to a test folder
3. Launch and verify it works
4. Test mining, wallet, blockchain features

### Step 3: Upload to GitHub

```bash
# Create a new release on GitHub
gh release create v1.0.0 \
  --title "Newton Wallet v1.0.0" \
  --notes "Initial public release of Newton Wallet - macOS cryptocurrency wallet" \
  ~/Desktop/NewtonWallet-1.0.0.dmg

# Or manually:
# 1. Go to https://github.com/yourname/newton-wallet/releases/new
# 2. Tag: v1.0.0
# 3. Title: Newton Wallet v1.0.0
# 4. Upload the DMG file
# 5. Publish release
```

### Step 4: Share the Link
```
Download Newton Wallet:
https://github.com/yourname/newton-wallet/releases/download/v1.0.0/NewtonWallet-1.0.0.dmg

Installation:
1. Download DMG
2. Open DMG
3. Drag to Applications
4. Right-click → Open (first time only)
```

## ⚠️ Important Notes for Users

**They WILL see a security warning:**
> "Newton Wallet cannot be opened because it is from an unidentified developer"

**Tell them to:**
1. Right-click the app (don't double-click)
2. Click "Open"
3. Click "Open" again in the dialog

**Or run this command:**
```bash
xattr -cr /Applications/Newton\ Wallet.app
```

## 📈 Upgrade to Professional Later

When you're ready for wider distribution:
1. Get Apple Developer account ($99/year)
2. Sign and notarize the app
3. Users won't see warnings anymore
4. See `DISTRIBUTION_GUIDE.md` for details

## 🎯 Distribution Channels

### Now (Free)
- ✅ GitHub Releases
- ✅ Direct download link
- ✅ Share on Discord/Reddit
- ✅ Email to beta testers

### Later (Paid)
- 🔐 Notarized app (no warnings)
- 🍺 Homebrew Cask
- 📱 Mac App Store
- 🌐 Professional website

## 📋 Pre-Release Checklist

- [ ] App builds without errors
- [ ] All features work
- [ ] No test/hardcoded data
- [ ] Icon shows correctly
- [ ] Version number is correct (1.0.0)
- [ ] README is updated
- [ ] License file included
- [ ] Privacy policy (for crypto app)

## 🎉 That's It!

Run `./build-release.sh` and you're ready to distribute!
