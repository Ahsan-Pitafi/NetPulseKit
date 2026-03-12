import Foundation

/// High-level network reachability state derived from `NWPath`.
public enum ConnectivityStatus: String, Sendable, Codable, CaseIterable {
    case online
    case offline
    case requiresConnection
}
