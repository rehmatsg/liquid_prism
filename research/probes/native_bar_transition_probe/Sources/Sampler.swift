import SwiftUI
import UIKit

/// Launch-argument access shared by the scenes.
enum Args {
    static let all = ProcessInfo.processInfo.arguments
    static func value(_ key: String) -> String? {
        guard let i = all.firstIndex(of: key), i + 1 < all.count else { return nil }
        return all[i + 1]
    }
    static func flag(_ key: String) -> Bool { all.contains(key) }
    static var scene: String { value("--scene") ?? "same" }
    static var run: String { value("--run") ?? "manual" }
    static var dark: Bool { flag("--dark") }
    /// Also samples the rows of scroll views at most 320 pt wide (the sidebar list) and each view's rotation.
    static var rows: Bool { flag("--rows") }
}

/// Replaces non-finite numbers so JSONSerialization never raises.
func jsonSafe(_ value: Any) -> Any {
    switch value {
    case let d as Double: return d.isFinite ? d : NSNull()
    case let f as CGFloat: return f.isFinite ? Double(f) : NSNull()
    case let f as Float: return f.isFinite ? Double(f) : NSNull()
    case let a as [Any]: return a.map(jsonSafe)
    case let m as [String: Any]: return m.mapValues(jsonSafe)
    default: return value
    }
}

/// Logs every touch the window receives without taking part in gesture arbitration.
final class TouchLogger: UIGestureRecognizer, UIGestureRecognizerDelegate {
    var onTouch: ((String, CGPoint, TimeInterval) -> Void)?
    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }
    private func log(_ phase: String, _ touches: Set<UITouch>) {
        guard let touch = touches.first, let window = view else { return }
        onTouch?(phase, touch.location(in: window), touch.timestamp)
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { log("began", touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { log("moved", touches) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { log("ended", touches); state = .failed }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { log("cancelled", touches); state = .failed }
    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
}

/// Samples every view outside scroll content on each display frame and appends one JSON line per frame.
///
/// Each view carries a stable id (its address). Static facts (class, symbol, text, parent) are written once,
/// the first time a view is seen; every frame then lists id, presentation frame in window points, and the
/// product of the presentation opacities of the view and its ancestors.
@MainActor final class Sampler: NSObject {
    static let shared = Sampler()
    private var link: CADisplayLink?
    private var handle: FileHandle?
    private var seen = Set<String>()
    private var pendingEvents: [[String: Any]] = []
    private var logger: TouchLogger?
    private(set) var directory: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("samples")

    func start() {
        guard link == nil else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("\(Args.scene)-\(Args.run).jsonl")
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try? FileHandle(forWritingTo: url)
        let header: [String: Any] = ["header": true, "scene": Args.scene, "run": Args.run,
            "os": ProcessInfo.processInfo.operatingSystemVersionString, "arguments": Args.all,
            "model": UIDevice.current.model, "machine": ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "",
            "deviceName": ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "",
            "reduceMotion": UIAccessibility.isReduceMotionEnabled]
        write(header)
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
        Snapshot.listen()
    }

    func mark(_ name: String, _ extra: [String: Any] = [:]) {
        var event = extra
        event["name"] = name
        event["t"] = CACurrentMediaTime()
        pendingEvents.append(event)
    }

    private func write(_ object: [String: Any]) {
        let safe = jsonSafe(object)
        guard JSONSerialization.isValidJSONObject(safe), let data = try? JSONSerialization.data(withJSONObject: safe, options: []) else { return }
        handle?.write(data)
        handle?.write(Data([0x0A]))
    }

    private var serial = 0
    private static var serialKey: UInt8 = 0

    /// A serial id stored on the view, so a new view at a reused address gets a new id.
    private func key(_ object: AnyObject) -> String {
        if let existing = objc_getAssociatedObject(object, &Sampler.serialKey) as? String { return existing }
        serial += 1
        let id = "v\(serial)"
        objc_setAssociatedObject(object, &Sampler.serialKey, id, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return id
    }

    private func round(_ v: CGFloat) -> Double { (Double(v) * 1000).rounded() / 1000 }

    private func symbolName(_ image: UIImage?) -> String? {
        guard let image else { return nil }
        let text = String(describing: image)
        guard let range = text.range(of: "system: ") else { return image.isSymbolImage ? "symbol" : nil }
        let rest = text[range.upperBound...]
        return String(rest.prefix { $0 != ")" && $0 != " " })
    }

    @objc private func tick(_ link: CADisplayLink) {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        guard let window = windows.first else { return }
        if logger == nil {
            let logger = TouchLogger()
            logger.onTouch = { [weak self] phase, point, time in
                self?.mark("touch", ["phase": phase, "x": Double(point.x), "y": Double(point.y), "touchTime": time])
            }
            window.addGestureRecognizer(logger)
            self.logger = logger
        }
        var rows: [[Any]] = []
        var fresh: [[String: Any]] = []
        for (windowIndex, w) in windows.enumerated() where !w.isHidden {
            let target = w.layer.presentation() ?? w.layer
            func visit(_ view: UIView, parent: String, opacity: Float, depth: Int) {
                if view.isHidden { return }
                let layer = view.layer.presentation() ?? view.layer
                let o = opacity * layer.opacity
                let id = key(view)
                let r = layer.convert(layer.bounds, to: target)
                if !seen.contains(id) {
                    seen.insert(id)
                    var meta: [String: Any] = ["id": id, "cls": NSStringFromClass(type(of: view)), "parent": parent, "depth": depth, "window": windowIndex]
                    if let iv = view as? UIImageView { meta["sym"] = symbolName(iv.image) ?? "" }
                    if let label = view as? UILabel { meta["txt"] = label.text ?? ""; meta["font"] = label.font.fontName; meta["size"] = Double(label.font.pointSize) }
                    if let button = view as? UIButton { meta["sym"] = symbolName(button.currentImage) ?? ""; meta["txt"] = button.currentTitle ?? "" }
                    if let ax = view.accessibilityLabel { meta["ax"] = ax }
                    if let effect = (view as? UIVisualEffectView)?.effect { meta["effect"] = String(describing: type(of: effect)) }
                    fresh.append(meta)
                }
                var row: [Any] = [id, round(r.origin.x), round(r.origin.y), round(r.width), round(r.height), (Double(o) * 1000).rounded() / 1000]
                if let scroll = view as? UIScrollView, scroll.bounds.height > 300 {
                    row.append(round(scroll.contentOffset.y))
                    rows.append(row)
                    if !(Args.rows && r.width <= 320) { return }
                    for sub in view.subviews { visit(sub, parent: id, opacity: o, depth: depth + 1) }
                    return
                }
                if let label = view as? UILabel { row.append(label.text ?? "") }
                if let iv = view as? UIImageView { row.append(symbolName(iv.image) ?? "") }
                if Args.rows {
                    if row.count == 6 { row.append("") }
                    let t = layer.transform
                    row.append((Double(atan2(t.m12, t.m11)) * 180 / .pi * 100).rounded() / 100)
                }
                rows.append(row)
                if o <= 0.0005 && view.subviews.isEmpty { return }
                for sub in view.subviews { visit(sub, parent: id, opacity: o, depth: depth + 1) }
            }
            visit(w, parent: "", opacity: 1, depth: 0)
        }
        var packet: [String: Any] = ["t": link.timestamp, "v": rows]
        if !fresh.isEmpty { packet["new"] = fresh }
        if !pendingEvents.isEmpty { packet["ev"] = pendingEvents; pendingEvents = [] }
        write(packet)
    }
}

/// Writes a detailed dump of every visible view, scroll content included, each time the UI test posts
/// the Darwin notification `dev.prism.bartransition.snap`.
@MainActor enum Snapshot {
    static var count = 0

    static func listen() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { Snapshot.write() } }
        }, "dev.prism.bartransition.snap" as CFString, nil, .deliverImmediately)
    }

    static func rgba(_ color: UIColor?, _ traits: UITraitCollection) -> [Double] {
        guard let color = color?.resolvedColor(with: traits) else { return [] }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map { (Double($0) * 1000).rounded() / 1000 }
    }

    static func frame(_ r: CGRect) -> [Double] { [r.origin.x, r.origin.y, r.width, r.height].map { (Double($0) * 1000).rounded() / 1000 } }

    static func write() {
        count += 1
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        var rows: [[String: Any]] = []
        for (wi, window) in windows.enumerated() where !window.isHidden {
            func visit(_ view: UIView, depth: Int, opacity: Double) {
                if view.isHidden || view.alpha < 0.001 { return }
                let o = opacity * Double(view.alpha)
                var row: [String: Any] = ["d": depth, "w": wi, "cls": NSStringFromClass(type(of: view)),
                    "f": frame(view.convert(view.bounds, to: window)), "o": (o * 1000).rounded() / 1000]
                if view.layer.cornerRadius > 0 { row["radius"] = Double(view.layer.cornerRadius) }
                if let bg = view.backgroundColor { row["bg"] = rgba(bg, view.traitCollection) }
                if let label = view as? UILabel {
                    row["txt"] = label.text ?? ""
                    row["font"] = label.font.fontName
                    row["size"] = Double(label.font.pointSize)
                    row["color"] = rgba(label.textColor, view.traitCollection)
                    let traits = label.font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
                    row["weight"] = (traits?[.weight] as? Double) ?? 0
                    row["style"] = (label.font.fontDescriptor.object(forKey: .textStyle) as? String) ?? ""
                }
                if let iv = view as? UIImageView, let image = iv.image {
                    row["img"] = String(describing: image).prefix(160).description
                    row["tint"] = rgba(iv.tintColor, view.traitCollection)
                }
                if let ax = view.accessibilityLabel, !ax.isEmpty { row["ax"] = ax }
                if let scroll = view as? UIScrollView { row["offset"] = [Double(scroll.contentOffset.x), Double(scroll.contentOffset.y)] }
                if let cell = view as? UICollectionViewCell { row["selected"] = cell.isSelected }
                rows.append(row)
                for sub in view.subviews { visit(sub, depth: depth + 1, opacity: o) }
            }
            visit(window, depth: 0, opacity: 1)
        }
        let scene = windows.first?.windowScene
        let packet: [String: Any] = ["n": count, "scene": Args.scene, "run": Args.run,
            "os": ProcessInfo.processInfo.operatingSystemVersionString,
            "window": windows.first.map { frame($0.bounds) } ?? [],
            "horizontalSizeClass": scene?.traitCollection.horizontalSizeClass.rawValue ?? -1,
            "safeArea": windows.first.map { [Double($0.safeAreaInsets.top), Double($0.safeAreaInsets.left), Double($0.safeAreaInsets.bottom), Double($0.safeAreaInsets.right)] } ?? [],
            "views": rows]
        let dir = Sampler.shared.directory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safe = jsonSafe(packet)
        if JSONSerialization.isValidJSONObject(safe), let data = try? JSONSerialization.data(withJSONObject: safe, options: [.sortedKeys]) {
            try? data.write(to: dir.appendingPathComponent("snap-\(Args.scene)-\(Args.run)-\(count).json"))
        }
    }
}
