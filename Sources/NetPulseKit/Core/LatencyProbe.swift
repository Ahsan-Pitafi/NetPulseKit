import Foundation

internal enum LatencyProbeResult: Sendable, Equatable {
    case success(latencyMs: Double)
    case failure
}

internal protocol LatencyProbing: AnyObject {
    func start(onResult: @escaping @Sendable (LatencyProbeResult) -> Void)
    func stop()
}

internal final class LatencyProbe: LatencyProbing {
    private let configuration: NetworkQualityConfiguration
    private let session: URLSession
    private let lock = NSLock()

    private var loopTask: Task<Void, Never>?
    private var onResult: (@Sendable (LatencyProbeResult) -> Void)?

    internal init(configuration: NetworkQualityConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    func start(onResult: @escaping @Sendable (LatencyProbeResult) -> Void) {
        stop()

        lock.withLock {
            self.onResult = onResult
        }

        let intervalNanoseconds = UInt64(configuration.normalizedProbeInterval * 1_000_000_000)

        let task = Task { [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                let result = await performProbe()
                emit(result)

                do {
                    try await Task.sleep(nanoseconds: intervalNanoseconds)
                } catch {
                    break
                }
            }
        }

        lock.withLock {
            loopTask = task
        }
    }

    func stop() {
        let taskToCancel = lock.withLock { () -> Task<Void, Never>? in
            let task = loopTask
            loopTask = nil
            onResult = nil
            return task
        }

        taskToCancel?.cancel()
    }

    deinit {
        stop()
    }

    private func emit(_ result: LatencyProbeResult) {
        let callback = lock.withLock { onResult }
        callback?(result)
    }

    private func performProbe() async -> LatencyProbeResult {
        var request = URLRequest(url: configuration.probeURL)
        request.httpMethod = "GET"
        request.timeoutInterval = configuration.normalizedRequestTimeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")

        let startNanos = DispatchTime.now().uptimeNanoseconds

        do {
            let (_, response) = try await session.data(for: request)

            if let httpResponse = response as? HTTPURLResponse,
               (200..<400).contains(httpResponse.statusCode) == false {
                return .failure
            }

            let endNanos = DispatchTime.now().uptimeNanoseconds
            let latencyMs = Double(endNanos - startNanos) / 1_000_000
            return .success(latencyMs: latencyMs)
        } catch {
            return .failure
        }
    }
}
