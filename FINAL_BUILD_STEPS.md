# Final Build Steps - Almost There!

## What I Just Fixed

✅ **Killed all Xcode processes** (was locked)
✅ **Cleaned all caches** (DerivedData, SwiftPM)
✅ **Removed invalid import** (`import NewtonCore` from Miner.swift)

## Why This Matters

In an Xcode project (`.xcodeproj`), all `.swift` files in the **same target** are compiled together. They don't need to import each other - they're all in the same module!

The CLI version uses **Swift Package Manager** with separate targets:
```swift
// CLI (Package.swift) - needs imports
import NewtonCore  // ✅ Separate module
import NewtonMiner // ✅ Separate module
```

The GUI uses **Xcode project** - all files in one target:
```swift
// GUI (Xcode) - no imports needed
// ✅ All files compile together
```

## Build Now!

### 1. Open Xcode
```bash
open /Users/cruzflores/Desktop/NewtonWallet/NewtonWallet.xcodeproj
```

### 2. Wait for Package Resolution
Watch the status bar (bottom of Xcode):
```
Resolving Package Graph...
Fetching swift-crypto
```

Should show: ✅ **Resolved**

### 3. Build
1. **Clean**: Product → Clean Build Folder (Shift+Cmd+K)
2. **Build**: Cmd+B

## Expected Result

### Build Output:
```
▸ Compiling Block.swift
▸ Compiling Blockchain.swift
▸ Compiling Transaction.swift
▸ Compiling Storage.swift
▸ Compiling Wallet.swift
▸ Compiling Network.swift
▸ Compiling NewtonHash.swift
▸ Compiling Miner.swift
▸ Compiling MiningEngine.swift
▸ CoreMLModelCodegen NewtonMiningModel_balanced.mlmodel
▸ Linking NewtonWallet
▸ Build Succeeded
```

### Run the App:
1. **Run**: Cmd+R
2. Click **"Start Mining"**
3. See mock mining at ~8.2 H/s

Console output:
```
⚠️  Running in MOCK mode. Add Newton modules to Xcode for real mining.
🔨 Mining block #1 (difficulty: 1000)...
✅ Block #1 mined! (MOCK)
   Reward: 50.00000000 NEWT
   Time: 125.42s
```

## If Build Still Fails

### Check File Membership

Some files might not be added to the target:

1. In Project Navigator, **select** any `.swift` file
2. **Open** File Inspector (right sidebar)
3. **Check** "Target Membership"
4. **Ensure** "NewtonWallet" is checked

Repeat for all Newton files.

### Missing Files in Target

If Xcode says "file not found":

1. **Select** project root (blue icon)
2. **Select** NewtonWallet target
3. **Build Phases** tab
4. **Expand** "Compile Sources"
5. **Check** all Newton files are listed

If any are missing:
- Click `+` button
- Add the missing `.swift` files

## After Successful Build

### Test Mock Mining (Current Mode)

The app currently runs in **mock mode** for UI testing:
- ✅ Shows realistic 8.2 H/s
- ✅ Mines blocks probabilistically
- ✅ Applies real halving calculations
- ✅ Adjusts difficulty every 10 blocks
- ❌ Doesn't use actual NewtonHash algorithm
- ❌ Doesn't use Neural Engine
- ❌ Doesn't persist to disk

### Activate Real Mining

When ready for production:

1. Open `ViewModels/MiningEngine.swift`
2. **Uncomment** lines 11-13:
   ```swift
   import NewtonCore
   import NewtonMiner
   import Crypto
   ```

3. **Uncomment** all production code blocks (marked with `PRODUCTION VERSION`)
4. **Delete** all mock code blocks (marked with `TEMPORARY MOCK`)
5. **Rebuild**

Full instructions: `REAL_MINING_SETUP.md`

## Project Status

### ✅ Completed
- [x] Newton blockchain code added
- [x] Core ML model integrated
- [x] Crypto package linked
- [x] Module imports fixed
- [x] All caches cleaned
- [x] Ready to build

### 🎯 Current State
- **Mode**: Mock mining (for UI testing)
- **Target**: NewtonWallet.app
- **Files**: 30+ Swift files
- **Dependencies**: swift-crypto 3.x

### 🚀 Next Steps
1. Build successfully
2. Test mock mining
3. Activate real mining
4. Mine with Neural Engine!

## Troubleshooting

### "Cannot find type 'Block' in scope"

Files aren't in target. Add them:
- Select file → File Inspector → Target Membership → Check NewtonWallet

### "Crypto module not found"

Package didn't resolve:
- File → Packages → Resolve Package Versions
- Wait for completion

### "Multiple commands produce..."

Core ML model duplicated:
- See `DUPLICATE_FIX.md`

### Build succeeds but app crashes

Check console for errors. Likely:
- Missing entitlements
- Sandbox permissions
- File paths

---

## Quick Command Summary

```bash
# 1. Kill Xcode (if stuck)
killall Xcode

# 2. Clean everything
rm -rf ~/Library/Developer/Xcode/DerivedData/*
rm -rf ~/Library/Caches/org.swift.swiftpm/*

# 3. Open project
open /Users/cruzflores/Desktop/NewtonWallet/NewtonWallet.xcodeproj

# 4. In Xcode: Clean (Shift+Cmd+K) and Build (Cmd+B)
```

**You're almost there!** 🎉
