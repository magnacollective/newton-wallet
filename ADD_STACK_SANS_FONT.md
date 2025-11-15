# Adding Stack Sans Headline Font to Newton Wallet

## Step 1: Download the Font

1. Go to: https://fonts.google.com/specimen/Stack+Sans+Headline
2. Click "Get font" → "Download all"
3. Unzip the downloaded file
4. You'll need these weight files from the `static` folder:
   - `StackSansHeadline-Regular.ttf`
   - `StackSansHeadline-Medium.ttf`
   - `StackSansHeadline-SemiBold.ttf`
   - `StackSansHeadline-Bold.ttf`
   - `StackSansHeadline-ExtraBold.ttf`
   - `StackSansHeadline-Black.ttf`

## Step 2: Add Fonts to Xcode Project

1. In Xcode, create a new folder:
   - Right-click on `NewtonWallet` group
   - Select "New Group"
   - Name it `Fonts`

2. Add font files to project:
   - Drag all 6 `.ttf` files into the `Fonts` folder
   - ✅ Check "Copy items if needed"
   - ✅ Check "NewtonWallet" target
   - Click "Finish"

## Step 3: Update Info.plist

You need to add the fonts to your app's Info.plist:

### Option A: Using Xcode UI
1. Select `NewtonWallet.xcodeproj` in Project Navigator
2. Select the `NewtonWallet` target
3. Go to the "Info" tab
4. Hover over any key and click the "+" button
5. Add a new key: `Fonts provided by application`
6. Expand it and add these items (as Array):
   - Item 0: `StackSansHeadline-Regular.ttf`
   - Item 1: `StackSansHeadline-Medium.ttf`
   - Item 2: `StackSansHeadline-SemiBold.ttf`
   - Item 3: `StackSansHeadline-Bold.ttf`
   - Item 4: `StackSansHeadline-ExtraBold.ttf`
   - Item 5: `StackSansHeadline-Black.ttf`

### Option B: Edit Info.plist directly
Add this to your Info.plist:

```xml
<key>UIAppFonts</key>
<array>
    <string>StackSansHeadline-Regular.ttf</string>
    <string>StackSansHeadline-Medium.ttf</string>
    <string>StackSansHeadline-SemiBold.ttf</string>
    <string>StackSansHeadline-Bold.ttf</string>
    <string>StackSansHeadline-ExtraBold.ttf</string>
    <string>StackSansHeadline-Black.ttf</string>
</array>
```

## Step 4: Verify Font Names

Run this code in a SwiftUI preview or view to verify the font names:

```swift
Text("Available fonts:")
ForEach(NSFontManager.shared.availableFonts.filter { $0.contains("Stack") }, id: \.self) { font in
    Text(font)
}
```

## Step 5: Clean & Rebuild

1. Product → Clean Build Folder (⇧⌘K)
2. Product → Build (⌘B)
3. Run the app

## Expected Font Names

The design system expects these font names:
- `StackSansHeadline-Regular`
- `StackSansHeadline-Medium`
- `StackSansHeadline-SemiBold`
- `StackSansHeadline-Bold`
- `StackSansHeadline-ExtraBold`
- `StackSansHeadline-Black`

## Troubleshooting

### Fonts not showing up?

1. **Check Target Membership**:
   - Select any font file in Project Navigator
   - In File Inspector (right panel), ensure "NewtonWallet" target is checked

2. **Verify Info.plist**:
   - Make sure font filenames match exactly (case-sensitive)
   - Include the `.ttf` extension

3. **Check font names**:
   - The font family name might be different from the file name
   - Use Font Book app (macOS) to check the actual PostScript name
   - Update `NewtonTypography.fontName` if needed

4. **Clean build folder**:
   ```bash
   rm -rf ~/Library/Developer/Xcode/DerivedData
   ```

## Fallback

If the custom font doesn't load, the app will fall back to system fonts (SF Pro). Check console for warnings.

## Done! 🎉

The entire Newton Wallet app now uses Stack Sans Headline for a modern, technical look.
