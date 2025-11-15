import Foundation
import Crypto
import CoreML

/// NewtonHash - Hybrid ANE + Memory-Hard Mining Algorithm
///
/// Algorithm combines three components to achieve ASIC resistance:
/// 1. Memory-hard scratchpad (256MB) - leverages M-chip unified memory
/// 2. Neural Engine computation - uses Core ML for matrix operations
/// 3. Final cryptographic mixing - SHA-256 verification
///
/// This makes specialized hardware uneconomical while giving M-chips natural advantage.
public struct NewtonHash {

    // Constants
    // NOTE: For prototype/testing, using smaller scratchpad (8MB instead of 256MB)
    // Production would use 256MB: 256 * 1024 * 1024 / 32
    public static let scratchpadSize = 8 * 1024 * 1024 / 32 // 8MB in 32-byte chunks
    public static let samplingRounds = 64 // Number of memory accesses
    public static let mlIterations = 8 // Neural engine passes

    /// Compute NewtonHash for a given block header and nonce
    ///
    /// - Parameters:
    ///   - headerData: Block header bytes
    ///   - nonce: Mining nonce to try
    /// - Returns: 32-byte hash output
    public static func hash(headerData: Data, nonce: UInt64) -> Data {
        // Step 1: Initialize scratchpad with memory-hard function
        var scratchpad = initializeScratchpad(seed: headerData, nonce: nonce)

        // Step 2: Perform random memory accesses (memory-hard component)
        var state = Data(SHA256.hash(data: headerData + withUnsafeBytes(of: nonce.bigEndian) { Data($0) }))

        for _ in 0..<samplingRounds {
            // Get pseudo-random index from current state
            let index = indexFromState(state) % scratchpadSize

            // Read from scratchpad
            let scratchpadValue = scratchpad[index]

            // Mix state with scratchpad value
            state = mixData(state, scratchpadValue)

            // Write back to different location
            let writeIndex = indexFromState(state) % scratchpadSize
            scratchpad[writeIndex] = state
        }

        // Step 3: Neural Engine computation (ANE component)
        // NOTE: In production, this would use an actual Core ML model
        // For prototype, we simulate with matrix operations
        let aneOutput = simulateNeuralEngineComputation(state: state, scratchpad: scratchpad)

        // Step 4: Final cryptographic mix
        var finalInput = Data()
        finalInput.append(state)
        finalInput.append(aneOutput)
        finalInput.append(headerData)

        return Data(SHA256.hash(data: finalInput))
    }

    /// Verify a hash meets the difficulty target
    public static func meetsTarget(_ hash: Data, difficulty: UInt32) -> Bool {
        // Count leading zero bits
        var zeroBits = 0

        for byte in hash {
            if byte == 0 {
                zeroBits += 8
            } else {
                // Count leading zeros in this byte
                var b = byte
                while (b & 0x80) == 0 && zeroBits < 256 {
                    zeroBits += 1
                    b = b &<< 1  // Use overflow operator
                }
                break
            }
        }

        // Difficulty is approximate number of hashes needed
        // Simple mapping: difficulty 1M = ~20 leading zero bits
        let requiredBits = Int(log2(Double(difficulty)))

        return zeroBits >= requiredBits
    }

    // MARK: - Internal Functions

    /// Initialize memory scratchpad with sequential hashing
    private static func initializeScratchpad(seed: Data, nonce: UInt64) -> [Data] {
        var scratchpad = [Data]()
        scratchpad.reserveCapacity(scratchpadSize)

        var state = seed
        state.append(withUnsafeBytes(of: nonce.bigEndian) { Data($0) })

        for _ in 0..<scratchpadSize {
            state = Data(SHA256.hash(data: state))
            scratchpad.append(state)
        }

        return scratchpad
    }

    /// Get index from state data
    private static func indexFromState(_ state: Data) -> Int {
        // Use first 4 bytes as index (safe to convert to Int)
        let bytes = state.prefix(4)
        var value: UInt32 = 0
        for byte in bytes {
            value = (value << 8) | UInt32(byte)
        }
        return Int(value)
    }

    /// Mix two data chunks together
    private static func mixData(_ a: Data, _ b: Data) -> Data {
        var result = Data(capacity: 32)

        for i in 0..<32 {
            let aByte = i < a.count ? a[i] : 0
            let bByte = i < b.count ? b[i] : 0
            result.append(aByte ^ bByte)
        }

        return Data(SHA256.hash(data: result))
    }

    /// Neural Engine computation using Core ML
    ///
    /// Uses the balanced Core ML model (3 layers) for matrix operations
    /// on the Apple Neural Engine hardware.
    private static func simulateNeuralEngineComputation(state: Data, scratchpad: [Data]) -> Data {
        // Load model lazily
        guard let model = getCoreMLModel() else {
            // Fallback if model fails to load (shouldn't happen in production)
            return fallbackComputation(state: state, scratchpad: scratchpad)
        }

        var result = state

        for iteration in 0..<mlIterations {
            // Sample from scratchpad
            let index = (indexFromState(result) + iteration * 1337) % scratchpadSize
            let sample = scratchpad[index]

            // Mix state with sample
            result = mixData(result, sample)

            // Convert to MLMultiArray for Core ML input
            guard let inputArray = try? dataToMLMultiArray(result) else {
                continue
            }

            // Run through Neural Engine
            let inputFeatures: [String: Any] = ["input": inputArray]
            if let outputFeatures = try? model.prediction(from: MLDictionaryFeatureProvider(dictionary: inputFeatures)),
               let outputArray = outputFeatures.featureValue(for: "output")?.multiArrayValue,
               let outputData = mlMultiArrayToData(outputArray) {
                result = outputData
            }
        }

        return result
    }

    // MARK: - Core ML Model

    /// Cached Core ML model instance
    private static var cachedModel: MLModel?

    /// Get or load the Core ML model
    private static func getCoreMLModel() -> MLModel? {
        if let cached = cachedModel {
            return cached
        }

        do {
            // In Xcode project, use Bundle.main instead of Bundle.module
            guard let uncompiledURL = Bundle.main.url(forResource: "NewtonMiningModel_balanced", withExtension: "mlmodelc") else {
                // Try looking for .mlmodel if .mlmodelc not found
                guard let modelURL = Bundle.main.url(forResource: "NewtonMiningModel_balanced", withExtension: "mlmodel") else {
                    print("⚠️ Core ML model not found in bundle")
                    return nil
                }

                // Compile the model
                let compiledURL = try MLModel.compileModel(at: modelURL)

                let config = MLModelConfiguration()
                config.computeUnits = .cpuAndNeuralEngine

                let model = try MLModel(contentsOf: compiledURL, configuration: config)
                cachedModel = model
                print("✅ Core ML model loaded successfully (Neural Engine enabled)")
                return model
            }

            // Model already compiled
            let config = MLModelConfiguration()
            config.computeUnits = .cpuAndNeuralEngine // Use ANE!

            let model = try MLModel(contentsOf: uncompiledURL, configuration: config)
            cachedModel = model

            print("✅ Core ML model loaded successfully (Neural Engine enabled)")
            return model
        } catch {
            print("⚠️ Failed to load Core ML model: \(error)")
            return nil
        }
    }

    /// Fallback computation if Core ML fails
    private static func fallbackComputation(state: Data, scratchpad: [Data]) -> Data {
        var result = state

        for iteration in 0..<mlIterations {
            let index = (indexFromState(result) + iteration * 1337) % scratchpadSize
            let sample = scratchpad[index]
            result = mixData(result, sample)
            result = Data(SHA256.hash(data: result))
        }

        return result
    }

    /// Convert Data (32 bytes) to MLMultiArray
    private static func dataToMLMultiArray(_ data: Data) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: [32], dataType: .float32)

        for i in 0..<min(32, data.count) {
            array[i] = NSNumber(value: Float(data[i]) / 255.0)
        }

        return array
    }

    /// Convert MLMultiArray to Data (32 bytes)
    private static func mlMultiArrayToData(_ array: MLMultiArray) -> Data? {
        var data = Data(capacity: 32)

        for i in 0..<32 {
            let value = array[i].floatValue
            let byte = UInt8(max(0, min(255, value * 255.0)))
            data.append(byte)
        }

        return data
    }
}
