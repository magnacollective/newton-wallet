import Foundation

/// Bech32 address encoding (BIP 173) for SegWit addresses
/// Format: <hrp>1<data>
/// Example: newt1qw508d6qejxtdg4y5r3zarvary0c5xw7k23jah9

public enum Bech32Error: Error {
    case invalidCharacter
    case invalidChecksum
    case invalidLength
    case invalidHRP
    case invalidWitnessVersion
    case invalidWitnessProgramLength
}

public struct Bech32 {
    /// Character set used in Bech32
    private static let charset = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"

    /// Human-readable part (HRP) for Newton
    public static let hrpMainnet = "newt"
    public static let hrpTestnet = "tnewt"  // Testnet prefix

    /// Encode data to Bech32 string
    public static func encode(hrp: String, data: [UInt8]) throws -> String {
        // Expand HRP
        let hrpExpanded = expandHRP(hrp)

        // Calculate checksum
        let values = data + createChecksum(hrpExpanded: hrpExpanded, data: data)

        // Convert to characters
        var result = hrp + "1"
        for value in values {
            guard value < 32 else { throw Bech32Error.invalidCharacter }
            let char = charset[charset.index(charset.startIndex, offsetBy: Int(value))]
            result.append(char)
        }

        return result
    }

    /// Decode Bech32 string
    public static func decode(_ string: String) throws -> (hrp: String, data: [UInt8]) {
        // Check valid characters
        guard string.lowercased() == string || string.uppercased() == string else {
            throw Bech32Error.invalidCharacter
        }

        let lowercased = string.lowercased()

        // Find separator
        guard let separatorIndex = lowercased.lastIndex(of: "1") else {
            throw Bech32Error.invalidHRP
        }

        // Extract HRP and data
        let hrp = String(lowercased[..<separatorIndex])
        let dataChars = String(lowercased[lowercased.index(after: separatorIndex)...])

        // Decode data
        var data: [UInt8] = []
        for char in dataChars {
            guard let index = charset.firstIndex(of: char) else {
                throw Bech32Error.invalidCharacter
            }
            data.append(UInt8(charset.distance(from: charset.startIndex, to: index)))
        }

        // Verify checksum
        let hrpExpanded = expandHRP(hrp)
        guard verifyChecksum(hrpExpanded: hrpExpanded, data: data) else {
            throw Bech32Error.invalidChecksum
        }

        // Remove checksum (last 6 characters)
        let dataWithoutChecksum = Array(data.dropLast(6))

        return (hrp, dataWithoutChecksum)
    }

    /// Expand HRP for checksum calculation
    private static func expandHRP(_ hrp: String) -> [UInt8] {
        var expanded: [UInt8] = []

        // High bits
        for char in hrp {
            expanded.append(UInt8(char.asciiValue! >> 5))
        }

        // Separator
        expanded.append(0)

        // Low bits
        for char in hrp {
            expanded.append(UInt8(char.asciiValue! & 31))
        }

        return expanded
    }

    /// Create checksum
    private static func createChecksum(hrpExpanded: [UInt8], data: [UInt8]) -> [UInt8] {
        let values = hrpExpanded + data + [0, 0, 0, 0, 0, 0]
        let polymod = polymodBech32(values) ^ 1

        var checksum: [UInt8] = []
        for i in 0..<6 {
            checksum.append(UInt8((polymod >> (5 * (5 - i))) & 31))
        }

        return checksum
    }

    /// Verify checksum
    private static func verifyChecksum(hrpExpanded: [UInt8], data: [UInt8]) -> Bool {
        let values = hrpExpanded + data
        return polymodBech32(values) == 1
    }

    /// Polymod function for Bech32
    private static func polymodBech32(_ values: [UInt8]) -> UInt32 {
        let generators: [UInt32] = [0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3]
        var chk: UInt32 = 1

        for value in values {
            let top = chk >> 25
            chk = (chk & 0x1ffffff) << 5 ^ UInt32(value)

            for i in 0..<5 {
                if ((top >> i) & 1) != 0 {
                    chk ^= generators[i]
                }
            }
        }

        return chk
    }

    /// Convert 8-bit data to 5-bit data
    public static func convert8bitTo5bit(_ data: [UInt8]) throws -> [UInt8] {
        var result: [UInt8] = []
        var accumulator = 0
        var bits = 0

        for byte in data {
            accumulator = (accumulator << 8) | Int(byte)
            bits += 8

            while bits >= 5 {
                bits -= 5
                result.append(UInt8((accumulator >> bits) & 31))
            }
        }

        if bits > 0 {
            result.append(UInt8((accumulator << (5 - bits)) & 31))
        }

        return result
    }

    /// Convert 5-bit data to 8-bit data
    public static func convert5bitTo8bit(_ data: [UInt8]) throws -> [UInt8] {
        var result: [UInt8] = []
        var accumulator = 0
        var bits = 0

        for value in data {
            accumulator = (accumulator << 5) | Int(value)
            bits += 5

            while bits >= 8 {
                bits -= 8
                result.append(UInt8((accumulator >> bits) & 255))
            }
        }

        // Check for non-zero padding
        if bits >= 5 || ((accumulator << (8 - bits)) & 255) != 0 {
            throw Bech32Error.invalidLength
        }

        return result
    }
}

/// SegWit address encoder using Bech32
public struct SegWitAddress {
    /// Encode P2WPKH address (witness version 0, 20-byte hash)
    public static func encodeP2WPKH(pubKeyHash: Data, isTestnet: Bool = false) throws -> String {
        let hrp = isTestnet ? Bech32.hrpTestnet : Bech32.hrpMainnet

        // Witness version 0
        var data: [UInt8] = [0]

        // Convert pubKeyHash to 5-bit
        let pubKeyHash8bit = [UInt8](pubKeyHash)
        let pubKeyHash5bit = try Bech32.convert8bitTo5bit(pubKeyHash8bit)
        data.append(contentsOf: pubKeyHash5bit)

        return try Bech32.encode(hrp: hrp, data: data)
    }

    /// Encode P2WSH address (witness version 0, 32-byte hash)
    public static func encodeP2WSH(scriptHash: Data, isTestnet: Bool = false) throws -> String {
        let hrp = isTestnet ? Bech32.hrpTestnet : Bech32.hrpMainnet

        // Witness version 0
        var data: [UInt8] = [0]

        // Convert scriptHash to 5-bit
        let scriptHash8bit = [UInt8](scriptHash)
        let scriptHash5bit = try Bech32.convert8bitTo5bit(scriptHash8bit)
        data.append(contentsOf: scriptHash5bit)

        return try Bech32.encode(hrp: hrp, data: data)
    }

    /// Decode SegWit address
    public static func decode(_ address: String) throws -> (witnessVersion: UInt8, witnessProgram: Data) {
        let (hrp, data) = try Bech32.decode(address)

        // Verify HRP
        guard hrp == Bech32.hrpMainnet || hrp == Bech32.hrpTestnet else {
            throw Bech32Error.invalidHRP
        }

        // Extract witness version
        guard !data.isEmpty else {
            throw Bech32Error.invalidLength
        }

        let witnessVersion = data[0]
        guard witnessVersion <= 16 else {
            throw Bech32Error.invalidWitnessVersion
        }

        // Convert witness program from 5-bit to 8-bit
        let witnessProgram5bit = Array(data.dropFirst())
        let witnessProgram8bit = try Bech32.convert5bitTo8bit(witnessProgram5bit)

        // Validate witness program length
        if witnessVersion == 0 {
            // Version 0: must be 20 bytes (P2WPKH) or 32 bytes (P2WSH)
            guard witnessProgram8bit.count == 20 || witnessProgram8bit.count == 32 else {
                throw Bech32Error.invalidWitnessProgramLength
            }
        } else {
            // Future versions: 2-40 bytes
            guard witnessProgram8bit.count >= 2 && witnessProgram8bit.count <= 40 else {
                throw Bech32Error.invalidWitnessProgramLength
            }
        }

        return (witnessVersion, Data(witnessProgram8bit))
    }

    /// Check if address is P2WPKH
    public static func isP2WPKH(_ address: String) -> Bool {
        guard let (version, program) = try? decode(address) else { return false }
        return version == 0 && program.count == 20
    }

    /// Check if address is P2WSH
    public static func isP2WSH(_ address: String) -> Bool {
        guard let (version, program) = try? decode(address) else { return false }
        return version == 0 && program.count == 32
    }

    /// Generate address from script
    public static func fromScript(_ script: Script, isTestnet: Bool = false) throws -> String {
        if script.isP2WPKH {
            // Extract pubKeyHash from P2WPKH script
            let pubKeyHash = script.bytes.dropFirst(2) // Skip OP_0 and length byte
            return try encodeP2WPKH(pubKeyHash: Data(pubKeyHash), isTestnet: isTestnet)
        } else if script.isP2WSH {
            // Extract scriptHash from P2WSH script
            let scriptHash = script.bytes.dropFirst(2) // Skip OP_0 and length byte
            return try encodeP2WSH(scriptHash: Data(scriptHash), isTestnet: isTestnet)
        } else {
            throw Bech32Error.invalidWitnessProgramLength
        }
    }
}

/// Example usage:
///
/// // Create P2WPKH address
/// let pubKeyHash = Data(count: 20) // 20-byte hash
/// let address = try SegWitAddress.encodeP2WPKH(pubKeyHash: pubKeyHash)
/// // Result: "newt1q..." (42 characters)
///
/// // Create P2WSH address
/// let scriptHash = Data(count: 32) // 32-byte hash
/// let address = try SegWitAddress.encodeP2WSH(scriptHash: scriptHash)
/// // Result: "newt1q..." (62 characters)
///
/// // Decode address
/// let (version, program) = try SegWitAddress.decode("newt1q...")
/// // version = 0, program = 20 or 32 bytes
