import Foundation

#if canImport(Combine)
import Combine

/// Optional SwiftUI-friendly adapter that exposes monitor updates via `ObservableObject`.
public final class NetworkQualityObservableModel: ObservableObject {
    @Published public private(set) var snapshot: NetworkQualitySnapshot?

    public let monitor: NetworkQualityMonitor

    private var cancellable: AnyCancellable?

    public init(monitor: NetworkQualityMonitor = NetworkQualityMonitor()) {
        self.monitor = monitor
        self.snapshot = monitor.latestSnapshot

        self.cancellable = monitor.publisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] snapshot in
                self?.snapshot = snapshot
            }
    }

    public func start() {
        monitor.start()
    }

    public func stop() {
        monitor.stop()
    }
}
#endif
