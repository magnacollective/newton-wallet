#!/bin/bash

# Fix Build - Add New Files to Xcode Project
# This script helps add the new Swift files to the Xcode project

set -e

echo "🔧 Newton Wallet - Fix Build Script"
echo "===================================="
echo ""

PROJECT_DIR="/Users/cruzflores/Desktop/NewtonWallet"
cd "$PROJECT_DIR"

# Check if files exist
echo "✓ Checking new files..."
FILES=(
    "Newton/NewtonCore/UTXO.swift"
    "Newton/NewtonCore/DNSSeeds.swift"
    "Newton/NewtonCore/Script.swift"
    "Newton/NewtonCore/SegWit.swift"
    "Newton/NewtonCore/Bech32.swift"
)

for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "  ✓ $file exists"
    else
        echo "  ✗ $file NOT FOUND"
        exit 1
    fi
done

echo ""
echo "✅ All new files found!"
echo ""
echo "📝 Next steps:"
echo ""
echo "1. The script will open Xcode for you"
echo "2. In Xcode, right-click on 'Newton/NewtonCore' folder"
echo "3. Select 'Add Files to NewtonWallet...'"
echo "4. Select these 5 files:"
echo "   - UTXO.swift"
echo "   - DNSSeeds.swift"
echo "   - Script.swift"
echo "   - SegWit.swift"
echo "   - Bech32.swift"
echo "5. Make sure 'Copy items if needed' is UNCHECKED"
echo "6. Make sure 'Add to targets: NewtonWallet' is CHECKED"
echo "7. Click 'Add'"
echo "8. Press Cmd+B to build"
echo ""
read -p "Press Enter to open Xcode..."

# Open Xcode
echo ""
echo "🚀 Opening Xcode..."
open NewtonWallet.xcodeproj

echo ""
echo "✅ Xcode opened!"
echo ""
echo "Remember to add the 5 files to fix the build errors."
echo "See ADD_FILES_TO_XCODE.md for detailed instructions."
echo ""
