import AppKit
import SwiftUI
import SymbolNotchCore

private final class NonActivatingNotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class NotchPanelController {
    var isVisible: Bool { panel?.isVisible == true }
    private var viewModel = NotchViewModel()
    private var panel: NonActivatingNotchPanel?
    private var current: NSView?
    private var outgoing: NSView?
    private var clock: Timer?
    private var timeline = CardTimeline()
    private var lastTick = 0.0
    private var swapStart = 0.0

    var autoDismissDuration: TimeInterval = 5.0
    var scale: CGFloat = 1
    var largeText = false
    var hoverPause = true
    var keepOpenForDemo: Bool = false

    private var onSlide: ((EggPresentation) -> Void)?
    private var automaticEggs = false
    private var interval = 3
    func show(result: MatchResult) {
        automaticEggs = false
        onSlide = nil
        present(result, [])
    }
    func show(
        eggs: [EggPresentation], interval: Int, automatic: Bool, onDisplay: @escaping (EggPresentation) -> Void
    ) {
        guard let first = eggs.first else { return }
        self.interval = interval
        automaticEggs = automatic
        onSlide = onDisplay
        present(nil, eggs)
        onDisplay(first)
    }
    func dismissAutomaticEggs() {
        if automaticEggs { dismissEgg() }
    }
    func dismissEgg() {
        if viewModel.egg != nil { dismiss() }
    }
    private func select(_ index: Int) {
        if !viewModel.slides.isEmpty {
            timeline.select(index)
            updatePage()
        } else {
            viewModel.selectedIndex = index
            timeline.show(seconds: duration, replacing: true)
        }
    }
    private func updatePage() {
        guard viewModel.slides.indices.contains(timeline.page), timeline.page != viewModel.selectedIndex else {
            return
        }
        viewModel.selectedIndex = timeline.page
        onSlide?(viewModel.slides[timeline.page])
    }
    private func present(_ result: MatchResult?, _ slides: [EggPresentation]) {
        let egg = slides.first
        let replacing = isVisible

        let targetScreen = activeScreen()
        let metrics = ScreenMetrics(
            frame: targetScreen.frame,
            visibleFrame: targetScreen.visibleFrame,
            safeAreaTop: targetScreen.safeAreaInsets.top,
            auxiliaryTopLeft: targetScreen.auxiliaryTopLeftArea,
            auxiliaryTopRight: targetScreen.auxiliaryTopRightArea
        )

        let hasHeader = result?.isFormula == true || (result?.hits.count ?? 0) > 1
        let width: CGFloat = egg != nil ? 488 : (largeText ? 632 : 564)
        let factor = min(scale, (metrics.frame.width - 24) / width)
        let contentWidth = width * factor
        let contentHeight: CGFloat = (egg != nil ? 229 : ((hasHeader ? 192 : 156) + (largeText ? 23 : 0))) * factor

        let placement = NotchLayout.computePlacement(
            screen: metrics,
            contentWidth: contentWidth,
            contentHeight: contentHeight,
            wingPadding: 0
        )

        let panel = ensurePanel(frame: placement.windowFrame)
        guard let canvas = panel.contentView else { return }
        outgoing?.removeFromSuperview()
        outgoing = replacing ? current : nil
        panel.setFrame(placement.windowFrame, display: false)
        let model = NotchViewModel()
        model.scale = factor
        model.largeText = largeText
        model.topContentInset = placement.topContentInset / factor
        model.slides = slides
        model.matchResult = result
        viewModel = model
        let host = NSHostingView(
            rootView: NotchCardView(
                viewModel: model,
                onDismiss: { [weak self, weak model] in
                    guard let self, self.viewModel === model else { return }
                    self.dismiss()
                },
                onSelectHit: { [weak self, weak model] index in
                    guard let self, self.viewModel === model else { return }
                    self.select(index)
                }))
        host.sizingOptions = []
        host.frame = canvas.bounds
        host.wantsLayer = true
        host.alphaValue = replacing ? 0 : 1
        current = host
        canvas.addSubview(host)
        host.layoutSubtreeIfNeeded()
        swapStart = ProcessInfo.processInfo.systemUptime
        lastTick = swapStart
        timeline.show(seconds: duration, replacing: replacing, pages: slides.count)
        if !replacing { panel.alphaValue = 0 }
        panel.orderFrontRegardless()
        scheduleClock(animated: true)
    }

    private var duration: Double {
        if viewModel.slides.count > 1 { return Double(interval) }
        return viewModel.egg.map { Double($0.item.seconds) } ?? max(2, autoDismissDuration)
    }

    func dismiss() {
        guard isVisible else { return }
        automaticEggs = false
        timeline.close()
        scheduleClock(animated: true)
    }

    private func scheduleClock(animated: Bool) {
        let interval = animated ? 1.0 / 60.0 : 0.05
        if clock?.timeInterval == interval { return }
        clock?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.render() }
        }
        clock = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func render() {
        guard let panel else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let inside =
            (hoverPause || viewModel.slides.count > 1)
            && panel.frame.insetBy(dx: 12, dy: 0).contains(NSEvent.mouseLocation)
        timeline.tick(now - lastTick, pointerInside: inside, hold: keepOpenForDemo)
        lastTick = now
        if timeline.finished {
            clock?.invalidate()
            clock = nil
            panel.orderOut(nil)
            current?.removeFromSuperview()
            current = nil
            outgoing?.removeFromSuperview()
            outgoing = nil
            viewModel = NotchViewModel()
            onSlide = nil
            automaticEggs = false
            return
        }
        updatePage()
        if timeline.hovered != viewModel.isHovering { viewModel.isHovering = timeline.hovered }
        if timeline.fraction != viewModel.progress { viewModel.progress = timeline.fraction }
        let t = timeline.opacity
        let alpha = t * t * (3 - 2 * t)
        if panel.alphaValue != alpha { panel.alphaValue = alpha }
        let offset = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : (1 - alpha) * 6
        current?.setFrameOrigin(NSPoint(x: 0, y: offset))
        if let old = outgoing {
            let portion = min(1, (now - swapStart) / CardTimeline.swap)
            current?.alphaValue = portion
            let x = (panel.frame.width - old.frame.width) / 2
            old.setFrameOrigin(NSPoint(x: x, y: panel.frame.height - old.frame.height + offset))
            old.alphaValue = 1 - portion
            if portion >= 1 {
                old.removeFromSuperview()
                outgoing = nil
            }
        }
        scheduleClock(animated: timeline.leaving || t < 1 || outgoing != nil)
    }

    private func ensurePanel(frame: CGRect) -> NonActivatingNotchPanel {
        if let existing = panel {
            return existing
        }

        let newPanel = NonActivatingNotchPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.isFloatingPanel = true
        newPanel.hidesOnDeactivate = false
        newPanel.backgroundColor = .clear
        newPanel.isOpaque = false
        newPanel.hasShadow = false
        newPanel.ignoresMouseEvents = false
        newPanel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let canvas = NSView(frame: NSRect(origin: .zero, size: frame.size))
        canvas.wantsLayer = true
        canvas.layer?.backgroundColor = NSColor.clear.cgColor
        newPanel.contentView = canvas
        panel = newPanel
        return newPanel
    }

    private func activeScreen() -> NSScreen {
        let mouseLocation = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
            return screen
        }
        return NSScreen.main ?? NSScreen.screens[0]
    }
}
