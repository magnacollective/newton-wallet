#!/usr/bin/env python3
"""
Newton Peer Discovery Service
Simple tracker for P2P nodes to find each other

Like BitTorrent trackers:
- Centralized discovery (this server)
- Decentralized blockchain (P2P network)

Cost: FREE (Railway free tier or any cheap VPS)
"""

from flask import Flask, jsonify, request
from datetime import datetime, timedelta
import os

app = Flask(__name__)

# In-memory peer storage (use Redis/database for production)
peers = {}  # {peer_id: {ip, port, last_seen, version, block_height}}

# Configuration
PEER_TIMEOUT = 300  # 5 minutes - remove inactive peers
MAX_PEERS_RETURN = 50  # Return max 50 peers at once

@app.route('/')
def home():
    """Info page"""
    active_peers = get_active_peers()

    return jsonify({
        'service': 'Newton Peer Discovery',
        'version': '1.0.0',
        'active_peers': len(active_peers),
        'total_registered': len(peers),
        'endpoints': {
            '/announce': 'Register your node (POST)',
            '/peers': 'Get list of active peers (GET)',
            '/stats': 'Network statistics (GET)'
        }
    })

@app.route('/announce', methods=['POST'])
def announce():
    """
    Node announces itself to the network

    POST body:
    {
        "peer_id": "unique-id",
        "port": 8333,
        "version": 1,
        "block_height": 100
    }
    """
    try:
        data = request.json

        # Get peer's IP from request
        peer_ip = request.headers.get('X-Forwarded-For', request.remote_addr)
        if ',' in peer_ip:
            peer_ip = peer_ip.split(',')[0].strip()

        peer_id = data.get('peer_id')
        port = data.get('port', 8333)
        version = data.get('version', 1)
        block_height = data.get('block_height', 0)

        if not peer_id:
            return jsonify({'error': 'peer_id required'}), 400

        # Register/update peer
        peers[peer_id] = {
            'ip': peer_ip,
            'port': port,
            'version': version,
            'block_height': block_height,
            'last_seen': datetime.now(),
            'announced_at': peers.get(peer_id, {}).get('announced_at', datetime.now())
        }

        # Clean up old peers
        cleanup_old_peers()

        # Return list of other active peers (exclude self by peer_id AND IP)
        active_peers = get_active_peers(exclude=peer_id, exclude_ip=peer_ip)

        print(f"✅ Peer announced: {peer_id} from {peer_ip}:{port} (height: {block_height})")
        print(f"   Active peers: {len(active_peers) + 1}")
        print(f"   Returning {len(active_peers)} peers (filtered out peers with IP {peer_ip})")

        return jsonify({
            'success': True,
            'message': 'Registered successfully',
            'your_ip': peer_ip,
            'active_peers': len(active_peers) + 1,
            'peers': format_peers(active_peers[:MAX_PEERS_RETURN])
        })

    except Exception as e:
        print(f"❌ Announce error: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/peers', methods=['GET'])
def get_peers():
    """
    Get list of active peers

    Query params:
    - limit: max peers to return (default 50)
    - min_height: minimum block height filter
    """
    try:
        limit = int(request.args.get('limit', MAX_PEERS_RETURN))
        min_height = int(request.args.get('min_height', 0))

        cleanup_old_peers()
        active_peers = get_active_peers()

        # Filter by block height
        if min_height > 0:
            active_peers = [p for p in active_peers if p['block_height'] >= min_height]

        # Sort by block height (highest first)
        active_peers.sort(key=lambda x: x['block_height'], reverse=True)

        return jsonify({
            'total': len(active_peers),
            'peers': format_peers(active_peers[:limit])
        })

    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/stats', methods=['GET'])
def stats():
    """Network statistics"""
    cleanup_old_peers()
    active_peers = get_active_peers()

    if not active_peers:
        return jsonify({
            'active_peers': 0,
            'highest_block': 0,
            'average_block_height': 0,
            'versions': {}
        })

    block_heights = [p['block_height'] for p in active_peers]
    versions = {}

    for peer in active_peers:
        v = peer['version']
        versions[v] = versions.get(v, 0) + 1

    return jsonify({
        'active_peers': len(active_peers),
        'highest_block': max(block_heights),
        'average_block_height': sum(block_heights) // len(block_heights),
        'versions': versions,
        'uptime': get_uptime()
    })

@app.route('/health')
def health():
    """Health check for Railway"""
    return jsonify({'status': 'healthy', 'active_peers': len(get_active_peers())})

# Helper functions

def get_active_peers(exclude=None, exclude_ip=None):
    """Get list of active peers (seen in last 5 minutes)"""
    cutoff = datetime.now() - timedelta(seconds=PEER_TIMEOUT)
    active = []

    for peer_id, peer_info in peers.items():
        # Skip if this is the excluded peer_id
        if peer_id == exclude:
            continue

        # Skip if this peer has the same IP as excluded_ip (prevents returning peers behind same NAT)
        if exclude_ip and peer_info['ip'] == exclude_ip:
            continue

        if peer_info['last_seen'] > cutoff:
            active.append({
                'peer_id': peer_id,
                **peer_info
            })

    return active

def cleanup_old_peers():
    """Remove peers that haven't announced in PEER_TIMEOUT seconds"""
    cutoff = datetime.now() - timedelta(seconds=PEER_TIMEOUT)
    to_remove = []

    for peer_id, peer_info in peers.items():
        if peer_info['last_seen'] < cutoff:
            to_remove.append(peer_id)

    for peer_id in to_remove:
        print(f"⏰ Removing inactive peer: {peer_id}")
        del peers[peer_id]

def format_peers(peer_list):
    """Format peers for response"""
    return [
        {
            'ip': p['ip'],
            'port': p['port'],
            'version': p['version'],
            'block_height': p['block_height']
        }
        for p in peer_list
    ]

def get_uptime():
    """Get server uptime (simplified)"""
    return "Running on Railway"

if __name__ == '__main__':
    PORT = int(os.environ.get('PORT', 5001))

    print("🔍 Newton Peer Discovery Service")
    print(f"🌐 Starting on port {PORT}")
    print()
    print("Endpoints:")
    print("  POST /announce - Register your node")
    print("  GET /peers - Get active peers")
    print("  GET /stats - Network statistics")
    print()

    app.run(host='0.0.0.0', port=PORT, debug=False)
