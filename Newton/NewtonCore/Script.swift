import Foundation
import Crypto

/// Bitcoin-style Script opcodes
public enum OpCode: UInt8, Codable {
    // Constants
    case OP_0 = 0x00
    // OP_FALSE is an alias for OP_0
    case OP_PUSHDATA1 = 0x4c
    case OP_PUSHDATA2 = 0x4d
    case OP_PUSHDATA4 = 0x4e
    case OP_1NEGATE = 0x4f
    case OP_1 = 0x51
    // OP_TRUE is an alias for OP_1
    case OP_2 = 0x52
    case OP_3 = 0x53
    case OP_4 = 0x54
    case OP_5 = 0x55
    case OP_6 = 0x56
    case OP_7 = 0x57
    case OP_8 = 0x58
    case OP_9 = 0x59
    case OP_10 = 0x5a
    case OP_11 = 0x5b
    case OP_12 = 0x5c
    case OP_13 = 0x5d
    case OP_14 = 0x5e
    case OP_15 = 0x5f
    case OP_16 = 0x60

    // Flow control
    case OP_IF = 0x63
    case OP_NOTIF = 0x64
    case OP_ELSE = 0x67
    case OP_ENDIF = 0x68
    case OP_VERIFY = 0x69
    case OP_RETURN = 0x6a

    // Stack
    case OP_DUP = 0x76
    case OP_DROP = 0x75
    case OP_2DUP = 0x6e
    case OP_3DUP = 0x6f
    case OP_SWAP = 0x7c
    case OP_PICK = 0x79
    case OP_ROLL = 0x7a

    // Crypto
    case OP_SHA256 = 0xa8
    case OP_HASH160 = 0xa9
    case OP_HASH256 = 0xaa
    case OP_CHECKSIG = 0xac
    case OP_CHECKMULTISIG = 0xae

    // Locktime
    case OP_CHECKLOCKTIMEVERIFY = 0xb1
    case OP_CHECKSEQUENCEVERIFY = 0xb2

    // Comparison
    case OP_EQUAL = 0x87
    case OP_EQUALVERIFY = 0x88

    // Aliases for readability
    public static let OP_FALSE = OpCode.OP_0
    public static let OP_TRUE = OpCode.OP_1
}

/// Script execution stack
public class ScriptStack {
    private var stack: [Data] = []

    public func push(_ data: Data) {
        stack.append(data)
    }

    public func pop() -> Data? {
        return stack.popLast()
    }

    public func peek() -> Data? {
        return stack.last
    }

    public func dup() {
        if let top = peek() {
            push(top)
        }
    }

    public func drop() {
        _ = pop()
    }

    public func swap() {
        guard stack.count >= 2 else { return }
        let a = pop()!
        let b = pop()!
        push(a)
        push(b)
    }

    public var count: Int {
        return stack.count
    }

    public var isEmpty: Bool {
        return stack.isEmpty
    }

    public func clear() {
        stack.removeAll()
    }

    public var all: [Data] {
        return stack
    }
}

/// Bitcoin-style Script
public struct Script: Codable {
    public let bytes: Data

    public init(_ bytes: Data) {
        self.bytes = bytes
    }

    public init(opcodes: [OpCode]) {
        var data = Data()
        for opcode in opcodes {
            data.append(opcode.rawValue)
        }
        self.bytes = data
    }

    /// Create P2PKH (Pay-to-Public-Key-Hash) script
    /// scriptPubKey: OP_DUP OP_HASH160 <pubKeyHash> OP_EQUALVERIFY OP_CHECKSIG
    public static func p2pkh(pubKeyHash: Data) -> Script {
        var bytes = Data()
        bytes.append(OpCode.OP_DUP.rawValue)
        bytes.append(OpCode.OP_HASH160.rawValue)
        bytes.append(UInt8(pubKeyHash.count)) // Push data
        bytes.append(pubKeyHash)
        bytes.append(OpCode.OP_EQUALVERIFY.rawValue)
        bytes.append(OpCode.OP_CHECKSIG.rawValue)
        return Script(bytes)
    }

    /// Create P2SH (Pay-to-Script-Hash) script
    /// scriptPubKey: OP_HASH160 <scriptHash> OP_EQUAL
    public static func p2sh(scriptHash: Data) -> Script {
        var bytes = Data()
        bytes.append(OpCode.OP_HASH160.rawValue)
        bytes.append(UInt8(scriptHash.count))
        bytes.append(scriptHash)
        bytes.append(OpCode.OP_EQUAL.rawValue)
        return Script(bytes)
    }

    /// Create Multi-sig script
    /// scriptPubKey: <m> <pubkey1> ... <pubkeyN> <n> OP_CHECKMULTISIG
    public static func multiSig(m: Int, publicKeys: [Data]) -> Script {
        var bytes = Data()

        // Push m (required signatures)
        bytes.append(OpCode(rawValue: UInt8(0x50 + m))!.rawValue)

        // Push public keys
        for pubKey in publicKeys {
            bytes.append(UInt8(pubKey.count))
            bytes.append(pubKey)
        }

        // Push n (total keys)
        bytes.append(OpCode(rawValue: UInt8(0x50 + publicKeys.count))!.rawValue)

        // OP_CHECKMULTISIG
        bytes.append(OpCode.OP_CHECKMULTISIG.rawValue)

        return Script(bytes)
    }

    /// Create time-locked script
    /// OP_CHECKLOCKTIMEVERIFY ensures transaction can't be mined before locktime
    public static func timeLock(lockTime: UInt64, redeemScript: Script) -> Script {
        var bytes = Data()

        // Push locktime
        withUnsafeBytes(of: lockTime.bigEndian) {
            bytes.append(UInt8($0.count))
            bytes.append(contentsOf: $0)
        }

        bytes.append(OpCode.OP_CHECKLOCKTIMEVERIFY.rawValue)
        bytes.append(OpCode.OP_DROP.rawValue) // Remove locktime from stack
        bytes.append(redeemScript.bytes)

        return Script(bytes)
    }

    /// Execute script
    public func execute(with inputScript: Script? = nil, transaction: UTXOTransaction? = nil, inputIndex: Int = 0) -> Bool {
        let interpreter = ScriptInterpreter()
        return interpreter.execute(self, inputScript: inputScript, transaction: transaction, inputIndex: inputIndex)
    }

    /// Check if script is P2PKH
    public var isP2PKH: Bool {
        return bytes.count == 25 &&
               bytes[0] == OpCode.OP_DUP.rawValue &&
               bytes[1] == OpCode.OP_HASH160.rawValue &&
               bytes[23] == OpCode.OP_EQUALVERIFY.rawValue &&
               bytes[24] == OpCode.OP_CHECKSIG.rawValue
    }

    /// Check if script is P2SH
    public var isP2SH: Bool {
        return bytes.count == 23 &&
               bytes[0] == OpCode.OP_HASH160.rawValue &&
               bytes[22] == OpCode.OP_EQUAL.rawValue
    }

    /// Check if script is multi-sig
    public var isMultiSig: Bool {
        guard bytes.count >= 3 else { return false }
        let lastByte = bytes[bytes.count - 1]
        return lastByte == OpCode.OP_CHECKMULTISIG.rawValue
    }

    /// Check if script has time-lock
    public var hasTimeLock: Bool {
        return bytes.contains(OpCode.OP_CHECKLOCKTIMEVERIFY.rawValue)
    }
}

/// Script interpreter/executor
public class ScriptInterpreter {
    private let stack = ScriptStack()

    public func execute(_ script: Script, inputScript: Script? = nil, transaction: UTXOTransaction? = nil, inputIndex: Int = 0) -> Bool {
        stack.clear()

        // Execute input script first (scriptSig)
        if let inputScript = inputScript {
            if !executeBytes(inputScript.bytes, transaction: transaction, inputIndex: inputIndex) {
                return false
            }
        }

        // Execute output script (scriptPubKey)
        return executeBytes(script.bytes, transaction: transaction, inputIndex: inputIndex)
    }

    private func executeBytes(_ bytes: Data, transaction: UTXOTransaction?, inputIndex: Int) -> Bool {
        var pc = 0 // Program counter

        while pc < bytes.count {
            let opcode = bytes[pc]
            pc += 1

            // Handle data push (0x01-0x4b)
            if opcode >= 0x01 && opcode <= 0x4b {
                let dataSize = Int(opcode)
                guard pc + dataSize <= bytes.count else { return false }
                let data = bytes[pc..<pc+dataSize]
                stack.push(Data(data))
                pc += dataSize
                continue
            }

            // Execute opcode
            guard let op = OpCode(rawValue: opcode) else {
                print("Unknown opcode: \(String(format: "0x%02x", opcode))")
                return false
            }

            if !executeOpcode(op, transaction: transaction, inputIndex: inputIndex) {
                return false
            }
        }

        // Script succeeds if stack top is true (non-zero)
        guard let result = stack.peek() else { return false }
        return !result.allSatisfy { $0 == 0 }
    }

    private func executeOpcode(_ opcode: OpCode, transaction: UTXOTransaction?, inputIndex: Int) -> Bool {
        switch opcode {
        // Constants
        case .OP_0:  // Also serves as OP_FALSE
            stack.push(Data([0]))

        case .OP_1:  // Also serves as OP_TRUE
            stack.push(Data([1]))

        case .OP_2:
            stack.push(Data([2]))

        // Stack operations
        case .OP_DUP:
            stack.dup()

        case .OP_DROP:
            stack.drop()

        case .OP_SWAP:
            stack.swap()

        // Crypto operations
        case .OP_SHA256:
            guard let data = stack.pop() else { return false }
            let hash = Data(SHA256.hash(data: data))
            stack.push(hash)

        case .OP_HASH160:
            // HASH160 = RIPEMD160(SHA256(data))
            guard let data = stack.pop() else { return false }
            let sha256Hash = Data(SHA256.hash(data: data))
            // Simplified: just use SHA256 for now (RIPEMD160 not in CryptoKit)
            let hash160 = Data(SHA256.hash(data: sha256Hash).prefix(20))
            stack.push(hash160)

        case .OP_EQUAL:
            guard let b = stack.pop(), let a = stack.pop() else { return false }
            stack.push(Data([a == b ? 1 : 0]))

        case .OP_EQUALVERIFY:
            guard let b = stack.pop(), let a = stack.pop() else { return false }
            if a != b {
                return false
            }

        case .OP_CHECKSIG:
            guard let pubKey = stack.pop() else { return false }
            guard let signature = stack.pop() else { return false }

            // Verify signature
            // In real implementation, verify against transaction data
            // For now, simplified validation
            let isValid = verifySignature(signature: signature, publicKey: pubKey, transaction: transaction, inputIndex: inputIndex)
            stack.push(Data([isValid ? 1 : 0]))

        case .OP_CHECKMULTISIG:
            // Multi-sig validation
            guard let nData = stack.pop() else { return false }
            let n = Int(nData[0])

            var publicKeys: [Data] = []
            for _ in 0..<n {
                guard let pubKey = stack.pop() else { return false }
                publicKeys.append(pubKey)
            }

            guard let mData = stack.pop() else { return false }
            let m = Int(mData[0])

            var signatures: [Data] = []
            for _ in 0..<m {
                guard let sig = stack.pop() else { return false }
                signatures.append(sig)
            }

            // Remove extra OP_0 (Bitcoin bug compatibility)
            _ = stack.pop()

            // Verify m of n signatures
            let isValid = verifyMultiSig(signatures: signatures, publicKeys: publicKeys, required: m, transaction: transaction, inputIndex: inputIndex)
            stack.push(Data([isValid ? 1 : 0]))

        case .OP_CHECKLOCKTIMEVERIFY:
            guard let lockTimeData = stack.peek() else { return false }
            let lockTime = lockTimeData.withUnsafeBytes { $0.load(as: UInt64.self) }

            // Check if transaction lockTime is >= script lockTime
            guard let tx = transaction else { return false }
            if tx.lockTime < lockTime {
                return false
            }

            // Don't pop - leave locktime on stack

        case .OP_VERIFY:
            guard let value = stack.pop() else { return false }
            if value.allSatisfy({ $0 == 0 }) {
                return false
            }

        case .OP_RETURN:
            // OP_RETURN makes script fail (provably unspendable)
            return false

        default:
            print("Unimplemented opcode: \(opcode)")
            return false
        }

        return true
    }

    // Simplified signature verification
    private func verifySignature(signature: Data, publicKey: Data, transaction: UTXOTransaction?, inputIndex: Int) -> Bool {
        // In real implementation, verify ECDSA signature against transaction hash
        // For now, accept non-empty signatures as valid
        return !signature.isEmpty && !publicKey.isEmpty
    }

    // Simplified multi-sig verification
    private func verifyMultiSig(signatures: [Data], publicKeys: [Data], required: Int, transaction: UTXOTransaction?, inputIndex: Int) -> Bool {
        // Check we have required number of signatures
        guard signatures.count >= required else { return false }

        // In real implementation, verify each signature against public keys
        // For now, simplified validation
        return signatures.count >= required && publicKeys.count >= signatures.count
    }
}

/// Script address encoder
public struct ScriptAddress {
    /// Generate address from P2PKH script
    public static func fromP2PKH(pubKeyHash: Data) -> String {
        // Address format: newt1q + base58(pubKeyHash)
        let hex = pubKeyHash.map { String(format: "%02x", $0) }.joined()
        return "newt1q" + String(hex.prefix(32))
    }

    /// Generate address from P2SH script
    public static func fromP2SH(scriptHash: Data) -> String {
        // Address format: newt3 + base58(scriptHash)
        let hex = scriptHash.map { String(format: "%02x", $0) }.joined()
        return "newt3" + String(hex.prefix(32))
    }

    /// Decode address to script
    public static func toScript(address: String) -> Script? {
        if address.hasPrefix("newt1q") {
            // P2PKH address
            let hashHex = address.dropFirst(6)
            guard let hashData = Data(hex: String(hashHex)) else { return nil }
            return Script.p2pkh(pubKeyHash: hashData)
        } else if address.hasPrefix("newt3") {
            // P2SH address
            let hashHex = address.dropFirst(5)
            guard let hashData = Data(hex: String(hashHex)) else { return nil }
            return Script.p2sh(scriptHash: hashData)
        }
        return nil
    }
}

// Helper extension for hex conversion
extension Data {
    init?(hex: String) {
        let len = hex.count / 2
        var data = Data(capacity: len)
        var index = hex.startIndex
        for _ in 0..<len {
            let nextIndex = hex.index(index, offsetBy: 2)
            if let byte = UInt8(hex[index..<nextIndex], radix: 16) {
                data.append(byte)
            } else {
                return nil
            }
            index = nextIndex
        }
        self = data
    }
}
