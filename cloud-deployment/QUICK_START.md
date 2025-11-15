# ⚡ Quick Start - Deploy in 15 Minutes

**Get your Newton Network live with Vercel + Railway**

---

## 🎯 Goal

Public dashboard at your domain showing live blockchain stats from your M1 Mac.

**Cost:** FREE first month ($5 Railway credit), then $5/month

---

## 📋 Prerequisites

- [x] Newton Wallet running on Mac
- [x] At least 5-10 blocks mined
- [x] GitHub account (free)
- [x] Domain name (you already have)

---

## 🚀 Steps

### 1. Deploy Backend (Railway) - 5 minutes

```bash
# Install Railway CLI
npm install -g @railway/cli

# Login
railway login

# Deploy API
cd ~/Desktop/NewtonWallet/cloud-deployment/railway-api
railway init
railway up

# Set API key
railway variables set UPLOAD_API_KEY=choose-a-random-secret-key-here

# Get your URL
railway domain
# Save this URL! Example: https://newton-api-production-xxxx.up.railway.app
```

---

### 2. Deploy Frontend (Vercel) - 5 minutes

```bash
# Update API URL first
cd ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard
nano index.html
# Find line ~107, replace 'YOUR_RAILWAY_API_URL' with your Railway URL
# Save: Ctrl+X, Y, Enter

# Install Vercel CLI
npm install -g vercel

# Deploy
vercel
# Choose defaults
# Done! You'll get: https://your-project.vercel.app
```

---

### 3. Sync Blockchain Data - 5 minutes

```bash
cd ~/Desktop/NewtonWallet/cloud-deployment

# Set environment
export RAILWAY_API_URL="https://your-railway-url.up.railway.app"
export UPLOAD_API_KEY="your-secret-key-from-step-1"

# Sync once
python3 sync_to_railway.py

# Should see: ✅ Upload successful!
```

---

### 4. Set Up Auto-Sync - 2 minutes

```bash
# Run setup script
./setup_auto_sync.sh
# Enter your Railway URL and API key when prompted

# Add cron job
crontab -e
# Add line: */5 * * * * ~/newton_sync_wrapper.sh
# Save and exit
```

---

## ✅ Done!

Visit your Vercel URL - you should see live blockchain data!

---

## 🌐 Add Custom Domain

**Vercel:**
1. Vercel Dashboard → Settings → Domains
2. Add `yourdomain.com`
3. Update DNS: CNAME → `cname.vercel-dns.com`
4. Wait 5-10 min → SSL auto-configured!

---

## 📊 Verify Everything Works

```bash
# Check Railway API
curl https://your-railway-url.up.railway.app/api/status

# Check Vercel dashboard
open https://your-project.vercel.app

# Check sync logs
tail -f ~/newton_sync.log
```

---

## 🐛 Issues?

**Dashboard shows "Unable to connect"**
→ Check API_URL in index.html matches Railway URL

**Sync fails**
→ Check UPLOAD_API_KEY matches in Railway and sync script

**No data showing**
→ Mine blocks in Newton Wallet first, then sync

---

## 💡 Next Steps

- [ ] Share dashboard URL with friends
- [ ] Set up UptimeRobot monitoring
- [ ] Customize dashboard colors
- [ ] Add Twitter/Discord links

---

**Total time: 15-20 minutes**
**Total cost: $0 first month, $5/month after**

See full README.md for details!
