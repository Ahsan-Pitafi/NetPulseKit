import Foundation

internal struct NetworkQualitySignals: Sendable {
    let status: ConnectivityStatus
    let isConstrained: Bool
    let isExpensive: Bool
    let latencyMs: Double?
    let packetLossPercent: Double?
}

internal struct NetworkQualityClassifier: Sendable {
    private let thresholds: NetworkLatencyThresholds
    private let highPacketLossThreshold: Double
    private let mediumPacketLossThreshold: Double

    init(configuration: NetworkQualityConfiguration) {
        self.thresholds = configuration.normalizedLatencyThresholds
        self.highPacketLossThreshold = 40
        self.mediumPacketLossThreshold = 20
    }

    func classify(_ signals: NetworkQualitySignals) -> NetworkQualityGrade {
        guard signals.status == .online else {
            return .offline
        }

        var grade = gradeFromLatency(signals.latencyMs)

        if let packetLoss = signals.packetLossPercent {
            if packetLoss >= highPacketLossThreshold {
                grade = .poor
            } else if packetLoss >= mediumPacketLossThreshold {
                grade = grade.downgraded()
            }
        }

        if signals.isConstrained {
            grade = grade.downgraded()
        }

        if signals.isExpensive,
           let packetLoss = signals.packetLossPercent,
           packetLoss >= 10 {
            grade = grade.downgraded()
        }

        return grade
    }

    private func gradeFromLatency(_ latencyMs: Double?) -> NetworkQualityGrade {
        guard let latencyMs else {
            return .fair
        }

        if latencyMs < thresholds.excellentMaxMs {
            return .excellent
        }

        if latencyMs <= thresholds.goodMaxMs {
            return .good
        }

        if latencyMs <= thresholds.fairMaxMs {
            return .fair
        }

        if latencyMs >= thresholds.poorMinMs {
            return .poor
        }

        return .fair
    }
}
