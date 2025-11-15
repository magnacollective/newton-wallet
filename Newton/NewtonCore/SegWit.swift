import Foundation
import Crypto

/// Segregated Witness (SegWit) implementation
/// Separates transaction signatures from transaction data to fix malleability and increase block capacity

/// Witness data structure
public struct Witness: Codable {
    public let items: [Data]  // Witness stack items (signatures, pubkeys, etc.)

    public init(items: [Data]) {
        self.items = items
    }

    /// Empty witness (for non-SegWit transactions)
    public static var empty: Witness {
        return Witness(items: [])
    }

    /// Serialize witness data
    public func data() -> Data {
        var data = Data()

        // Number of stack items
        data.append(UInt8(items.count))

        // Each item
        for item in items {
            // Item length
            let length = item.count
            if length < 253 {
                data.append(UInt8(length))
            } else if length <= 0xFFFF {
                data.append(0xFD)
                withUnsafeBytes(of: UInt16(length).littleEndian) { data.append(contentsOf: $0) }
            } else {
                data.append(0xFE)
                withUnsafeBytes(of: UInt32(length).littleEndian) { data.append(contentsOf: $0) }
            }

            // Item data
            data.append(item)
        }

        return data
    }

    /// Witness size in bytes
    public var size: Int {
        return data().count
    }

    public var isEmpty: Bool {
        return items.isEmpty
    }
}

/// SegWit Transaction (with witness data separated)
public struct SegWitTransaction: Codable {
    public let inputs: [TxInput]
    public let outputs: [TxOutput]
    public let witnesses: [Witness]  // One witness per input
    public let timestamp: TimeInterval
    public let isRBF: Bool
    public let lockTime: UInt64
    public let version: UInt32  // Transaction version (SegWit uses version 2)

    public init(
        inputs: [TxInput],
        outputs: [TxOutput],
        witnesses: [Witness],
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        isRBF: Bool = true,
        lockTime: UInt64 = 0,
        version: UInt32 = 2
    ) {
        self.inputs = inputs
        self.outputs = outputs
        self.witnesses = witnesses
        self.timestamp = timestamp
        self.isRBF = isRBF
        self.lockTime = lockTime
        self.version = version

        // Ensure we have one witness per input
        assert(witnesses.count == inputs.count, "Must have one witness per input")
    }

    /// Transaction ID (txid) - calculated WITHOUT witness data
    /// This fixes transaction malleability
    public var txid: String {
        let hash = Data(SHA256.hash(data: nonWitnessData()))
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    /// Witness Transaction ID (wtxid) - calculated WITH witness data
    public var wtxid: String {
        let hash = Data(SHA256.hash(data: witnessData()))
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    /// Serialize transaction WITHOUT witness (for txid calculation)
    public func nonWitnessData() -> Data {
        var data = Data()

        // Version
        withUnsafeBytes(of: version.littleEndian) { data.append(contentsOf: $0) }

        // Inputs
        data.append(UInt8(inputs.count))
        for input in inputs {
            data.append(input.prevTxHash.data(using: .utf8) ?? Data())
            withUnsafeBytes(of: UInt32(input.outputIndex).littleEndian) { data.append(contentsOf: $0) }
            // scriptSig (empty for SegWit)
            data.append(0x00)
            // Sequence
            data.append(0xFF)
            data.append(0xFF)
            data.append(0xFF)
            data.append(0xFF)
        }

        // Outputs
        data.append(UInt8(outputs.count))
        for output in outputs {
            withUnsafeBytes(of: output.amount.bitPattern.littleEndian) { data.append(contentsOf: $0) }
            data.append(output.address.data(using: .utf8) ?? Data())
        }

        // LockTime
        withUnsafeBytes(of: lockTime.littleEndian) { data.append(contentsOf: $0) }

        return data
    }

    /// Serialize transaction WITH witness (for wtxid and broadcast)
    public func witnessData() -> Data {
        var data = Data()

        // Version
        withUnsafeBytes(of: version.littleEndian) { data.append(contentsOf: $0) }

        // Marker and Flag (SegWit identifier)
        data.append(0x00) // Marker
        data.append(0x01) // Flag

        // Inputs
        data.append(UInt8(inputs.count))
        for input in inputs {
            data.append(input.prevTxHash.data(using: .utf8) ?? Data())
            withUnsafeBytes(of: UInt32(input.outputIndex).littleEndian) { data.append(contentsOf: $0) }
            data.append(0x00) // Empty scriptSig
            data.append(0xFF)
            data.append(0xFF)
            data.append(0xFF)
            data.append(0xFF)
        }

        // Outputs
        data.append(UInt8(outputs.count))
        for output in outputs {
            withUnsafeBytes(of: output.amount.bitPattern.littleEndian) { data.append(contentsOf: $0) }
            data.append(output.address.data(using: .utf8) ?? Data())
        }

        // Witness data
        for witness in witnesses {
            data.append(witness.data())
        }

        // LockTime
        withUnsafeBytes(of: lockTime.littleEndian) { data.append(contentsOf: $0) }

        return data
    }

    /// Virtual size (vsize) - SegWit uses weight units
    /// Weight = (base size * 3) + total size
    /// vsize = weight / 4
    public var vsize: Int {
        let baseSize = nonWitnessData().count
        let totalSize = witnessData().count
        let weight = (baseSize * 3) + totalSize
        return (weight + 3) / 4  // Round up
    }

    /// Transaction weight
    public var weight: Int {
        let baseSize = nonWitnessData().count
        let totalSize = witnessData().count
        return (baseSize * 3) + totalSize
    }

    /// Calculate fee based on vsize
    public func calculateFee(feeRate: Double) -> Double {
        // feeRate in NEWT per vbyte
        return Double(vsize) * feeRate
    }

    /// Create coinbase transaction (no witnesses)
    public static func coinbase(to address: String, reward: Double, blockHeight: UInt64) -> SegWitTransaction {
        let output = TxOutput(address: address, amount: reward)

        return SegWitTransaction(
            inputs: [],
            outputs: [output],
            witnesses: [], // Coinbase has no inputs, so no witnesses
            isRBF: false,
            lockTime: 0,
            version: 2
        )
    }
}

/// Witness Commitment (Merkle root of wtxids in block)
public struct WitnessCommitment {
    public let commitment: Data

    public init(transactions: [SegWitTransaction]) {
        // Calculate merkle root of wtxids
        var wtxids = transactions.map { tx in
            Data(tx.wtxid.utf8)
        }

        // If only one transaction (coinbase), duplicate it
        if wtxids.count == 1 {
            wtxids.append(wtxids[0])
        }

        // Build merkle tree
        while wtxids.count > 1 {
            var newLevel: [Data] = []

            for i in stride(from: 0, to: wtxids.count, by: 2) {
                let left = wtxids[i]
                let right = i + 1 < wtxids.count ? wtxids[i + 1] : left

                var combined = Data()
                combined.append(left)
                combined.append(right)

                let hash = Data(SHA256.hash(data: combined))
                newLevel.append(hash)
            }

            wtxids = newLevel
        }

        self.commitment = wtxids[0]
    }

    /// Verify commitment matches transaction list
    public func verify(transactions: [SegWitTransaction]) -> Bool {
        let calculated = WitnessCommitment(transactions: transactions)
        return calculated.commitment == self.commitment
    }
}

/// SegWit Script types
public extension Script {
    /// Create P2WPKH (Pay-to-Witness-Public-Key-Hash) script
    /// SegWit version of P2PKH
    /// scriptPubKey: OP_0 <20-byte-pubkey-hash>
    static func p2wpkh(pubKeyHash: Data) -> Script {
        var bytes = Data()
        bytes.append(OpCode.OP_0.rawValue)  // Witness version 0
        bytes.append(UInt8(pubKeyHash.count))  // 20 bytes
        bytes.append(pubKeyHash)
        return Script(bytes)
    }

    /// Create P2WSH (Pay-to-Witness-Script-Hash) script
    /// SegWit version of P2SH
    /// scriptPubKey: OP_0 <32-byte-script-hash>
    static func p2wsh(scriptHash: Data) -> Script {
        var bytes = Data()
        bytes.append(OpCode.OP_0.rawValue)  // Witness version 0
        bytes.append(UInt8(scriptHash.count))  // 32 bytes
        bytes.append(scriptHash)
        return Script(bytes)
    }

    /// Check if script is P2WPKH
    var isP2WPKH: Bool {
        return bytes.count == 22 &&
               bytes[0] == OpCode.OP_0.rawValue &&
               bytes[1] == 20
    }

    /// Check if script is P2WSH
    var isP2WSH: Bool {
        return bytes.count == 34 &&
               bytes[0] == OpCode.OP_0.rawValue &&
               bytes[1] == 32
    }

    /// Check if script is any SegWit type
    var isSegWit: Bool {
        return isP2WPKH || isP2WSH
    }
}

/// SegWit Block
public struct SegWitBlock: Codable {
    public let index: UInt64
    public let timestamp: TimeInterval
    public let transactions: [SegWitTransaction]
    public let previousHash: Data
    public let nonce: UInt64
    public let difficulty: UInt32
    public let witnessCommitment: Data?  // Commitment to witness data

    public init(
        index: UInt64,
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        transactions: [SegWitTransaction],
        previousHash: Data,
        nonce: UInt64 = 0,
        difficulty: UInt32,
        witnessCommitment: Data? = nil
    ) {
        self.index = index
        self.timestamp = timestamp
        self.transactions = transactions
        self.previousHash = previousHash
        self.nonce = nonce
        self.difficulty = difficulty

        // Calculate witness commitment if we have SegWit transactions
        if witnessCommitment == nil && transactions.contains(where: { !$0.witnesses.isEmpty }) {
            self.witnessCommitment = WitnessCommitment(transactions: transactions).commitment
        } else {
            self.witnessCommitment = witnessCommitment
        }
    }

    /// Block hash (without witness data)
    public var hash: Data {
        var data = Data()
        withUnsafeBytes(of: index.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: timestamp.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        data.append(previousHash)
        withUnsafeBytes(of: difficulty.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: nonce.bigEndian) { data.append(contentsOf: $0) }

        // Merkle root of txids (not wtxids)
        let txRoot = merkleRoot(of: transactions.map { $0.txid })
        data.append(txRoot.data(using: .utf8) ?? Data())

        return Data(SHA256.hash(data: data))
    }

    private func merkleRoot(of txids: [String]) -> String {
        guard !txids.isEmpty else { return "" }

        var hashes = txids

        while hashes.count > 1 {
            var newLevel: [String] = []

            for i in stride(from: 0, to: hashes.count, by: 2) {
                let left = hashes[i]
                let right = i + 1 < hashes.count ? hashes[i + 1] : left

                let combined = left + right
                let hash = Data(SHA256.hash(data: combined.data(using: .utf8) ?? Data()))
                newLevel.append(hash.map { String(format: "%02x", $0) }.joined())
            }

            hashes = newLevel
        }

        return hashes[0]
    }

    /// Block weight (SegWit blocks measured in weight units)
    public var weight: Int {
        return transactions.reduce(0) { $0 + $1.weight }
    }

    /// Maximum block weight (4 million weight units = 4MB equivalent)
    public static let maxWeight = 4_000_000

    /// Validate block weight
    public var isValidWeight: Bool {
        return weight <= Self.maxWeight
    }
}

/// SegWit benefits summary:
/// 1. Fixes transaction malleability (txid no longer changes with signature)
/// 2. Increases block capacity (~2.7x in practice with ~1.7MB typical)
/// 3. Enables Lightning Network (requires malleability fix)
/// 4. Reduces UTXO set size (old outputs easier to prune)
/// 5. Script versioning for future upgrades (Taproot, etc.)
/// 6. Linear scaling of signature operations
