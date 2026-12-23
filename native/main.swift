// Mochi Terminal: a window showing index.html, connected to the user's shell.
import Cocoa
import WebKit

let resources = Bundle.main.resourceURL!

// MARK: the shell, running on a pseudo-terminal
final class Shell {
  private var master: Int32 = -1
  private var pid: pid_t = 0
  private let writes = DispatchQueue(label: "shell.write")

  init?(cols: Int, rows: Int, onData: @escaping (Data, @escaping () -> Void) -> Void, onExit: @escaping () -> Void) {
    var slave: Int32 = -1
    var size = winsize(ws_row: UInt16(rows), ws_col: UInt16(cols), ws_xpixel: 0, ws_ypixel: 0)
    var name = [CChar](repeating: 0, count: 1024)
    guard openpty(&master, &slave, &name, nil, &size) == 0 else { return nil }
    _ = fcntl(master, F_SETFD, FD_CLOEXEC)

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

    // a new session whose first opened terminal becomes its controlling terminal
    var actions: posix_spawn_file_actions_t?
    posix_spawn_file_actions_init(&actions)
    posix_spawn_file_actions_addopen(&actions, 0, name, O_RDWR, 0)
    posix_spawn_file_actions_adddup2(&actions, 0, 1)
    posix_spawn_file_actions_adddup2(&actions, 0, 2)
    posix_spawn_file_actions_addchdir_np(&actions, NSHomeDirectory())
    var attributes: posix_spawnattr_t?
    posix_spawnattr_init(&attributes)
    var defaults = sigset_t(); sigfillset(&defaults)
    var mask = sigset_t(); sigemptyset(&mask)
    posix_spawnattr_setsigdefault(&attributes, &defaults)
    posix_spawnattr_setsigmask(&attributes, &mask)
    posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETSID | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_CLOEXEC_DEFAULT))

    let argv: [UnsafeMutablePointer<CChar>?] = [strdup(path), strdup("-l"), nil]
    let envp: [UnsafeMutablePointer<CChar>?] = env.map { strdup("\($0.key)=\($0.value)") } + [nil]
    let status = posix_spawn(&pid, path, &actions, &attributes, argv, envp)
    (argv + envp).forEach { free($0) }
    posix_spawn_file_actions_destroy(&actions)
    posix_spawnattr_destroy(&attributes)
    close(slave)
    guard status == 0 else { close(master); return nil }

    let fd = master, child = pid
    Thread.detachNewThread {
      var buffer = [UInt8](repeating: 0, count: 65536)
      let drawn = DispatchSemaphore(value: 0)
      while true {
        let count = read(fd, &buffer, buffer.count)
        if count <= 0 { break }
        onData(Data(buffer[0..<count])) { drawn.signal() }
        drawn.wait()                                             // don't outrun the screen
      }
      var result: Int32 = 0
      waitpid(child, &result, 0)
      close(fd)
      DispatchQueue.main.async(execute: onExit)
    }
  }

  func write(_ text: String) {
    let fd = master
    writes.async {
      var bytes = Array(text.utf8)[...]
      while !bytes.isEmpty {
        let n = bytes.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
        if n <= 0 { return }
        bytes = bytes.dropFirst(n)
      }
    }
  }

  func resize(cols: Int, rows: Int) {
    var size = winsize(ws_row: UInt16(rows), ws_col: UInt16(cols), ws_xpixel: 0, ws_ypixel: 0)
    _ = ioctl(master, 0x80087467 /* TIOCSWINSZ */, &size)
  }

  func stop() { kill(-pid, SIGHUP) }
}

// lets the window be dragged by its top bar
final class DragBar: NSView {
  override func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 { window?.performZoom(nil) } else { window?.performDrag(with: event) }
  }
}

final class App: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
  var window: NSWindow!
  var web: WKWebView!
  var shell: Shell?
  var generation = 0

  func applicationDidFinishLaunching(_ note: Notification) {
    let config = WKWebViewConfiguration()
    config.mediaTypesRequiringUserActionForPlayback = []
    // the only things the page is allowed to do with the real computer
    let bridge = """
      (() => {
        const send = (...message) => webkit.messageHandlers.shell.postMessage(message);
        let listener = () => {};
        window.shell = {
          start: (cols, rows) => send('start', cols, rows),
          write: data => send('input', data),
          resize: (cols, rows) => send('resize', cols, rows),
          onData: fn => listener = fn,
        };
        window.receive = base64 => listener(Uint8Array.from(atob(base64), c => c.charCodeAt(0)));
      })();
      """
    config.userContentController.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    config.userContentController.add(self, name: "shell")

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
    // covers the top bar except the settings button on the right
    let bar = DragBar(frame: NSRect(x: 0, y: content.bounds.height - 38, width: content.bounds.width - 48, height: 38))
    bar.autoresizingMask = [.width, .minYMargin]
    content.addSubview(bar)

    web.loadFileURL(resources.appendingPathComponent("index.html"), allowingReadAccessTo: resources)
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(web)
    NSApp.activate(ignoringOtherApps: true)
  }

  func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
    guard let body = message.body as? [Any], let kind = body.first as? String else { return }
    func size() -> (Int, Int)? {
      guard body.count == 3, let c = body[1] as? Int, let r = body[2] as? Int, (1...1000).contains(c), (1...1000).contains(r) else { return nil }
      return (c, r)
    }
    switch kind {
    case "start":
      guard let (cols, rows) = size() else { return }
      shell?.stop()                                              // a reload gets a fresh shell
      generation += 1
      let mine = generation
      shell = Shell(cols: cols, rows: rows, onData: { [weak self] data, done in
        DispatchQueue.main.async {
          guard let self, self.generation == mine else { return done() }
          self.web.evaluateJavaScript("receive('\(data.base64EncodedString())')") { _, _ in done() }
        }
      }, onExit: { [weak self] in
        if self?.generation == mine { self?.window.close() }
      })
    case "input": if body.count == 2, let text = body[1] as? String { shell?.write(text) }
    case "resize": if let (cols, rows) = size() { shell?.resize(cols: cols, rows: rows) }
    default: break
    }
  }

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

#if TESTING
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    let env = ProcessInfo.processInfo.environment
    guard let file = env["MOCHI_TEST"], let source = try? String(contentsOfFile: file, encoding: .utf8) else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
      // a real key press, as macOS would deliver it
      for type in [NSEvent.EventType.keyDown, .keyUp] {
        if let key = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: self.window.windowNumber,
                                      context: nil, characters: "l", charactersIgnoringModifiers: "l", isARepeat: false, keyCode: 37) {
          self.window.sendEvent(key)
        }
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
      webView.callAsyncJavaScript(source, arguments: [:], in: nil, in: .page) { result in
        print(result)
        webView.takeSnapshot(with: nil) { image, _ in
          if let out = env["MOCHI_SHOT"], let tiff = image?.tiffRepresentation,
             let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: out))
          }
          NSApp.terminate(nil)
        }
      }
    }
  }
#endif

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationWillTerminate(_ note: Notification) { shell?.stop() }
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
