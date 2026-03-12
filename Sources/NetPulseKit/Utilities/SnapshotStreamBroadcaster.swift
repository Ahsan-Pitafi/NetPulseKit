import Foundation

internal final class SnapshotStreamBroadcaster {
    private typealias Continuation = AsyncStream<NetworkQualitySnapshot>.Continuation

    private let lock = NSLock()
    private var continuations: [UUID: Continuation] = [:]

    func makeStream(replaying latestSnapshot: NetworkQualitySnapshot?) -> AsyncStream<NetworkQualitySnapshot> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let id = UUID()

            lock.withLock {
                continuations[id] = continuation
            }

            if let latestSnapshot {
                continuation.yield(latestSnapshot)
            }

            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                _ = self.lock.withLock {
                    self.continuations.removeValue(forKey: id)
                }
            }
        }
    }

    func yield(_ snapshot: NetworkQualitySnapshot) {
        let activeContinuations = lock.withLock {
            Array(continuations.values)
        }

        for continuation in activeContinuations {
            continuation.yield(snapshot)
        }
    }

    func finish() {
        let activeContinuations = lock.withLock { () -> [Continuation] in
            let values = Array(continuations.values)
            continuations.removeAll()
            return values
        }

        for continuation in activeContinuations {
            continuation.finish()
        }
    }
}
