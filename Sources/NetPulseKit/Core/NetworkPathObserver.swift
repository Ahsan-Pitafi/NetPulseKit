import Foundation
import Network

internal protocol NetworkPathObserving: AnyObject {
    var currentObservation: PathObservation { get }
    func start(onUpdate: @escaping @Sendable (PathObservation) -> Void)
    func stop()
}

internal final class NetworkPathObserver: NetworkPathObserving {
    private let queue: DispatchQueue
    private let lock = NSLock()

    private var monitor: NWPathMonitor?
    private var onUpdate: (@Sendable (PathObservation) -> Void)?
    private var current = PathObservation.initial

    internal init(queue: DispatchQueue = DispatchQueue(label: "com.netpulsekit.path-observer")) {
        self.queue = queue
    }

    var currentObservation: PathObservation {
        lock.withLock { current }
    }

    func start(onUpdate: @escaping @Sendable (PathObservation) -> Void) {
        let monitor = NWPathMonitor()

        let shouldStart = lock.withLock { () -> Bool in
            guard self.monitor == nil else {
                self.onUpdate = onUpdate
                return false
            }

            self.onUpdate = onUpdate
            self.monitor = monitor
            return true
        }

        guard shouldStart else {
            onUpdate(currentObservation)
            return
        }

        monitor.pathUpdateHandler = { [weak self] path in
            self?.handle(PathObservation(path: path))
        }
        monitor.start(queue: queue)

        handle(PathObservation(path: monitor.currentPath))
    }

    func stop() {
        let monitorToCancel = lock.withLock { () -> NWPathMonitor? in
            let currentMonitor = monitor
            monitor = nil
            onUpdate = nil
            return currentMonitor
        }

        monitorToCancel?.cancel()
    }

    deinit {
        stop()
    }

    private func handle(_ observation: PathObservation) {
        let callback = lock.withLock { () -> ((PathObservation) -> Void)? in
            current = observation
            return onUpdate
        }

        callback?(observation)
    }
}
