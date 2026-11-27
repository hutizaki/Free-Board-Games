// Free Board Games for Mac: the website in a native window, plus the one thing a
// browser cannot do — real trackpad haptics.
//
// Web pages have no way to drive a MacBook's Taptic Engine. This app loads the
// site in a WKWebView and exposes a message handler named "haptic"; a game calls
// window.webkit.messageHandlers.haptic.postMessage("notch") and the app plays
// the matching NSHapticFeedbackManager pattern. The trackpad only delivers a
// haptic while a finger is touching it, so these are felt while dragging, not
// during animations that run after the finger lifts.
//
// Deliberately not here: an Xcode project, a bundled copy of the site, or any
// third-party code. It loads the live site so a deploy updates the app too.
// Run with --url <address> to point it at a local dev server instead.

import AppKit
import WebKit

let siteURL: URL = {
    let args = CommandLine.arguments
    if let i = args.firstIndex(of: "--url"), i + 1 < args.count, let u = URL(string: args[i + 1]) { return u }
    return URL(string: "https://hutizaki.github.io/Free-Board-Games/")!
}()

@MainActor
final class HapticBridge: NSObject, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let kind = message.body as? String else { return }
        let pattern: NSHapticFeedbackManager.FeedbackPattern
        switch kind {
        case "notch", "tick": pattern = .alignment        // the lightest, crispest tap
        case "edge", "clunk", "land", "win", "miss", "buzz": pattern = .levelChange
        default: pattern = .generic
        }
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        if kind == "win" || kind == "land" {
            // A double tap reads as an award rather than a stop.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate {
    var window: NSWindow!
    var webView: WKWebView!
    let bridge = HapticBridge()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let config = WKWebViewConfiguration()
        config.userContentController.add(bridge, name: "haptic")
        // Lets a page tell that it can rely on haptics (it still works without this).
        config.userContentController.addUserScript(WKUserScript(
            source: "window.__nativeHaptics = true;", injectionTime: .atDocumentStart, forMainFrameOnly: false))
        config.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.title = "Free Board Games"
        window.titlebarAppearsTransparent = true
        window.minSize = NSSize(width: 380, height: 560)
        window.contentView = webView
        window.setFrameAutosaveName("FreeBoardGamesMain")
        window.center()
        window.makeKeyAndOrderFront(nil)

        buildMenu()
        webView.load(URLRequest(url: siteURL))
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // Links that leave the site open in the default browser, not in this window.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if let url = action.request.url, action.navigationType == .linkActivated,
           url.host != siteURL.host || !(url.path.hasPrefix(siteURL.path) || siteURL.host == "localhost") {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    // A page that cannot load shows why, instead of a blank window.
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let html = """
        <body style="font:16px -apple-system;background:#1a1410;color:#f4ead9;display:grid;place-items:center;height:90vh;margin:0">
        <div style="text-align:center"><h2>Can't reach Free Board Games</h2>
        <p style="color:#b9a68c">Check the internet connection, then press ⌘R.</p></div></body>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    // <input type="file"> (Dialed In's deck import) needs a native open panel.
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.beginSheetModal(for: window) { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    // window.open and target=_blank: open in the default browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { NSWorkspace.shared.open(url) }
        return nil
    }

    @objc func reload(_ sender: Any?) { webView.load(URLRequest(url: webView.url ?? siteURL)) }
    @objc func goHome(_ sender: Any?) { webView.load(URLRequest(url: siteURL)) }
    @objc func goBack(_ sender: Any?) { webView.goBack() }
    @objc func goForward(_ sender: Any?) { webView.goForward() }

    // Without an Edit menu, ⌘C/⌘V do nothing in a WKWebView's text fields.
    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Free Board Games", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Free Board Games", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Free Board Games", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem(); main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit

        let viewItem = NSMenuItem(); main.addItem(viewItem)
        let view = NSMenu(title: "View")
        view.addItem(withTitle: "Reload", action: #selector(reload(_:)), keyEquivalent: "r")
        view.addItem(withTitle: "All Games", action: #selector(goHome(_:)), keyEquivalent: "H")
        view.addItem(withTitle: "Back", action: #selector(goBack(_:)), keyEquivalent: "[")
        view.addItem(withTitle: "Forward", action: #selector(goForward(_:)), keyEquivalent: "]")
        view.addItem(.separator())
        view.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f").keyEquivalentModifierMask = [.command, .control]
        viewItem.submenu = view

        NSApp.mainMenu = main
    }
}

// Top-level code runs on the main thread; say so, so the main-actor delegate can be built here.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    app.run()
}
