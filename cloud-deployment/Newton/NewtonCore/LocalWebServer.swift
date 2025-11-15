import Foundation
import Network

/// Local web server to serve blockchain data from your node
/// Runs on your Mac, serves dashboard at http://localhost:8080
/// Friends can visit http://your-ip:8080 to see live stats
/// FULLY DECENTRALIZED - reads from YOUR node, no central server!
public class LocalWebServer {

    private var listener: NWListener?
    private let port: UInt16
    private var blockchain: Blockchain
    private var isRunning = false

    public init(port: UInt16 = 8080, blockchain: Blockchain) {
        self.port = port
        self.blockchain = blockchain
    }

    // MARK: - Start/Stop

    public func start() throws {
        guard !isRunning else {
            print("⚠️  Web server already running")
            return
        }

        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true

        listener = try NWListener(using: parameters, on: NWEndpoint.Port(integerLiteral: port))

        listener?.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("🌐 Local web server started on port \(self?.port ?? 0)")
                print("   Dashboard: http://localhost:\(self?.port ?? 0)")
                print("   Share with friends: http://YOUR_IP:\(self?.port ?? 0)")
                self?.isRunning = true

            case .failed(let error):
                print("❌ Web server failed: \(error)")
                self?.isRunning = false

            case .cancelled:
                print("⏸️  Web server stopped")
                self?.isRunning = false

            default:
                break
            }
        }

        listener?.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection)
        }

        listener?.start(queue: .main)
    }

    public func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
    }

    // MARK: - Connection Handling

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .main)

        // Read HTTP request
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let data = data, let request = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }

            // Parse request path
            let path = self?.extractPath(from: request) ?? "/"

            // Generate response
            let response = self?.handleRequest(path: path) ?? self?.response404() ?? ""

            // Send HTTP response
            let responseData = response.data(using: .utf8)!
            connection.send(content: responseData, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }

    private func extractPath(from request: String) -> String {
        // Parse "GET /api/status HTTP/1.1"
        let lines = request.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else { return "/" }

        let parts = firstLine.components(separatedBy: " ")
        guard parts.count >= 2 else { return "/" }

        return parts[1]
    }

    // MARK: - Request Routing

    private func handleRequest(path: String) -> String {
        switch path {
        case "/":
            return serveDashboard()

        case "/api/status":
            return serveAPIStatus()

        case "/api/blocks/recent":
            return serveRecentBlocks()

        case "/api/stats":
            return serveStats()

        default:
            if path.starts(with: "/api/blocks/") {
                let heightStr = path.replacingOccurrences(of: "/api/blocks/", with: "")
                if let height = UInt64(heightStr) {
                    return serveBlock(height: height)
                }
            }
            return response404()
        }
    }

    // MARK: - Serve Dashboard HTML

    private func serveDashboard() -> String {
        let html = """
        <!DOCTYPE html>
        <html>
        <head>
            <title>Newton Network - Local Node</title>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <style>
                * { margin: 0; padding: 0; box-sizing: border-box; }
                body {
                    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
                    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    color: #333;
                    padding: 20px;
                    min-height: 100vh;
                }
                .container { max-width: 1200px; margin: 0 auto; }
                header { text-align: center; color: white; margin-bottom: 40px; }
                h1 { font-size: 3em; margin-bottom: 10px; text-shadow: 2px 2px 4px rgba(0,0,0,0.3); }
                .badge { display: inline-block; background: rgba(74, 222, 128, 0.3); padding: 8px 16px; border-radius: 20px; font-size: 0.9em; margin-top: 10px; }
                .stats-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 20px; margin-bottom: 30px; }
                .stat-card { background: white; border-radius: 15px; padding: 25px; box-shadow: 0 10px 30px rgba(0,0,0,0.2); }
                .stat-label { font-size: 0.9em; color: #666; margin-bottom: 8px; text-transform: uppercase; letter-spacing: 1px; font-weight: 600; }
                .stat-value { font-size: 2em; font-weight: bold; background: linear-gradient(135deg, #667eea, #764ba2); -webkit-background-clip: text; -webkit-text-fill-color: transparent; }
                .blocks-section { background: white; border-radius: 15px; padding: 30px; box-shadow: 0 10px 30px rgba(0,0,0,0.2); }
                .block-item { padding: 15px; background: #f8f9fa; border-radius: 10px; border-left: 4px solid #667eea; margin-bottom: 15px; }
                .footer { text-align: center; color: white; opacity: 0.8; margin-top: 40px; padding: 20px; }
            </style>
        </head>
        <body>
            <div class="container">
                <header>
                    <h1>⚡ Newton Network</h1>
                    <div class="badge">🖥️ Local Node - Fully Decentralized</div>
                </header>

                <div class="stats-grid">
                    <div class="stat-card">
                        <div class="stat-label">Block Height</div>
                        <div class="stat-value" id="block-height">-</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-label">Total Supply</div>
                        <div class="stat-value" id="total-supply">-</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-label">Difficulty</div>
                        <div class="stat-value" id="difficulty">-</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-label">Latest Block</div>
                        <div class="stat-value" id="latest-block">-</div>
                    </div>
                </div>

                <div class="blocks-section">
                    <h2 style="margin-bottom: 20px; color: #667eea;">Recent Blocks</h2>
                    <div id="recent-blocks">Loading...</div>
                </div>

                <div class="footer">
                    <p><strong>Powered by YOUR Local Newton Node</strong></p>
                    <p style="margin-top: 10px; font-size: 0.9em;">100% Decentralized - No Cloud Required</p>
                </div>
            </div>

            <script>
                const API_URL = '';  // Same origin

                async function fetchStatus() {
                    try {
                        const response = await fetch('/api/status');
                        const data = await response.json();

                        document.getElementById('block-height').textContent = data.block_height.toLocaleString();
                        document.getElementById('total-supply').textContent = data.total_supply.toLocaleString() + ' NEWT';
                        document.getElementById('difficulty').textContent = data.difficulty.toLocaleString();
                        document.getElementById('latest-block').textContent = data.latest_block?.time_ago || '-';
                    } catch (error) {
                        console.error('Error fetching status:', error);
                    }
                }

                async function fetchBlocks() {
                    try {
                        const response = await fetch('/api/blocks/recent');
                        const data = await response.json();

                        const container = document.getElementById('recent-blocks');
                        container.innerHTML = data.blocks.map(block => `
                            <div class="block-item">
                                <strong>#${block.height}</strong> - ${block.hash} - ${block.time_ago}
                                <div style="font-size: 0.9em; color: #666; margin-top: 5px;">
                                    ${block.transactions} tx · Difficulty: ${block.difficulty.toLocaleString()}
                                </div>
                            </div>
                        `).join('');
                    } catch (error) {
                        console.error('Error fetching blocks:', error);
                    }
                }

                // Initial load
                fetchStatus();
                fetchBlocks();

                // Auto-refresh every 10 seconds
                setInterval(() => {
                    fetchStatus();
                    fetchBlocks();
                }, 10000);
            </script>
        </body>
        </html>
        """

        return httpResponse(body: html, contentType: "text/html")
    }

    // MARK: - API Endpoints

    private func serveAPIStatus() -> String {
        let blockHeight = blockchain.chain.count
        let latestBlock = blockchain.latestBlock
        let totalSupply = blockchain.totalSupply
        let difficulty = blockchain.difficulty

        let json = """
        {
            "status": "online",
            "network": "Newton P2P Network",
            "block_height": \(blockHeight),
            "total_supply": \(totalSupply),
            "max_supply": 21000000,
            "difficulty": \(difficulty),
            "latest_block": {
                "height": \(latestBlock.index),
                "hash": "\(formatHash(latestBlock.hash))",
                "timestamp": \(latestBlock.timestamp),
                "time_ago": "\(timeAgo(latestBlock.timestamp))",
                "transactions": \(latestBlock.transactions.count)
            },
            "decentralized": true,
            "node_type": "full_node"
        }
        """

        return httpResponse(body: json, contentType: "application/json")
    }

    private func serveRecentBlocks() -> String {
        let recentBlocks = blockchain.chain.suffix(10)

        let blocksJSON = recentBlocks.reversed().map { block in
            """
            {
                "height": \(block.index),
                "hash": "\(formatHash(block.hash))",
                "timestamp": \(block.timestamp),
                "time_ago": "\(timeAgo(block.timestamp))",
                "transactions": \(block.transactions.count),
                "difficulty": \(block.difficulty)
            }
            """
        }.joined(separator: ",")

        let json = """
        {
            "blocks": [\(blocksJSON)]
        }
        """

        return httpResponse(body: json, contentType: "application/json")
    }

    private func serveStats() -> String {
        let blockHeight = blockchain.chain.count
        let totalTx = blockchain.chain.reduce(0) { $0 + $1.transactions.count }

        let json = """
        {
            "block_height": \(blockHeight),
            "total_transactions": \(totalTx),
            "total_supply": \(blockchain.totalSupply),
            "difficulty": \(blockchain.difficulty)
        }
        """

        return httpResponse(body: json, contentType: "application/json")
    }

    private func serveBlock(height: UInt64) -> String {
        guard height < blockchain.chain.count else {
            return response404()
        }

        let block = blockchain.chain[Int(height)]

        let json = """
        {
            "height": \(block.index),
            "hash": "\(formatHash(block.hash))",
            "previousHash": "\(formatHash(block.previousHash))",
            "timestamp": \(block.timestamp),
            "transactions": \(block.transactions.count),
            "difficulty": \(block.difficulty),
            "nonce": \(block.nonce)
        }
        """

        return httpResponse(body: json, contentType: "application/json")
    }

    // MARK: - Helper Methods

    private func httpResponse(body: String, contentType: String) -> String {
        """
        HTTP/1.1 200 OK\r
        Content-Type: \(contentType); charset=utf-8\r
        Content-Length: \(body.utf8.count)\r
        Access-Control-Allow-Origin: *\r
        Connection: close\r
        \r
        \(body)
        """
    }

    private func response404() -> String {
        let body = """
        {
            "error": "Not found"
        }
        """

        return """
        HTTP/1.1 404 Not Found\r
        Content-Type: application/json\r
        Content-Length: \(body.utf8.count)\r
        Connection: close\r
        \r
        \(body)
        """
    }

    private func formatHash(_ hash: [UInt8]) -> String {
        hash.prefix(8).map { String(format: "%02x", $0) }.joined() + "..."
    }

    private func timeAgo(_ timestamp: TimeInterval) -> String {
        let now = Date().timeIntervalSince1970
        let diff = now - timestamp

        if diff < 60 {
            return "\(Int(diff))s ago"
        } else if diff < 3600 {
            return "\(Int(diff/60))m ago"
        } else if diff < 86400 {
            return "\(Int(diff/3600))h ago"
        } else {
            return "\(Int(diff/86400))d ago"
        }
    }

    public func updateBlockchain(_ blockchain: Blockchain) {
        self.blockchain = blockchain
    }
}
