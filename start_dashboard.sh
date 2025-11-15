#!/bin/bash

# Newton Network Dashboard Launcher
# Quick script to start the public dashboard

echo "🚀 Newton Network Dashboard"
echo "================================"
echo ""

# Check if Newton blockchain exists
BLOCKCHAIN_FILE="$HOME/Library/Application Support/Newton/blocks.json"

if [ ! -f "$BLOCKCHAIN_FILE" ]; then
    echo "⚠️  Warning: No blockchain found!"
    echo "   Location: $BLOCKCHAIN_FILE"
    echo ""
    echo "   Please:"
    echo "   1. Open Newton Wallet"
    echo "   2. Mine at least 5-10 blocks"
    echo "   3. Then run this script again"
    echo ""
    exit 1
fi

# Check blockchain has blocks
BLOCK_COUNT=$(cat "$BLOCKCHAIN_FILE" | grep -o '"index"' | wc -l)
echo "✅ Blockchain found: ~$BLOCK_COUNT blocks"
echo ""

# Check Python dependencies
echo "📦 Checking dependencies..."

if ! python3 -c "import flask" 2>/dev/null; then
    echo "❌ Flask not installed"
    echo "   Installing dependencies..."
    pip3 install -r requirements.txt
    echo ""
fi

if ! python3 -c "import flask_cors" 2>/dev/null; then
    echo "❌ Flask-CORS not installed"
    echo "   Installing dependencies..."
    pip3 install -r requirements.txt
    echo ""
fi

echo "✅ Dependencies installed"
echo ""

# Get local IP
LOCAL_IP=$(ifconfig | grep "inet " | grep -v 127.0.0.1 | awk '{print $2}' | head -1)
PUBLIC_IP=$(curl -s https://api.ipify.org)

echo "================================"
echo "🌐 Network Information"
echo "================================"
echo "Local IP:   http://$LOCAL_IP:5000"
echo "Localhost:  http://localhost:5000"
echo "Public IP:  http://$PUBLIC_IP (if port forwarding enabled)"
echo ""

echo "================================"
echo "📋 Next Steps"
echo "================================"
echo "1. Open browser to: http://localhost:5000"
echo "2. Set up port forwarding (see LIVE_NETWORK_SETUP.md)"
echo "3. Point your domain to: $PUBLIC_IP"
echo "4. Share with friends! 🎉"
echo ""

echo "================================"
echo "🚀 Starting Dashboard..."
echo "================================"
echo "Press Ctrl+C to stop"
echo ""

# Start the server
cd "$(dirname "$0")"
python3 api_server.py
