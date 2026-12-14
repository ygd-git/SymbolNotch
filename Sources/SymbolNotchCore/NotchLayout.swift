import CoreGraphics
import Foundation

public struct ScreenMetrics: Equatable, Sendable {
    public let frame: CGRect
    public let visibleFrame: CGRect
    public let safeAreaTop: CGFloat
    public let auxiliaryTopLeft: CGRect?
    public let auxiliaryTopRight: CGRect?

    public init(
        frame: CGRect,
        visibleFrame: CGRect,
        safeAreaTop: CGFloat,
        auxiliaryTopLeft: CGRect? = nil,
        auxiliaryTopRight: CGRect? = nil
    ) {
        self.frame = frame
        self.visibleFrame = visibleFrame
        self.safeAreaTop = safeAreaTop
        self.auxiliaryTopLeft = auxiliaryTopLeft
        self.auxiliaryTopRight = auxiliaryTopRight
    }

    public var hasNotch: Bool {
        safeAreaTop > 0 && auxiliaryTopLeft != nil && auxiliaryTopRight != nil
    }

    /// Horizontal center of the physical notch (falls back to screen horizontal center).
    public var notchCenterX: CGFloat {
        if let left = auxiliaryTopLeft, let right = auxiliaryTopRight, right.minX >= left.maxX {
            return (left.maxX + right.minX) / 2.0
        }
        return frame.midX
    }

    /// Physical notch width when present.
    public var notchWidth: CGFloat {
        if let left = auxiliaryTopLeft, let right = auxiliaryTopRight, right.minX > left.maxX {
            return right.minX - left.maxX
        }
        return 0
    }
}

public struct NotchPlacement: Equatable, Sendable {
    public let windowFrame: CGRect
    public let topContentInset: CGFloat
    public let attachedToPhysicalNotch: Bool

    public init(windowFrame: CGRect, topContentInset: CGFloat, attachedToPhysicalNotch: Bool) {
        self.windowFrame = windowFrame
        self.topContentInset = topContentInset
        self.attachedToPhysicalNotch = attachedToPhysicalNotch
    }
}

public enum NotchLayout {
    /// Computes top-docked Dynamic Island placement in AppKit screen coordinates (bottom-left origin).
    public static func computePlacement(
        screen: ScreenMetrics,
        contentWidth: CGFloat,
        contentHeight: CGFloat,
        wingPadding: CGFloat = 18
    ) -> NotchPlacement {
        let totalWidth = min(contentWidth + wingPadding * 2, screen.frame.width - 24)
        let topInset: CGFloat = screen.hasNotch ? max(screen.safeAreaTop, 32) : 10
        let totalHeight = contentHeight + topInset

        let anchorX = screen.hasNotch ? screen.notchCenterX : screen.frame.midX
        var x = anchorX - totalWidth / 2.0
        let minX = screen.frame.minX + 12
        let maxX = screen.frame.maxX - totalWidth - 12
        x = max(minX, min(x, maxX))

        // Flush with the very top edge of the screen so the black notch card grows seamlessly downward.
        let y = screen.frame.maxY - totalHeight

        return NotchPlacement(
            windowFrame: CGRect(x: round(x), y: round(y), width: round(totalWidth), height: round(totalHeight)),
            topContentInset: topInset,
            attachedToPhysicalNotch: screen.hasNotch
        )
    }
}
