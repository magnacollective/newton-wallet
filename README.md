# Newton Wallet

<div align="center">

![Newton Wallet](https://img.shields.io/badge/Newton-Wallet-blue?style=for-the-badge)
![Platform](https://img.shields.io/badge/platform-macOS%2015.3%2B-lightgrey?style=for-the-badge)
![License](https://img.shields.io/badge/license-MIT-green?style=for-the-badge)
![Version](https://img.shields.io/badge/version-1.0.0-orange?style=for-the-badge)

**A native macOS cryptocurrency wallet with integrated blockchain, mining, and P2P networking**

[Download](https://github.com/magnacollective/newton-wallet/releases) • [Documentation](#documentation) • [Whitepaper](WHITEPAPER.md) • [Report Bug](https://github.com/magnacollective/newton-wallet/issues)

</div>

---

## ✨ Features

### 💰 **Complete Wallet Solution**
- Multiple wallet addresses with custom labels
- HD wallet implementation
- Secure private key storage in macOS Keychain
- Real-time balance tracking
- Transaction history with filtering

### ⛏️ **Built-in Mining**
- Optimized for Apple Silicon (M1/M2/M3/M4)
- CPU + Neural Engine acceleration
- Configurable thread count (1-16 threads)
- Automatic thermal management
- Auto-pause on battery power
- Real-time hashrate and earnings tracking

### 🔗 **Full Blockchain Node**
- Complete blockchain implementation
- UTXO-based transaction model
- SHA-256 Proof-of-Work consensus
- Automatic difficulty adjustment
- Block explorer with visualization
- Fast sync from peers

### 🌐 **P2P Networking**
- Automatic peer discovery (Bonjour/mDNS)
- Block propagation and validation
- Transaction broadcasting
- Encrypted communication
- Real-time chat with other nodes

### 🎨 **Beautiful Native UI**
- Modern SwiftUI interface
- Dark/Light mode support
- Real-time charts and statistics
- Responsive design
- Optimized for macOS

---

## 📥 Installation

### System Requirements

- **macOS**: 15.3 (Sequoia) or later
- **Processor**: Apple Silicon (M1/M2/M3/M4) or Intel
- **Memory**: 4 GB RAM minimum, 8 GB recommended
- **Storage**: 100 MB free space

### Download & Install

1. **Download** the latest release:
   ```
   https://github.com/magnacollective/newton-wallet/releases/latest
   ```

2. **Open** `NewtonWallet-1.0.0.dmg`

3. **Drag** Newton Wallet to your Applications folder

4. **Launch** Newton Wallet:
   - **First time**: Right-click → Open (bypasses Gatekeeper)
   - **Subsequent**: Double-click normally

### Alternative: Homebrew

```bash
brew install --cask newton-wallet
```

---

## 🚀 Quick Start

### 1. Launch Newton Wallet

Open the app from your Applications folder. On first launch:
- A new wallet is automatically generated
- Genesis blockchain is created
- P2P network initializes

### 2. Start Mining

1. Navigate to the **Mining** tab
2. Adjust settings (thread count, Neural Engine)
3. Click **Start Mining**
4. Watch your balance grow!

### 3. Create Additional Wallets

1. Go to **Wallet** tab
2. Click **+ Add Address**
3. Name your wallet (e.g., "Savings", "Trading")
4. Click **Create**

### 4. Send NEWT

1. Go to **Wallet** tab
2. Click **Send**
3. Enter recipient address and amount
4. Select fee level
5. Click **Send**

---

## 📖 Documentation

### Key Concepts

#### **NEWT Token**
- Symbol: NEWT
- Block Reward: 50 NEWT (halves every 100,000 blocks)
- Block Time: ~5 minutes
- Maturity: 1 block for testing (100 in production)

#### **Mining**
Newton uses CPU-based SHA-256 Proof-of-Work optimized for Apple Silicon:
- **M1**: ~500 KH/s
- **M2**: ~750 KH/s
- **M3 Max**: ~2.5 MH/s
- **With Neural Engine**: +50-100% boost

#### **Addresses**
Format: `newt` + Base58(SHA256(publicKey))

Example: `newtjHDAZRu5An8cVFrGnoAoY3uRtNFszBWu`

#### **Transaction Fees**
- Low: 0.0001 NEWT (~30 min)
- Standard: 0.001 NEWT (~10 min)
- Priority: 0.01 NEWT (~3 min)

### File Locations

```
~/Library/Application Support/Newton/
├── blocks.json           # Blockchain data
└── state.json           # Blockchain state

~/Library/Containers/com.magna.NewtonWallet/
└── Data/Library/
    ├── Application Support/
    │   └── NewtonWallet/
    │       └── chat/       # Chat data
    └── Preferences/
        └── com.magna.NewtonWallet.plist  # App settings
```

### Backup Your Wallet

⚠️ **CRITICAL**: Backup your recovery phrase!

1. Go to **Wallet → Security & Backup**
2. Click **View Recovery Phrase**
3. Write down all 12 words
4. Store in a safe, offline location

**Never share your recovery phrase with anyone!**

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────┐
│         Newton Wallet (SwiftUI)         │
├─────────────────────────────────────────┤
│  UI Layer                               │
│  • Wallet View • Mining View            │
│  • Explorer View • Settings View        │
├─────────────────────────────────────────┤
│  Business Logic                         │
│  • WalletManager • MiningEngine         │
│  • NetworkManager • ChatManager         │
├─────────────────────────────────────────┤
│  Core Blockchain                        │
│  • Blockchain • Block • Transaction     │
│  • UTXO Set • Consensus Rules           │
├─────────────────────────────────────────┤
│  Infrastructure                         │
│  • CryptoKit • P2P Service              │
│  • Storage • Network Protocol           │
└─────────────────────────────────────────┘
```

See [WHITEPAPER.md](WHITEPAPER.md) for detailed technical documentation.

---

## 🛠️ Development

### Building from Source

```bash
# Clone the repository
git clone https://github.com/magnacollective/newton-wallet.git
cd newton-wallet

# Open in Xcode
open NewtonWallet.xcodeproj

# Build and run
# Product → Run (⌘ + R)
```

### Requirements

- Xcode 15.0+
- macOS 15.3+ SDK
- Swift 5.0+

### Project Structure

```
NewtonWallet/
├── Newton/
│   ├── NewtonCore/         # Blockchain implementation
│   │   ├── Blockchain.swift
│   │   ├── Block.swift
│   │   ├── Transaction.swift
│   │   ├── UTXO.swift
│   │   └── Storage.swift
│   └── NewtonMiner/        # Mining engine
│       └── Miner.swift
├── ViewModels/             # Business logic
│   ├── WalletManager.swift
│   ├── MiningEngine.swift
│   ├── NetworkManager.swift
│   └── ChatManager.swift
├── Views/                  # UI components
│   ├── WalletView.swift
│   ├── MiningView.swift
│   ├── BlockchainView.swift
│   └── SettingsView.swift
└── Media.xcassets/         # Images & icons
```

---

## 🤝 Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow Swift style guide
- Add tests for new features
- Update documentation
- Ensure all tests pass

---

## 🐛 Bug Reports & Feature Requests

Found a bug? Have a feature idea?

[Open an Issue](https://github.com/magnacollective/newton-wallet/issues/new)

Please include:
- macOS version
- Newton Wallet version
- Steps to reproduce
- Expected vs actual behavior
- Screenshots (if applicable)

---

## 📜 License

Newton Wallet is released under the MIT License. See [LICENSE](LICENSE) for details.

```
MIT License

Copyright (c) 2025 Newton Wallet Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
```

---

## ⚖️ Legal Disclaimer

**CRYPTOCURRENCY DISCLAIMER**

Newton Wallet is experimental software. Cryptocurrency involves substantial risk.

- ⚠️ Use at your own risk
- ⚠️ No warranty of any kind
- ⚠️ Not financial advice
- ⚠️ May contain bugs
- ⚠️ Backup your wallet regularly

**The developers are not responsible for any loss of funds.**

---

## 🙏 Acknowledgments

Built with:
- [Swift](https://swift.org/) - Programming language
- [SwiftUI](https://developer.apple.com/xcode/swiftui/) - UI framework
- [CryptoKit](https://developer.apple.com/documentation/cryptokit) - Cryptography
- [Network.framework](https://developer.apple.com/documentation/network) - P2P networking

Inspired by:
- Bitcoin - Original cryptocurrency
- Ethereum - Smart contracts vision
- Monero - Privacy features (future)

---

## 📞 Support

- **Documentation**: [GitHub Wiki](https://github.com/magnacollective/newton-wallet/wiki)
- **Whitepaper**: [WHITEPAPER.md](WHITEPAPER.md)
- **Issues**: [GitHub Issues](https://github.com/magnacollective/newton-wallet/issues)

---

## 🗺️ Roadmap

### v1.1 (Q1 2025)
- [ ] Notarized app (no security warnings)
- [ ] Auto-update mechanism
- [ ] Enhanced block explorer
- [ ] Performance optimizations

### v2.0 (Q2 2025)
- [ ] Smart contracts support
- [ ] iOS/iPadOS app
- [ ] Hardware wallet integration
- [ ] Lightning Network

### v3.0 (Q3 2025)
- [ ] Privacy features (Confidential Transactions)
- [ ] Cross-chain swaps
- [ ] Web wallet interface
- [ ] Layer 2 scaling

See [full roadmap](https://github.com/magnacollective/newton-wallet/projects)

---

## 📊 Statistics

- **Block Time**: ~5 minutes
- **Total Supply**: ~10.5 million NEWT
- **Consensus**: Proof-of-Work (SHA-256)
- **Network**: Peer-to-peer (Bonjour/mDNS)
- **Code**: 100% Swift
- **Lines of Code**: ~15,000
- **Dependencies**: 0 (native only)

---

## 🌟 Star History

If you find Newton Wallet useful, please give it a star! ⭐

---

<div align="center">

**Made with ❤️ for the macOS community**

© 2025 Newton Wallet Contributors

</div>
