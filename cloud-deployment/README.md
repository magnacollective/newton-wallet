# ☁️ Newton Network - Cloud Deployment (Vercel + Railway)

**Deploy your blockchain network with ZERO server management!**

Your friends will see a live dashboard at your custom domain, powered by:
- **Vercel** (frontend) - FREE forever
- **Railway** (API backend) - $5/month with $5 free credit
- **Your M1 Mac** (mining node) - runs at home

**Total Cost: FREE for first month, then $5/month** 🎉

---

## 🎯 What You'll Get

- ✅ **Public dashboard** at your domain (e.g., `newtoncoin.com`)
- ✅ **Live blockchain stats** updating every 10 seconds
- ✅ **No port forwarding** needed on your home network
- ✅ **Professional infrastructure** (CDN, auto-scaling, SSL)
- ✅ **Always online** even if your Mac restarts
- ✅ **99.9% uptime** guaranteed by Vercel/Railway

---

## 📁 Project Structure

```
cloud-deployment/
├── vercel-dashboard/       # Frontend (Vercel)
│   ├── index.html         # Beautiful dashboard
│   └── vercel.json        # Vercel config
│
├── railway-api/           # Backend API (Railway)
│   ├── app.py            # Flask API server
│   ├── requirements.txt  # Python dependencies
│   ├── Procfile          # Railway start command
│   └── railway.json      # Railway config
│
├── sync_to_railway.py    # Sync script (runs on Mac)
├── setup_auto_sync.sh    # Auto-sync setup
└── README.md             # This file
```

---

## 🚀 Quick Start (30 minutes)

### Step 1: Deploy to Railway (Backend API)

**Why Railway?** Runs your Python API 24/7, stores blockchain data

1. **Sign up for Railway**
   - Go to https://railway.app
   - Sign in with GitHub (free)
   - Get $5 free credit (500 hours)

2. **Create new project**
   - Click "New Project"
   - Select "Deploy from GitHub repo"
   - **OR** use "Empty Project" and deploy manually

3. **Deploy the API**

   **Option A: From GitHub (Recommended)**
   ```bash
   # Create a GitHub repo for railway-api folder
   cd ~/Desktop/NewtonWallet/cloud-deployment/railway-api
   git init
   git add .
   git commit -m "Newton API for Railway"

   # Create repo on GitHub and push
   gh repo create newton-api --public --source=. --push
   ```

   Then in Railway:
   - Select your `newton-api` repo
   - Railway auto-detects Python and deploys!

   **Option B: Manual Deploy**
   ```bash
   # Install Railway CLI
   npm install -g @railway/cli

   # Login
   railway login

   # Deploy
   cd ~/Desktop/NewtonWallet/cloud-deployment/railway-api
   railway init
   railway up
   ```

4. **Set environment variables** in Railway dashboard:
   ```
   UPLOAD_API_KEY=your-secret-key-here-choose-something-random
   PORT=5000
   ```

5. **Generate domain**
   - Click "Settings" → "Generate Domain"
   - You'll get: `https://newton-api-production-xxxx.up.railway.app`
   - **Save this URL!** You'll need it for Vercel

6. **Test your API**
   ```bash
   curl https://your-railway-url.up.railway.app/health
   # Should return: {"status":"healthy","blockchain_loaded":false}
   ```

---

### Step 2: Deploy to Vercel (Frontend Dashboard)

**Why Vercel?** Free forever, CDN, custom domain, instant deploys

1. **Sign up for Vercel**
   - Go to https://vercel.com
   - Sign in with GitHub (free)

2. **Update API URL** in dashboard
   ```bash
   cd ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard

   # Edit index.html - find line ~107 and update:
   # const API_URL = 'YOUR_RAILWAY_API_URL';
   # Replace with your Railway URL (e.g., https://newton-api-production-xxxx.up.railway.app)
   ```

3. **Deploy to Vercel**

   **Option A: From GitHub (Recommended)**
   ```bash
   # Create GitHub repo
   cd ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard
   git init
   git add .
   git commit -m "Newton Dashboard for Vercel"

   # Create repo and push
   gh repo create newton-dashboard --public --source=. --push
   ```

   Then in Vercel:
   - Click "Add New..." → "Project"
   - Import your `newton-dashboard` repo
   - Click "Deploy"
   - Done! 🎉

   **Option B: Vercel CLI**
   ```bash
   # Install Vercel CLI
   npm install -g vercel

   # Deploy
   cd ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard
   vercel
   # Follow prompts (choose default settings)
   ```

4. **Add your custom domain** (optional but recommended)
   - Vercel Dashboard → Your Project → "Settings" → "Domains"
   - Add your domain (e.g., `newtoncoin.com`)
   - Update DNS:
     ```
     Type: CNAME
     Name: @ (or www)
     Value: cname.vercel-dns.com
     ```
   - Wait 5-10 minutes for DNS propagation
   - ✅ SSL automatically configured!

5. **Test your dashboard**
   - Visit: `https://your-project.vercel.app`
   - You should see the dashboard (but no data yet)

---

### Step 3: Sync Blockchain Data from Your Mac

**Now connect your mining Mac to the cloud!**

1. **Mine some blocks** in Newton Wallet (at least 5-10 blocks)

2. **Install dependencies**
   ```bash
   pip3 install requests
   ```

3. **Configure sync script**
   ```bash
   cd ~/Desktop/NewtonWallet/cloud-deployment

   # Set environment variables
   export RAILWAY_API_URL="https://your-railway-url.up.railway.app"
   export UPLOAD_API_KEY="your-secret-key-here"  # Same as in Railway
   ```

4. **Test manual sync**
   ```bash
   python3 sync_to_railway.py

   # Should see:
   # ✅ Upload successful!
   # 🎉 Your dashboard is now updated!
   ```

5. **Visit your dashboard** - you should now see live data! 🎊

6. **Set up automatic sync** (updates every 5 minutes)
   ```bash
   ./setup_auto_sync.sh
   # Follow the prompts
   ```

---

## 🎉 You're Live!

**Your setup:**
```
┌─────────────────────────────────────────────────────┐
│                Your M1 MacBook (Home)                │
│  ┌──────────────────────────────────────────────┐   │
│  │ Newton Wallet - Mining blocks                │   │
│  │ Blockchain saved to:                         │   │
│  │ ~/Library/Application Support/Newton/        │   │
│  └──────────────────┬───────────────────────────┘   │
│                     │                                │
│  ┌──────────────────▼───────────────────────────┐   │
│  │ Sync Script (every 5 min)                    │   │
│  │ Uploads blocks.json to Railway               │   │
│  └──────────────────┬───────────────────────────┘   │
└────────────────────┼────────────────────────────────┘
                     │ HTTPS
                     ▼
         ┌───────────────────────┐
         │   Railway (Backend)    │
         │  API Server + Storage  │
         │  $5/month             │
         └───────────┬───────────┘
                     │ REST API
                     ▼
         ┌───────────────────────┐
         │   Vercel (Frontend)    │
         │  Dashboard + CDN      │
         │  FREE                 │
         └───────────┬───────────┘
                     │
                     ▼
              🌍 Your Domain
         https://newtoncoin.com
```

---

## 💰 Cost Breakdown

| Service | Cost | What It Does |
|---------|------|--------------|
| **Vercel** | **$0/month** | Hosts dashboard, CDN, SSL, custom domain |
| **Railway** | **$5/month** | API server, stores blockchain data, 24/7 uptime |
| **GitHub** | **$0/month** | Code hosting, version control |
| **Domain** | **$0** | You already have it! |
| **M1 Mac** | **~$0.50/month** | Mining + electricity |
| **TOTAL** | **$5.50/month** | Full blockchain network! |

**First month FREE** with Railway's $5 credit! 🎁

---

## 🔧 Maintenance

### View Sync Logs
```bash
tail -f ~/newton_sync.log
```

### Manual Sync
```bash
cd ~/Desktop/NewtonWallet/cloud-deployment
source ~/.newton_sync_env
python3 sync_to_railway.py
```

### Update Dashboard
```bash
cd ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard
# Make changes to index.html
git add .
git commit -m "Update dashboard"
git push

# Vercel auto-deploys!
```

### Update API
```bash
cd ~/Desktop/NewtonWallet/cloud-deployment/railway-api
# Make changes to app.py
git add .
git commit -m "Update API"
git push

# Railway auto-deploys!
```

---

## 📊 Monitoring

### Railway Dashboard
- View logs: Railway Dashboard → Your Project → "Deployments"
- Check metrics: CPU, Memory, Network
- Set up alerts: Railway can email you if API goes down

### Vercel Analytics
- Vercel Dashboard → Your Project → "Analytics"
- See visitor count, page views, performance
- All FREE!

### Uptime Monitoring
Use **UptimeRobot** (free):
1. Sign up at https://uptimerobot.com
2. Add monitor for your Vercel URL
3. Get email alerts if site goes down

---

## 🐛 Troubleshooting

### Dashboard shows "Unable to connect to API"

**Check:**
```bash
# Is Railway API running?
curl https://your-railway-url.up.railway.app/health

# Is API URL correct in index.html?
grep "API_URL" ~/Desktop/NewtonWallet/cloud-deployment/vercel-dashboard/index.html
```

**Fix:** Update API_URL in index.html and redeploy to Vercel

---

### Sync script fails: "Authentication failed"

**Check:**
```bash
# Verify API key matches Railway env var
railway variables
```

**Fix:** Update UPLOAD_API_KEY in Railway dashboard and ~/.newton_sync_env

---

### Railway: "Out of memory"

**Solution:** Upgrade to Railway Pro ($20/month) or optimize:
```python
# In app.py, limit data size
@app.route('/api/blocks/recent')
def recent_blocks():
    count = min(int(request.args.get('count', 10)), 50)  # Max 50
```

---

### "No blockchain data"

**Check:**
1. Newton Wallet is running and has mined blocks
2. Sync script has run successfully
3. Railway API has received data

**Fix:**
```bash
# Check blockchain file exists
ls -lh ~/Library/Application\ Support/Newton/blocks.json

# Manual sync
cd ~/Desktop/NewtonWallet/cloud-deployment
python3 sync_to_railway.py
```

---

## 🚀 Advanced: GitHub Actions Auto-Sync

**Want sync to run automatically even when Mac is off?**

Use GitHub Actions (free):

```yaml
# .github/workflows/sync.yml
name: Sync Blockchain
on:
  schedule:
    - cron: '*/10 * * * *'  # Every 10 minutes
  workflow_dispatch:

jobs:
  sync:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Sync
        env:
          RAILWAY_API_URL: ${{ secrets.RAILWAY_API_URL }}
          UPLOAD_API_KEY: ${{ secrets.UPLOAD_API_KEY }}
        run: python3 sync_to_railway.py
```

**Limitation:** GitHub Actions can't access your Mac's blockchain file directly. You'd need to:
1. Have Mac upload to GitHub/cloud storage
2. Then GitHub Actions fetch and sync to Railway

---

## 🎨 Customization

### Change Dashboard Colors
Edit `vercel-dashboard/index.html`:
```css
/* Line 15 - Change gradient */
background: linear-gradient(135deg, #your-color1, #your-color2);

/* Line 67 - Change accent color */
background: linear-gradient(135deg, #your-color1, #your-color2);
```

### Add More Stats
Edit `railway-api/app.py` and add new endpoints, then update `vercel-dashboard/index.html` to fetch them.

### Custom Domain on Railway
Railway Pro ($20/month) allows custom domains for API too!

---

## ✅ Checklist

- [ ] Railway account created
- [ ] Railway API deployed
- [ ] UPLOAD_API_KEY set in Railway
- [ ] Railway domain generated and saved
- [ ] Vercel account created
- [ ] API_URL updated in index.html
- [ ] Vercel dashboard deployed
- [ ] Custom domain added (optional)
- [ ] Mined blocks in Newton Wallet
- [ ] Tested manual sync
- [ ] Auto-sync configured
- [ ] Dashboard showing live data!

---

## 🆘 Support

- **Railway Docs:** https://docs.railway.app
- **Vercel Docs:** https://vercel.com/docs
- **Railway Discord:** https://discord.gg/railway
- **Vercel Discord:** https://discord.gg/vercel

---

## 🎊 Congratulations!

You now have a **production-grade blockchain network** deployed to the cloud!

- ✅ Professional infrastructure
- ✅ Custom domain with SSL
- ✅ Auto-scaling
- ✅ Global CDN
- ✅ 99.9% uptime
- ✅ Only $5/month!

**Share with friends:**
```
🚀 Newton Blockchain is LIVE!

Dashboard: https://yourdomain.com
Network: Powered by Apple Silicon
Infrastructure: Vercel + Railway
Cost: $5/month (no AWS needed!)

Check out the live blockchain! ⚡
```

---

**Built with ❤️ using Vercel, Railway, and your M1 MacBook**
