#!/usr/bin/env python3
"""
Newton Blockchain Sync Script
Uploads blockchain data from your Mac to Railway API
Run this periodically to keep your public dashboard updated
"""

import json
import requests
from pathlib import Path
import sys
import os
from datetime import datetime

# Configuration
BLOCKCHAIN_FILE = Path.home() / "Library/Application Support/Newton/blocks.json"
RAILWAY_API_URL = os.environ.get('RAILWAY_API_URL', 'https://your-app.up.railway.app')
API_KEY = os.environ.get('UPLOAD_API_KEY', 'your-secret-key-here')

def main():
    print("🔄 Newton Blockchain Sync to Railway")
    print("=" * 50)
    print()

    # Check if blockchain file exists
    if not BLOCKCHAIN_FILE.exists():
        print(f"❌ Blockchain file not found: {BLOCKCHAIN_FILE}")
        print()
        print("Please:")
        print("1. Make sure Newton Wallet is running")
        print("2. Mine at least a few blocks")
        print("3. Run this script again")
        sys.exit(1)

    print(f"✅ Found blockchain: {BLOCKCHAIN_FILE}")

    # Load blockchain data
    try:
        with open(BLOCKCHAIN_FILE, 'r') as f:
            blocks = json.load(f)

        print(f"📦 Loaded {len(blocks)} blocks")
        print(f"   Latest block: #{blocks[-1].get('index', 0) if blocks else 0}")
        print()

    except Exception as e:
        print(f"❌ Error reading blockchain: {e}")
        sys.exit(1)

    # Upload to Railway
    print(f"🚀 Uploading to: {RAILWAY_API_URL}/api/upload")

    try:
        response = requests.post(
            f"{RAILWAY_API_URL}/api/upload",
            json=blocks,
            headers={
                'X-API-Key': API_KEY,
                'Content-Type': 'application/json'
            },
            timeout=30
        )

        if response.status_code == 200:
            result = response.json()
            print("✅ Upload successful!")
            print(f"   Uploaded: {result.get('message')}")
            print(f"   Block height: {result.get('block_height')}")
            print()
            print("🎉 Your dashboard is now updated!")
            print(f"   Visit: {RAILWAY_API_URL.replace('/api', '')}")

        elif response.status_code == 401:
            print("❌ Authentication failed!")
            print("   Check your UPLOAD_API_KEY environment variable")
            print("   or update API_KEY in this script")

        else:
            print(f"❌ Upload failed: HTTP {response.status_code}")
            print(f"   Response: {response.text}")

    except requests.exceptions.ConnectionError:
        print(f"❌ Cannot connect to Railway API: {RAILWAY_API_URL}")
        print()
        print("Please check:")
        print("1. Railway app is deployed and running")
        print("2. RAILWAY_API_URL is correct")
        print("3. Internet connection is working")

    except Exception as e:
        print(f"❌ Upload error: {e}")

def check_config():
    """Check if configuration is set up"""
    print("📋 Configuration Check")
    print("=" * 50)
    print(f"Blockchain file: {BLOCKCHAIN_FILE}")
    print(f"Exists: {BLOCKCHAIN_FILE.exists()}")
    print(f"Railway API: {RAILWAY_API_URL}")
    print(f"API Key set: {'Yes' if API_KEY != 'your-secret-key-here' else 'No (using default)'}")
    print()

    if RAILWAY_API_URL == 'https://your-app.up.railway.app':
        print("⚠️  WARNING: RAILWAY_API_URL not set!")
        print("   Set it via: export RAILWAY_API_URL='https://your-actual-app.up.railway.app'")
        print()

    if API_KEY == 'your-secret-key-here':
        print("⚠️  WARNING: Using default API key (not secure)")
        print("   Set a secure key in Railway's environment variables")
        print("   Then: export UPLOAD_API_KEY='your-actual-key'")
        print()

if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == '--check':
        check_config()
    else:
        print(f"⏰ Sync started at {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        print()
        main()
        print()
        print("💡 Tip: Set up a cron job to sync automatically every 5 minutes:")
        print("   */5 * * * * cd ~/Desktop/NewtonWallet/cloud-deployment && python3 sync_to_railway.py")
        print()
