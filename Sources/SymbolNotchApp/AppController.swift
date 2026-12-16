import AppKit
import Combine
import SwiftUI
import SymbolNotchCore

@MainActor
final class AppController: NSObject, ObservableObject {
    private enum DefaultsKey {
        static let allowShortFormula = "SymbolNotch.allowShortFormula"
        static let displayDuration = "SymbolNotch.displayDuration"
    }

    private static let optionsKey = "SymbolNotch.eggOptions.v1"
    private var eggIndex = EggIndex([])
    private var eggPolicy = EggPolicy()
    @Published var eggOptions: EggOptions = {
        guard let data = UserDefaults.standard.data(forKey: AppController.optionsKey),
              let options = try? JSONDecoder().decode(EggOptions.self, from: data) else { return EggOptions() }
        return options.checked
    }() {
        didSet {
            guard eggOptions != oldValue else { return }
            if let data = try? JSONEncoder().encode(eggOptions) { UserDefaults.standard.set(data, forKey: Self.optionsKey) }
            notchController.dismissEgg()
            resetEggInput()
        }
    }
    private func resetEggInput() {
        eggPolicy = EggPolicy()
        selectionMonitor.eggTextLimit = eggsEnabled ? eggOptions.maxCharacters : nil
        selectionMonitor.invalidatePending()
        triggers = TriggerPolicy()
    }
    var pendingEggImport: URL?
    let updates = UpdateCenter()
    @Published var showingAbout = false
    @Published var showingEggs = false
    @Published var eggsEnabled = UserDefaults.standard.bool(forKey: "SymbolNotch.eggs.enabled") {
        didSet {
            UserDefaults.standard.set(eggsEnabled, forKey: "SymbolNotch.eggs.enabled")
            if !eggsEnabled { notchController.dismissEgg() }
            clipboardMonitor.syncChangeCount()
            resetEggInput()
        }
    }
    @Published private(set) var eggs = EggPack() {
        didSet {
            eggIndex = EggIndex(eggs.items)
            lastPicks = [:]
            resetEggInput()
        }
    }
    @Published private(set) var eggError: String?
    private var loadedEggs = false
    private var lastPicks = [UUID:Int]()
    var eggURL: URL { libraryURL.deletingLastPathComponent().appendingPathComponent("easter-eggs.json") }

    func loadEggs() {
        guard !loadedEggs else { return }
        do {
            if FileManager.default.fileExists(atPath: eggURL.path) { eggs = try EggPack.load(eggURL) }
            loadedEggs = true
            eggError = nil
        } catch { eggError = error.localizedDescription }
    }
    func saveEggs(_ pack: EggPack) throws {
        guard loadedEggs else { throw LibraryIssue("未能加载本机彩蛋，请检查原文件。") }
        let fm = FileManager.default
        let disk = try fm.fileExists(atPath: eggURL.path) ? EggPack.load(eggURL) : EggPack()
        guard disk == eggs else { throw LibraryIssue("彩蛋包在外部被修改，请重启应用再试。") }
        try fm.createDirectory(at: eggURL.deletingLastPathComponent(), withIntermediateDirectories:true)
        try pack.save(eggURL)
        notchController.dismissEgg()
        eggs = pack
        if eggs.items.isEmpty { eggsEnabled = false }
    }
    func previewEgg(_ item: Egg) { previewGroup([item], interval: eggOptions.interval) }
    func testEggs(_ text: String, options: EggOptions) -> [Egg] {
        EggPolicy().candidates(text, at: 0, options: options, in: eggIndex)
    }
    func previewGroup(_ items: [Egg], interval: Int, automatic: Bool = false) {
        let slides = items.compactMap { item -> EggPresentation? in
            guard let i = item.pick(except: lastPicks[item.id]) else { return nil }
            return EggPresentation(item: item, index: i)
        }
        notchController.show(eggs: slides, interval: interval, automatic: automatic) { [weak self] slide in
            self?.lastPicks[slide.item.id] = slide.index
            if automatic { self?.eggPolicy.didDisplay(slide.item.id, at: ProcessInfo.processInfo.systemUptime) }
        }
    }
    private var preferencesWindow: NSWindow?
    @Published private(set) var customEntries: [SymbolEntry] = []
    @Published var libraryError: String?
    @Published var cardScale = UserDefaults.standard.double(forKey: "SymbolNotch.scale") {
        didSet {
            UserDefaults.standard.set(cardScale, forKey: "SymbolNotch.scale")
            syncDisplay()
        }
    }
    @Published var largeText = UserDefaults.standard.bool(forKey: "SymbolNotch.largeText") {
        didSet {
            UserDefaults.standard.set(largeText, forKey: "SymbolNotch.largeText")
            syncDisplay()
        }
    }
    @Published var hoverPause = !UserDefaults.standard.bool(forKey: "SymbolNotch.ignoreHover") {
        didSet {
            UserDefaults.standard.set(!hoverPause, forKey: "SymbolNotch.ignoreHover")
            syncDisplay()
        }
    }
    private func syncDisplay() {
        notchController.scale = cardScale
        notchController.largeText = largeText
        notchController.hoverPause = hoverPause
    }
    @Published var isMonitoring = !UserDefaults.standard.bool(forKey: "SymbolNotch.paused") {
        didSet {
            UserDefaults.standard.set(!isMonitoring, forKey: "SymbolNotch.paused")
            syncTriggers()
        }
    }

    @Published var allowSQL = !UserDefaults.standard.bool(forKey: "SymbolNotch.sqlDisabled") {
        didSet { UserDefaults.standard.set(!allowSQL, forKey: "SymbolNotch.sqlDisabled") }
    }

    @Published var allowShortFormula: Bool {
        didSet {
            UserDefaults.standard.set(allowShortFormula, forKey: DefaultsKey.allowShortFormula)
        }
    }

    @Published var displayDuration: Double {
        didSet {
            UserDefaults.standard.set(displayDuration, forKey: DefaultsKey.displayDuration)
            notchController.autoDismissDuration = displayDuration
        }
    }

    @Published private(set) var catalog: [SymbolEntry] = SymbolCatalog.builtIn
    @Published private(set) var customStatusText: String?

    private var matcher: SymbolMatcher
    private let clipboardMonitor = ClipboardMonitor()
    private let notchController = NotchPanelController()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()

    private let libraryURL: URL
    init(libraryURL: URL = CustomSymbolStore.defaultConfigURL) {
        self.libraryURL = libraryURL
        let defaults = UserDefaults.standard
        if defaults.object(forKey: DefaultsKey.allowShortFormula) == nil {
            self.allowShortFormula = true
        } else {
            self.allowShortFormula = defaults.bool(forKey: DefaultsKey.allowShortFormula)
        }
        let savedDuration = defaults.double(forKey: DefaultsKey.displayDuration)
        self.displayDuration = savedDuration > 0 ? savedDuration : 5.0
        self.matcher = SymbolMatcher(entries: SymbolCatalog.builtIn)
        super.init()

        notchController.autoDismissDuration = displayDuration
        if ![0.88, 1, 1.18].contains(cardScale) { cardScale = 1 }
        syncDisplay()
        reloadCatalog()
        if eggsEnabled { loadEggs() }
        setupStatusBar()
        setupClipboardMonitor()
    }

    func start(demoText: String? = nil, keepOpen: Bool = false) {
        updates.start()
        notchController.keepOpenForDemo = keepOpen
        syncTriggers()

        if let demoText, !demoText.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                self?.previewSymbol(text: demoText)
            }
        }
    }

    func reloadCatalog() {
        let loaded = CustomSymbolStore.load(from: libraryURL)
        libraryError = loaded.errorMessage
        if let error = loaded.errorMessage {
            customStatusText = error
            return
        }
        customEntries = loaded.entries
        catalog = CustomSymbolStore.mergedCatalog(customEntries: loaded.entries)
        matcher = SymbolMatcher(entries: catalog)
        customStatusText = loaded.entries.isEmpty ? nil : "已加载 \(loaded.entries.count) 条自定义符号"
    }

    func commit(_ updates: [SymbolEntry], removing symbol: String? = nil) throws {
        if let libraryError { throw LibraryIssue(libraryError) }
        let changed = Set(updates.map(\.symbol))
        var next = customEntries.filter { $0.symbol != symbol && !changed.contains($0.symbol) }
        for entry in updates {
            if let issue = CustomSymbolStore.validationError(entry) { throw LibraryIssue(issue) }
            next.append(entry)
        }
        try CustomSymbolStore.save(next, replacing: customEntries, at: libraryURL)
        reloadCatalog()
        if let libraryError { throw LibraryIssue(libraryError) }
    }

    @objc func showAbout() {
        showingEggs = false
        showingAbout = true
        showSettings()
    }

    @objc func checkUpdates() {
        popover.performClose(nil)
        updates.check()
    }

    @objc func showSettings() {
        popover.performClose(nil)
        if preferencesWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 984, height: 642),
                styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = "符号岛 · SymbolNotch · 设置与符号库"
            window.isReleasedWhenClosed = false
            let host = NSHostingController(rootView: LibraryWindow(controller: self))
            host.sizingOptions = []
            window.contentViewController = host
            window.contentMinSize = NSSize(width: 840, height: 530)
            window.setContentSize(NSSize(width: 984, height: 642))
            window.center()
            window.setFrameAutosaveName("SymbolNotch.Library")
            preferencesWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        preferencesWindow?.makeKeyAndOrderFront(nil)
    }

    func openCustomDictionary() {
        do {
            try CustomSymbolStore.ensureTemplateFile(at: libraryURL)
            NSWorkspace.shared.open(libraryURL)
            customStatusText = "已打开 ~/.config/SymbolNotch/custom-symbols.json"
        } catch {
            customStatusText = "创建词库文件失败：\(error.localizedDescription)"
        }
    }

    func previewSymbol(text: String) {
        if let result = matcher.match(text: text, allowShortFormula: true) {
            notchController.show(result: result)
        }
    }

    func previewEntry(_ entry: SymbolEntry) {
        let result = MatchResult(
            sourceText: entry.symbol,
            isFormula: false,
            hits: [SymbolHit(entry: entry)]
        )
        notchController.show(result: result)
    }

    func copyAndPreview(_ entry: SymbolEntry) {
        clipboardMonitor.copyFromApp(entry.symbol, suppressTrigger: true)
        previewEntry(entry)
    }

    func quit() {
        clipboardMonitor.stop()
        selectionMonitor.setActive(false)
        NSApplication.shared.terminate(nil)
    }

    private let selectionMonitor = SelectionMonitor()
    private var triggers = TriggerPolicy()
    @Published var copyEnabled = !UserDefaults.standard.bool(forKey: "SymbolNotch.copyOff") {
        didSet {
            UserDefaults.standard.set(!copyEnabled, forKey: "SymbolNotch.copyOff")
            syncTriggers()
        }
    }
    @Published var selectionEnabled = UserDefaults.standard.bool(forKey: "SymbolNotch.selection") {
        didSet {
            UserDefaults.standard.set(selectionEnabled, forKey: "SymbolNotch.selection")
            syncTriggers()
            if selectionEnabled && !selectionTrusted {
                let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
                _ = AXIsProcessTrustedWithOptions(options)
            }
        }
    }
    @Published private(set) var selectionTrusted = AXIsProcessTrusted()
    @Published var selectionDelay = [150, 300, 500, 800].first { $0 == UserDefaults.standard.integer(forKey: "SymbolNotch.selectionDelay") } ?? 300 {
        didSet {
            UserDefaults.standard.set(selectionDelay, forKey: "SymbolNotch.selectionDelay")
            selectionMonitor.invalidatePending()
            selectionMonitor.delayMS = selectionDelay
        }
    }
    var monitoringLabel: String {
        guard isMonitoring else { return "已暂停监听" }
        if selectionEnabled && selectionTrusted { return copyEnabled ? "复制与划词监听中" : "仅划词监听中" }
        if copyEnabled { return selectionEnabled ? "复制开启 · 划词待授权" : "正在监听剪贴板" }
        return selectionEnabled ? "划词待授权" : "未选择触发方式"
    }
    var monitoringActive: Bool { isMonitoring && (copyEnabled || (selectionEnabled && selectionTrusted)) }
    func refreshPermission() {
        let allowed = AXIsProcessTrusted()
        if allowed != selectionTrusted { selectionTrusted = allowed }
        selectionMonitor.checkPermission()
        updateStatusIcon()
    }
    private func syncTriggers() {
        triggers = TriggerPolicy()
        clipboardMonitor.isEnabled = isMonitoring && copyEnabled
        if clipboardMonitor.isEnabled { clipboardMonitor.start() } else { clipboardMonitor.stop() }
        selectionMonitor.eggTextLimit = eggsEnabled ? eggOptions.maxCharacters : nil
        selectionMonitor.delayMS = selectionDelay
        selectionMonitor.setActive(isMonitoring && selectionEnabled)
        if !monitoringActive { notchController.dismiss() }
        updateStatusIcon()
    }
    private func setupClipboardMonitor() {
        clipboardMonitor.onTextChange = { [weak self] in
            guard let self, self.eggsEnabled else { return }
            if self.eggPolicy.noteCopy(at: ProcessInfo.processInfo.systemUptime, options: self.eggOptions) {
                self.notchController.dismissAutomaticEggs()
            }
        }
        clipboardMonitor.onCopyText = { [weak self] text in self?.receive(text, from: .copy) }
        selectionMonitor.onSelection = { [weak self] text in self?.receive(text, from: .selection) }
        selectionMonitor.onPermission = { [weak self] allowed in
            guard let self, self.selectionTrusted != allowed else { return }
            self.selectionTrusted = allowed
            if !allowed { self.notchController.dismiss() }
            self.updateStatusIcon()
        }
    }
    private func receive(_ text: String, from source: TriggerSource) {
        guard isMonitoring, source == .copy ? copyEnabled : (selectionEnabled && selectionTrusted) else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let short = TriggerPolicy.fits(text, limit: 40)
        let result = short ? matcher.match(text: text, allowShortFormula: allowShortFormula, allowSQL: allowSQL) : nil
        // A broader substring match must never displace a real symbol or short formula.
        let hits = eggsEnabled ? eggPolicy.candidates(text, at: now, options: eggOptions, in: eggIndex) : []
        guard result != nil || !hits.isEmpty,
              triggers.accepts(text, source: source, at: now, cardVisible: notchController.isVisible) else { return }
        if let result, !hits.contains(where: { $0.keywords.map(Egg.key).contains(Egg.key(text)) }) {
            notchController.show(result: result)
        } else if !hits.isEmpty {
            previewGroup(hits, interval: eggOptions.interval, automatic: true)
        }
    }

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        if let button = item.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.toolTip = "符号岛 · SymbolNotch · 复制数学符号或 SQL，顶部弹出图解"
        }
        updateStatusIcon()

        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: MenuBarPopoverView(controller: self))
    }

    private func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        let title = monitoringActive ? "∪" : "∪̸"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 15, weight: .bold)
        ]
        button.attributedTitle = NSAttributedString(string: title, attributes: attrs)
        button.appearsDisabled = !monitoringActive
        button.toolTip = "符号岛 · SymbolNotch · " + monitoringLabel
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
