import Foundation

#if canImport(Combine)
import Combine
#endif

/// High-level façade for observing real-time network quality changes.
public final class NetworkQualityMonitor {
    /// Runtime behavior and threshold configuration.
    public let configuration: NetworkQualityConfiguration

    /// Closure callback adapter for update delivery.
    public var onUpdate: ((NetworkQualitySnapshot) -> Void)? {
        get { stateLock.withLock { onUpdateStorage } }
        set { stateLock.withLock { onUpdateStorage = newValue } }
    }

    /// Async sequence adapter for update delivery.
    public var updates: AsyncStream<NetworkQualitySnapshot> {
        streamBroadcaster.makeStream(replaying: latestSnapshot)
    }

    /// Most recent snapshot emitted by this monitor.
    public var latestSnapshot: NetworkQualitySnapshot? {
        stateLock.withLock { latestSnapshotStorage }
    }

    #if canImport(Combine)
    /// Combine publisher adapter for update delivery.
    public var publisher: AnyPublisher<NetworkQualitySnapshot, Never> {
        subject.eraseToAnyPublisher()
    }
    #endif

    private let pathObserver: any NetworkPathObserving
    private let latencyProbe: any LatencyProbing
    private let store: NetworkQualityStore
    private let logger: NetPulseLogger
    private let stateLock = NSLock()
    private let streamBroadcaster = SnapshotStreamBroadcaster()

    private var onUpdateStorage: ((NetworkQualitySnapshot) -> Void)?
    private var latestSnapshotStorage: NetworkQualitySnapshot?
    private var isRunning = false

    #if canImport(Combine)
    private let subject = PassthroughSubject<NetworkQualitySnapshot, Never>()
    #endif

    public init(configuration: NetworkQualityConfiguration = .default) {
        self.configuration = configuration
        self.pathObserver = NetworkPathObserver()
        self.latencyProbe = LatencyProbe(configuration: configuration)
        self.store = NetworkQualityStore(configuration: configuration)
        self.logger = NetPulseLogger(enabled: configuration.enableLogging)
    }

    internal init(
        configuration: NetworkQualityConfiguration,
        pathObserver: some NetworkPathObserving,
        latencyProbe: some LatencyProbing
    ) {
        self.configuration = configuration
        self.pathObserver = pathObserver
        self.latencyProbe = latencyProbe
        self.store = NetworkQualityStore(configuration: configuration)
        self.logger = NetPulseLogger(enabled: configuration.enableLogging)
    }

    /// Starts observing path updates and latency probes.
    public func start() {
        let shouldStart = stateLock.withLock { () -> Bool in
            guard !isRunning else { return false }
            isRunning = true
            return true
        }

        guard shouldStart else { return }

        logger.debug("Starting monitor")

        pathObserver.start { [weak self] observation in
            self?.handlePath(observation)
        }

        latencyProbe.start { [weak self] result in
            self?.handleProbe(result)
        }
    }

    /// Stops all monitoring activity.
    public func stop() {
        let shouldStop = stateLock.withLock { () -> Bool in
            guard isRunning else { return false }
            isRunning = false
            return true
        }

        guard shouldStop else { return }

        logger.debug("Stopping monitor")

        pathObserver.stop()
        latencyProbe.stop()

        Task { [store] in
            await store.reset()
        }
    }

    deinit {
        stop()
        streamBroadcaster.finish()
    }

    private var monitorIsRunning: Bool {
        stateLock.withLock { isRunning }
    }

    private func handlePath(_ observation: PathObservation) {
        guard monitorIsRunning else { return }

        Task { [weak self] in
            guard let self, self.monitorIsRunning else { return }
            if let snapshot = await store.processPathUpdate(observation) {
                emit(snapshot)
            }
        }
    }

    private func handleProbe(_ result: LatencyProbeResult) {
        guard monitorIsRunning else { return }

        Task { [weak self] in
            guard let self, self.monitorIsRunning else { return }
            if let snapshot = await store.processProbeResult(result) {
                emit(snapshot)
            }
        }
    }

    private func emit(_ snapshot: NetworkQualitySnapshot) {
        guard monitorIsRunning else { return }

        let callback = stateLock.withLock { () -> ((NetworkQualitySnapshot) -> Void)? in
            latestSnapshotStorage = snapshot
            return onUpdateStorage
        }

        callback?(snapshot)
        streamBroadcaster.yield(snapshot)

        #if canImport(Combine)
        subject.send(snapshot)
        #endif

        logger.debug(
            "Snapshot grade=\(snapshot.grade.rawValue), latency=\(snapshot.latencyMs?.description ?? "nil")ms, loss=\(snapshot.packetLossPercent?.description ?? "nil")%"
        )
    }
}
