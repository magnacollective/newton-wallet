# 🚀 Deploy Discovery Server to Railway - RIGHT NOW!

**You're already logged in! Just run these commands:**

---

## Step 1: Go to the directory

```bash
cd ~/Desktop/NewtonWallet/cloud-deployment/discovery-server
```

---

## Step 2: Initialize Railway project

```bash
railway init
```

**You'll be asked:**
- Select workspace → Choose your workspace
- Project name → Enter: `newton-discovery`

---

## Step 3: Deploy!

```bash
railway up
```

**This uploads your code and starts the server!**

---

## Step 4: Generate public domain

```bash
railway domain
```

**This gives you a public URL like:**
`https://newton-discovery-production-xxxx.up.railway.app`

**SAVE THIS URL!** You'll need it for Newton Wallet!

---

## Step 5: Test it works

```bash
# Copy the URL from step 4, then:
curl https://your-railway-url.up.railway.app
```

**You should see:**
```json
{
  "service": "Newton Peer Discovery",
  "version": "1.0.0",
  "active_peers": 0,
  ...
}
```

---

## ✅ Done!

Your discovery server is now live at: `https://your-url.up.railway.app`

---

## Next Steps

1. **Copy your Railway URL**

2. **Add to Newton Wallet:**
   - Open `MiningEngine.swift`
   - Find line ~96 (in `init()`)
   - Add:
     ```swift
     // Initialize peer discovery
     self.peerDiscovery = PeerDiscovery(
         discoveryURL: "https://your-railway-url.up.railway.app",
         port: 8333
     )

     // Connect discovered peers automatically
     peerDiscovery.onPeersDiscovered = { [weak self] peers in
         self?.connectToDiscoveredPeers(peers)
     }

     // Start auto-discovery
     peerDiscovery.startAutoDiscovery()
     ```

3. **Build and test Newton Wallet!**

---

## 🎉 Your Peers Will Auto-Connect!

When friends open Newton Wallet, they'll:
1. Announce to discovery server
2. Get your IP automatically
3. Connect via P2P
4. Start syncing!

**No manual configuration needed!** ✅
