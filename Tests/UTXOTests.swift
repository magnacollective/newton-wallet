import XCTest
@testable import Newton

/// Comprehensive test suite for UTXO system
class UTXOTests: XCTestCase {

    // MARK: - UTXO Tests

    func testUTXOCreation() {
        let utxo = UTXO(
            txHash: "abc123",
            outputIndex: 0,
            address: "newt1q123",
            amount: 10.0,
            blockHeight: 100
        )

        XCTAssertEqual(utxo.txHash, "abc123")
        XCTAssertEqual(utxo.outputIndex, 0)
        XCTAssertEqual(utxo.address, "newt1q123")
        XCTAssertEqual(utxo.amount, 10.0)
        XCTAssertEqual(utxo.blockHeight, 100)
        XCTAssertEqual(utxo.id, "abc123:0")
    }

    func testUTXOMaturity() {
        // Regular UTXO is immediately mature
        let regularUTXO = UTXO(
            txHash: "regular",
            outputIndex: 0,
            address: "newt1q123",
            amount: 10.0,
            blockHeight: 100
        )
        XCTAssertTrue(regularUTXO.isMature(currentHeight: 100))
        XCTAssertTrue(regularUTXO.isMature(currentHeight: 101))

        // Coinbase UTXO needs 100 confirmations
        let coinbaseUTXO = UTXO(
            txHash: "COINBASE",
            outputIndex: 0,
            address: "newt1q123",
            amount: 50.0,
            blockHeight: 100
        )
        XCTAssertFalse(coinbaseUTXO.isMature(currentHeight: 100))
        XCTAssertFalse(coinbaseUTXO.isMature(currentHeight: 150))
        XCTAssertFalse(coinbaseUTXO.isMature(currentHeight: 199))
        XCTAssertTrue(coinbaseUTXO.isMature(currentHeight: 200))
        XCTAssertTrue(coinbaseUTXO.isMature(currentHeight: 300))
    }

    // MARK: - TxInput Tests

    func testTxInputCreation() {
        let input = TxInput(
            prevTxHash: "abc123",
            outputIndex: 0,
            signature: Data([1, 2, 3]),
            publicKey: Data([4, 5, 6])
        )

        XCTAssertEqual(input.prevTxHash, "abc123")
        XCTAssertEqual(input.outputIndex, 0)
        XCTAssertEqual(input.utxoId, "abc123:0")
        XCTAssertNotNil(input.signature)
        XCTAssertNotNil(input.publicKey)
    }

    // MARK: - TxOutput Tests

    func testTxOutputCreation() {
        let output = TxOutput(address: "newt1q456", amount: 5.0)

        XCTAssertEqual(output.address, "newt1q456")
        XCTAssertEqual(output.amount, 5.0)
    }

    func testTxOutputToUTXO() {
        let output = TxOutput(address: "newt1q456", amount: 5.0)
        let utxo = output.toUTXO(txHash: "xyz789", outputIndex: 1, blockHeight: 200)

        XCTAssertEqual(utxo.txHash, "xyz789")
        XCTAssertEqual(utxo.outputIndex, 1)
        XCTAssertEqual(utxo.address, "newt1q456")
        XCTAssertEqual(utxo.amount, 5.0)
        XCTAssertEqual(utxo.blockHeight, 200)
    }

    // MARK: - UTXOTransaction Tests

    func testUTXOTransactionCreation() {
        let input = TxInput(prevTxHash: "abc123", outputIndex: 0)
        let output1 = TxOutput(address: "newt1q456", amount: 9.0)
        let output2 = TxOutput(address: "newt1q789", amount: 0.999)

        let tx = UTXOTransaction(
            inputs: [input],
            outputs: [output1, output2],
            isRBF: true,
            lockTime: 0
        )

        XCTAssertEqual(tx.inputs.count, 1)
        XCTAssertEqual(tx.outputs.count, 2)
        XCTAssertTrue(tx.isRBF)
        XCTAssertEqual(tx.lockTime, 0)
        XCTAssertFalse(tx.txid.isEmpty)
    }

    func testCoinbaseTransaction() {
        let coinbase = UTXOTransaction.coinbase(
            to: "miner1",
            reward: 50.0,
            blockHeight: 1
        )

        XCTAssertEqual(coinbase.inputs.count, 0)
        XCTAssertEqual(coinbase.outputs.count, 1)
        XCTAssertEqual(coinbase.outputs[0].address, "miner1")
        XCTAssertEqual(coinbase.outputs[0].amount, 50.0)
        XCTAssertFalse(coinbase.isRBF)
    }

    func testTransactionSerialization() {
        let input = TxInput(prevTxHash: "abc123", outputIndex: 0)
        let output = TxOutput(address: "newt1q456", amount: 10.0)
        let tx = UTXOTransaction(inputs: [input], outputs: [output])

        let data = tx.data()
        XCTAssertFalse(data.isEmpty)
        XCTAssertGreaterThan(data.count, 0)
    }

    // MARK: - UTXOSet Tests

    func testUTXOSetAddAndGet() {
        let utxoSet = UTXOSet()
        let utxo = UTXO(
            txHash: "abc123",
            outputIndex: 0,
            address: "newt1q123",
            amount: 10.0,
            blockHeight: 100
        )

        utxoSet.add(utxo)
        XCTAssertEqual(utxoSet.count, 1)

        let retrieved = utxoSet.get(txHash: "abc123", outputIndex: 0)
        XCTAssertNotNil(retrieved)
        XCTAssertEqual(retrieved?.amount, 10.0)
    }

    func testUTXOSetRemove() {
        let utxoSet = UTXOSet()
        let utxo = UTXO(
            txHash: "abc123",
            outputIndex: 0,
            address: "newt1q123",
            amount: 10.0,
            blockHeight: 100
        )

        utxoSet.add(utxo)
        XCTAssertEqual(utxoSet.count, 1)

        utxoSet.remove(txHash: "abc123", outputIndex: 0)
        XCTAssertEqual(utxoSet.count, 0)

        let retrieved = utxoSet.get(txHash: "abc123", outputIndex: 0)
        XCTAssertNil(retrieved)
    }

    func testUTXOSetGetUTXOsForAddress() {
        let utxoSet = UTXOSet()

        let utxo1 = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        let utxo2 = UTXO(txHash: "tx2", outputIndex: 0, address: "addr1", amount: 5.0, blockHeight: 101)
        let utxo3 = UTXO(txHash: "tx3", outputIndex: 0, address: "addr2", amount: 20.0, blockHeight: 102)

        utxoSet.add(utxo1)
        utxoSet.add(utxo2)
        utxoSet.add(utxo3)

        let addr1UTXOs = utxoSet.getUTXOs(for: "addr1")
        XCTAssertEqual(addr1UTXOs.count, 2)
        XCTAssertTrue(addr1UTXOs.contains(where: { $0.amount == 10.0 }))
        XCTAssertTrue(addr1UTXOs.contains(where: { $0.amount == 5.0 }))

        let addr2UTXOs = utxoSet.getUTXOs(for: "addr2")
        XCTAssertEqual(addr2UTXOs.count, 1)
        XCTAssertEqual(addr2UTXOs[0].amount, 20.0)
    }

    func testUTXOSetBalance() {
        let utxoSet = UTXOSet()

        let utxo1 = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        let utxo2 = UTXO(txHash: "tx2", outputIndex: 0, address: "addr1", amount: 5.5, blockHeight: 101)
        let utxo3 = UTXO(txHash: "tx3", outputIndex: 0, address: "addr1", amount: 2.5, blockHeight: 102)

        utxoSet.add(utxo1)
        utxoSet.add(utxo2)
        utxoSet.add(utxo3)

        let balance = utxoSet.balance(for: "addr1", currentHeight: 200)
        XCTAssertEqual(balance, 18.0, accuracy: 0.001)
    }

    func testUTXOSetBalanceWithImmatureCoinbase() {
        let utxoSet = UTXOSet()

        // Regular UTXO
        let regularUTXO = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)

        // Immature coinbase
        let coinbaseUTXO = UTXO(txHash: "COINBASE", outputIndex: 0, address: "addr1", amount: 50.0, blockHeight: 150)

        utxoSet.add(regularUTXO)
        utxoSet.add(coinbaseUTXO)

        // At height 200, coinbase is not mature (needs height 250)
        let balance = utxoSet.balance(for: "addr1", currentHeight: 200)
        XCTAssertEqual(balance, 10.0, accuracy: 0.001)

        // At height 250, coinbase is mature
        let matureBalance = utxoSet.balance(for: "addr1", currentHeight: 250)
        XCTAssertEqual(matureBalance, 60.0, accuracy: 0.001)
    }

    func testCoinSelection() {
        let utxoSet = UTXOSet()

        let utxo1 = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        let utxo2 = UTXO(txHash: "tx2", outputIndex: 0, address: "addr1", amount: 5.0, blockHeight: 101)
        let utxo3 = UTXO(txHash: "tx3", outputIndex: 0, address: "addr1", amount: 2.0, blockHeight: 102)

        utxoSet.add(utxo1)
        utxoSet.add(utxo2)
        utxoSet.add(utxo3)

        // Select UTXOs for 7.0 NEWT
        let selected = utxoSet.selectUTXOs(for: "addr1", amount: 7.0, currentHeight: 200)
        XCTAssertNotNil(selected)
        XCTAssertGreaterThanOrEqual(selected!.reduce(0.0) { $0 + $1.amount }, 7.0)

        // Largest-first strategy should select 10.0 UTXO first
        XCTAssertEqual(selected![0].amount, 10.0)
    }

    func testCoinSelectionInsufficientFunds() {
        let utxoSet = UTXOSet()

        let utxo1 = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 5.0, blockHeight: 100)
        utxoSet.add(utxo1)

        // Try to select 10.0 NEWT (insufficient)
        let selected = utxoSet.selectUTXOs(for: "addr1", amount: 10.0, currentHeight: 200)
        XCTAssertNil(selected)
    }

    func testTransactionValidation() {
        let utxoSet = UTXOSet()

        // Add UTXO to spend
        let utxo = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        utxoSet.add(utxo)

        // Create transaction spending the UTXO
        let input = TxInput(prevTxHash: "tx1", outputIndex: 0)
        let output1 = TxOutput(address: "addr2", amount: 9.0)
        let output2 = TxOutput(address: "addr1", amount: 0.999) // Change

        let tx = UTXOTransaction(inputs: [input], outputs: [output1, output2])

        // Should be valid
        XCTAssertTrue(utxoSet.validate(tx))
    }

    func testTransactionValidationInvalidInput() {
        let utxoSet = UTXOSet()

        // Try to spend non-existent UTXO
        let input = TxInput(prevTxHash: "nonexistent", outputIndex: 0)
        let output = TxOutput(address: "addr2", amount: 10.0)
        let tx = UTXOTransaction(inputs: [input], outputs: [output])

        // Should be invalid
        XCTAssertFalse(utxoSet.validate(tx))
    }

    func testApplyTransaction() {
        let utxoSet = UTXOSet()

        // Add initial UTXO
        let utxo = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        utxoSet.add(utxo)
        XCTAssertEqual(utxoSet.count, 1)

        // Create transaction spending the UTXO
        let input = TxInput(prevTxHash: "tx1", outputIndex: 0)
        let output1 = TxOutput(address: "addr2", amount: 9.0)
        let output2 = TxOutput(address: "addr1", amount: 0.999)

        let tx = UTXOTransaction(inputs: [input], outputs: [output1, output2])

        // Apply transaction
        utxoSet.apply(tx, blockHeight: 101)

        // Old UTXO should be removed, new ones added
        XCTAssertEqual(utxoSet.count, 2)
        XCTAssertNil(utxoSet.get(txHash: "tx1", outputIndex: 0))

        // New UTXOs should exist
        let balance = utxoSet.balance(for: "addr2", currentHeight: 200)
        XCTAssertEqual(balance, 9.0, accuracy: 0.001)
    }

    func testUTXOSetClear() {
        let utxoSet = UTXOSet()

        let utxo1 = UTXO(txHash: "tx1", outputIndex: 0, address: "addr1", amount: 10.0, blockHeight: 100)
        let utxo2 = UTXO(txHash: "tx2", outputIndex: 0, address: "addr2", amount: 5.0, blockHeight: 101)

        utxoSet.add(utxo1)
        utxoSet.add(utxo2)
        XCTAssertEqual(utxoSet.count, 2)

        utxoSet.clear()
        XCTAssertEqual(utxoSet.count, 0)
    }
}
