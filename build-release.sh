#!/bin/bash
set -e

VERSION="1.0.0"
APP_NAME="Newton Wallet"
BUNDLE_ID="com.magna.NewtonWallet"

echo "🚀 Building Newton Wallet v${VERSION}"
echo ""

# Check if Xcode is installed
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Error: Xcode is not installed or xcodebuild is not in PATH"
    echo "Please install Xcode from the Mac App Store"
    exit 1
fi

# Clean
echo "🧹 Cleaning previous builds..."
rm -rf ~/Desktop/NewtonWallet.xcarchive
rm -rf ~/Desktop/NewtonWallet-Export
rm -rf ~/Desktop/NewtonWallet-*.dmg

# Build location
BUILD_DIR="$HOME/Desktop/NewtonWallet-Build"
mkdir -p "$BUILD_DIR"

echo ""
echo "📦 Building app..."
echo "   This may take a few minutes..."
echo ""

# Build the app directly (simpler than archive for unsigned builds)
xcodebuild -project NewtonWallet.xcodeproj \
  -scheme NewtonWallet \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  clean build

# Find the built app
APP_PATH=$(find "$BUILD_DIR/DerivedData" -name "NewtonWallet.app" -type d | head -1)

if [ -z "$APP_PATH" ]; then
    echo "❌ Error: Could not find built app"
    exit 1
fi

echo "✅ App built successfully"
echo "   Location: $APP_PATH"

# Create DMG
echo ""
echo "💿 Creating DMG installer..."

DMG_NAME="NewtonWallet-${VERSION}.dmg"
TEMP_DMG="$BUILD_DIR/temp.dmg"
DMG_VOLUME_NAME="$APP_NAME"

# Create temporary DMG
hdiutil create -size 200m -fs HFS+ -volname "$DMG_VOLUME_NAME" "$TEMP_DMG"

# Mount it
hdiutil attach "$TEMP_DMG" -mountpoint "/Volumes/$DMG_VOLUME_NAME"

# Copy app to DMG
echo "   Copying app to DMG..."
cp -R "$APP_PATH" "/Volumes/$DMG_VOLUME_NAME/"

# Create Applications symlink
ln -s /Applications "/Volumes/$DMG_VOLUME_NAME/Applications"

# Unmount
hdiutil detach "/Volumes/$DMG_VOLUME_NAME"

# Convert to compressed DMG
echo "   Compressing DMG..."
hdiutil convert "$TEMP_DMG" -format UDZO -o "$HOME/Desktop/$DMG_NAME"

# Clean up temporary files
rm -rf "$BUILD_DIR"

# Calculate checksum
echo ""
echo "🔐 Calculating SHA-256 checksum..."
SHA256=$(shasum -a 256 "$HOME/Desktop/$DMG_NAME" | awk '{print $1}')

# Get file size
SIZE=$(ls -lh "$HOME/Desktop/$DMG_NAME" | awk '{print $5}')

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ BUILD COMPLETE!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📦 DMG File:  ~/Desktop/$DMG_NAME"
echo "📏 Size:      $SIZE"
echo "🔐 SHA-256:   $SHA256"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📋 Next Steps:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1. 🧪 Test Installation:"
echo "   • Open the DMG file"
echo "   • Drag Newton Wallet to Applications"
echo "   • Launch and verify it works"
echo ""
echo "2. 📤 Distribute:"
echo "   • Upload to GitHub Releases"
echo "   • Share on your website"
echo "   • Post download link to users"
echo ""
echo "3. ⚠️  Security Note:"
echo "   Users will see 'unidentified developer' warning"
echo "   Tell them to: Right-click → Open (first time)"
echo ""
echo "4. 🔐 For Production (Optional):"
echo "   • Get Apple Developer account (\$99/year)"
echo "   • Sign and notarize the app"
echo "   • See DISTRIBUTION_GUIDE.md for details"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
