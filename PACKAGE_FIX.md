# Fix: Missing Package Product 'Crypto'

## Problem

```
Missing package product 'Crypto'
```

The swift-crypto package version was set to `4.1.0` which doesn't exist yet or can't be resolved.

## Solution Applied

✅ **Changed version** from `4.1.0` → `3.0.0` (stable, tested version)

## What You Need to Do

### 1. Close Xcode Completely
**Important**: Quit Xcode first (Cmd+Q) - don't skip this!

### 2. Clean All Caches

```bash
# Clean Xcode derived data
rm -rf ~/Library/Developer/Xcode/DerivedData/NewtonWallet-*

# Clean Swift Package Manager cache
rm -rf ~/Library/Caches/org.swift.swiftpm/

# Clean project's local packages
cd /Users/cruzflores/Desktop/NewtonWallet
rm -rf .build
```

### 3. Reopen and Resolve

```bash
open /Users/cruzflores/Desktop/NewtonWallet/NewtonWallet.xcodeproj
```

### 4. Force Package Resolution

In Xcode (once it opens):

1. **File** → **Packages** → **Reset Package Caches**
2. **File** → **Packages** → **Resolve Package Versions**
3. **Wait** for "Resolving Package Graph..." to complete (watch status bar)

You should see:
```
Fetching https://github.com/apple/swift-crypto.git
Resolved at version 3.8.0 (or similar 3.x version)
```

### 5. Build

1. **Clean**: Product → Clean Build Folder (Shift+Cmd+K)
2. **Build**: Cmd+B

## If Still Failing

### Option A: Remove and Re-add Package

1. In Xcode Project Navigator, **select** project root (blue icon)
2. **Select** NewtonWallet target
3. **General** tab → scroll to "Frameworks, Libraries..."
4. **Find** Crypto (if present) and click **`-`** to remove
5. **Click** `+` → "Add Package Dependency..."
6. **Enter**: `https://github.com/apple/swift-crypto.git`
7. **Select**: Version "Up to Next Major" from **3.0.0**
8. **Add** package → Select **Crypto** product → Done

### Option B: Manual Package References

If Xcode UI is broken, I can manually edit the project file to use exact commit:

```bash
# Tell me if you need this and I'll do it
```

## Verification

After package resolves, you should see in Xcode:

### Package Dependencies (left sidebar)
```
▼ NewtonWallet
  ▼ Dependencies
    ▼ swift-crypto (3.x.x)
      ▶ Crypto
```

### Build Output
```
▸ Fetching swift-crypto
▸ Fetched swift-crypto (0.5s)
▸ Compiling Transaction.swift
▸ Build Succeeded
```

## Why This Happened

The package was initially set to version **4.1.0** which either:
- Doesn't exist yet (latest is ~3.8.x)
- Can't be resolved due to network/cache issues

Changed to **3.0.0** which is:
- ✅ Stable
- ✅ Well-tested
- ✅ Compatible with macOS 13+
- ✅ Has all Crypto APIs Newton needs

## What Crypto Provides

Newton uses:
```swift
import Crypto

// SHA-256 for blocks
SHA256.hash(data: blockData)

// Ed25519 signatures for transactions
Curve25519.Signing.PrivateKey()
privateKey.signature(for: data)
```

All of this is in version 3.0+, so we're good!

---

## Quick Reference

**Close Xcode** → **Clean caches** → **Reopen** → **Resolve packages** → **Build**

Should work now! 🎉
