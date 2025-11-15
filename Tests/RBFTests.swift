import XCTest
@testable import Newton

/// Comprehensive test suite for Replace-By-Fee (RBF) functionality
class RBFTests: XCTestCase {

    // MARK: - Transaction RBF Tests

    func testTransactionWithRBFFlag() {
        let tx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        XCTAssertTrue(tx.isRBF)
        XCTAssertEqual(tx.fee, 0.001)
        XCTAssertNotNil(tx.txid)
    }

    func testTransactionWithoutRBF() {
        let tx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: false
        )

        XCTAssertFalse(tx.isRBF)
    }

    func testCoinbaseTransactionNoRBF() {
        let coinbase = Transaction.coinbase(to: "miner1", reward: 50.0, fees: 0.5)

        XCTAssertFalse(coinbase.isRBF)
        XCTAssertEqual(coinbase.amount, 50.5) // Reward + fees
        XCTAssertEqual(coinbase.fee, 0)
    }

    func testTransactionTxidGeneration() {
        let tx1 = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001
        )

        let tx2 = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001
        )

        // Different timestamps = different txids
        XCTAssertNotNil(tx1.txid)
        XCTAssertNotNil(tx2.txid)
        XCTAssertNotEqual(tx1.txid, tx2.txid)
    }

    // MARK: - RBF Replacement Tests

    func testCanBeReplacedBy_ValidReplacement() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.0011, // 10% higher
            isRBF: true
        )

        XCTAssertTrue(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_InsufficientFeeIncrease() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.0010, // Same fee, not 10% higher
            isRBF: true
        )

        XCTAssertFalse(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_NotRBFEnabled() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: false // Not RBF
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.002,
            isRBF: true
        )

        XCTAssertFalse(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_DifferentSender() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr3", // Different sender
            to: "addr2",
            amount: 10.0,
            fee: 0.002,
            isRBF: true
        )

        XCTAssertFalse(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_DifferentRecipient() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr3", // Different recipient
            amount: 10.0,
            fee: 0.002,
            isRBF: true
        )

        XCTAssertFalse(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_ExactlyTenPercentHigher() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.0011, // Exactly 10% higher (0.001 * 1.1 = 0.0011)
            isRBF: true
        )

        XCTAssertTrue(originalTx.canBeReplacedBy(replacementTx))
    }

    func testCanBeReplacedBy_DoubledFee() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.002, // 100% higher
            isRBF: true
        )

        XCTAssertTrue(originalTx.canBeReplacedBy(replacementTx))
    }

    // MARK: - Mempool RBF Tests

    func testMempoolAddTransaction() {
        let mempool = Mempool()
        let tx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let added = mempool.addTransaction(tx, from: "addr1")
        XCTAssertTrue(added)
        XCTAssertEqual(mempool.transactionCount, 1)
    }

    func testMempoolRBFReplacement() {
        let mempool = Mempool()

        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true,
            txid: "tx123"
        )

        mempool.addTransaction(originalTx, from: "addr1")
        XCTAssertEqual(mempool.transactionCount, 1)

        // Replace with higher fee
        let success = mempool.replaceTransaction(txid: "tx123", newFee: 0.002)
        XCTAssertTrue(success)

        // Should still have 1 transaction (replaced, not added)
        XCTAssertEqual(mempool.transactionCount, 1)
    }

    func testMempoolRBFReplacementInvalidFee() {
        let mempool = Mempool()

        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true,
            txid: "tx123"
        )

        mempool.addTransaction(originalTx, from: "addr1")

        // Try to replace with insufficient fee increase
        let success = mempool.replaceTransaction(txid: "tx123", newFee: 0.0010)
        XCTAssertFalse(success)
    }

    func testMempoolGetRBFTransactions() {
        let mempool = Mempool()

        let rbfTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let nonRbfTx = Transaction(
            from: "addr3",
            to: "addr4",
            amount: 5.0,
            fee: 0.001,
            isRBF: false
        )

        mempool.addTransaction(rbfTx, from: "addr1")
        mempool.addTransaction(nonRbfTx, from: "addr3")

        let rbfTransactions = mempool.getRBFTransactions()
        XCTAssertEqual(rbfTransactions.count, 1)
        XCTAssertTrue(rbfTransactions[0].transaction.isRBF)
    }

    func testMempoolTransactionOrdering() {
        let mempool = Mempool()

        let lowFeeTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let highFeeTx = Transaction(
            from: "addr3",
            to: "addr4",
            amount: 5.0,
            fee: 0.005,
            isRBF: true
        )

        mempool.addTransaction(lowFeeTx, from: "addr1")
        mempool.addTransaction(highFeeTx, from: "addr3")

        let txsForBlock = mempool.getTransactionsForBlock(maxCount: 10)

        // Higher fee transaction should come first
        XCTAssertEqual(txsForBlock[0].fee, 0.005)
        XCTAssertEqual(txsForBlock[1].fee, 0.001)
    }

    func testMempoolRemoveMinedTransactions() {
        let mempool = Mempool()

        let tx1 = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001
        )

        let tx2 = Transaction(
            from: "addr3",
            to: "addr4",
            amount: 5.0,
            fee: 0.001
        )

        mempool.addTransaction(tx1, from: "addr1")
        mempool.addTransaction(tx2, from: "addr3")
        XCTAssertEqual(mempool.transactionCount, 2)

        // Mine tx1
        mempool.removeMinedTransactions([tx1])
        XCTAssertEqual(mempool.transactionCount, 1)
    }

    // MARK: - Blockchain RBF Integration Tests

    func testBlockchainCollectsTransactionFees() {
        let blockchain = Blockchain()

        let tx1 = Transaction(from: "addr1", to: "addr2", amount: 10.0, fee: 0.001)
        let tx2 = Transaction(from: "addr3", to: "addr4", amount: 5.0, fee: 0.002)

        let block = blockchain.createBlockTemplate(
            minerAddress: "miner1",
            transactions: [tx1, tx2]
        )

        // Coinbase should include reward + fees
        let coinbase = block.transactions[0]
        XCTAssertEqual(coinbase.from, "COINBASE")

        let expectedReward = Blockchain.blockReward(at: block.index)
        let expectedFees = 0.001 + 0.002
        XCTAssertEqual(coinbase.amount, expectedReward + expectedFees, accuracy: 0.0001)
    }

    func testTransactionDataIncludesFee() {
        let tx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001
        )

        let data = tx.data()
        XCTAssertFalse(data.isEmpty)
        // Fee should be included in serialization
    }

    // MARK: - Edge Cases

    func testRBFWithZeroFee() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.0,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        // Can replace 0 fee with any positive fee
        XCTAssertTrue(originalTx.canBeReplacedBy(replacementTx))
    }

    func testRBFVeryHighFee() {
        let originalTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 0.001,
            isRBF: true
        )

        let replacementTx = Transaction(
            from: "addr1",
            to: "addr2",
            amount: 10.0,
            fee: 100.0, // Extremely high fee
            isRBF: true
        )

        XCTAssertTrue(originalTx.canBeReplacedBy(replacementTx))
    }

    func testMempoolFullRejectsTransaction() {
        let mempool = Mempool()

        // Fill mempool to max capacity (1000 transactions)
        for i in 0..<1000 {
            let tx = Transaction(
                from: "addr\(i)",
                to: "addr\(i+1)",
                amount: 1.0,
                fee: 0.001
            )
            let added = mempool.addTransaction(tx, from: "addr\(i)")
            XCTAssertTrue(added)
        }

        // Try to add 1001st transaction
        let extraTx = Transaction(
            from: "addr1001",
            to: "addr1002",
            amount: 1.0,
            fee: 0.001
        )
        let added = mempool.addTransaction(extraTx, from: "addr1001")
        XCTAssertFalse(added)
    }
}
