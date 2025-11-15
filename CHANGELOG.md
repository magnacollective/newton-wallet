# Changelog

All notable changes to Newton Wallet will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2025-11-15

### Added

#### Auto-Update System
- Automatic update checker integrated with GitHub releases
- Manual update check button in Settings → About
- Silent background checks every 24 hours
- Direct download links to latest DMG releases
- Semantic version comparison (1.0.0 vs 1.1.0 detection)
- Update notifications with release notes

#### Debug Console
- Built-in debug console for troubleshooting without Xcode
- Real-time log viewer with 5 severity levels (DEBUG, INFO, WARNING, ERROR, SUCCESS)
- Log filtering by level and search
- Auto-scroll toggle for live monitoring
- Export logs to text file for bug reports
- Stores last 1000 log entries
- Color-coded log levels for quick scanning
- Accessible via sidebar → Developer → Console

#### Storage Management
- Clear blockchain data button in Settings → Storage
- One-click reset to genesis block (preserves wallet)
- Confirmation dialog with warning message

### Improved
- Enhanced Settings → About page with version display
- Better error handling and user feedback
- Integrated logging throughout the app
- GitHub links updated to magnacollective/newton-wallet

### Technical
- Added `UpdateManager` class for version checking
- Added `ConsoleLogger` class for centralized logging
- Added `ConsoleView` for log visualization
- Connected logger to mining engine and core systems
- Launch-time update checks (non-intrusive)

---

## [1.0.0] - 2025-11-15

### Added - Initial Release 🎉

#### Core Blockchain
- Complete blockchain implementation with SHA-256 Proof-of-Work
- UTXO-based transaction model (Bitcoin-style)
- Automatic difficulty adjustment every 10 blocks
- Block time target: ~5 minutes
- Genesis block creation
- Block validation and consensus rules
- Blockchain persistence to disk
- Fast sync from peers

#### Wallet Features
- Multi-wallet support with unlimited addresses
- HD wallet implementation (Ed25519 keypairs)
- Secure private key storage in macOS Keychain
- Real-time balance tracking
- Transaction history with filtering
- 12-word recovery phrase (BIP39-compatible)
- Address labeling (Primary, Mining, Savings, etc.)
- Easy wallet switching
- Transaction creation and signing
- Fee level selection (Low/Standard/Priority)

#### Mining
- CPU-based mining optimized for Apple Silicon
- Multi-threaded mining (configurable 1-16 threads)
- Neural Engine support for 2x performance boost
- Real-time hashrate monitoring
- Block reward tracking
- Automatic thermal management
- Auto-pause on battery power
- Mining statistics and earnings
- Difficulty visualization

#### User Interface
- Modern SwiftUI interface
- Dark/Light mode support
- 5 main tabs: Dashboard, Wallet, Mining, Blockchain, Settings
- Real-time balance charts
- Transaction history with visual indicators
- Block explorer with search
- Mining performance graphs
- Responsive design
- Beautiful animations

#### P2P Networking
- Automatic peer discovery (Bonjour/mDNS)
- Peer-to-peer block propagation
- Transaction broadcasting
- Network synchronization
- Block validation from peers
- Peer connection management
- Network statistics

#### Chat System
- Real-time P2P chat
- Multiple channels (#general, #mining, #pools, #trading, #help)
- Direct messaging
- End-to-end encryption
- User identity system (username#1234)
- Message reactions
- Chat history persistence

#### Security
- AES-256 encryption for sensitive data
- Ed25519 digital signatures
- SHA-256 cryptographic hashing
- Secure key generation
- Keychain integration
- Hardened Runtime enabled
- App Sandbox enabled
- No external dependencies

#### Settings & Configuration
- CPU thread configuration
- Neural Engine toggle
- Auto-pause on battery
- Thermal throttling settings
- Theme selection (Light/Dark/Auto)
- Mining pool configuration (future)
- Network port configuration
- Storage path customization

#### Developer Features
- Complete Swift codebase
- Zero external dependencies
- Clean architecture with MVVM pattern
- Comprehensive code comments
- JSON-based data persistence
- Modular blockchain core
- Extensible design

### Technical Specifications

- **Language**: Swift 5.0
- **UI Framework**: SwiftUI
- **Minimum macOS**: 15.3 (Sequoia)
- **Architecture**: Universal (Apple Silicon + Intel)
- **Bundle ID**: com.magna.NewtonWallet
- **Version**: 1.0.0 (1)

### Known Limitations

- Local network only (Bonjour/mDNS discovery)
- No global peer discovery yet
- Coinbase maturity set to 1 block (testing mode)
- No smart contracts (planned for v2.0)
- No mobile apps yet (planned for v2.0)
- Icon may not display correctly (rebuild required)

### Performance

- **Apple M1**: ~500 KH/s (8 threads)
- **Apple M2**: ~750 KH/s (8 threads)
- **Apple M3 Max**: ~2.5 MH/s (10 threads)
- **With Neural Engine**: +50-100% boost

### Security Notes

- Private keys never leave device
- All sensitive data encrypted
- Recovery phrase required for backup
- No telemetry or analytics

---

## [Unreleased]

### Planned for v1.1

- Notarized app distribution (no security warnings)
- Automatic update checker
- Improved block explorer with graph visualization
- Performance optimizations for large blockchains
- Better error handling and user feedback
- Crash reporting (opt-in)

### Planned for v2.0

- Smart contracts support
- iOS/iPadOS apps
- Lightning Network integration
- Hardware wallet support (Ledger, Trezor)
- Atomic swaps
- Enhanced privacy features
- Layer 2 scaling

### Planned for v3.0

- Confidential Transactions
- Zero-knowledge proofs
- Cross-chain bridges
- Web wallet interface
- Quantum-resistant signatures

---

## Version History

- **1.0.0** (2025-11-15) - Initial public release

---

## Migration Guides

### From v0.x to v1.0

Not applicable - first public release.

### Breaking Changes

None - first public release.

---

For detailed technical information, see [WHITEPAPER.md](WHITEPAPER.md)
