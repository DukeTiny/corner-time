public struct ClockPosition: Codable, Equatable {
    public var corner: ClockCorner
    public var horizontalInset: Double
    public var verticalInset: Double

    public init(corner: ClockCorner, horizontalInset: Double, verticalInset: Double) {
        self.corner = corner
        self.horizontalInset = horizontalInset
        self.verticalInset = verticalInset
    }

    func normalized(fallback: ClockPosition) -> ClockPosition {
        ClockPosition(
            corner: corner,
            horizontalInset: horizontalInset.isFinite ? min(max(horizontalInset, 0), 160) : fallback.horizontalInset,
            verticalInset: verticalInset.isFinite ? min(max(verticalInset, 0), 160) : fallback.verticalInset
        )
    }
}

public struct ApplicationClockPosition: Codable, Equatable {
    public var name: String
    public var position: ClockPosition

    public init(name: String, position: ClockPosition) {
        self.name = name
        self.position = position
    }
}
