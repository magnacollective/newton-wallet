import Foundation
import Crypto

/// A transaction in the Newton blockchain
public struct Transaction: Codable {
    public let from: String
    public let to: String
    public let amount: Double
    public let fee: Double
    public let timestamp: TimeInterval
    public let signature: Data?
    public let isRBF: Bool // Replace-By-Fee flag (BIP 125)
    public let txid: String? // Transaction ID for RBF replacement

    public init(
        from: String,
        to: String,
        amount: Double,
        fee: Double = 0.001,
        timestamp: TimeInterval = Date().timeIntervalSince1970,
        signature: Data? = nil,
        isRBF: Bool = true,
        txid: String? = nil
    ) {
        self.from = from
        self.to = to
        self.amount = amount
        self.fee = fee
        self.timestamp = timestamp
        self.signature = signature
        self.isRBF = isRBF
        self.txid = txid ?? Self.generateTxid(from: from, to: to, amount: amount, timestamp: timestamp)
    }

    /// Coinbase transaction (mining reward + fees)
    public static func coinbase(to address: String, reward: Double, fees: Double = 0) -> Transaction {
        return Transaction(
            from: "COINBASE",
            to: address,
            amount: reward + fees,
            fee: 0,
            timestamp: Date().timeIntervalSince1970,
            isRBF: false
        )
    }

    /// Generate transaction ID
    private static func generateTxid(from: String, to: String, amount: Double, timestamp: TimeInterval) -> String {
        let data = "\(from)\(to)\(amount)\(timestamp)".data(using: .utf8) ?? Data()
        let hash = Data(SHA256.hash(data: data))
        return hash.map { String(format: "%02x", $0) }.joined().prefix(16).lowercased()
    }

    /// Check if this transaction can be replaced by another (RBF rules)
    public func canBeReplacedBy(_ newTx: Transaction) -> Bool {
        guard self.isRBF else { return false }
        guard newTx.from == self.from else { return false }
        guard newTx.to == self.to else { return false }

        // New fee must be at least 10% higher (BIP 125)
        return newTx.fee >= self.fee * 1.1
    }

    /// Serialize transaction to data
    public func data() -> Data {
        var data = Data()
        data.append(from.data(using: .utf8) ?? Data())
        data.append(to.data(using: .utf8) ?? Data())
        withUnsafeBytes(of: amount.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: fee.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: timestamp.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        return data
    }

    /// Transaction hash
    public var hash: Data {
        return Data(SHA256.hash(data: data()))
    }
}
