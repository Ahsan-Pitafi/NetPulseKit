import Foundation

internal struct PacketLossEstimator: Sendable {
    private let sampleSize: Int
    private var samples: [Bool] = []

    init(sampleSize: Int) {
        self.sampleSize = max(1, sampleSize)
    }

    @discardableResult
    mutating func record(success: Bool) -> Double? {
        samples.append(success)

        if samples.count > sampleSize {
            samples.removeFirst(samples.count - sampleSize)
        }

        return estimatedPacketLossPercent
    }

    mutating func reset() {
        samples.removeAll(keepingCapacity: true)
    }

    var estimatedPacketLossPercent: Double? {
        guard !samples.isEmpty else { return nil }

        let failures = samples.filter { $0 == false }.count
        return Double(failures) / Double(samples.count) * 100
    }
}
