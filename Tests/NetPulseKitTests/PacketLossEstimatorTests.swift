import XCTest
@testable import NetPulseKit

final class PacketLossEstimatorTests: XCTestCase {
    func testRollingWindowPacketLossEstimate() {
        var estimator = PacketLossEstimator(sampleSize: 4)

        XCTAssertNil(estimator.estimatedPacketLossPercent)

        estimator.record(success: true)
        estimator.record(success: false)
        estimator.record(success: false)
        estimator.record(success: true)

        XCTAssertEqual(estimator.estimatedPacketLossPercent ?? -1, 50, accuracy: 0.001)

        estimator.record(success: true) // Drops oldest success.
        XCTAssertEqual(estimator.estimatedPacketLossPercent ?? -1, 50, accuracy: 0.001)

        estimator.record(success: true) // Drops oldest failure.
        XCTAssertEqual(estimator.estimatedPacketLossPercent ?? -1, 25, accuracy: 0.001)
    }

    func testResetClearsEstimate() {
        var estimator = PacketLossEstimator(sampleSize: 3)

        estimator.record(success: false)
        XCTAssertEqual(estimator.estimatedPacketLossPercent ?? -1, 100, accuracy: 0.001)

        estimator.reset()
        XCTAssertNil(estimator.estimatedPacketLossPercent)
    }
}
