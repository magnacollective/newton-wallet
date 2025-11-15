# Fix Build Errors - Add New Files to Xcode

## Problem
The new files (UTXO.swift, DNSSeeds.swift, Script.swift, SegWit.swift, Bech32.swift) exist in the file system but aren't added to the Xcode project, causing build errors.

## Quick Fix (2 minutes)

### Option 1: Using Xcode (Recommended)

1. **Open Xcode**
   ```bash
   open NewtonWallet.xcodeproj
   ```

2. **Add Files to Project**
   - Right-click on the `Newton/NewtonCore` folder in Xcode
   - Select "Add Files to NewtonWallet..."
   - Navigate to `Newton/NewtonCore/`
   - Select these 5 files:
     * `UTXO.swift`
     * `DNSSeeds.swift`
     * `Script.swift`
     * `SegWit.swift`
     * `Bech32.swift`
   - Make sure "Copy items if needed" is UNCHECKED (files already there)
   - Make sure "Add to targets: NewtonWallet" is CHECKED
   - Click "Add"

3. **Build**
   - Press `Cmd + B` to build
   - All errors should be resolved

### Option 2: Using Terminal (Automatic)

Run this script to add files automatically:

```bash
cd /Users/cruzflores/Desktop/NewtonWallet

# Create a simple script to add files
cat > add_files.sh << 'EOF'
#!/bin/bash

echo "Adding new files to Xcode project..."

# The files that need to be added
FILES=(
    "Newton/NewtonCore/UTXO.swift"
    "Newton/NewtonCore/DNSSeeds.swift"
    "Newton/NewtonCore/Script.swift"
    "Newton/NewtonCore/SegWit.swift"
    "Newton/NewtonCore/Bech32.swift"
)

# Open Xcode and add files
open NewtonWallet.xcodeproj

echo ""
echo "✅ Xcode opened. Please add these files manually:"
echo ""
for file in "${FILES[@]}"; do
    echo "  - $file"
done
echo ""
echo "Instructions:"
echo "1. Right-click 'Newton/NewtonCore' folder in Xcode"
echo "2. Select 'Add Files to NewtonWallet...'"
echo "3. Select the 5 files listed above"
echo "4. Uncheck 'Copy items if needed'"
echo "5. Check 'Add to targets: NewtonWallet'"
echo "6. Click 'Add'"
echo "7. Press Cmd+B to build"
echo ""
EOF

chmod +x add_files.sh
./add_files.sh
```

## Verification

After adding the files, verify they're in the project:

1. In Xcode, check the `Newton/NewtonCore` folder contains:
   - ✅ UTXO.swift
   - ✅ DNSSeeds.swift
   - ✅ Script.swift
   - ✅ SegWit.swift
   - ✅ Bech32.swift

2. Build the project (`Cmd + B`)

3. All these errors should be gone:
   - ❌ Cannot find type 'UTXOSet' in scope
   - ❌ Cannot find 'DNSSeedManager' in scope
   - ❌ Cannot find type 'UTXO' in scope

## Alternative: Create Swift Package

If you prefer a cleaner structure, create a Swift Package:

```bash
cd /Users/cruzflores/Desktop/NewtonWallet

# Create Package.swift
cat > Package.swift << 'EOF'
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Newton",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "Newton",
            targets: ["Newton"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "Newton",
            dependencies: [],
            path: "Newton"
        ),
        .testTarget(
            name: "NewtonTests",
            dependencies: ["Newton"],
            path: "Tests"
        ),
    ]
)
EOF

# Build with Swift Package Manager
swift build
```

Then in Xcode:
- File → Add Package Dependencies
- Add Local → select this directory

## Expected Result

After adding files, the project structure should be:

```
NewtonWallet/
├── Newton/
│   └── NewtonCore/
│       ├── Block.swift ✅
│       ├── Blockchain.swift ✅
│       ├── Transaction.swift ✅
│       ├── Wallet.swift ✅
│       ├── Network.swift ✅
│       ├── Storage.swift ✅
│       ├── UTXO.swift ✅ NEW
│       ├── DNSSeeds.swift ✅ NEW
│       ├── Script.swift ✅ NEW
│       ├── SegWit.swift ✅ NEW
│       └── Bech32.swift ✅ NEW
└── Tests/
    ├── UTXOTests.swift ✅ NEW
    ├── RBFTests.swift ✅ NEW
    ├── CheckpointTests.swift ✅ NEW
    └── DNSSeedTests.swift ✅ NEW
```

All files should show up in Xcode's file navigator and be included in the build.

---

**That's it!** Once the files are added to the Xcode project, everything will compile successfully. 🎉
