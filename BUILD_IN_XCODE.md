# Build Newton Wallet DMG in Xcode

Since command-line `xcodebuild` requires full Xcode, follow these steps to build the DMG manually.

---

## 📦 Step-by-Step Build Process

### Step 1: Open Project in Xcode
1. Open **Xcode**
2. File → Open → Select `NewtonWallet.xcodeproj`

### Step 2: Select Build Target
1. In the toolbar, click the scheme selector (next to Play/Stop buttons)
2. Select **NewtonWallet**
3. Select **My Mac** as the destination

### Step 3: Build for Release
1. Go to **Product → Scheme → Edit Scheme...**
2. Select **Run** in the left sidebar
3. In the **Info** tab, change **Build Configuration** to **Release**
4. Click **Close**

### Step 4: Build the App
1. Go to **Product → Build** (or press `⌘ + B`)
2. Wait for build to complete (check progress in top bar)
3. Verify build succeeded (you'll see "Build Succeeded")

### Step 5: Find the Built App
1. Go to **Product → Show Build Folder in Finder**
2. Navigate to: `Products → Release → NewtonWallet.app`
3. Copy `NewtonWallet.app` to your Desktop

### Step 6: Create DMG Manually

Open **Terminal** and run:

```bash
#!/bin/bash

# Setup
APP_PATH="$HOME/Desktop/NewtonWallet.app"
VERSION="1.0.0"
DMG_NAME="NewtonWallet-${VERSION}.dmg"
TEMP_DMG="$HOME/Desktop/temp.dmg"
VOLUME_NAME="Newton Wallet"

# Verify app exists
if [ ! -d "$APP_PATH" ]; then
    echo "❌ Error: NewtonWallet.app not found on Desktop"
    echo "Please copy it from the build folder first"
    exit 1
fi

echo "💿 Creating DMG installer..."

# Create temporary DMG
hdiutil create -size 200m -fs HFS+ -volname "$VOLUME_NAME" "$TEMP_DMG"

# Mount it
hdiutil attach "$TEMP_DMG" -mountpoint "/Volumes/$VOLUME_NAME"

# Copy app
echo "   Copying app..."
cp -R "$APP_PATH" "/Volumes/$VOLUME_NAME/"

# Create Applications symlink
ln -s /Applications "/Volumes/$VOLUME_NAME/Applications"

# Optional: Create README
cat > "/Volumes/$VOLUME_NAME/README.txt" << 'EOF'
Newton Wallet Installation
==========================

1. Drag "Newton Wallet" to the Applications folder
2. Open Applications folder
3. Right-click "Newton Wallet" and select "Open"
4. Click "Open" in the security dialog
5. Enjoy mining NEWT!

For help: https://github.com/yourname/newton-wallet
EOF

# Unmount
hdiutil detach "/Volumes/$VOLUME_NAME"

# Compress to final DMG
echo "   Compressing..."
hdiutil convert "$TEMP_DMG" -format UDZO -o "$HOME/Desktop/$DMG_NAME"

# Clean up
rm "$TEMP_DMG"

# Calculate checksum
SHA256=$(shasum -a 256 "$HOME/Desktop/$DMG_NAME" | awk '{print $1}')
SIZE=$(ls -lh "$HOME/Desktop/$DMG_NAME" | awk '{print $5}')

echo ""
echo "✅ DMG created successfully!"
echo ""
echo "📦 File:     ~/Desktop/$DMG_NAME"
echo "📏 Size:     $SIZE"
echo "🔐 SHA-256:  $SHA256"
echo ""
echo "Next: Test the DMG, then upload to GitHub Releases"
```

### Step 7: Test the DMG
1. Double-click `NewtonWallet-1.0.0.dmg`
2. Drag Newton Wallet to a test folder (not Applications yet)
3. Right-click → Open
4. Verify the app launches and works
5. Test mining, wallet, blockchain features

### Step 8: Distribute
Once tested, upload to:
- GitHub Releases
- Your website
- Google Drive / Dropbox

---

## 🚀 Quick Alternative: Export from Xcode

Even easier method:

1. In Xcode: **Product → Archive**
2. Wait for archive to complete
3. Xcode Organizer opens automatically
4. Click **Distribute App**
5. Select **Copy App**
6. Choose save location
7. Click **Export**
8. You'll get `NewtonWallet.app`
9. Run the DMG creation script above

---

## ⚡ Super Quick Method (For Testing Only)

If you just want to share the app quickly without a DMG:

1. Build in Xcode (Product → Build)
2. Find `NewtonWallet.app` in build folder
3. Right-click → Compress
4. Share the `NewtonWallet.app.zip` file
5. Users extract and run

**Note:** DMG is more professional and user-friendly!

---

## 🐛 Troubleshooting

### Build Fails
- Check for compile errors in Issues navigator
- Clean build folder: Product → Clean Build Folder
- Restart Xcode

### Can't Find Built App
- Product → Show Build Folder in Finder
- Look in Products/Release/NewtonWallet.app
- Make sure you selected Release configuration

### DMG Creation Fails
- Make sure NewtonWallet.app is on Desktop
- Check for spaces in filenames
- Try increasing DMG size (change 200m to 300m)

### App Won't Open After Building
```bash
# Remove quarantine flag
xattr -cr ~/Desktop/NewtonWallet.app
```

---

## 📋 Pre-Distribution Checklist

Before creating the DMG:

- [ ] App builds without errors
- [ ] App runs on your Mac
- [ ] All features work (mining, wallet, blockchain)
- [ ] No debug/test data visible
- [ ] Icon appears correctly
- [ ] Version number is correct

After creating DMG:

- [ ] DMG opens correctly
- [ ] Can drag to Applications
- [ ] App launches from Applications
- [ ] All features still work
- [ ] SHA-256 checksum noted
- [ ] README/LICENSE included (optional)

---

## 🎉 Ready to Ship!

Once you have a working DMG:
1. Upload to GitHub Releases
2. Share download link
3. Include INSTALLATION.md for users
4. Monitor for bug reports

Good luck with your release! 🚀
