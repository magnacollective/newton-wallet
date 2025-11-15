# Newton Wallet - Distribution Guide

Complete guide for distributing Newton Wallet to users.

---

## 📦 Distribution Methods

### Method 1: Direct DMG Distribution (Recommended for Beta/Testing)
**Best for:** Quick distribution, no Apple Developer account needed
**Pros:** Simple, fast, free
**Cons:** Users will see "unidentified developer" warning

### Method 2: Notarized Distribution (Recommended for Public Release)
**Best for:** Wide public distribution
**Pros:** No security warnings, professional
**Cons:** Requires $99/year Apple Developer account

### Method 3: Mac App Store
**Best for:** Maximum reach and trust
**Pros:** Highest trust, automatic updates
**Cons:** App review process, 30% commission, strict guidelines

### Method 4: Homebrew Cask
**Best for:** Developer/technical users
**Pros:** Easy updates, popular with developers
**Cons:** Technical users only

---

## 🚀 Method 1: Direct DMG Distribution (Quick Start)

### Step 1: Build Release Version

```bash
# Open Xcode and build for release
# Product → Archive

# Or use command line (requires full Xcode, not just command line tools):
xcodebuild -project NewtonWallet.xcodeproj \
  -scheme NewtonWallet \
  -configuration Release \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  archive

xcodebuild -exportArchive \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  -exportPath ~/Desktop/NewtonWallet-Export \
  -exportOptionsPlist ExportOptions.plist
```

### Step 2: Create DMG Installer

```bash
#!/bin/bash
# build_dmg.sh

APP_NAME="Newton Wallet"
VERSION="1.0.0"
DMG_NAME="NewtonWallet-${VERSION}.dmg"
SOURCE_APP="$HOME/Desktop/NewtonWallet-Export/NewtonWallet.app"
TEMP_DMG="temp.dmg"

# Create temporary DMG
hdiutil create -size 200m -fs HFS+ -volname "$APP_NAME" "$TEMP_DMG"

# Mount it
hdiutil attach "$TEMP_DMG" -mountpoint /Volumes/"$APP_NAME"

# Copy app to DMG
cp -R "$SOURCE_APP" /Volumes/"$APP_NAME"/

# Create Applications symlink for easy drag-and-drop
ln -s /Applications /Volumes/"$APP_NAME"/Applications

# Optional: Add background image and custom icon
# cp background.png /Volumes/"$APP_NAME"/.background.png

# Unmount
hdiutil detach /Volumes/"$APP_NAME"

# Convert to compressed DMG
hdiutil convert "$TEMP_DMG" -format UDZO -o "$DMG_NAME"

# Clean up
rm "$TEMP_DMG"

echo "✅ DMG created: $DMG_NAME"
```

### Step 3: Distribute

Upload the DMG to:
- **GitHub Releases** (recommended)
- Your website
- Google Drive / Dropbox
- Discord server
- Email

### Users Install By:
1. Download `NewtonWallet-1.0.0.dmg`
2. Open the DMG file
3. Drag Newton Wallet to Applications folder
4. Right-click → Open (first time only to bypass Gatekeeper)

---

## 🔐 Method 2: Notarized Distribution (Professional)

### Prerequisites
- Apple Developer Account ($99/year)
- Developer ID Application certificate

### Step 1: Get Developer ID Certificate

1. Go to https://developer.apple.com
2. Certificates, IDs & Profiles → Certificates
3. Create "Developer ID Application" certificate
4. Download and install in Keychain

### Step 2: Update Xcode Settings

In Xcode project settings:
- **Signing & Capabilities** tab
- Select your team
- Code Signing Identity: "Developer ID Application"

### Step 3: Build and Sign

```bash
# Archive the app
xcodebuild -project NewtonWallet.xcodeproj \
  -scheme NewtonWallet \
  -configuration Release \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  archive

# Export with Developer ID
xcodebuild -exportArchive \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  -exportPath ~/Desktop/NewtonWallet-Signed \
  -exportOptionsPlist ExportOptions-DeveloperID.plist
```

**ExportOptions-DeveloperID.plist:**
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>YOUR_TEAM_ID</string>
    <key>signingStyle</key>
    <string>automatic</string>
</dict>
</plist>
```

### Step 4: Notarize the App

```bash
# Create a ZIP of the app
ditto -c -k --keepParent NewtonWallet.app NewtonWallet.zip

# Submit for notarization (requires app-specific password)
xcrun notarytool submit NewtonWallet.zip \
  --apple-id "your@email.com" \
  --password "app-specific-password" \
  --team-id "YOUR_TEAM_ID" \
  --wait

# Staple the notarization to the app
xcrun stapler staple NewtonWallet.app

echo "✅ App is notarized!"
```

**Getting App-Specific Password:**
1. Go to appleid.apple.com
2. Sign in
3. Security → App-Specific Passwords
4. Generate new password
5. Save it securely

### Step 5: Create Notarized DMG

```bash
# Create DMG (same as Method 1)
./build_dmg.sh

# Notarize the DMG
xcrun notarytool submit NewtonWallet-1.0.0.dmg \
  --apple-id "your@email.com" \
  --password "app-specific-password" \
  --team-id "YOUR_TEAM_ID" \
  --wait

# Staple to DMG
xcrun stapler staple NewtonWallet-1.0.0.dmg

echo "✅ Notarized DMG ready for distribution!"
```

---

## 📱 Method 3: Mac App Store

### Prerequisites
- Apple Developer Account ($99/year)
- Mac App Store distribution certificate
- App Store Connect account

### Considerations for Newton Wallet

⚠️ **Potential Issues:**
1. **Sandboxing Required** - Your app uses P2P networking and file system access
2. **Cryptocurrency Apps** - Apple has strict guidelines
3. **Review Process** - Can take 1-2 weeks
4. **30% Commission** - If you sell the app

**Not recommended initially** - Focus on direct/notarized distribution first.

---

## 🍺 Method 4: Homebrew Distribution

### Step 1: Create Homebrew Cask

Create a formula file: `newton-wallet.rb`

```ruby
cask "newton-wallet" do
  version "1.0.0"
  sha256 "SHA256_OF_YOUR_DMG"

  url "https://github.com/yourname/newton-wallet/releases/download/v#{version}/NewtonWallet-#{version}.dmg"
  name "Newton Wallet"
  desc "Cryptocurrency wallet for Newton blockchain"
  homepage "https://github.com/yourname/newton-wallet"

  livecheck do
    url :url
    strategy :github_latest
  end

  app "Newton Wallet.app"

  zap trash: [
    "~/Library/Application Support/Newton",
    "~/Library/Preferences/com.magna.NewtonWallet.plist",
  ]
end
```

### Step 2: Submit to Homebrew Cask

```bash
# Fork homebrew-cask repository
# Add your cask file
# Submit PR to homebrew/homebrew-cask
```

Users install with:
```bash
brew install --cask newton-wallet
```

---

## 🌐 Distribution Platforms

### GitHub Releases (Recommended)
1. Create a release on GitHub
2. Upload DMG file
3. Write release notes
4. Users download from: `github.com/yourname/newton-wallet/releases`

**Example Release Script:**
```bash
#!/bin/bash
VERSION="1.0.0"
gh release create "v${VERSION}" \
  --title "Newton Wallet v${VERSION}" \
  --notes "Initial release of Newton Wallet" \
  NewtonWallet-${VERSION}.dmg
```

### Your Own Website
- Host DMG on your domain
- Create download page
- Add SHA-256 checksums for verification
- Include installation instructions

### Update Mechanism
Consider implementing auto-updates using:
- **Sparkle Framework** (popular for Mac apps)
- **GitHub Releases API** (check for new versions)

---

## 📋 Pre-Distribution Checklist

### Code Quality
- [ ] All features tested
- [ ] No compiler warnings
- [ ] Release build works
- [ ] App icon displays correctly
- [ ] Version number updated

### Security
- [ ] Code signed (for notarized distribution)
- [ ] Hardened Runtime enabled (already set)
- [ ] Entitlements configured properly
- [ ] No hardcoded secrets or test data

### User Experience
- [ ] First launch experience smooth
- [ ] Clear error messages
- [ ] Help documentation included
- [ ] License/Terms included

### Distribution Files
- [ ] DMG created
- [ ] README.md updated
- [ ] Release notes written
- [ ] Installation guide created
- [ ] Website/landing page ready

### Legal (Important for Crypto!)
- [ ] Terms of Service
- [ ] Privacy Policy
- [ ] Disclaimer about cryptocurrency risks
- [ ] License (MIT, GPL, proprietary, etc.)

---

## 🎯 Recommended Distribution Strategy

### Phase 1: Alpha Testing (Week 1-2)
- **Method:** Direct DMG to trusted testers
- **Users:** 5-10 technical users
- **Focus:** Bug fixes, critical issues

### Phase 2: Beta Testing (Week 3-4)
- **Method:** Direct DMG via GitHub Releases
- **Users:** 50-100 early adopters
- **Focus:** User feedback, polish

### Phase 3: Public Release
- **Method:** Notarized DMG + GitHub Releases
- **Marketing:**
  - Post on Reddit (r/cryptocurrency, r/macapps)
  - Twitter/X announcement
  - Product Hunt launch
  - Crypto forums

### Phase 4: Growth
- **Method:** Add Homebrew Cask
- **Consider:** Mac App Store (if profitable)

---

## 🛠️ Automated Build Script

Save as `build-release.sh`:

```bash
#!/bin/bash
set -e

VERSION="1.0.0"
APP_NAME="Newton Wallet"
BUNDLE_ID="com.magna.NewtonWallet"

echo "🚀 Building Newton Wallet v${VERSION}"

# Clean
echo "🧹 Cleaning..."
rm -rf ~/Desktop/NewtonWallet.xcarchive
rm -rf ~/Desktop/NewtonWallet-Export
rm -rf ~/Desktop/NewtonWallet-*.dmg

# Archive
echo "📦 Archiving..."
xcodebuild -project NewtonWallet.xcodeproj \
  -scheme NewtonWallet \
  -configuration Release \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  archive

# Export
echo "📤 Exporting..."
xcodebuild -exportArchive \
  -archivePath ~/Desktop/NewtonWallet.xcarchive \
  -exportPath ~/Desktop/NewtonWallet-Export \
  -exportOptionsPlist ExportOptions.plist

# Create DMG
echo "💿 Creating DMG..."
DMG_NAME="NewtonWallet-${VERSION}.dmg"
TEMP_DMG="temp.dmg"
APP_PATH="$HOME/Desktop/NewtonWallet-Export/NewtonWallet.app"

hdiutil create -size 200m -fs HFS+ -volname "$APP_NAME" "$TEMP_DMG"
hdiutil attach "$TEMP_DMG" -mountpoint /Volumes/"$APP_NAME"
cp -R "$APP_PATH" /Volumes/"$APP_NAME"/
ln -s /Applications /Volumes/"$APP_NAME"/Applications
hdiutil detach /Volumes/"$APP_NAME"
hdiutil convert "$TEMP_DMG" -format UDZO -o ~/Desktop/"$DMG_NAME"
rm "$TEMP_DMG"

# Calculate checksum
echo "🔐 Calculating SHA-256..."
SHA256=$(shasum -a 256 ~/Desktop/"$DMG_NAME" | awk '{print $1}')

echo ""
echo "✅ Build complete!"
echo ""
echo "📦 DMG: ~/Desktop/$DMG_NAME"
echo "🔐 SHA-256: $SHA256"
echo ""
echo "Next steps:"
echo "1. Test the DMG"
echo "2. Upload to GitHub Releases"
echo "3. Update website download link"
