import Foundation

/// The active transport interface currently used by the network path.
public enum NetworkInterfaceKind: String, Sendable, Codable, CaseIterable {
    case wifi
    case cellular
    case wiredEthernet
    case loopback
    case other
    case unknown
}
