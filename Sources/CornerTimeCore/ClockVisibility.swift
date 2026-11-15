import CoreGraphics

public enum ClockVisibility {
    public static func shouldHideForContext(isFullScreen: Bool, applicationIdentifiers: Set<String>, excludedApplications: [ExcludedApplication]) -> Bool {
        !isFullScreen || excludedApplications.contains { applicationIdentifiers.contains($0.bundleIdentifier) }
    }
    public static func shouldHide(clock: CGRect, screen: CGRect, pointer: CGPoint, corner: ClockCorner, hideForMenuBar: Bool, hideOnHover: Bool, menuBarRects: [CGRect]) -> Bool {
        let pointerAtTop = pointer.x >= screen.minX && pointer.x <= screen.maxX && pointer.y <= screen.maxY && pointer.y >= screen.maxY - 3
        let underMenuBar = hideForMenuBar && corner.isTop && (pointerAtTop || menuBarRects.contains(where: { $0.intersects(clock) }))
        let underPointer = hideOnHover && clock.insetBy(dx: -6, dy: -4).contains(pointer)
        return underMenuBar || underPointer
    }
}
