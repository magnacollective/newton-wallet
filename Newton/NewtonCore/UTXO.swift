import Foundation
import Crypto

/// Unspent Transaction Output
public struct UTXO: Codable, Hashable {
    public let txHash: String       // Transaction hash that created this output
    public let outputIndex: Int     // Index of this output in the transaction
    public let address: String      // Address that can spend this UTXO
    public let amount: Double       // Amount in NEWT
    public let blockHeight: UInt64  // Block height where this UTXO was created

    public init(txHash: String, outputIndex: Int, address: String, amount: Double, blockHeight: UInt64) {
        self.txHash = txHash
        self.outputIndex = outputIndex
        self.address = address
        self.amount = amount
        self.blockHeight = blockHeight
    }

    /// Unique identifier for this UTXO
    public var id: String {
        return "\(txHash):\(outputIndex)"
    }

    /// Check if this UTXO is mature (coinbase outputs need confirmations)
    public func isMature(currentHeight: UInt64) -> Bool {
        // Coinbase outputs need 1 block confirmation (use 100 in production)
        if txHash.starts(with: "COINBASE") {
            return currentHeight >= blockHeight + 1
        }
        return true
    }
}

/// Transaction Input - references a previous UTXO
public struct TxInput: Codable, Hashable {
    public let prevTxHash: String   // Hash of transaction containing the UTXO
    public let outputIndex: Int     // Index of the output being spent
    public let signature: Data?     // Signature proving ownership
    public let publicKey: Data?     // Public key for verification

    public init(prevTxHash: String, outputIndex: Int, signature: Data? = nil, publicKey: Data? = nil) {
        self.prevTxHash = prevTxHash
        self.outputIndex = outputIndex
        self.signature = signature
        self.publicKey = publicKey
    }

    /// Reference to the UTXO being spent
    public var utxoId: String {
        return "\(prevTxHash):\(outputIndex)"
    }
}

/// Transaction Output - creates a new UTXO
public struct TxOutput: Codable, Hashable {
    public let address: String      // Recipient address
    public let amount: Double       // Amount in NEWT

    public init(address: String, amount: Double) {
        self.address = address
        self.amount = amount
    }

    /// Convert to UTXO once confirmed in a block
    public func toUTXO(txHash: String, outputIndex: Int, blockHeight: UInt64) -> UTXO {
        return UTXO(
            txHash: txHash,
            outputIndex: outputIndex,
            address: address,
            amount: amount,
            blockHeight: blockHeight
        )
    }
}

/// UTXO-based transaction
public struct UTXOTransaction: Codable {
    public let inputs: [TxInput]
    public let outputs: [TxOutput]
    public let timestamp: TimeInterval
    public let isRBF: Bool
    public let lockTime: UInt64     // Block height or timestamp when tx can be included

    public init(
        inputs: [TxInput],
        outputs: [TxOutput],
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        isRBF: Bool = true,
        lockTime: UInt64 = 0
    ) {
        self.inputs = inputs
        self.outputs = outputs
        self.timestamp = timestamp
        self.isRBF = isRBF
        self.lockTime = lockTime
    }

    /// Transaction hash (txid)
    public var txid: String {
        let hash = Data(SHA256.hash(data: data()))
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    /// Calculate transaction fee (inputs - outputs)
    public var fee: Double {
        let totalInputs = Double(inputs.count) * 50.0  // Placeholder - need to look up actual UTXO amounts
        let totalOutputs = outputs.reduce(0.0) { $0 + $1.amount }
        return max(0, totalInputs - totalOutputs)
    }

    /// Serialize transaction to data
    public func data() -> Data {
        var data = Data()

        // Serialize inputs
        withUnsafeBytes(of: UInt32(inputs.count).bigEndian) { data.append(contentsOf: $0) }
        for input in inputs {
            data.append(input.prevTxHash.data(using: .utf8) ?? Data())
            withUnsafeBytes(of: UInt32(input.outputIndex).bigEndian) { data.append(contentsOf: $0) }
        }

        // Serialize outputs
        withUnsafeBytes(of: UInt32(outputs.count).bigEndian) { data.append(contentsOf: $0) }
        for output in outputs {
            data.append(output.address.data(using: .utf8) ?? Data())
            withUnsafeBytes(of: output.amount.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        }

        withUnsafeBytes(of: timestamp.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: lockTime.bigEndian) { data.append(contentsOf: $0) }

        return data
    }

    /// Create coinbase transaction (mining reward)
    public static func coinbase(to address: String, reward: Double, blockHeight: UInt64) -> UTXOTransaction {
        let output = TxOutput(address: address, amount: reward)

        return UTXOTransaction(
            inputs: [], // Coinbase has no inputs
            outputs: [output],
            isRBF: false,
            lockTime: 0
        )
    }
}

/// UTXO Set - tracks all unspent outputs
public class UTXOSet {
    private var utxos: [String: UTXO] = [:]  // Key: "txhash:index"

    /// Add a UTXO to the set
    public func add(_ utxo: UTXO) {
        utxos[utxo.id] = utxo
    }

    /// Remove a UTXO (when spent)
    public func remove(txHash: String, outputIndex: Int) {
        let id = "\(txHash):\(outputIndex)"
        utxos.removeValue(forKey: id)
    }

    /// Get a UTXO by ID
    public func get(txHash: String, outputIndex: Int) -> UTXO? {
        let id = "\(txHash):\(outputIndex)"
        return utxos[id]
    }

    /// Get all UTXOs for an address
    public func getUTXOs(for address: String) -> [UTXO] {
        return utxos.values.filter { $0.address == address }
    }

    /// Get balance for an address
    public func balance(for address: String, currentHeight: UInt64) -> Double {
        return getUTXOs(for: address)
            .filter { $0.isMature(currentHeight: currentHeight) }
            .reduce(0.0) { $0 + $1.amount }
    }

    /// Select UTXOs for spending (coin selection algorithm)
    public func selectUTXOs(for address: String, amount: Double, currentHeight: UInt64) -> [UTXO]? {
        let availableUTXOs = getUTXOs(for: address)
            .filter { $0.isMature(currentHeight: currentHeight) }
            .sorted { $0.amount > $1.amount } // Largest first

        var selected: [UTXO] = []
        var total: Double = 0

        for utxo in availableUTXOs {
            selected.append(utxo)
            total += utxo.amount

            if total >= amount {
                return selected
            }
        }

        // Not enough funds
        return nil
    }

    /// Validate a transaction against the UTXO set
    public func validate(_ transaction: UTXOTransaction) -> Bool {
        var totalInput: Double = 0

        // Check all inputs exist and calculate total
        for input in transaction.inputs {
            guard let utxo = get(txHash: input.prevTxHash, outputIndex: input.outputIndex) else {
                print("❌ Input references non-existent UTXO: \(input.utxoId)")
                return false
            }

            totalInput += utxo.amount

            // TODO: Verify signature matches UTXO address
        }

        // Calculate total output
        let totalOutput = transaction.outputs.reduce(0.0) { $0 + $1.amount }

        // Inputs must be >= outputs (difference is fee)
        guard totalInput >= totalOutput else {
            print("❌ Insufficient inputs: \(totalInput) < \(totalOutput)")
            return false
        }

        return true
    }

    /// Apply a transaction to the UTXO set
    public func apply(_ transaction: UTXOTransaction, blockHeight: UInt64) {
        // Remove spent UTXOs (inputs)
        for input in transaction.inputs {
            remove(txHash: input.prevTxHash, outputIndex: input.outputIndex)
        }

        // Add new UTXOs (outputs)
        let txHash = transaction.txid
        for (index, output) in transaction.outputs.enumerated() {
            let utxo = output.toUTXO(txHash: txHash, outputIndex: index, blockHeight: blockHeight)
            add(utxo)
        }
    }

    /// Get total number of UTXOs
    public var count: Int {
        return utxos.count
    }

    /// Clear all UTXOs
    public func clear() {
        utxos.removeAll()
    }
}
