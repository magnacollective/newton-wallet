# Contributing to Newton Wallet

Thank you for your interest in contributing to Newton Wallet! 🎉

This document provides guidelines for contributing to the project.

---

## Table of Contents

1. [Code of Conduct](#code-of-conduct)
2. [Getting Started](#getting-started)
3. [Development Setup](#development-setup)
4. [How to Contribute](#how-to-contribute)
5. [Pull Request Process](#pull-request-process)
6. [Coding Standards](#coding-standards)
7. [Testing](#testing)
8. [Documentation](#documentation)

---

## Code of Conduct

### Our Pledge

We are committed to providing a welcoming and inclusive environment for all contributors.

### Expected Behavior

- ✅ Be respectful and inclusive
- ✅ Welcome newcomers
- ✅ Focus on constructive feedback
- ✅ Accept criticism gracefully

### Unacceptable Behavior

- ❌ Harassment or discrimination
- ❌ Trolling or inflammatory comments
- ❌ Personal attacks
- ❌ Spam or self-promotion

---

## Getting Started

### Prerequisites

- macOS 15.3 or later
- Xcode 15.0 or later
- Git
- Basic knowledge of Swift and SwiftUI
- Understanding of blockchain concepts (helpful)

### Fork and Clone

```bash
# Fork the repository on GitHub
# Then clone your fork
git clone https://github.com/YOUR_USERNAME/newton-wallet.git
cd newton-wallet

# Add upstream remote
git remote add upstream https://github.com/original/newton-wallet.git
```

### Stay Updated

```bash
# Fetch latest changes
git fetch upstream

# Merge into your local main
git checkout main
git merge upstream/main
```

---

## Development Setup

### 1. Open Project

```bash
open NewtonWallet.xcodeproj
```

### 2. Select Scheme

- Select **NewtonWallet** scheme
- Select **My Mac** as destination

### 3. Build and Run

- Press `⌘ + R` to build and run
- Or: Product → Run

### 4. Project Structure

```
NewtonWallet/
├── Newton/              # Core blockchain
├── ViewModels/          # Business logic
├── Views/               # UI components
├── Media.xcassets/      # Assets
└── Tests/               # Unit tests
```

---

## How to Contribute

### Types of Contributions

We welcome:

1. **Bug Fixes** - Fix issues, crashes, or incorrect behavior
2. **Features** - New functionality or improvements
3. **Documentation** - Improve README, comments, or guides
4. **Tests** - Add unit tests or integration tests
5. **Performance** - Optimize code or algorithms
6. **UI/UX** - Enhance user interface or experience

### Finding Issues

- Check [Issues](https://github.com/magnacollective/newton-wallet/issues)
- Look for labels:
  - `good first issue` - Good for newcomers
  - `help wanted` - Need community help
  - `bug` - Something isn't working
  - `enhancement` - New feature request

### Proposing Changes

1. **Small Changes**: Open a pull request directly
2. **Large Changes**: Open an issue first to discuss

Example issue template:
```markdown
## Feature: Add Transaction Filtering

### Problem
Users can't filter transactions by date range.

### Proposed Solution
Add date picker in transaction history view.

### Alternatives Considered
- Search by amount
- Filter by address

### Additional Context
Similar to Bitcoin Core wallet.
```

---

## Pull Request Process

### 1. Create a Branch

```bash
# Create feature branch
git checkout -b feature/transaction-filtering

# Or for bug fix
git checkout -b fix/balance-calculation
```

**Branch Naming**:
- `feature/description` - New features
- `fix/description` - Bug fixes
- `docs/description` - Documentation
- `refactor/description` - Code refactoring
- `test/description` - Tests

### 2. Make Changes

- Write clean, readable code
- Follow Swift style guide
- Add comments for complex logic
- Update documentation

### 3. Test Your Changes

```bash
# Run tests
⌘ + U in Xcode

# Or via command line
xcodebuild test -scheme NewtonWallet
```

### 4. Commit Changes

```bash
# Stage changes
git add .

# Commit with descriptive message
git commit -m "Add transaction date filtering

- Added date picker to transaction view
- Implemented filter logic in WalletManager
- Updated UI to show filtered results
- Added unit tests"
```

**Commit Message Format**:
```
<type>: <subject>

<body>

<footer>
```

**Types**:
- `feat:` - New feature
- `fix:` - Bug fix
- `docs:` - Documentation
- `style:` - Formatting
- `refactor:` - Code restructuring
- `test:` - Adding tests
- `chore:` - Maintenance

### 5. Push to Fork

```bash
git push origin feature/transaction-filtering
```

### 6. Open Pull Request

1. Go to GitHub repository
2. Click "New Pull Request"
3. Select your branch
4. Fill in template:

```markdown
## Description
Brief description of changes.

## Type of Change
- [ ] Bug fix
- [x] New feature
- [ ] Documentation
- [ ] Refactoring

## Testing
How you tested the changes.

## Screenshots
If applicable.

## Checklist
- [x] Code follows style guidelines
- [x] Self-reviewed code
- [x] Commented complex code
- [x] Updated documentation
- [x] No new warnings
- [x] Added tests
- [x] All tests pass
```

### 7. Code Review

- Address reviewer feedback
- Make requested changes
- Push updates to same branch

### 8. Merge

Once approved:
- Squash commits if needed
- Merge to main branch
- Delete feature branch

---

## Coding Standards

### Swift Style Guide

Follow [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)

**Naming Conventions**:

```swift
// Classes, Structs, Protocols: UpperCamelCase
class WalletManager { }
struct Transaction { }
protocol Hashable { }

// Functions, Variables: lowerCamelCase
func calculateBalance() { }
var currentBalance: Double

// Constants: lowerCamelCase
let maxThreadCount = 16

// Enums: UpperCamelCase
enum NetworkStatus {
    case connected
    case disconnected
}
```

**Code Formatting**:

```swift
// Use 4 spaces for indentation
func mine(block: Block) -> Block {
    var nonce: UInt64 = 0

    while true {
        let hash = calculateHash(block, nonce)

        if isValidHash(hash, difficulty) {
            return Block(
                index: block.index,
                nonce: nonce,
                hash: hash
            )
        }

        nonce += 1
    }
}
```

**Best Practices**:

```swift
// ✅ Good: Clear, descriptive names
func validateTransaction(_ tx: Transaction) -> Bool

// ❌ Bad: Unclear abbreviations
func valTx(_ t: Transaction) -> Bool

// ✅ Good: Use guard for early returns
func processBlock(_ block: Block) {
    guard block.isValid() else { return }
    blockchain.addBlock(block)
}

// ❌ Bad: Nested if statements
func processBlock(_ block: Block) {
    if block.isValid() {
        blockchain.addBlock(block)
    }
}

// ✅ Good: Document public APIs
/// Calculates the balance for a given address.
/// - Parameter address: The Newton wallet address
/// - Returns: Balance in NEWT
public func balance(for address: String) -> Double

// ✅ Good: Use meaningful variable names
let confirmedBalance = calculateBalance(address)

// ❌ Bad: Single letter variables
let b = calc(a)
```

### SwiftUI Guidelines

```swift
// ✅ Good: Extract subviews
var body: some View {
    VStack {
        HeaderView()
        ContentView()
        FooterView()
    }
}

// ❌ Bad: Monolithic view
var body: some View {
    VStack {
        // 100 lines of code...
    }
}

// ✅ Good: Use computed properties
private var balanceText: String {
    String(format: "%.4f NEWT", balance)
}

// ✅ Good: Extract to ViewModels
@EnvironmentObject var walletManager: WalletManager
```

---

## Testing

### Unit Tests

```swift
import XCTest
@testable import NewtonWallet

class BlockchainTests: XCTestCase {
    var blockchain: Blockchain!

    override func setUp() {
        blockchain = Blockchain()
    }

    func testGenesisBlockCreation() {
        XCTAssertEqual(blockchain.chain.count, 1)
        XCTAssertEqual(blockchain.chain[0].index, 0)
    }

    func testBlockValidation() {
        let block = blockchain.createBlockTemplate(
            minerAddress: "test_address"
        )
        XCTAssertTrue(block.isValid())
    }
}
```

### Integration Tests

Test interactions between components:
- Wallet ↔ Blockchain
- Mining ↔ Network
- UI ↔ ViewModels

### UI Tests

```swift
import XCTest

class NewtonWalletUITests: XCTestCase {
    func testWalletCreation() {
        let app = XCUIApplication()
        app.launch()

        // Test wallet UI
        XCTAssertTrue(app.buttons["Add Address"].exists)
    }
}
```

---

## Documentation

### Code Comments

```swift
/// A block in the Newton blockchain.
///
/// Blocks contain transactions and are linked via
/// cryptographic hashes to form an immutable chain.
public struct Block: Codable {
    /// The position of this block in the chain
    public let index: UInt64

    /// Unix timestamp of block creation
    public let timestamp: TimeInterval

    // ... more properties with comments
}
```

### README Updates

- Update features list
- Add new configuration options
- Include examples
- Update screenshots

### Whitepaper

For protocol changes:
- Update WHITEPAPER.md
- Explain technical details
- Provide rationale

---

## Questions?

- Open a [Discussion](https://github.com/magnacollective/newton-wallet/discussions)
- Create an [Issue](https://github.com/magnacollective/newton-wallet/issues)

---

## Recognition

Contributors will be:
- Listed in CONTRIBUTORS.md
- Mentioned in release notes
- Acknowledged in documentation

---

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

---

**Thank you for contributing to Newton Wallet!** 🚀
