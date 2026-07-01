import Foundation

// WebSocket client for XRPL node — used by game flows to listen for server responses.
// Connect → subscribe account → send bet payment → waitForPayment → parse result.
actor XrplWebSocket {
    static let shared = XrplWebSocket()

    private var wsTask: URLSessionWebSocketTask?
    private var paymentCont: CheckedContinuation<[String: Any], Error>?

    // MARK: - Public API

    /// Connect to XRPL WSS node and subscribe to account transaction stream.
    func connect(subscribeAccount account: String) async throws {
        disconnect()
        let url  = URL(string: NetworkConfig.wssUrl)!
        let task = URLSession.shared.webSocketTask(with: url)
        wsTask   = task
        task.resume()

        Task { await receiveLoop() }

        let cmd = #"{"command":"subscribe","accounts":["\#(account)"]}"#
        try await task.send(.string(cmd))
    }

    /// Wait for any incoming XRP Payment transaction (from game server).
    /// Resolves when a matching transaction arrives or throws on timeout / cancellation.
    func waitForPayment(timeout: TimeInterval = 120) async throws -> [String: Any] {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                Task { await self.storeCont(cont) }
                Task {
                    do {
                        try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                        await self.resumeWithError(XrplError.serverError("Timeout waiting for game result"))
                    } catch { /* task cancelled before timeout — already handled */ }
                }
            }
        } onCancel: {
            Task { await self.resumeWithError(CancellationError()) }
        }
    }

    func disconnect() {
        wsTask?.cancel(with: .normalClosure, reason: nil)
        wsTask = nil
        paymentCont?.resume(throwing: CancellationError())
        paymentCont = nil
    }

    // MARK: - Private

    private func storeCont(_ cont: CheckedContinuation<[String: Any], Error>) {
        paymentCont = cont
    }

    private func resumeWithError(_ error: Error) {
        if let cont = paymentCont {
            paymentCont = nil
            cont.resume(throwing: error)
        }
    }

    private func receiveLoop() async {
        while let task = wsTask {
            do {
                let message = try await task.receive()
                if case .string(let str) = message { handleMessage(str) }
            } catch {
                resumeWithError(error)
                break
            }
        }
    }

    private func handleMessage(_ str: String) {
        guard let data   = str.data(using: .utf8),
              let json   = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["type"] as? String == "transaction",
              let txObj  = json["transaction"] as? [String: Any],
              txObj["TransactionType"] as? String == "Payment"
        else { return }

        if let cont = paymentCont {
            paymentCont = nil
            cont.resume(returning: json)
        }
    }
}
