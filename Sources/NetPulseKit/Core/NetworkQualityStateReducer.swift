import Foundation

internal struct NetworkQualityStateReducer: Sendable {
    private let classifier: NetworkQualityClassifier

    private var pathObservation: PathObservation
    private var latestLatencyMs: Double?
    private var latestPacketLossPercent: Double?
    private var packetLossEstimator: PacketLossEstimator
    private var lastSignature: NetworkQualitySnapshot.SemanticSignature?

    init(configuration: NetworkQualityConfiguration) {
        self.classifier = NetworkQualityClassifier(configuration: configuration)
        self.pathObservation = .initial
        self.latestLatencyMs = nil
        self.latestPacketLossPercent = nil
        self.packetLossEstimator = PacketLossEstimator(sampleSize: configuration.normalizedRollingSampleSize)
        self.lastSignature = nil
    }

    mutating func processPathUpdate(_ observation: PathObservation, timestamp: Date = Date()) -> NetworkQualitySnapshot? {
        pathObservation = observation

        if observation.status != .online {
            latestLatencyMs = nil
            latestPacketLossPercent = nil
            packetLossEstimator.reset()
        }

        return makeSnapshot(timestamp: timestamp)
    }

    mutating func processProbeResult(_ result: LatencyProbeResult, timestamp: Date = Date()) -> NetworkQualitySnapshot? {
        guard pathObservation.status == .online else {
            return nil
        }

        switch result {
        case .success(let latencyMs):
            latestLatencyMs = latencyMs
            latestPacketLossPercent = packetLossEstimator.record(success: true)

        case .failure:
            latestLatencyMs = nil
            latestPacketLossPercent = packetLossEstimator.record(success: false)
        }

        return makeSnapshot(timestamp: timestamp)
    }

    mutating func reset() {
        pathObservation = .initial
        latestLatencyMs = nil
        latestPacketLossPercent = nil
        packetLossEstimator.reset()
        lastSignature = nil
    }

    private mutating func makeSnapshot(timestamp: Date) -> NetworkQualitySnapshot? {
        let signals = NetworkQualitySignals(
            status: pathObservation.status,
            isConstrained: pathObservation.isConstrained,
            isExpensive: pathObservation.isExpensive,
            latencyMs: latestLatencyMs,
            packetLossPercent: latestPacketLossPercent
        )

        let grade = classifier.classify(signals)
        let packetLoss = pathObservation.status == .online ? latestPacketLossPercent : nil

        let snapshot = NetworkQualitySnapshot(
            status: pathObservation.status,
            interface: pathObservation.interface,
            isExpensive: pathObservation.isExpensive,
            isConstrained: pathObservation.isConstrained,
            latencyMs: latestLatencyMs,
            packetLossPercent: packetLoss,
            grade: grade,
            timestamp: timestamp
        )

        let signature = snapshot.semanticSignature
        guard signature != lastSignature else {
            return nil
        }

        lastSignature = signature
        return snapshot
    }
}

internal actor NetworkQualityStore {
    private var reducer: NetworkQualityStateReducer

    init(configuration: NetworkQualityConfiguration) {
        self.reducer = NetworkQualityStateReducer(configuration: configuration)
    }

    func processPathUpdate(_ observation: PathObservation, timestamp: Date = Date()) -> NetworkQualitySnapshot? {
        reducer.processPathUpdate(observation, timestamp: timestamp)
    }

    func processProbeResult(_ result: LatencyProbeResult, timestamp: Date = Date()) -> NetworkQualitySnapshot? {
        reducer.processProbeResult(result, timestamp: timestamp)
    }

    func reset() {
        reducer.reset()
    }
}
