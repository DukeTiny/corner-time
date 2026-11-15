import Foundation
import CoreGraphics

public enum ClockPlacement {
    static let systemHorizontalInset = 12.0

    public static func systemFrame(screen: CGRect, size: CGSize, menuBarHeight: CGFloat) -> CGRect {
        let bandHeight = min(max(1, menuBarHeight), screen.height)
        let verticalInset = max(0, (bandHeight - min(size.height, screen.height)) / 2)
        return frame(screen: screen, size: size, corner: .topRight, horizontalInset: systemHorizontalInset, verticalInset: verticalInset)
    }

    public static func frame(screen: CGRect, size: CGSize, corner: ClockCorner, horizontalInset: Double, verticalInset: Double, topSafeInset: CGFloat = 0) -> CGRect {
        let safeTop = topSafeInset.isFinite ? min(max(0, topSafeInset), max(0, screen.height - 1)) : 0
        let bounds = CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: screen.height - safeTop)
        let width = min(max(1, size.width), bounds.width)
        let height = min(max(1, size.height), bounds.height)
        let x = corner.isRight ? bounds.maxX - horizontalInset - width : bounds.minX + horizontalInset
        let y = corner.isTop ? bounds.maxY - verticalInset - height : bounds.minY + verticalInset
        return CGRect(
            x: min(max(x, bounds.minX), bounds.maxX - width),
            y: min(max(y, bounds.minY), bounds.maxY - height),
            width: width, height: height
        ).integral
    }
}
