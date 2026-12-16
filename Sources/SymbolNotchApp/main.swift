import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AppController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let args = CommandLine.arguments
        var demoText: String?
        var keepOpen = false

        if let demoIndex = args.firstIndex(of: "--demo"), args.indices.contains(demoIndex + 1) {
            demoText = args[demoIndex + 1]
        }
        if args.contains("--keep-open") {
            keepOpen = true
        }

        let appController = AppController()
        controller = appController
        let menu = NSMenu()
        let appMenu = NSMenu(title: "符号岛 · SymbolNotch")
        menu.addItem(withTitle: "符号岛 · SymbolNotch", action: nil, keyEquivalent: "").submenu = appMenu
        appMenu.addItem(withTitle: "关于与反馈…", action: #selector(AppController.showAbout), keyEquivalent: "")
            .target = appController
        appMenu.addItem(withTitle: "检查更新…", action: #selector(AppController.checkUpdates), keyEquivalent: "")
            .target = appController
        appMenu.addItem(withTitle: "设置与符号库…", action: #selector(AppController.showSettings), keyEquivalent: ",")
            .target = appController
        appMenu.addItem(
            withTitle: "退出符号岛", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "编辑")
        menu.addItem(withTitle: "编辑", action: nil, keyEquivalent: "").submenu = edit
        for (title, selectorName, key) in [
            ("撤销", "undo:", "z"), ("重做", "redo:", "Z"), ("剪切", "cut:", "x"), ("复制", "copy:", "c"),
            ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
        ] {
            edit.addItem(withTitle: title, action: Selector(selectorName), keyEquivalent: key)
        }
        edit.addItem(withTitle: "关闭", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        NSApp.mainMenu = menu
        appController.start(demoText: demoText, keepOpen: keepOpen)
        if let i = args.firstIndex(of: "--import-eggs"), args.indices.contains(i+1) {
            appController.pendingEggImport = URL(fileURLWithPath: args[i+1])
        }
        if args.contains("--eggs") || appController.pendingEggImport != nil {
            appController.showingEggs = true
            appController.showSettings()
        }
        if args.contains("--settings") { appController.showSettings() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        controller?.showSettings()
        return true
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
