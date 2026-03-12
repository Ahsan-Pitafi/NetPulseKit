import Foundation

/// A deterministic quality grade derived from current network signals.
public enum NetworkQualityGrade: String, Sendable, Codable, CaseIterable {
    case offline
    case poor
    case fair
    case good
    case excellent
}

internal extension NetworkQualityGrade {
    var rank: Int {
        switch self {
        case .offline: 0
        case .poor: 1
        case .fair: 2
        case .good: 3
        case .excellent: 4
        }
    }

    func downgraded(by steps: Int = 1) -> NetworkQualityGrade {
        guard steps > 0 else { return self }
        let clampedRank = max(NetworkQualityGrade.offline.rank, rank - steps)

        switch clampedRank {
        case NetworkQualityGrade.excellent.rank:
            return .excellent
        case NetworkQualityGrade.good.rank:
            return .good
        case NetworkQualityGrade.fair.rank:
            return .fair
        case NetworkQualityGrade.poor.rank:
            return .poor
        default:
            return .offline
        }
    }
}
