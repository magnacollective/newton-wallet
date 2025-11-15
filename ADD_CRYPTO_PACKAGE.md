# Add Crypto Package Dependency

## Error

```
No such module 'Crypto'
```

Newton blockchain uses Apple's **swift-crypto** package for SHA-256 hashing and Ed25519 signatures.

## Solution: Add Package in Xcode

### Step 1: Open Package Dependencies

1. In Xcode, **select** the project root (blue icon at top of navigator)
2. **Select** the `NewtonWallet` target (not the project)
3. **Click** the "General" tab
4. **Scroll down** to "Frameworks, Libraries, and Embedded Content"

### Step 2: Add swift-crypto Package

1. **Click** the **`+`** button under "Frameworks, Libraries..."
2. **Click** "Add Package Dependency..." at the bottom
3. **Enter** this URL in the search field:
   ```
   https://github.com/apple/swift-crypto.git
   ```
4. **Click** "Add Package"

### Step 3: Select Version

1. **Choose** version rule: "Up to Next Major Version"
2. **Use** version: `3.0.0` (or latest 3.x.x)
3. **Click** "Add Package"

### Step 4: Select Products

1. **Check** the box for: `Crypto`
2. **Make sure** target is set to: `NewtonWallet`
3. **Click** "Add Package"

### Step 5: Build

1. **Clean**: Product → Clean Build Folder (Shift+Cmd+K)
2. **Build**: Cmd+B

## What swift-crypto Provides

Newton uses these from the Crypto module:

```swift
import Crypto

// SHA-256 hashing (for blocks)
let hash = SHA256.hash(data: blockData)

// Ed25519 signatures (for transactions)
let privateKey = Curve25519.Signing.PrivateKey()
let signature = try privateKey.signature(for: txData)
```

## Alternative: Manual Package.swift

If the Xcode UI doesn't work, you can edit Package.swift directly:

**Note**: Your project uses `.xcodeproj`, not Package.swift, so use the Xcode UI method above.

## Verification

After adding the package, all these files should compile:

- ✅ `Transaction.swift` (uses Crypto for Ed25519)
- ✅ `Wallet.swift` (uses Crypto for key generation)
- ✅ `Block.swift` (uses Crypto for SHA-256)
- ✅ `NewtonHash.swift` (uses Crypto for hashing)

## If Package Install Fails

### Error: "Failed to resolve package"

1. **Check internet connection**
2. **Try again** - sometimes GitHub is slow
3. **Use HTTPS** (not SSH): `https://github.com/apple/swift-crypto.git`

### Error: "Artifact does not match checksum"

1. **Delete Package Cache**:
   ```bash
   rm -rf ~/Library/Developer/Xcode/DerivedData/
   rm -rf ~/Library/Caches/org.swift.swiftpm/
   ```
2. **Reopen Xcode**
3. **Try adding package again**

### Manual Download (Last Resort)

If package manager fails completely:

```bash
cd /Users/cruzflores/Desktop/NewtonWallet
git clone https://github.com/apple/swift-crypto.git
```

Then in Xcode:
1. **Drag** `swift-crypto/Sources/Crypto` into your project
2. **Select** "Create groups"
3. **Add to target**: NewtonWallet

## After This Works

You should see **no more** "No such module 'Crypto'" errors.

Next steps:
1. Fix any remaining compilation errors
2. Follow `REAL_MINING_SETUP.md` to activate production mining

---

## Package Info

- **Repository**: https://github.com/apple/swift-crypto
- **Latest Version**: 3.x
- **Minimum macOS**: 13.0 (you're using 15.3, so you're good)
- **License**: Apache 2.0
