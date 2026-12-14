import AppKit
import ApplicationServices
import Carbon.HIToolbox
import SymbolNotchCore

private let selectionChanged = Notification.Name("SymbolNotch.AXSelectionChanged")

/// Use public AX notifications, not a keyboard tap or synthetic Cmd+C. Mouse-up is a fallback
/// for applications that expose AXSelectedText but do not send change notifications.
@MainActor
final class SelectionMonitor {
    var onSelection: ((String) -> Void)?
    var onPermission: ((Bool) -> Void)?
    var delayMS = 300
    var eggTextLimit: Int?
    private var permissionTimer: Timer?
    private var observer: AXObserver?
    private var currentPID: pid_t?
    private var mouse: Any?
    private var pending: Task<Void, Never>?
    private var generation = 0
    private var running = false
    private var trusted = false

    func setActive(_ active: Bool) {
        guard active != running else { return }
        running = active
        if active {
            let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.checkPermission() }
            }
            timer.tolerance = 0.3
            permissionTimer = timer
            RunLoop.main.add(timer, forMode: .common)
            checkPermission()
        } else {
            permissionTimer?.invalidate()
            permissionTimer = nil
            detach()
            trusted = false
        }
    }

    func checkPermission() {
        guard running else { return }
        let allowed = AXIsProcessTrusted()
        onPermission?(allowed)
        guard allowed != trusted else { return }
        trusted = allowed
        if !allowed {
            detach()
            return
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(changed(_:)), name: selectionChanged, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(frontChanged(_:)), name: NSWorkspace.didActivateApplicationNotification,
            object: nil)
        mouse = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            MainActor.assumeIsolated { self?.schedule() }
        }
        frontChanged(nil)
    }

    func invalidatePending() {
        pending?.cancel()
        pending = nil
        generation &+= 1
    }

    private func detach() {
        invalidatePending()
        if let mouse {
            NSEvent.removeMonitor(mouse)
            self.mouse = nil
        }
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self, name: selectionChanged, object: nil)
        removeObserver()
    }
    private func removeObserver() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        currentPID = nil
    }

    @objc private func frontChanged(_ note: Notification?) {
        invalidatePending()
        removeObserver()
        guard running, trusted, let app = NSWorkspace.shared.frontmostApplication,
            app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { return }
        let bundle = (app.bundleIdentifier ?? "").lowercased()
        guard
            !["1password", "bitwarden", "keychainaccess", "com.apple.passwords", "keepass", "dashlane"].contains(
                where: bundle.contains)
        else { return }
        let pid = app.processIdentifier
        currentPID = pid
        var watcher: AXObserver?
        let status = AXObserverCreate(
            pid,
            { _, element, _, _ in
                var sender: pid_t = 0
                if AXUIElementGetPid(element, &sender) == .success {
                    NotificationCenter.default.post(name: selectionChanged, object: NSNumber(value: sender))
                }
            }, &watcher)
        guard status == .success, let watcher else { return }
        let application = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(application, 0.12)
        guard
            AXObserverAddNotification(watcher, application, kAXSelectedTextChangedNotification as CFString, nil)
                == .success
        else { return }
        observer = watcher
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(watcher), .commonModes)
    }
    @objc private func changed(_ note: Notification) {
        guard let currentPID, (note.object as? NSNumber)?.int32Value == currentPID else { return }
        schedule()
    }
    private func schedule() {
        invalidatePending()
        guard running, trusted, let pid = currentPID, !IsSecureEventInputEnabled() else { return }
        let ticket = generation
        let delay = delayMS
        pending = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(delay)) } catch { return }
            guard let self, self.stillValid(pid, ticket) else { return }
            let limit = self.eggTextLimit
            let query = Task.detached(priority: .userInitiated) { Self.selectedText(pid, limit: limit) }
            let text = await withTaskCancellationHandler {
                await query.value
            } onCancel: {
                query.cancel()
            }
            guard let text, self.stillValid(pid, ticket) else { return }
            self.onSelection?(text)
        }
    }
    private func stillValid(_ pid: pid_t, _ ticket: Int) -> Bool {
        running && trusted && generation == ticket && currentPID == pid && NSEvent.pressedMouseButtons == 0
            && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
            && !IsSecureEventInputEnabled() && AXIsProcessTrusted()
    }
    nonisolated private static func selectedText(_ pid: pid_t, limit: Int?) -> String? {
        func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            guard !Task.isCancelled else { return nil }
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
            return value
        }
        guard !Task.isCancelled, AXIsProcessTrusted(), !IsSecureEventInputEnabled() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.14)
        guard let ref = attribute(app, kAXFocusedUIElementAttribute), CFGetTypeID(ref) == AXUIElementGetTypeID()
        else { return nil }
        let focus = ref as! AXUIElement
        AXUIElementSetMessagingTimeout(focus, 0.14)
        var owner: pid_t = 0
        guard AXUIElementGetPid(focus, &owner) == .success, owner == pid,
            attribute(focus, kAXSubroleAttribute) as? String != kAXSecureTextFieldSubrole,
            attribute(focus, "AXProtectedContent") as? Bool != true
        else { return nil }
        if let range = attribute(focus, kAXSelectedTextRangeAttribute), CFGetTypeID(range) == AXValueGetTypeID() {
            var r = CFRange()
            if AXValueGetValue(range as! AXValue, .cfRange, &r),
                !(1...TriggerPolicy.maxInputBytes).contains(r.length)
            {
                return nil
            }
        }
        guard !IsSecureEventInputEnabled(), let raw = attribute(focus, kAXSelectedTextAttribute) as? String else {
            return nil
        }
        return TriggerPolicy.selectedText(
            raw, secure: IsSecureEventInputEnabled(), limit: limit ?? 40, allowLines: limit != nil)
    }
}
