import Foundation
import Network

internal struct PathObservation: Sendable, Equatable {
    let status: ConnectivityStatus
    let interface: NetworkInterfaceKind
    let isExpensive: Bool
    let isConstrained: Bool

    init(
        status: ConnectivityStatus,
        interface: NetworkInterfaceKind,
        isExpensive: Bool,
        isConstrained: Bool
    ) {
        self.status = status
        self.interface = interface
        self.isExpensive = isExpensive
        self.isConstrained = isConstrained
    }

    init(path: NWPath) {
        switch path.status {
        case .satisfied:
            status = .online
        case .unsatisfied:
            status = .offline
        case .requiresConnection:
            status = .requiresConnection
        @unknown default:
            status = .requiresConnection
        }

        if path.usesInterfaceType(.wifi) {
            interface = .wifi
        } else if path.usesInterfaceType(.cellular) {
            interface = .cellular
        } else if path.usesInterfaceType(.wiredEthernet) {
            interface = .wiredEthernet
        } else if path.usesInterfaceType(.loopback) {
            interface = .loopback
        } else if path.usesInterfaceType(.other) {
            interface = .other
        } else {
            interface = .unknown
        }

        isExpensive = path.isExpensive
        isConstrained = path.isConstrained
    }

    static let initial = PathObservation(
        status: .requiresConnection,
        interface: .unknown,
        isExpensive: false,
        isConstrained: false
    )
}
