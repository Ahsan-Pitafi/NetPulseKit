import Foundation

internal struct NetPulseLogger: Sendable {
    private let enabled: Bool

    init(enabled: Bool) {
        self.enabled = enabled
    }

    func debug(_ message: @autoclosure () -> String) {
        guard enabled else { return }
        print("[NetPulseKit] \(message())")
    }
}
