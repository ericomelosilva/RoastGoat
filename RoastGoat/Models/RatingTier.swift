import Foundation

/// Unified 5-tier rating scale used across both Roasts + Recipes and Cafes.
enum RatingTier: String, CaseIterable, Codable, Identifiable, Comparable {
    case woat
    case nope
    case mid
    case dope
    case goat

    var id: String { rawValue }

    var rank: Int {
        switch self {
        case .woat: 1
        case .nope: 2
        case .mid: 3
        case .dope: 4
        case .goat: 5
        }
    }

    var label: String {
        rawValue.uppercased()
    }

    var summary: String {
        switch self {
        case .woat: "Worst of All Time"
        case .nope: "Would not revisit"
        case .mid: "Average"
        case .dope: "Great"
        case .goat: "Greatest of All Time"
        }
    }

    static func < (lhs: RatingTier, rhs: RatingTier) -> Bool {
        lhs.rank < rhs.rank
    }
}
