import AppKit
import AVFoundation
import CoreGraphics
import QuartzCore
import WebKit

// MARK: - User Configuration (~/.config/antigravity-neko/config.json)

struct LauncherConfig: Codable {
    var soundEnabled: Bool = false
    var volume: Float = 0.72
    var customVideoPath: String? = nil
    var maxHandoffWaitSec: Double = 2.5
    var handoffLeadSec: Double = 0.55
    var extraArgs: [String] = []

    init() {}

    enum CodingKeys: String, CodingKey {
        case soundEnabled, volume, customVideoPath, maxHandoffWaitSec, handoffLeadSec, extraArgs
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        soundEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? false
        let rawVol = try c.decodeIfPresent(Float.self, forKey: .volume) ?? 0.72
        volume = min(1.0, max(0.0, rawVol))
        customVideoPath = try c.decodeIfPresent(String.self, forKey: .customVideoPath)
        let rawWait = try c.decodeIfPresent(Double.self, forKey: .maxHandoffWaitSec) ?? 2.5
        maxHandoffWaitSec = min(10.0, max(0.0, rawWait))
        let rawLead = try c.decodeIfPresent(Double.self, forKey: .handoffLeadSec) ?? 0.55
        handoffLeadSec = min(2.0, max(0.0, rawLead))
        extraArgs = try c.decodeIfPresent([String].self, forKey: .extraArgs) ?? []
    }
}

func sanitizeMascotId(_ raw: String) -> String {
    let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let valid = lower.range(of: "^[a-z0-9_-]+$", options: .regularExpression) != nil
    return valid ? lower : "neon"
}

func loadUserConfig() -> LauncherConfig {
    let args = CommandLine.arguments
    var cfg = LauncherConfig()
    let configURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/antigravity-neko/config.json")
    if let data = try? Data(contentsOf: configURL),
       let decoded = try? JSONDecoder().decode(LauncherConfig.self, from: data) {
        cfg = decoded
    }
    if args.contains("--sound") { cfg.soundEnabled = true }
    if args.contains("--mute")  { cfg.soundEnabled = false }
    if let idx = args.firstIndex(of: "--video"), idx + 1 < args.count {
        cfg.customVideoPath = args[idx + 1]
    }
    return cfg
}

func loadActiveMascotId() -> String {
    let args = CommandLine.arguments
    if let idx = args.firstIndex(of: "--mascot"), idx + 1 < args.count {
        return sanitizeMascotId(args[idx + 1])
    }
    if let resURL = Bundle.main.resourceURL {
        let txt = resURL.appendingPathComponent("mascot.txt")
        if let raw = try? String(contentsOf: txt, encoding: .utf8) {
            return sanitizeMascotId(raw)
        }
    }
    return "neon"
}

func resolveVideoURL(config: LauncherConfig, mascotId: String) -> URL? {
    if let custom = config.customVideoPath, !custom.isEmpty {
        let expanded = (custom as NSString).expandingTildeInPath
        let u = URL(fileURLWithPath: expanded)
        if FileManager.default.fileExists(atPath: u.path) { return u }
    }
    guard let resURL = Bundle.main.resourceURL else { return nil }
    let candidates = [
        resURL.appendingPathComponent("videos/trio.mp4"),
        resURL.appendingPathComponent("videos/\(mascotId).mp4")
    ]
    for url in candidates where FileManager.default.fileExists(atPath: url.path) {
        return url
    }
    return nil
}

func resolveTrioArtFilename() -> String? {
    guard let resURL = Bundle.main.resourceURL else { return nil }
    for name in ["trio.png", "trio.jpg", "trio.jpeg", "trio.webp"] {
        if FileManager.default.fileExists(atPath: resURL.appendingPathComponent(name).path) {
            return name
        }
    }
    return nil
}

// MARK: - macOS Live-Window Handoff Detector (PID-First & Multi-Monitor Safe)

func findAntigravityMainWindowFrame() -> NSRect? {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let infoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
        return nil
    }
    let selfPID = ProcessInfo.processInfo.processIdentifier
    let targetPIDs = Set(
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.antigravity")
            .map { $0.processIdentifier }
    )
    let primaryScreen = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first
    let primaryHeight = primaryScreen?.frame.height ?? 900

    var bestRect: NSRect?
    var bestArea: CGFloat = 0

    for item in infoList {
        let ownerPID = (item[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? -1
        if ownerPID == selfPID { continue }

        let matchesTarget: Bool
        if !targetPIDs.isEmpty {
            matchesTarget = targetPIDs.contains(ownerPID)
        } else {
            let owner = (item[kCGWindowOwnerName as String] as? String ?? "").lowercased()
            matchesTarget = owner == "antigravity"
        }
        guard matchesTarget else { continue }

        let layer = item[kCGWindowLayer as String] as? Int ?? 0
        guard layer == 0 else { continue }
        guard let boundsDict = item[kCGWindowBounds as String] as? NSDictionary,
              let cgRect = CGRect(dictionaryRepresentation: boundsDict) else { continue }
        guard cgRect.width >= 480 && cgRect.height >= 320 else { continue }

        let area = cgRect.width * cgRect.height
        if area > bestArea {
            bestArea = area
            let appKitY = primaryHeight - cgRect.origin.y - cgRect.height
            bestRect = NSRect(x: cgRect.origin.x, y: appKitY, width: cgRect.width, height: cgRect.height)
        }
    }
    return bestRect
}

// MARK: - Key-Aware Borderless Window

final class BootWindow: NSWindow {
    var onSkip: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 || event.keyCode == 36 || event.keyCode == 49 {
            onSkip?()
        } else {
            super.keyDown(with: event)
        }
    }
}

// MARK: - Video Backing View (Layer 0)

final class VideoBackingView: NSView {
    let playerLayer = AVPlayerLayer()

    init(frame: NSRect, player: AVPlayer) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 22
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor(calibratedRed: 0.03, green: 0.04, blue: 0.09, alpha: 1.0).cgColor

        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        playerLayer.frame = bounds
        playerLayer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
        layer?.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }
}

// MARK: - Hybrid Launcher Delegate

final class NekoBootDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    private var window: BootWindow?
    private var webView: WKWebView?
    private var videoView: VideoBackingView?
    private var avPlayer: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var failObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    private var audioPlayer: AVAudioPlayer?
    private var speechSynth: AVSpeechSynthesizer?
    private var handoffTimer: Timer?

    private var hasVideo = false
    private var videoStarted = false
    private var isClosing = false
    private var handoffRequested = false

    private let previewOnly = CommandLine.arguments.contains("--preview")
    private let config = loadUserConfig()
    private let mascotId = loadActiveMascotId()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !previewOnly {
            DispatchQueue.global(qos: .userInitiated).async {
                self.launchAntigravity()
            }
        }

        let screenFrame = NSScreen.main?.visibleFrame
            ?? NSScreen.screens.first?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width: CGFloat = min(960, screenFrame.width * 0.78)
        let height: CGFloat = round(width * 9.0 / 16.0)
        let origin = CGPoint(
            x: screenFrame.midX - width / 2,
            y: screenFrame.midY - height / 2
        )

        let win = BootWindow(
            contentRect: NSRect(origin: origin, size: CGSize(width: width, height: height)),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = true
        win.level = .floating
        win.collectionBehavior = [.canJoinAllSpaces, .transient]
        win.isMovableByWindowBackground = true
        win.alphaValue = 0.0
        win.onSkip = { [weak self] in self?.finishImmediately() }
        self.window = win

        let rootContainer = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        rootContainer.wantsLayer = true
        rootContainer.layer?.cornerRadius = 22
        rootContainer.layer?.masksToBounds = true
        rootContainer.layer?.backgroundColor = NSColor(calibratedRed: 0.03, green: 0.04, blue: 0.09, alpha: 1.0).cgColor
        win.contentView = rootContainer

        if let videoURL = resolveVideoURL(config: config, mascotId: mascotId) {
            hasVideo = true
            setupPreloadedVideoLayer(in: rootContainer, videoURL: videoURL)
        }

        setupWebOverlay(in: rootContainer)

        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) { [weak self] in
            self?.finishImmediately()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        cleanupObservers()
    }

    private func setupPreloadedVideoLayer(in container: NSView, videoURL: URL) {
        let item = AVPlayerItem(url: videoURL)
        let player = AVPlayer(playerItem: item)
        player.isMuted = !config.soundEnabled
        player.volume = config.volume * 0.65
        player.actionAtItemEnd = .pause
        self.avPlayer = player

        let videoView = VideoBackingView(frame: container.bounds, player: player)
        videoView.autoresizingMask = [.width, .height]
        videoView.isHidden = true
        container.addSubview(videoView)
        self.videoView = videoView

        statusObservation = item.observe(\.status, options: [.new]) { [weak self] observedItem, _ in
            if observedItem.status == .failed {
                DispatchQueue.main.async { self?.beginLiveWindowHandoff() }
            }
        }

        let interval = CMTime(seconds: 0.05, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] currentTime in
            guard let self = self, self.videoStarted, !self.handoffRequested, !self.isClosing else { return }
            let dur = CMTimeGetSeconds(item.duration)
            let cur = CMTimeGetSeconds(currentTime)
            if dur.isFinite && dur > 1.0 && cur >= (dur - self.config.handoffLeadSec) {
                self.beginLiveWindowHandoff()
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.beginLiveWindowHandoff()
        }

        failObserver = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.failedToPlayToEndTimeNotification,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.beginLiveWindowHandoff()
        }
    }

    private func setupWebOverlay(in container: NSView) {
        let userContent = WKUserContentController()
        userContent.add(self, name: "launcher")

        let webCfg = WKWebViewConfiguration()
        webCfg.userContentController = userContent
        webCfg.mediaTypesRequiringUserActionForPlayback = []

        let wv = WKWebView(frame: container.bounds, configuration: webCfg)
        wv.autoresizingMask = [.width, .height]
        wv.navigationDelegate = self
        wv.setValue(false, forKey: "drawsBackground")
        container.addSubview(wv)
        self.webView = wv

        if let resURL = Bundle.main.resourceURL {
            let htmlURL = resURL.appendingPathComponent("splash/index.html")
            wv.loadFileURL(htmlURL, allowingReadAccessTo: resURL)
        } else {
            finishImmediately()
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !isClosing else { return }
        let trioFile = resolveTrioArtFilename()
        let payload: [String: Any] = [
            "mascot": mascotId,
            "hasVideo": hasVideo,
            "trioFile": trioFile ?? "",
            "soundEnabled": config.soundEnabled,
            "volume": config.volume
        ]
        if let jsonData = try? JSONSerialization.data(withJSONObject: payload),
           let jsonStr = String(data: jsonData, encoding: .utf8) {
            webView.evaluateJavaScript("window.__bootSequence(\(jsonStr));") { [weak self] _, _ in
                guard let self = self, !self.isClosing, let win = self.window else { return }
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.26
                    ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    win.animator().alphaValue = 1.0
                }
            }
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard !isClosing, let body = message.body as? String else { return }
        switch body {
        case "skip":
            finishImmediately()
        case "start-video":
            if hasVideo, !videoStarted {
                videoStarted = true
                if avPlayer?.currentItem?.status == .failed {
                    beginLiveWindowHandoff()
                } else {
                    videoView?.isHidden = false
                    avPlayer?.play()
                }
            }
        case "speak-jiqi":
            if config.soundEnabled { playJiqiVoice() }
        case "handoff-ready":
            beginLiveWindowHandoff()
        default:
            break
        }
    }

    private func playJiqiVoice() {
        guard !isClosing else { return }
        if let resURL = Bundle.main.resourceURL {
            for ext in ["wav", "mp3", "m4a", "aiff"] {
                let clip = resURL.appendingPathComponent("audio/jiqi.\(ext)")
                if FileManager.default.fileExists(atPath: clip.path),
                   let p = try? AVAudioPlayer(contentsOf: clip) {
                    p.volume = config.volume
                    p.play()
                    self.audioPlayer = p
                    return
                }
            }
        }
        let synth = AVSpeechSynthesizer()
        let utterance = AVSpeechUtterance(string: "极其~")
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.pitchMultiplier = 1.32
        utterance.rate = 0.48
        utterance.volume = min(1.0, config.volume)
        self.speechSynth = synth
        synth.speak(utterance)
    }

    private func beginLiveWindowHandoff() {
        guard !handoffRequested, !isClosing else { return }
        handoffRequested = true

        if previewOnly {
            performHandoffTransition(targetFrame: nil)
            return
        }

        let startWait = Date()
        handoffTimer = Timer.scheduledTimer(withTimeInterval: 0.10, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            if let realFrame = findAntigravityMainWindowFrame() {
                timer.invalidate()
                self.handoffTimer = nil
                self.performHandoffTransition(targetFrame: realFrame)
            } else if Date().timeIntervalSince(startWait) >= self.config.maxHandoffWaitSec {
                timer.invalidate()
                self.handoffTimer = nil
                self.performHandoffTransition(targetFrame: nil)
            }
        }
        handoffTimer?.fire()
    }

    private func performHandoffTransition(targetFrame: NSRect?) {
        guard !isClosing else { return }
        isClosing = true

        guard let win = window else {
            cleanupObservers()
            NSApp.terminate(nil)
            return
        }

        let matched = targetFrame != nil
        webView?.evaluateJavaScript("window.__triggerHandoff(\(matched ? "true" : "false"));", completionHandler: nil)

        let finalFrame: NSRect
        if let target = targetFrame {
            let cur = win.frame
            finalFrame = NSRect(
                x: cur.origin.x + (target.origin.x - cur.origin.x) * 0.42,
                y: cur.origin.y + (target.origin.y - cur.origin.y) * 0.42,
                width: cur.width + (target.width - cur.width) * 0.42,
                height: cur.height + (target.height - cur.height) * 0.42
            )
        } else {
            finalFrame = win.frame.insetBy(dx: -26, dy: -15)
        }

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.40
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
            win.animator().setFrame(finalFrame, display: true)
            win.animator().alphaValue = 0.0
        }, completionHandler: {
            if !self.previewOnly {
                if let agy = NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.antigravity").first {
                    if #available(macOS 14.0, *) {
                        NSApp.yieldActivation(to: agy)
                        agy.activate()
                    } else {
                        agy.activate(options: [.activateIgnoringOtherApps])
                    }
                }
            }
            self.cleanupObservers()
            NSApp.terminate(nil)
        })
    }

    private func finishImmediately() {
        guard !isClosing else { return }
        isClosing = true
        avPlayer?.pause()
        audioPlayer?.stop()
        speechSynth?.stopSpeaking(at: .immediate)

        guard let win = window else {
            cleanupObservers()
            NSApp.terminate(nil)
            return
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            win.animator().alphaValue = 0.0
        }, completionHandler: {
            self.cleanupObservers()
            NSApp.terminate(nil)
        })
    }

    private func cleanupObservers() {
        handoffTimer?.invalidate()
        handoffTimer = nil
        statusObservation?.invalidate()
        statusObservation = nil
        if let obs = timeObserver {
            avPlayer?.removeTimeObserver(obs)
            timeObserver = nil
        }
        if let endObs = endObserver {
            NotificationCenter.default.removeObserver(endObs)
            endObserver = nil
        }
        if let failObs = failObserver {
            NotificationCenter.default.removeObserver(failObs)
            failObserver = nil
        }
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "launcher")
        webView?.navigationDelegate = nil
    }

    private func runOpen(arguments: [String]) -> Int32 {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = arguments
        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus
        } catch {
            fputs("[AntigravityNekoLauncher] Failed to launch /usr/bin/open: \(error)\n", stderr)
            return -1
        }
    }

    private func launchAntigravity() {
        var tail = ["--args", "--remote-debugging-port=0"]
        tail.append(contentsOf: config.extraArgs)
        let status = runOpen(arguments: ["-b", "com.google.antigravity"] + tail)
        if status != 0 {
            _ = runOpen(arguments: ["-a", "Antigravity"] + tail)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = NekoBootDelegate()
app.delegate = delegate
app.run()
