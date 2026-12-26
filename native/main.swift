// Mochi Terminal: a native terminal drawn on the graphics chip, over a web page that holds
// the wallpaper, buddy, settings and sounds.
import Cocoa
import WebKit
import SwiftTerm

let resources = Bundle.main.resourceURL!

// MARK: the terminal, running the user's shell
final class MochiTerminal: LocalProcessTerminalView {
  private(set) var cursorShown = true
  override func showCursor(source: Terminal) { cursorShown = true; super.showCursor(source: source) }
  override func hideCursor(source: Terminal) { cursorShown = false; super.hideCursor(source: source) }
}

// holds the terminal; leaves a hole where the settings panel is, so the page shows and gets the clicks
final class TerminalHost: NSView {
  var hole: NSRect? {
    didSet {
      guard let hole else { layer?.mask = nil; return }
      let path = CGMutablePath()
      path.addRect(bounds)
      path.addRect(hole.intersection(bounds))
      let mask = CAShapeLayer()
      mask.path = path
      mask.fillRule = .evenOdd
      layer?.mask = mask
    }
  }
  override func hitTest(_ point: NSPoint) -> NSView? {
    if let hole, hole.contains(convert(point, from: superview)) { return nil }
    let hit = super.hitTest(point)
    return hit === self ? nil : hit
  }
}

// the sixteen standard colours programs ask for by number
let palette: [SwiftTerm.Color] = [
  0x2e3436, 0xcc0000, 0x4e9a06, 0xc4a000, 0x3465a4, 0x75507b, 0x06989a, 0xd3d7cf,
  0x555753, 0xef2929, 0x8ae234, 0xfce94f, 0x729fcf, 0xad7fa8, 0x34e2e2, 0xeeeeec,
].map { (rgb: Int) in
  SwiftTerm.Color(red: UInt16((rgb >> 16) & 255) * 257, green: UInt16((rgb >> 8) & 255) * 257, blue: UInt16(rgb & 255) * 257)
}

func color(_ hex: String) -> NSColor {
  let value = Int(hex.dropFirst(), radix: 16) ?? 0
  return NSColor(srgbRed: CGFloat((value >> 16) & 255) / 255, green: CGFloat((value >> 8) & 255) / 255,
                 blue: CGFloat(value & 255) / 255, alpha: 1)
}

// lets the window be dragged by its top bar
final class DragBar: NSView {
  override func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 { window?.performZoom(nil) } else { window?.performDrag(with: event) }
  }
}

final class App: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate, LocalProcessTerminalViewDelegate {
  var window: NSWindow!
  var web: WKWebView!
  var terminal: MochiTerminal!
  var host: TerminalHost!
  var started = false
  var lastCursor = ""

  func applicationDidFinishLaunching(_ note: Notification) {
    let config = WKWebViewConfiguration()
    config.mediaTypesRequiringUserActionForPlayback = []
    config.userContentController.add(self, name: "native")

    window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 650),
                      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                      backing: .buffered, defer: false)
    window.title = "Mochi Terminal"
    window.titlebarAppearsTransparent = true
    window.titleVisibility = .hidden
    window.minSize = NSSize(width: 600, height: 360)
    window.backgroundColor = NSColor(red: 0.08, green: 0.067, blue: 0.17, alpha: 1)
    window.appearance = NSAppearance(named: .darkAqua)
    window.isReleasedWhenClosed = false
    window.center()

    let content = window.contentView!
    web = WKWebView(frame: content.bounds, configuration: config)
    web.autoresizingMask = [.width, .height]
    web.navigationDelegate = self
    web.uiDelegate = self
    web.setValue(false, forKey: "drawsBackground")
    content.addSubview(web)

    var options = TerminalOptions.default
    options.scrollback = 5000
    options.cursorStyle = .steadyUnderline
    terminal = MochiTerminal(frame: content.bounds, font: NSFont(name: "Menlo", size: 14), options: options)
    terminal.processDelegate = self
    terminal.installColors(palette)
    terminal.subviews.compactMap { $0 as? NSScroller }.forEach { $0.isHidden = true }      // the trackpad scrolls
    terminal.lineSpacing = 1.3
    terminal.scrollSensitivity = 2           // lines moved per swipe: 1 is the system's own rate
    host = TerminalHost(frame: content.bounds)
    host.autoresizingMask = [.width, .height]
    host.wantsLayer = true
    host.isHidden = true                      // until the page says where the terminal goes
    host.addSubview(terminal)
    content.addSubview(host)
    terminal.getTerminal().registerOscHandler(code: 133) { [weak self] data in      // sent by shell/.zshrc when a command ends
      let text = String(decoding: data, as: UTF8.self)
      if text.hasPrefix("D;") { DispatchQueue.main.async { self?.page("mood(\(text == "D;0" ? "'happy', 1100" : "'sad', 1600"))") } }
    }

    // covers the top bar except the settings button on the right
    let bar = DragBar(frame: NSRect(x: 0, y: content.bounds.height - 38, width: content.bounds.width - 48, height: 38))
    bar.autoresizingMask = [.width, .minYMargin]
    content.addSubview(bar)

    web.loadFileURL(resources.appendingPathComponent("index.html"), allowingReadAccessTo: resources)
    window.makeKeyAndOrderFront(nil)
    try? terminal.setUseMetal(true)          // if the graphics chip can't be used, it draws the ordinary way
    window.makeFirstResponder(terminal)
    NSApp.activate(ignoringOtherApps: true)

    // the page needs key presses for sounds and the buddy, and clicks to close the settings
    NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { [weak self] event in
      self?.observe(event) ?? event
    }
    let follow = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.followCursor() }
    RunLoop.main.add(follow, forMode: .common)
  }

  func page(_ script: String) { web.evaluateJavaScript(script, completionHandler: nil) }

  func observe(_ event: NSEvent) -> NSEvent? {
    guard event.window === window else { return event }
    if event.type == .leftMouseDown {
      if host.hole != nil, host.hitTest(host.superview!.convert(event.locationInWindow, from: nil)) != nil { page("showPanel(false)") }
    } else if window.firstResponder === terminal, !event.modifierFlags.contains(.command) {
      if event.keyCode == 53, host.hole != nil { page("showPanel(false)"); return nil }
      page("nativeKey(\(event.keyCode == 36 || event.keyCode == 76))")
    }
    return event
  }

  func followCursor() {
    guard started else { return }
    let core = terminal.getTerminal()
    let at = core.getCursorLocation()
    let caret = terminal.caretFrame
    let line = core.getLine(row: at.y)?.translateToString(trimRight: true) ?? ""
    let scrolledAway = terminal.canScroll && terminal.scrollPosition < 0.999
    let x = terminal.frame.minX + caret.minX
    let y = host.bounds.height - terminal.frame.minY - caret.maxY
    let cursor = "nativeCursor(\(x), \(y), \(caret.height), \(line.count > at.x), \(scrolledAway || !terminal.cursorShown))"
    if cursor != lastCursor { lastCursor = cursor; page(cursor) }
  }

  // places the terminal where the page's layout has room for it
  func place(_ screen: [Double], panel: [Double], covered: Bool) {
    func rect(_ r: [Double]) -> NSRect { NSRect(x: r[0], y: Double(host.bounds.height) - r[1] - r[3], width: r[2], height: r[3]) }
    guard screen.count == 4, screen[2] > 0, screen[3] > 0 else { return }
    terminal.frame = rect(screen)
    host.hole = panel.count == 4 ? rect(panel) : nil
    host.isHidden = covered
    if covered { window.makeFirstResponder(web) }
    if !started { started = true; start() }
  }

  func start() {
    var env = ProcessInfo.processInfo.environment
    let path = env["SHELL"] ?? "/bin/zsh"
    env["TERM"] = "xterm-256color"
    env["COLORTERM"] = "truecolor"
    env["TERM_PROGRAM"] = "Mochi"
    if env["LANG"] == nil { env["LANG"] = "en_US.UTF-8" }        // apps opened from Finder have no locale
    if path.hasSuffix("zsh") {                                   // load our hook first, then the user's own settings
      env["MOCHI_ZDOTDIR"] = env["ZDOTDIR"] ?? NSHomeDirectory()
      env["ZDOTDIR"] = resources.appendingPathComponent("shell").path
    }
    terminal.startProcess(executable: path, args: ["-l"], environment: env.map { "\($0.key)=\($0.value)" },
                          currentDirectory: NSHomeDirectory())
  }

  func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
    guard let body = message.body as? [Any], let kind = body.first as? String else { return }
    switch kind {
    case "layout":
      guard body.count == 4, let screen = body[1] as? [Double], let panel = body[2] as? [Double], let covered = body[3] as? Bool else { return }
      place(screen, panel: panel, covered: covered)
    case "theme":
      guard body.count == 4, let fg = body[1] as? String, let bg = body[2] as? String, let accent = body[3] as? String else { return }
      terminal.nativeForegroundColor = color(fg)
      terminal.nativeBackgroundColor = color(bg)
      terminal.caretColor = color(accent)
      terminal.selectedTextBackgroundColor = color(accent).withAlphaComponent(0.35)
      terminal.backgroundOpacity = 0                             // the wallpaper shows through
    case "focus": window.makeFirstResponder(terminal)
    case "focusPage": window.makeFirstResponder(web)
    case "print": if body.count == 2, let text = body[1] as? String { terminal.feed(text: text + "\r\n") }
    default: break
    }
  }

  @objc func settings() { page("togglePanel()") }

  func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
  func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
  func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
  func processTerminated(source: TerminalView, exitCode: Int32?) { window.close() }

  // the window only ever shows our own page
  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    decisionHandler(action.request.url?.path == resources.appendingPathComponent("index.html").path ? .allow : .cancel)
  }

  // needed for the upload buttons
  func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.image]
    panel.beginSheetModal(for: window) { completionHandler($0 == .OK ? panel.urls : nil) }
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationWillTerminate(_ note: Notification) { if started { terminal.terminate() } }
}

// without an Edit menu, copy and paste shortcuts don't work
func menu() -> NSMenu {
  let main = NSMenu()
  func add(_ title: String, _ items: [(String, Selector, String)]) {
    let sub = NSMenu(title: title)
    for (label, action, key) in items { sub.addItem(withTitle: label, action: action, keyEquivalent: key) }
    let item = NSMenuItem()
    item.submenu = sub
    main.addItem(item)
  }
  add("Mochi Terminal", [("Hide Mochi Terminal", #selector(NSApplication.hide(_:)), "h"), ("Quit Mochi Terminal", #selector(NSApplication.terminate(_:)), "q")])
  add("Edit", [("Copy", #selector(NSText.copy(_:)), "c"), ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")])
  add("View", [("Settings…", #selector(App.settings), ",")])
  add("Window", [("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"), ("Close", #selector(NSWindow.performClose(_:)), "w")])
  return main
}

signal(SIGPIPE, SIG_IGN)
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.mainMenu = menu()
app.run()
