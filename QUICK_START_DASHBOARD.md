# ⚡ Quick Start: Public Dashboard

**Goal**: Show your friends the Newton Network is LIVE using just your domain + M1 MacBook

---

## 🎯 What This Does

Turns your Newton blockchain into a **public website** that shows:
- Live block height
- Recent blocks
- Network stats
- Total supply
- Auto-refreshes every 10 seconds

---

## 🚀 Quick Start (5 minutes)

### 1. Mine Some Blocks

Open Newton Wallet and mine at least **5-10 blocks** (needed for demo)

### 2. Start Dashboard

```bash
cd ~/Desktop/NewtonWallet
./start_dashboard.sh
```

### 3. Open in Browser

Visit: **http://localhost:5000**

You should see your live dashboard! 🎉

---

## 🌍 Make It Public (30 minutes)

Follow the full guide: **LIVE_NETWORK_SETUP.md**

Key steps:
1. ✅ Port forward port 80 → 5000 (web)
2. ✅ Port forward port 8333 (P2P network)
3. ✅ Point your domain to your public IP
4. ✅ Share with friends!

---

## 📁 Files Created

| File | Purpose |
|------|---------|
| `api_server.py` | Lightweight Python API server |
| `dashboard.html` | Beautiful web dashboard |
| `requirements.txt` | Python dependencies |
| `start_dashboard.sh` | Quick launcher script |
| `LIVE_NETWORK_SETUP.md` | Complete setup guide |

---

## 💰 Cost

**Total: ~$0.50/month** (electricity only)

- Domain: Already have ✅
- M1 MacBook: Already have ✅
- Python/Flask: Free
- Hosting: Self-hosted on your Mac
- Cloud: Not needed!

---

## 🆘 Troubleshooting

**Dashboard shows "No blocks"**
→ Mine blocks in Newton Wallet first

**Can't access from internet**
→ Set up port forwarding (see LIVE_NETWORK_SETUP.md)

**Dependencies error**
→ Run: `pip3 install -r requirements.txt`

**API server won't start**
→ Check port 5000 isn't in use: `lsof -i :5000`

---

## 🎨 Customize

Edit `dashboard.html` to:
- Change colors
- Add your logo
- Customize text
- Add more stats

---

## ✨ Next Steps

Once live:

1. **Monitor uptime**: Use UptimeRobot (free)
2. **Add HTTPS**: Use Cloudflare (free)
3. **Share on social**: Twitter, Discord, Reddit
4. **Invite peers**: Share your IP:8333 for P2P connections

---

**You're running a public blockchain with ZERO cloud costs! 🚀**

See **LIVE_NETWORK_SETUP.md** for complete guide.
