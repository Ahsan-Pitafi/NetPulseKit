import XCTest
@testable import NetPulseKit

final class NetworkQualityClassifierTests: XCTestCase {
    private let configuration = NetworkQualityConfiguration()

    func testLatencyThresholdClassification() {
        let classifier = NetworkQualityClassifier(configuration: configuration)

        XCTAssertEqual(classifier.classify(makeSignals(latencyMs: 80)), .excellent)
        XCTAssertEqual(classifier.classify(makeSignals(latencyMs: 120)), .good)
        XCTAssertEqual(classifier.classify(makeSignals(latencyMs: 300)), .good)
        XCTAssertEqual(classifier.classify(makeSignals(latencyMs: 550)), .fair)
        XCTAssertEqual(classifier.classify(makeSignals(latencyMs: 900)), .poor)
    }

    func testOfflineStatusAlwaysReturnsOffline() {
        let classifier = NetworkQualityClassifier(configuration: configuration)

        XCTAssertEqual(classifier.classify(makeSignals(status: .offline, latencyMs: 20)), .offline)
        XCTAssertEqual(classifier.classify(makeSignals(status: .requiresConnection, latencyMs: 20)), .offline)
    }

    func testDowngradesWhenConstrained() {
        let classifier = NetworkQualityClassifier(configuration: configuration)

        XCTAssertEqual(
            classifier.classify(makeSignals(isConstrained: true, latencyMs: 100)),
            .good
        )

        XCTAssertEqual(
            classifier.classify(makeSignals(isConstrained: true, latencyMs: 250)),
            .fair
        )
    }

    func testPacketLossDowngradesAndForcesPoor() {
        let classifier = NetworkQualityClassifier(configuration: configuration)

        XCTAssertEqual(
            classifier.classify(makeSignals(latencyMs: 180, packetLossPercent: 25)),
            .fair
        )

        XCTAssertEqual(
            classifier.classify(makeSignals(latencyMs: 180, packetLossPercent: 50)),
            .poor
        )
    }

    func testExpensivePathDowngradesWhenLossShowsInstability() {
        let classifier = NetworkQualityClassifier(configuration: configuration)

        XCTAssertEqual(
            classifier.classify(makeSignals(isExpensive: true, latencyMs: 80, packetLossPercent: 12)),
            .good
        )
    }

    private func makeSignals(
        status: ConnectivityStatus = .online,
        isConstrained: Bool = false,
        isExpensive: Bool = false,
        latencyMs: Double?,
        packetLossPercent: Double? = nil
    ) -> NetworkQualitySignals {
        NetworkQualitySignals(
            status: status,
            isConstrained: isConstrained,
            isExpensive: isExpensive,
            latencyMs: latencyMs,
            packetLossPercent: packetLossPercent
        )
    }
}
