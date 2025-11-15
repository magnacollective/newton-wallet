#!/usr/bin/env python3
"""
Newton Network Status API Server
Lightweight HTTP server to expose Newton blockchain stats
Run this alongside your Newton node to show the network is live
"""

from flask import Flask, jsonify, send_from_directory
from flask_cors import CORS
import json
import os
from pathlib import Path
from datetime import datetime

app = Flask(__name__)
CORS(app)  # Enable CORS for browser access

# Path to blockchain data (Newton saves to ~/Library/Application Support/Newton/)
DATA_DIR = Path.home() / "Library/Application Support/Newton"
BLOCKCHAIN_FILE = DATA_DIR / "blocks.json"

@app.route('/')
def home():
    """Serve the dashboard"""
    return send_from_directory('.', 'dashboard.html')

@app.route('/api/status')
def network_status():
    """Get current network status"""
    try:
        # Read blockchain data (blocks.json is an array of blocks)
        if BLOCKCHAIN_FILE.exists():
            with open(BLOCKCHAIN_FILE, 'r') as f:
                blocks = json.load(f)  # blocks.json is directly an array
        else:
            blocks = []

        # Calculate stats
        block_height = len(blocks)
        latest_block = blocks[-1] if blocks else None

        # Calculate total supply
        total_supply = calculate_supply(block_height)

        # Calculate network hashrate (rough estimate)
        hashrate = estimate_hashrate(blocks[-10:] if len(blocks) >= 10 else blocks)

        # Get latest block info
        latest_block_info = None
        if latest_block:
            latest_block_info = {
                'height': latest_block.get('index', 0),
                'hash': format_hash(latest_block.get('hash', [])),
                'timestamp': latest_block.get('timestamp', 0),
                'transactions': len(latest_block.get('transactions', [])),
                'difficulty': latest_block.get('difficulty', 0),
                'time_ago': time_ago(latest_block.get('timestamp', 0))
            }

        return jsonify({
            'status': 'online',
            'network': 'Newton Mainnet',
            'block_height': block_height,
            'total_supply': total_supply,
            'max_supply': 21000000,
            'hashrate': hashrate,
            'latest_block': latest_block_info,
            'uptime': get_uptime(),
            'last_updated': datetime.now().isoformat()
        })

    except Exception as e:
        return jsonify({
            'status': 'error',
            'error': str(e),
            'message': 'Make sure Newton Wallet is running and has mined blocks'
        }), 500

@app.route('/api/blocks/recent')
def recent_blocks():
    """Get recent blocks"""
    try:
        if BLOCKCHAIN_FILE.exists():
            with open(BLOCKCHAIN_FILE, 'r') as f:
                blocks = json.load(f)
        else:
            blocks = []

        # Get last 10 blocks
        recent = blocks[-10:]

        block_list = []
        for block in reversed(recent):
            block_list.append({
                'height': block.get('index', 0),
                'hash': format_hash(block.get('hash', [])),
                'timestamp': block.get('timestamp', 0),
                'time_ago': time_ago(block.get('timestamp', 0)),
                'transactions': len(block.get('transactions', [])),
                'difficulty': block.get('difficulty', 0)
            })

        return jsonify({'blocks': block_list})

    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/stats')
def detailed_stats():
    """Get detailed network statistics"""
    try:
        if BLOCKCHAIN_FILE.exists():
            with open(BLOCKCHAIN_FILE, 'r') as f:
                blocks = json.load(f)
        else:
            blocks = []

        block_height = len(blocks)

        # Calculate various stats
        total_transactions = sum(len(block.get('transactions', [])) for block in blocks)
        avg_block_time = calculate_avg_block_time(blocks[-100:] if len(blocks) >= 100 else blocks)

        return jsonify({
            'block_height': block_height,
            'total_transactions': total_transactions,
            'avg_block_time': avg_block_time,
            'total_supply': calculate_supply(block_height),
            'halving_countdown': blocks_until_halving(block_height),
            'network_age_hours': network_age_hours(blocks[0] if blocks else None),
            'blocks_today': blocks_last_24h(blocks)
        })

    except Exception as e:
        return jsonify({'error': str(e)}), 500

# Helper functions

def format_hash(hash_array):
    """Convert hash array to hex string"""
    if isinstance(hash_array, list):
        return ''.join(f'{b:02x}' for b in hash_array[:8]) + '...'
    return str(hash_array)[:16] + '...'

def calculate_supply(block_height):
    """Calculate total supply based on halving schedule"""
    initial_reward = 50.0
    halving_interval = 210000

    total = 0
    current_height = 0
    current_reward = initial_reward

    while current_height < block_height:
        blocks_in_era = min(halving_interval, block_height - current_height)
        total += blocks_in_era * current_reward
        current_height += blocks_in_era
        current_reward /= 2

    return round(total, 2)

def estimate_hashrate(recent_blocks):
    """Estimate network hashrate from recent blocks"""
    if len(recent_blocks) < 2:
        return "0 H/s"

    # Very rough estimate based on difficulty
    avg_difficulty = sum(block.get('difficulty', 0) for block in recent_blocks) / len(recent_blocks)
    hashrate = avg_difficulty / 180  # 3 minute target

    if hashrate < 1000:
        return f"{hashrate:.1f} H/s"
    elif hashrate < 1000000:
        return f"{hashrate/1000:.1f} KH/s"
    else:
        return f"{hashrate/1000000:.1f} MH/s"

def time_ago(timestamp):
    """Convert timestamp to human-readable time ago"""
    if not timestamp:
        return "Unknown"

    now = datetime.now().timestamp()
    diff = now - timestamp

    if diff < 60:
        return f"{int(diff)}s ago"
    elif diff < 3600:
        return f"{int(diff/60)}m ago"
    elif diff < 86400:
        return f"{int(diff/3600)}h ago"
    else:
        return f"{int(diff/86400)}d ago"

def get_uptime():
    """Get server uptime"""
    # This is simplified - you could track actual start time
    return "Running"

def calculate_avg_block_time(blocks):
    """Calculate average block time in seconds"""
    if len(blocks) < 2:
        return 0

    time_span = blocks[-1].get('timestamp', 0) - blocks[0].get('timestamp', 0)
    return round(time_span / (len(blocks) - 1), 1)

def blocks_until_halving(current_height):
    """Calculate blocks until next halving"""
    halving_interval = 210000
    return halving_interval - (current_height % halving_interval)

def network_age_hours(genesis_block):
    """Calculate network age in hours"""
    if not genesis_block:
        return 0

    genesis_time = genesis_block.get('timestamp', datetime.now().timestamp())
    age_seconds = datetime.now().timestamp() - genesis_time
    return round(age_seconds / 3600, 1)

def blocks_last_24h(blocks):
    """Count blocks mined in last 24 hours"""
    if not blocks:
        return 0

    cutoff = datetime.now().timestamp() - 86400
    return sum(1 for block in blocks if block.get('timestamp', 0) > cutoff)

if __name__ == '__main__':
    print("🚀 Newton Network Status API Server")
    print(f"📁 Data directory: {DATA_DIR}")
    print(f"📊 Blockchain file: {BLOCKCHAIN_FILE}")
    print(f"🌐 Server starting on http://0.0.0.0:5000")
    print(f"📈 Dashboard: http://localhost:5000")
    print(f"🔧 API: http://localhost:5000/api/status")
    print()

    # Check if blockchain file exists
    if not BLOCKCHAIN_FILE.exists():
        print("⚠️  Warning: Blockchain file not found!")
        print("   Make sure Newton Wallet is running and has mined blocks")
        print(f"   Looking for: {BLOCKCHAIN_FILE}")
        print()

    app.run(host='0.0.0.0', port=5000, debug=False)
