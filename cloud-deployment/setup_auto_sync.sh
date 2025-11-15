#!/bin/bash

# Setup automatic blockchain sync to Railway
# This script configures a cron job to sync every 5 minutes

echo "⚙️  Setting up automatic sync to Railway"
echo "=========================================="
echo ""

# Get Railway URL
read -p "Enter your Railway API URL (e.g., https://newton-api.up.railway.app): " RAILWAY_URL
read -p "Enter your API key (set in Railway env vars): " API_KEY

# Create env file
cat > ~/.newton_sync_env << EOF
export RAILWAY_API_URL="$RAILWAY_URL"
export UPLOAD_API_KEY="$API_KEY"
EOF

echo "✅ Configuration saved to ~/.newton_sync_env"
echo ""

# Create wrapper script
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cat > ~/newton_sync_wrapper.sh << EOF
#!/bin/bash
source ~/.newton_sync_env
cd "$SCRIPT_DIR"
python3 sync_to_railway.py >> ~/newton_sync.log 2>&1
EOF

chmod +x ~/newton_sync_wrapper.sh

echo "✅ Created sync wrapper script"
echo ""

# Test sync once
echo "🧪 Testing sync now..."
source ~/.newton_sync_env
cd "$SCRIPT_DIR"
python3 sync_to_railway.py

echo ""
echo "=========================================="
echo "✅ Setup Complete!"
echo "=========================================="
echo ""
echo "To enable automatic sync every 5 minutes:"
echo ""
echo "1. Open crontab:"
echo "   crontab -e"
echo ""
echo "2. Add this line:"
echo "   */5 * * * * ~/newton_sync_wrapper.sh"
echo ""
echo "3. Save and exit"
echo ""
echo "Or run manually anytime:"
echo "   ~/newton_sync_wrapper.sh"
echo ""
echo "View sync logs:"
echo "   tail -f ~/newton_sync.log"
echo ""
