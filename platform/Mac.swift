import Foundation
import AppKit
import AVFoundation

let args = CommandLine.arguments
let dir = URL(fileURLWithPath: args[0]).standardizedFileURL.deletingLastPathComponent()
let film = dir.appendingPathComponent("Intro.mp4")
let muteFile = dir.appendingPathComponent("mute")
let preview = args.contains("--preview")

// Accept the desktop apps, not the command line binary or Electron helper bundles.
func matches(_ url: URL?) -> Bool {
    guard let u = url, u.pathExtension == "app" else { return false }
    return ["codex.app", "chatgpt.app"].contains(u.lastPathComponent.lowercased())
}
struct StartGate {
    var seen = Set<pid_t>()
    mutating func accept(_ pid: pid_t) -> Bool { return seen.insert(pid).inserted }
}
if args.contains("--check") {
    var gate = StartGate()
    precondition(matches(URL(fileURLWithPath: "/Applications/Codex.app")))
    precondition(matches(URL(fileURLWithPath: "/Applications/ChatGPT.app")))
    precondition(!matches(URL(fileURLWithPath: "/Applications/Codex Helper.app")))
    precondition(!matches(URL(fileURLWithPath: "/usr/bin/codex")))
    precondition(gate.accept(23))
    precondition(!gate.accept(23))
    precondition(gate.accept(42))
    precondition(FileManager.default.fileExists(atPath: film.path))
    let asset = AVURLAsset(url: film)
    precondition(asset.isPlayable && abs(asset.duration.seconds - 5.6) < 0.05)
    print("Launch gate, app matching and AVFoundation playback asset checked.")
    exit(0)
}
final class FilmWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    var dismiss: (() -> Void)?
    var mute: (() -> Void)?
    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown { dismiss?(); return }
        if event.type == .keyDown {
            if event.keyCode == 53 || event.keyCode == 49 { dismiss?(); return }
            if event.charactersIgnoringModifiers?.lowercased() == "m" && !event.isARepeat { mute?(); return }
        }
        super.sendEvent(event)
    }
}
final class Welcome: NSObject, NSApplicationDelegate {
    var gate = StartGate()
    var window: FilmWindow?
    var player: AVPlayer?
    var boundary: Any?
    var timeout: Timer?
    func applicationDidFinishLaunching(_ notification: Notification) {
        if preview { play(); return }
        let ws = NSWorkspace.shared
        for app in ws.runningApplications where matches(app.bundleURL) {
            gate.seen.insert(app.processIdentifier)
        }
        ws.notificationCenter.addObserver(self, selector: #selector(activated(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        ws.notificationCenter.addObserver(self, selector: #selector(terminated(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
    }
    @objc func activated(_ n: Notification) {
        guard let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.activationPolicy == .regular, matches(app.bundleURL), gate.accept(app.processIdentifier) else { return }
        play()
    }
    @objc func terminated(_ n: Notification) {
        if let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
            gate.seen.remove(app.processIdentifier)
        }
    }
    func play() {
        guard window == nil, let screen = NSScreen.main else { return }
        let w = FilmWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.backgroundColor = .black
        w.level = .floating
        w.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .ignoresCycle]
        let p = AVPlayer(url: film)
        p.volume = 0.7
        p.isMuted = args.contains("--mute") || FileManager.default.fileExists(atPath: muteFile.path)
        let layer = AVPlayerLayer(player: p)
        layer.videoGravity = .resizeAspect
        w.contentView?.wantsLayer = true
        w.contentView?.layer = layer
        layer.frame = w.contentView!.bounds
        w.dismiss = { [weak self] in self?.finish() }
        w.mute = { [weak p] in
            guard let p = p else { return }
            p.isMuted.toggle()
            if p.isMuted { try? Data().write(to: muteFile) }
            else { try? FileManager.default.removeItem(at: muteFile) }
        }
        player = p
        window = w
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        NotificationCenter.default.addObserver(self, selector: #selector(ended(_:)), name: .AVPlayerItemDidPlayToEndTime, object: p.currentItem)
        boundary = p.addBoundaryTimeObserver(forTimes: [NSValue(time: CMTime(seconds: 5.23, preferredTimescale: 600))], queue: .main) { [weak w] in
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.35
                w?.animator().alphaValue = 0
            }
        }
        timeout = Timer.scheduledTimer(withTimeInterval: 9, repeats: false) { [weak self] _ in self?.finish() }
        p.play()
    }
    @objc func ended(_ n: Notification) { finish() }
    func finish() {
        timeout?.invalidate()
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: nil)
        if let observer = boundary { player?.removeTimeObserver(observer) }
        boundary = nil
        player?.pause()
        window?.orderOut(nil)
        window = nil
        player = nil
        if preview { NSApp.terminate(nil) }
        else { NSApp.hide(nil) }
    }
}
let app = NSApplication.shared
let delegate = Welcome()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
