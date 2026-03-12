import Foundation

/// Configuration for probe behavior and quality classification.
public struct NetworkQualityConfiguration: Sendable, Hashable {
    /// Destination used for lightweight latency probes.
    public var probeURL: URL

    /// Seconds between probes.
    public var probeInterval: TimeInterval

    /// Request timeout in seconds for each probe.
    public var requestTimeout: TimeInterval

    /// Rolling sample count used by the packet-loss estimator.
    public var rollingSampleSize: Int

    /// Latency thresholds used to map probe timing to quality grades.
    public var latencyThresholds: NetworkLatencyThresholds

    /// Enables diagnostic logs emitted by the package.
    public var enableLogging: Bool

    public init(
        probeURL: URL = URL(string: "https://www.apple.com/library/test/success.html")!,
        probeInterval: TimeInterval = 5,
        requestTimeout: TimeInterval = 3,
        rollingSampleSize: Int = 20,
        latencyThresholds: NetworkLatencyThresholds = .default,
        enableLogging: Bool = false
    ) {
        self.probeURL = probeURL
        self.probeInterval = probeInterval
        self.requestTimeout = requestTimeout
        self.rollingSampleSize = rollingSampleSize
        self.latencyThresholds = latencyThresholds
        self.enableLogging = enableLogging
    }

    public static let `default` = NetworkQualityConfiguration()

    internal var normalizedProbeInterval: TimeInterval {
        max(1, probeInterval)
    }

    internal var normalizedRequestTimeout: TimeInterval {
        max(0.5, requestTimeout)
    }

    internal var normalizedRollingSampleSize: Int {
        max(1, rollingSampleSize)
    }

    internal var normalizedLatencyThresholds: NetworkLatencyThresholds {
        latencyThresholds.normalized
    }
}
