#!/bin/bash
# Simple DMG creator - Run AFTER building in Xcode

set -e

# Configuration
APP_PATH="$HOME/Desktop/NewtonWallet.app"
VERSION="1.0.0"
DMG_NAME="NewtonWallet-${VERSION}.dmg"
TEMP_DMG="$HOME/Desktop/temp.dmg"
VOLUME_NAME="Newton Wallet"

echo "💿 Newton Wallet DMG Creator v${VERSION}"
echo ""

# Verify app exists
if [ ! -d "$APP_PATH" ]; then
    echo "❌ Error: NewtonWallet.app not found on Desktop"
    echo ""
    echo "Please follow these steps first:"
    echo "1. Open NewtonWallet.xcodeproj in Xcode"
    echo "2. Product → Archive"
    echo "3. Distribute App → Copy App"
    echo "4. Copy NewtonWallet.app to your Desktop"
    echo "5. Run this script again"
    exit 1
fi

echo "✅ Found NewtonWallet.app"
echo ""

# Clean up old files
echo "🧹 Cleaning up old builds..."
rm -f "$HOME/Desktop/NewtonWallet-"*.dmg
rm -f "$TEMP_DMG"

echo "💿 Creating DMG installer..."
echo ""

# Create temporary DMG
hdiutil create -size 200m -fs HFS+ -volname "$VOLUME_NAME" "$TEMP_DMG" 2>&1 | grep -v "^$"

# Mount it
hdiutil attach "$TEMP_DMG" -mountpoint "/Volumes/$VOLUME_NAME" 2>&1 | grep -v "^$"

# Copy app
echo "   Copying app to DMG..."
cp -R "$APP_PATH" "/Volumes/$VOLUME_NAME/"

# Create Applications symlink for easy install
echo "   Creating Applications shortcut..."
ln -s /Applications "/Volumes/$VOLUME_NAME/Applications"

# Create README
cat > "/Volumes/$VOLUME_NAME/INSTALL.txt" << 'EOF'
╔═══════════════════════════════════════╗
║   NEWTON WALLET INSTALLATION GUIDE   ║
╚═══════════════════════════════════════╝

QUICK INSTALL:
1. Drag "Newton Wallet" to Applications folder →
2. Open Applications folder
3. RIGHT-CLICK on "Newton Wallet"
4. Select "Open" (don't double-click!)
5. Click "Open" in the security dialog

WHY RIGHT-CLICK?
macOS shows a security warning for unsigned apps.
Right-clicking bypasses this (one time only).

ALTERNATIVE:
Run in Terminal:
  xattr -cr /Applications/Newton\ Wallet.app

FEATURES:
• Mine NEWT cryptocurrency
• Secure wallet with multiple addresses
• Built-in blockchain explorer
• P2P networking
• Real-time chat

REQUIREMENTS:
• macOS 15.3 or later
• 4GB RAM minimum
• 100MB free space

SUPPORT:
• GitHub: github.com/yourname/newton-wallet
• Issues: github.com/yourname/newton-wallet/issues

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Newton Wallet v1.0.0
Cryptocurrency wallet for macOS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF

# Unmount
echo "   Finalizing..."
hdiutil detach "/Volumes/$VOLUME_NAME" 2>&1 | grep -v "^$"

# Compress to final DMG
echo "   Compressing (this may take a minute)..."
hdiutil convert "$TEMP_DMG" -format UDZO -o "$HOME/Desktop/$DMG_NAME" 2>&1 | grep -v "^$"

# Clean up
rm "$TEMP_DMG"

# Calculate checksum
echo ""
echo "🔐 Calculating checksum..."
SHA256=$(shasum -a 256 "$HOME/Desktop/$DMG_NAME" | awk '{print $1}')
SIZE=$(ls -lh "$HOME/Desktop/$DMG_NAME" | awk '{print $5}')

# Success message
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ SUCCESS! DMG CREATED"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📦 File:     $DMG_NAME"
echo "📍 Location: ~/Desktop/$DMG_NAME"
echo "📏 Size:     $SIZE"
echo "🔐 SHA-256:  $SHA256"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📋 NEXT STEPS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1. 🧪 TEST THE DMG:"
echo "   • Double-click the DMG"
echo "   • Drag Newton Wallet to a test folder"
echo "   • Right-click → Open"
echo "   • Verify it works completely"
echo ""
echo "2. 📤 UPLOAD TO GITHUB:"
echo "   gh release create v${VERSION} \\"
echo "     --title 'Newton Wallet v${VERSION}' \\"
echo "     --notes 'Initial release' \\"
echo "     ~/Desktop/$DMG_NAME"
echo ""
echo "   Or manually:"
echo "   • https://github.com/yourname/newton-wallet/releases/new"
echo "   • Tag: v${VERSION}"
echo "   • Upload the DMG file"
echo ""
echo "3. 📝 SHARE WITH USERS:"
echo "   Download link:"
echo "   https://github.com/yourname/newton-wallet/releases"
echo ""
echo "   SHA-256 checksum (for verification):"
echo "   $SHA256"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "⚠️  IMPORTANT: Users will see a security warning"
echo "    Tell them to RIGHT-CLICK → Open (not double-click)"
echo ""
echo "🎉 Ready to distribute Newton Wallet!"
echo ""
