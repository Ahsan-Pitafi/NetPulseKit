import Foundation

/// A point-in-time network quality reading emitted by `NetworkQualityMonitor`.
public struct NetworkQualitySnapshot: Sendable, Equatable {
    public let status: ConnectivityStatus
    public let interface: NetworkInterfaceKind
    public let isExpensive: Bool
    public let isConstrained: Bool
    public let latencyMs: Double?
    public let packetLossPercent: Double?
    public let grade: NetworkQualityGrade
    public let timestamp: Date

    public init(
        status: ConnectivityStatus,
        interface: NetworkInterfaceKind,
        isExpensive: Bool,
        isConstrained: Bool,
        latencyMs: Double?,
        packetLossPercent: Double?,
        grade: NetworkQualityGrade,
        timestamp: Date
    ) {
        self.status = status
        self.interface = interface
        self.isExpensive = isExpensive
        self.isConstrained = isConstrained
        self.latencyMs = latencyMs
        self.packetLossPercent = packetLossPercent
        self.grade = grade
        self.timestamp = timestamp
    }
}

internal extension NetworkQualitySnapshot {
    struct SemanticSignature: Equatable {
        let status: ConnectivityStatus
        let interface: NetworkInterfaceKind
        let isExpensive: Bool
        let isConstrained: Bool
        let latencyBucket: Int?
        let packetLossBucket: Int?
        let grade: NetworkQualityGrade
    }

    var semanticSignature: SemanticSignature {
        SemanticSignature(
            status: status,
            interface: interface,
            isExpensive: isExpensive,
            isConstrained: isConstrained,
            latencyBucket: bucket(value: latencyMs, size: 25),
            packetLossBucket: bucket(value: packetLossPercent, size: 5),
            grade: grade
        )
    }

    private func bucket(value: Double?, size: Double) -> Int? {
        guard let value else { return nil }
        return Int(value / size)
    }
}
