# 🚀 Quick Fix - Build Errors

## Problem
Build errors because new files aren't added to Xcode project:
- `Cannot find type 'UTXOSet' in scope`
- `Cannot find 'DNSSeedManager' in scope`
- etc.

## Solution (Choose One)

---

### ⚡ **FASTEST: Automatic (30 seconds)**

Run the automated Ruby script:

```bash
cd /Users/cruzflores/Desktop/NewtonWallet

# Install xcodeproj gem (first time only)
gem install xcodeproj

# Run the script
ruby add_files_to_xcode.rb

# Build
xcodebuild -project NewtonWallet.xcodeproj -scheme NewtonWallet build
```

**Done!** All files automatically added.

---

### 👆 **EASIEST: Manual via Xcode (2 minutes)**

1. **Run the helper script**:
   ```bash
   cd /Users/cruzflores/Desktop/NewtonWallet
   ./fix_build.sh
   ```
   This will open Xcode for you.

2. **In Xcode**:
   - Right-click `Newton/NewtonCore` folder
   - Select `Add Files to "NewtonWallet"...`
   - Select these 5 files (Cmd+Click to select multiple):
     * `UTXO.swift`
     * `DNSSeeds.swift`
     * `Script.swift`
     * `SegWit.swift`
     * `Bech32.swift`
   - **Uncheck** "Copy items if needed"
   - **Check** "Add to targets: NewtonWallet"
   - Click **Add**

3. **Build**:
   - Press `Cmd + B`

**Done!** All errors fixed.

---

### 🛠️ **ADVANCED: Command Line**

If Ruby script doesn't work, manually build:

```bash
cd /Users/cruzflores/Desktop/NewtonWallet

# Try building with xcodebuild first to see actual errors
xcodebuild -project NewtonWallet.xcodeproj \
           -scheme NewtonWallet \
           -configuration Debug \
           clean build 2>&1 | tee build.log

# If build fails due to missing files, open Xcode
open NewtonWallet.xcodeproj

# Then add files manually as described above
```

---

## Verification

After fixing, you should see in Xcode's Project Navigator:

```
NewtonWallet
├── Newton
│   ├── NewtonCore
│   │   ├── Block.swift
│   │   ├── Blockchain.swift
│   │   ├── Transaction.swift
│   │   ├── Wallet.swift
│   │   ├── Network.swift
│   │   ├── Storage.swift
│   │   ├── UTXO.swift ← NEW
│   │   ├── DNSSeeds.swift ← NEW
│   │   ├── Script.swift ← NEW
│   │   ├── SegWit.swift ← NEW
│   │   └── Bech32.swift ← NEW
│   └── NewtonMiner
├── Views
├── ViewModels
└── Tests ← NEW
    ├── UTXOTests.swift ← NEW
    ├── RBFTests.swift ← NEW
    ├── CheckpointTests.swift ← NEW
    └── DNSSeedTests.swift ← NEW
```

---

## Troubleshooting

### "gem install xcodeproj" fails

Install CocoaPods first:
```bash
sudo gem install cocoapods
sudo gem install xcodeproj
```

### Ruby script errors

Use manual method with Xcode instead.

### Still getting build errors after adding files

Clean build folder:
```bash
# In Xcode
# Product → Clean Build Folder (Cmd + Shift + K)

# Or via terminal
xcodebuild clean -project NewtonWallet.xcodeproj
```

Then build again.

### "Cannot find type 'PeerInfo'"

Make sure `DNSSeeds.swift` is added to the project (contains `PeerInfo` struct).

### Tests folder not appearing

Add Tests folder to project:
1. Right-click project root
2. Add Files to "NewtonWallet"
3. Select entire `Tests` folder
4. Check "Create groups"
5. Check "Add to targets: NewtonWalletTests"

---

## Expected Result

✅ **0 build errors**
✅ **All new features compile**
✅ **Ready to run app**

---

## Next Steps After Fixing

1. **Run the app**: `Cmd + R` in Xcode
2. **Run tests**: `Cmd + U` in Xcode
3. **Read documentation**:
   - `100_PERCENT_PRODUCTION_READY.md` - Complete feature list
   - `DEPLOYMENT_GUIDE.md` - How to deploy
   - `FEATURES_IMPLEMENTED.md` - Implementation details

---

**Need Help?**

Check `ADD_FILES_TO_XCODE.md` for detailed step-by-step instructions with screenshots.
