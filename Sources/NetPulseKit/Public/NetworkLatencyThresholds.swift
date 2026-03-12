import Foundation

/// Latency buckets used by `NetworkQualityClassifier`.
public struct NetworkLatencyThresholds: Sendable, Hashable {
    /// Latency strictly lower than this value is classified as `.excellent`.
    public var excellentMaxMs: Double

    /// Latency up to and including this value is classified as `.good`.
    public var goodMaxMs: Double

    /// Latency up to and including this value is classified as `.fair`.
    public var fairMaxMs: Double

    /// Latency greater than or equal to this value is classified as `.poor`.
    public var poorMinMs: Double

    public init(
        excellentMaxMs: Double = 120,
        goodMaxMs: Double = 300,
        fairMaxMs: Double = 800,
        poorMinMs: Double = 800
    ) {
        self.excellentMaxMs = excellentMaxMs
        self.goodMaxMs = goodMaxMs
        self.fairMaxMs = fairMaxMs
        self.poorMinMs = poorMinMs
    }

    public static let `default` = NetworkLatencyThresholds()

    internal var normalized: NetworkLatencyThresholds {
        let excellent = max(0, excellentMaxMs)
        let good = max(excellent, goodMaxMs)
        let fair = max(good, fairMaxMs)
        let poor = max(fair, poorMinMs)

        return NetworkLatencyThresholds(
            excellentMaxMs: excellent,
            goodMaxMs: good,
            fairMaxMs: fair,
            poorMinMs: poor
        )
    }
}
