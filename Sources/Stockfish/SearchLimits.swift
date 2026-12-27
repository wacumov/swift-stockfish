import CStockfish

/// Where a search ends, and how strong it is. It ends at whichever limit comes
/// first, and needs at least one of depth and time.
public struct SearchLimits: Hashable, Sendable {
    /// The Elo ratings the engine can be held back to.
    public static let ratings = 1320 ... 3190

    public var depth: Int?
    public var time: Duration?

    /// `nil` for full strength.
    public var rating: Int?

    public init(depth: Int? = nil, time: Duration? = nil, rating: Int? = nil) {
        precondition(depth != nil || time != nil, "A search needs an end")
        self.depth = depth
        self.time = time
        self.rating = rating
    }

    var values: sf_limits {
        sf_limits(
            elo: Int32(rating.map { min(max($0, Self.ratings.lowerBound), Self.ratings.upperBound) } ?? 0),
            depth: Int32(depth ?? 0),
            milliseconds: Int32(time.map { max(1, $0 / .milliseconds(1)) } ?? 0)
        )
    }
}
