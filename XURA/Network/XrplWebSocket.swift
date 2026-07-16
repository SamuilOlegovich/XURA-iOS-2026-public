import Foundation

// WebSocket client for XRPL node — used by game flows to listen for server responses.
// Connect → subscribe account → send bet payment → waitForPayment → parse result.
actor XrplWebSocket {
    static let shared = XrplWebSocket()

    private var wsTask: URLSessionWebSocketTask?
    private var paymentCont: CheckedContinuation<[String: Any], Error>?
    private var bufferedEvent: [String: Any]?  // captures response that arrives before waitForPayment is called

    // Outgoing bets go TO these addresses — exclude them so we only process server responses.
    // Computed so it always reflects the current customGameServer setting.
    private var gameServerAddresses: Set<String> {
        [NetworkConfig.serverColorRoulette, NetworkConfig.serverNumber, NetworkConfig.serverSlot]
    }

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

    /// Wait for an incoming XRP Payment response from the game server.
    /// Returns as soon as a qualifying transaction arrives or throws on timeout / cancellation.
    func waitForPayment(timeout: TimeInterval = 120) async throws -> [String: Any] {
        if let buffered = bufferedEvent {
            bufferedEvent = nil
            return buffered
        }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { cont in
                Task { await self.storeCont(cont) }
                Task {
                    do {
                        try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                        await self.resumeWithError(XrplError.serverError("Timeout waiting for game result"))
                    } catch { /* cancelled before timeout */ }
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
        bufferedEvent = nil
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
        guard let data  = str.data(using: .utf8),
              let json  = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["type"] as? String == "transaction",
              let txObj = json["transaction"] as? [String: Any],
              txObj["TransactionType"] as? String == "Payment",
              txObj["Memos"] != nil,                                      // only memo-carrying txs
              let dest = txObj["Destination"] as? String,
              !gameServerAddresses.contains(dest)                          // exclude our own outgoing bets
        else { return }

        if let cont = paymentCont {
            paymentCont = nil
            cont.resume(returning: json)
        } else {
            bufferedEvent = json
        }
    }
}
