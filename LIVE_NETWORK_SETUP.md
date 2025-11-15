# 🚀 Show Your Friends the Newton Network is LIVE!

**Cost**: $0 (just your domain + M1 MacBook)
**Time**: 30 minutes setup
**Result**: Public dashboard showing live blockchain stats

---

## 📋 What You'll Have

Your friends will visit your domain (e.g., `newtoncoin.io`) and see:

- ✅ **Live block height** updating in real-time
- ✅ **Network status** (online/offline)
- ✅ **Recent blocks** with hashes and timestamps
- ✅ **Total supply** mined so far
- ✅ **Network hashrate** estimate
- ✅ **Beautiful dashboard** that auto-refreshes every 10 seconds

---

## 🛠️ Setup Guide

### Step 1: Run Your Newton Node 24/7

Your M1 MacBook will run the Newton blockchain node continuously.

1. **Open Newton Wallet** on your Mac
2. **Start Mining** (even at low hashrate, this keeps the network alive)
3. **Mine at least 5-10 blocks** before proceeding (so there's data to show)
4. Keep the app running!

**Energy Saving Tip**: In System Preferences → Energy Saver, set "Prevent computer from sleeping automatically when display is off"

---

### Step 2: Install Python Dependencies

The dashboard uses a lightweight Python server to serve the blockchain data.

```bash
cd ~/Desktop/NewtonWallet

# Install Python dependencies
pip3 install -r requirements.txt
```

**If you don't have pip3**:
```bash
# Install Homebrew if needed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Python
brew install python3
pip3 install -r requirements.txt
```

---

### Step 3: Test the Dashboard Locally

Before going public, test that everything works:

```bash
# Run the API server
cd ~/Desktop/NewtonWallet
python3 api_server.py
```

You should see:
```
🚀 Newton Network Status API Server
📁 Data directory: /Users/you/Library/Application Support/Newton
📊 Blockchain file: /Users/you/Library/Application Support/Newton/blocks.json
🌐 Server starting on http://0.0.0.0:5000
📈 Dashboard: http://localhost:5000
```

**Open in browser**: http://localhost:5000

You should see your dashboard with live stats! If it works, continue to Step 4.

**Troubleshooting**:
- ❌ "Blockchain file not found" → Make sure Newton Wallet is running and has mined blocks
- ❌ "Port 5000 in use" → Another app is using port 5000. Change port in `api_server.py` (line 238)
- ❌ Import errors → Run `pip3 install -r requirements.txt` again

---

### Step 4: Set Up Port Forwarding

This allows the internet to access your Mac.

#### Find Your Mac's Local IP

```bash
ifconfig | grep "inet " | grep -v 127.0.0.1
# Example output: inet 192.168.1.100
```

Your local IP is something like `192.168.1.100` (remember this!)

#### Configure Your Router

1. **Access router admin panel**:
   - Open browser to `http://192.168.1.1` (or `192.168.0.1`)
   - Login (username/password often on router sticker)

2. **Find Port Forwarding Settings**:
   - Look for: "Port Forwarding", "Virtual Server", "NAT", or "Advanced"

3. **Add Two Port Forwarding Rules**:

   **Rule 1 - Web Dashboard**:
   ```
   Service Name: Newton Dashboard
   External Port: 80
   Internal IP: 192.168.1.100  (your Mac's IP from above)
   Internal Port: 5000
   Protocol: TCP
   Status: Enabled
   ```

   **Rule 2 - P2P Network** (so other nodes can connect):
   ```
   Service Name: Newton P2P
   External Port: 8333
   Internal Port: 8333
   Internal IP: 192.168.1.100  (your Mac's IP)
   Protocol: TCP
   Status: Enabled
   ```

4. **Save and restart router**

#### Test Port Forwarding

Find your public IP:
```bash
curl https://api.ipify.org
# Example: 203.0.113.45
```

Test if port 80 is accessible (from your phone's hotspot or another network):
```bash
# From different network
telnet 203.0.113.45 80
# Should connect successfully
```

Or use online tool: https://www.yougetsignal.com/tools/open-ports/

---

### Step 5: Point Your Domain to Your MacBook

You have a domain - now point it to your MacBook's public IP!

#### Option A: A Record (Recommended if you have static IP)

1. Login to your domain registrar (GoDaddy, Namecheap, etc.)
2. Go to DNS Management
3. Add/Edit A Record:
   ```
   Type: A
   Name: @ (or www)
   Value: 203.0.113.45  (your public IP from Step 4)
   TTL: 600 (10 minutes)
   ```
4. Save changes

**Wait 10-60 minutes** for DNS to propagate.

Test: `ping yourdomain.com` should resolve to your public IP!

#### Option B: Dynamic DNS (if your IP changes frequently)

If your ISP changes your IP address:

1. **Sign up for free DDNS**:
   - DuckDNS: https://www.duckdns.org (100% free)
   - No-IP: https://www.noip.com (free tier available)

2. **Create hostname**:
   - Example: `newton-network.duckdns.org`

3. **Set up auto-updater** on your Mac:

   For DuckDNS:
   ```bash
   # Create update script
   echo "curl 'https://www.duckdns.org/update?domains=newton-network&token=YOUR_TOKEN'" > ~/update_ddns.sh
   chmod +x ~/update_ddns.sh

   # Run every 5 minutes
   crontab -e
   # Add line: */5 * * * * ~/update_ddns.sh
   ```

4. **Point your domain to DDNS**:
   - DNS Management → CNAME Record
   - Name: `@` or `www`
   - Value: `newton-network.duckdns.org`

---

### Step 6: Run Everything 24/7

#### Keep API Server Running

Create a launch agent to auto-start the API server:

```bash
# Create startup script
cat > ~/start_newton_api.sh << 'EOF'
#!/bin/bash
cd ~/Desktop/NewtonWallet
python3 api_server.py >> ~/newton_api.log 2>&1
EOF

chmod +x ~/start_newton_api.sh
```

**Run in background**:
```bash
# Option 1: Using screen (recommended)
screen -dmS newton_api ~/start_newton_api.sh

# Check if running:
screen -ls

# View logs:
screen -r newton_api

# Option 2: Using nohup
nohup ~/start_newton_api.sh &
```

#### Keep Newton Wallet Running

1. Open Newton Wallet
2. Start mining
3. Set Mac to never sleep:
   - System Preferences → Energy Saver
   - Uncheck "Put hard disks to sleep"
   - Slide "Turn display off" to Never
   - Uncheck "Put computer to sleep when inactive"

**Auto-restart if Mac reboots**:
- System Preferences → Users & Groups → Login Items
- Add Newton Wallet to login items

---

### Step 7: Share With Friends! 🎉

Send them:
```
🚀 Newton Network is LIVE!

Check it out: http://yourdomain.com
or: http://your.public.ip (if DNS not ready yet)

The blockchain is running 24/7 on my M1 MacBook!
```

---

## 📊 Monitoring

### Check if everything is running:

```bash
# Check API server
curl http://localhost:5000/api/status

# Check Newton blockchain file exists
ls -lh ~/Library/Application\ Support/Newton/blocks.json

# Check P2P port is open
lsof -i :8333

# View API logs
tail -f ~/newton_api.log
```

---

## 🔒 Security Considerations

### Firewall

Enable macOS firewall:
1. System Preferences → Security & Privacy → Firewall
2. Turn On Firewall
3. Allow: Newton Wallet, Python

### HTTPS (Optional but Recommended)

For HTTPS, you'll need a reverse proxy like Nginx or use Cloudflare (free tier):

**Cloudflare Setup** (easiest):
1. Sign up at https://www.cloudflare.com (free)
2. Add your domain
3. Update nameservers at your registrar
4. In Cloudflare:
   - DNS: Add A record pointing to your IP
   - SSL/TLS: Set to "Flexible"
   - Firewall: Add security rules as needed

Now your site will be `https://yourdomain.com` automatically!

### DDoS Protection

If using Cloudflare:
- Enable "I'm Under Attack Mode" if you get DDoS'd
- Set rate limiting rules
- Use "Bot Fight Mode"

---

## 🐛 Troubleshooting

### Dashboard shows "Unable to connect"

**Check**:
```bash
# Is API server running?
ps aux | grep api_server

# Is it responding?
curl http://localhost:5000/api/status

# Restart if needed
killall python3
python3 ~/Desktop/NewtonWallet/api_server.py
```

### "No blocks mined yet"

**Solution**: Mine at least 5-10 blocks in Newton Wallet first!

### Friends can't access from internet

**Check**:
1. Port forwarding configured correctly?
2. Router firewall not blocking?
3. ISP blocking port 80? (Try port 8080 instead)
4. DNS propagated? Use https://www.whatsmydns.net

### Mac keeps sleeping

**Solution**:
```bash
# Prevent sleep via command line
caffeinate -s &

# Or use app: Amphetamine (free in App Store)
```

---

## 💡 Cost Breakdown

| Item | Cost |
|------|------|
| M1 MacBook (already have) | $0 |
| Domain (already have) | $0 |
| Python/Flask | $0 (free) |
| DDNS (DuckDNS) | $0 (free) |
| Cloudflare CDN/SSL | $0 (free tier) |
| Electricity (~5W idle) | ~$0.50/month |
| **TOTAL** | **~$0.50/month** |

---

## 🚀 Next Steps

Once your network is live:

1. **Invite others to join**:
   - Share P2P connection: `your.ip.address:8333`
   - They can connect via Newton Wallet
   - Network grows!

2. **Add more features to dashboard**:
   - Transaction explorer
   - Wallet balance checker
   - Mining pool stats
   - Network graph

3. **Set up monitoring**:
   - Uptime monitoring (UptimeRobot - free)
   - Email alerts if node goes down
   - Analytics (Google Analytics)

4. **Create social presence**:
   - Twitter/X: Post network stats
   - Discord: Create community
   - Reddit: r/NewtonCoin

---

## 📸 Screenshot Your Dashboard

When it's live, take screenshots showing:
- ✅ Block height increasing
- ✅ Recent blocks updating
- ✅ Your domain URL
- ✅ "Network Live" status

Share on social media! 🎉

---

## 🆘 Need Help?

If you get stuck:

1. **Check logs**:
   ```bash
   # API server logs
   tail -f ~/newton_api.log

   # Newton Wallet console output
   ```

2. **Verify blockchain data**:
   ```bash
   # Check file exists and has data
   ls -lh ~/Library/Application\ Support/Newton/blocks.json

   # View first few blocks
   head -c 1000 ~/Library/Application\ Support/Newton/blocks.json | jq
   ```

3. **Test each component separately**:
   - Newton Wallet mining ✓
   - API server responding ✓
   - Port forwarding working ✓
   - DNS pointing correctly ✓

---

## ✨ You're Done!

Your Newton Network is now **LIVE** and visible to the world!

- **Your node**: Running 24/7 on M1 MacBook
- **Your dashboard**: Public at `yourdomain.com`
- **Your network**: Accepting connections from peers
- **Your cost**: ~$0.50/month

**Congrats! You're now running a public blockchain network! 🎊**

---

**Built with ❤️ using:**
- Newton Blockchain (Swift)
- Flask (Python)
- Your M1 MacBook
- Your domain
- Zero cloud costs!
