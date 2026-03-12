import XCTest
@testable import NetPulseKit

final class NetworkQualityStateReducerTests: XCTestCase {
    func testSnapshotFlowAndDeduplication() {
        let config = NetworkQualityConfiguration(rollingSampleSize: 2)
        var reducer = NetworkQualityStateReducer(configuration: config)

        let onlinePath = PathObservation(
            status: .online,
            interface: .wifi,
            isExpensive: false,
            isConstrained: false
        )

        let first = reducer.processPathUpdate(onlinePath, timestamp: Date(timeIntervalSince1970: 1))
        XCTAssertNotNil(first)
        XCTAssertEqual(first?.status, .online)
        XCTAssertEqual(first?.grade, .fair)

        let duplicate = reducer.processPathUpdate(onlinePath, timestamp: Date(timeIntervalSince1970: 2))
        XCTAssertNil(duplicate)

        let success = reducer.processProbeResult(.success(latencyMs: 95), timestamp: Date(timeIntervalSince1970: 3))
        XCTAssertEqual(success?.grade, .excellent)
        XCTAssertEqual(success?.packetLossPercent ?? -1, 0, accuracy: 0.001)

        let failure = reducer.processProbeResult(.failure, timestamp: Date(timeIntervalSince1970: 4))
        XCTAssertEqual(failure?.grade, .poor)
        XCTAssertEqual(failure?.packetLossPercent ?? -1, 50, accuracy: 0.001)

        let offlinePath = PathObservation(
            status: .offline,
            interface: .unknown,
            isExpensive: false,
            isConstrained: false
        )

        let offline = reducer.processPathUpdate(offlinePath, timestamp: Date(timeIntervalSince1970: 5))
        XCTAssertEqual(offline?.grade, .offline)
        XCTAssertNil(offline?.latencyMs)
        XCTAssertNil(offline?.packetLossPercent)
    }

    func testProbeResultIgnoredWhileNotOnline() {
        var reducer = NetworkQualityStateReducer(configuration: .default)

        let requiresConnection = PathObservation(
            status: .requiresConnection,
            interface: .unknown,
            isExpensive: false,
            isConstrained: false
        )

        _ = reducer.processPathUpdate(requiresConnection, timestamp: Date(timeIntervalSince1970: 1))

        let probeSnapshot = reducer.processProbeResult(.failure, timestamp: Date(timeIntervalSince1970: 2))
        XCTAssertNil(probeSnapshot)
    }
}
