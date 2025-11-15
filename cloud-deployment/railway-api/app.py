#!/usr/bin/env python3
"""
Newton Network API Server for Railway
Serves blockchain data via REST API
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
import json
import os
from pathlib import Path
from datetime import datetime

app = Flask(__name__)
CORS(app)  # Enable CORS for Vercel frontend

# Railway provides a PORT environment variable
PORT = int(os.environ.get('PORT', 5000))

# Data storage - Railway persistent volume or fallback
DATA_DIR = Path(os.environ.get('DATA_DIR', '/data'))
BLOCKCHAIN_FILE = DATA_DIR / 'blocks.json'

# Fallback to local if /data doesn't exist (for local testing)
if not DATA_DIR.exists():
    DATA_DIR = Path('./data')
    DATA_DIR.mkdir(exist_ok=True)
    BLOCKCHAIN_FILE = DATA_DIR / 'blocks.json'

print(f"📁 Data directory: {DATA_DIR}")
print(f"📊 Blockchain file: {BLOCKCHAIN_FILE}")

@app.route('/')
def home():
    """API info"""
    return jsonify({
        'service': 'Newton Network API',
        'version': '1.0.0',
        'status': 'online',
        'endpoints': {
            '/api/status': 'Network status and stats',
            '/api/blocks/recent': 'Recent blocks',
            '/api/blocks/<height>': 'Get block by height',
            '/api/stats': 'Detailed statistics',
            '/api/upload': 'Upload blockchain data (POST)'
        },
        'data_location': str(DATA_DIR),
        'blockchain_exists': BLOCKCHAIN_FILE.exists()
    })

@app.route('/api/status')
def network_status():
    """Get current network status"""
    try:
        blocks = load_blocks()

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

        # Count blocks in last 24 hours
        blocks_today = blocks_last_24h(blocks)

        return jsonify({
            'status': 'online',
            'network': 'Newton Mainnet',
            'block_height': block_height,
            'total_supply': total_supply,
            'max_supply': 21000000,
            'hashrate': hashrate,
            'latest_block': latest_block_info,
            'blocks_today': blocks_today,
            'uptime': 'Railway Cloud',
            'last_updated': datetime.now().isoformat()
        })

    except Exception as e:
        return jsonify({
            'status': 'error',
            'error': str(e),
            'message': 'Error loading blockchain data. Upload blocks.json via /api/upload'
        }), 500

@app.route('/api/blocks/recent')
def recent_blocks():
    """Get recent blocks"""
    try:
        blocks = load_blocks()
        count = int(request.args.get('count', 10))

        # Get last N blocks
        recent = blocks[-count:] if len(blocks) >= count else blocks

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
        return jsonify({'error': str(e), 'blocks': []}), 500

@app.route('/api/blocks/<int:height>')
def get_block(height):
    """Get specific block by height"""
    try:
        blocks = load_blocks()

        if height < 0 or height >= len(blocks):
            return jsonify({'error': 'Block not found'}), 404

        block = blocks[height]

        return jsonify({
            'height': block.get('index', 0),
            'hash': format_hash(block.get('hash', []), full=True),
            'previousHash': format_hash(block.get('previousHash', []), full=True),
            'timestamp': block.get('timestamp', 0),
            'time_ago': time_ago(block.get('timestamp', 0)),
            'transactions': block.get('transactions', []),
            'difficulty': block.get('difficulty', 0),
            'nonce': block.get('nonce', 0)
        })

    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/stats')
def detailed_stats():
    """Get detailed network statistics"""
    try:
        blocks = load_blocks()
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

@app.route('/api/upload', methods=['POST'])
def upload_blockchain():
    """
    Upload blockchain data
    Expects JSON array of blocks in request body
    Optional: Add authentication via API key
    """
    try:
        # Optional: Check API key for security
        api_key = request.headers.get('X-API-Key')
        expected_key = os.environ.get('UPLOAD_API_KEY', 'your-secret-key-here')

        if api_key != expected_key:
            return jsonify({'error': 'Unauthorized'}), 401

        # Get blockchain data from request
        blocks = request.json

        if not isinstance(blocks, list):
            return jsonify({'error': 'Invalid data format. Expected JSON array of blocks'}), 400

        # Validate at least genesis block exists
        if len(blocks) == 0:
            return jsonify({'error': 'No blocks provided'}), 400

        # Save to file
        with open(BLOCKCHAIN_FILE, 'w') as f:
            json.dump(blocks, f)

        return jsonify({
            'success': True,
            'message': f'Uploaded {len(blocks)} blocks',
            'block_height': len(blocks)
        })

    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/health')
def health():
    """Health check for Railway"""
    return jsonify({'status': 'healthy', 'blockchain_loaded': BLOCKCHAIN_FILE.exists()})

# Helper functions

def load_blocks():
    """Load blocks from file"""
    if not BLOCKCHAIN_FILE.exists():
        # Return empty list or create sample data for testing
        return create_sample_blocks()

    with open(BLOCKCHAIN_FILE, 'r') as f:
        return json.load(f)

def create_sample_blocks():
    """Create sample blocks if no data exists (for testing)"""
    return [
        {
            "index": 0,
            "timestamp": datetime.now().timestamp(),
            "transactions": [{"from": "GENESIS", "to": "network", "amount": 0}],
            "hash": [0, 0, 0, 0],
            "previousHash": [0, 0, 0, 0],
            "difficulty": 1000,
            "nonce": 0
        }
    ]

def format_hash(hash_array, full=False):
    """Convert hash array to hex string"""
    if isinstance(hash_array, list):
        hex_str = ''.join(f'{b:02x}' for b in hash_array)
        return hex_str if full else hex_str[:16] + '...'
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
    print("🚀 Newton Network API Server (Railway)")
    print(f"📁 Data directory: {DATA_DIR}")
    print(f"📊 Blockchain file: {BLOCKCHAIN_FILE}")
    print(f"🌐 Starting server on port {PORT}")
    print()

    if not BLOCKCHAIN_FILE.exists():
        print("⚠️  No blockchain data found!")
        print("   Upload via: POST /api/upload with X-API-Key header")
        print()

    app.run(host='0.0.0.0', port=PORT, debug=False)
