import SwiftUI
import UIKit

/// Launch options. `--motion` (spring and layer log instead of the view sampler), `--prominent`, `--search`, `--searchOnTabView`, `--searchActivation`, `--accessory`, `--dark`, `--min <behavior>`, `--tabs <n>`, `--select <value>`, `--auto <script>`, `--duration <s>`.
enum Probe {
    static let args = ProcessInfo.processInfo.arguments
    static func value(_ key: String) -> String? {
        guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static let prominent = args.contains("--prominent")
    static let search = args.contains("--search")
    static let accessory = args.contains("--accessory")
    static let searchOnTabView = args.contains("--searchOnTabView")
    static let searchActivation = args.contains("--searchActivation")
    static let dark = args.contains("--dark")
    static let minimize = value("--min")
    static let tabCount = Int(value("--tabs") ?? "4") ?? 4
    static let initialSelection = Int(value("--select") ?? "0") ?? 0
    static let duration = Double(value("--duration") ?? "40") ?? 40
    static var placement = "none"
    static var safeArea: [String: Double] = [:]
    static var selection = 0
    static var searchPresented = false
    static var keyboard: [Double] = []
    static var events: [String] = []
    static let motion = args.contains("--motion")
    static func note(_ event: String) {
        events.append(event)
        MarkTabMotion(event)
    }
}

struct TabSpec {
    let title: String
    let symbol: String
}

let ordinaryTabs = [
    TabSpec(title: "Home", symbol: "house"),
    TabSpec(title: "Library", symbol: "books.vertical"),
    TabSpec(title: "Browse", symbol: "square.grid.2x2"),
    TabSpec(title: "Settings", symbol: "gearshape"),
    TabSpec(title: "Profile", symbol: "person.crop.circle"),
]

@main
struct TabRolesProbeApp: App {
    init() {
        if Probe.motion { StartTabMotionLog(Probe.duration) } else { Sampler.shared.start() }
    }
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @State private var selection = Probe.initialSelection
    @State private var query = ""
    @State private var searchPresented = false
    var body: some View {
        configured
            .preferredColorScheme(Probe.dark ? .dark : .light)
            .onChange(of: selection, initial: true) { _, value in Probe.selection = value; Probe.note("selection=\(value)") }
            .onChange(of: searchPresented, initial: true) { _, value in Probe.searchPresented = value; Probe.note("searchPresented=\(value)") }
            .task { await AutoScript.run(select: { selection = $0 }, search: { searchPresented = $0 }) }
    }
    @ViewBuilder var configured: some View {
        let base = minimized(searchable(tabs))
        if Probe.accessory {
            base.tabViewBottomAccessory { AccessoryContent() }
        } else {
            base
        }
    }
    @ViewBuilder func searchable(_ view: some View) -> some View {
        if Probe.searchOnTabView && Probe.searchActivation {
            view.searchable(text: $query, isPresented: $searchPresented).tabViewSearchActivation(.searchTabSelection)
        } else if Probe.searchOnTabView {
            view.searchable(text: $query, isPresented: $searchPresented)
        } else {
            view
        }
    }
    @ViewBuilder func minimized(_ view: some View) -> some View {
        switch Probe.minimize {
        case "onScrollDown": view.tabBarMinimizeBehavior(.onScrollDown)
        case "onScrollUp": view.tabBarMinimizeBehavior(.onScrollUp)
        case "automatic": view.tabBarMinimizeBehavior(.automatic)
        case "never": view.tabBarMinimizeBehavior(.never)
        default: view
        }
    }
    var tabs: some View {
        TabView(selection: $selection) {
            ForEach(0..<Probe.tabCount, id: \.self) { index in
                let spec = ordinaryTabs[index]
                Tab(spec.title, systemImage: spec.symbol, value: index) {
                    RowsPage(title: spec.title, seed: index)
                }
            }
            if Probe.search {
                Tab(value: 20, role: .search) {
                    if Probe.searchOnTabView {
                        SearchResultsPage(query: query)
                    } else {
                        SearchPage(query: $query, presented: $searchPresented)
                    }
                }
            }
            if Probe.prominent {
                Tab("Add", systemImage: "plus", value: 10, role: .prominent) {
                    RowsPage(title: "Add", seed: 7)
                }
            }
        }
    }
}

struct AccessoryContent: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "music.note")
            Text(label).lineLimit(1)
            Spacer(minLength: 0)
            Button {} label: { Image(systemName: "play.fill") }
                .accessibilityIdentifier("accessory.play")
        }
        .padding(.horizontal, 16)
        .accessibilityIdentifier("accessory")
        .onChange(of: placementName, initial: true) { _, value in Probe.placement = value; Probe.note("placement=\(value)") }
    }
    private var placementName: String {
        switch placement {
        case .inline: return "inline"
        case .expanded: return "expanded"
        case .none: return "nil"
        @unknown default: return "unknown"
        }
    }
    private var label: String { "Now Playing (\(placementName))" }
}

struct Rows: View {
    let seed: Int
    let filter: String
    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(0..<80, id: \.self) { row in
                let name = "Row \(row)"
                if filter.isEmpty || name.localizedCaseInsensitiveContains(filter) {
                    HStack {
                        Image(systemName: "circle.fill")
                        Text("\(name): colour \((row * 37 + seed * 11) % 360)")
                        Spacer()
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 64)
                    .background(Color(hue: Double((row * 37 + seed * 11) % 360) / 360, saturation: 0.75, brightness: row % 3 == 0 ? 0.95 : 0.7))
                }
            }
        }
    }
}

struct SafeAreaReporter: ViewModifier {
    let page: String
    func body(content: Content) -> some View {
        content.onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { insets in
            Probe.safeArea = ["top": insets.top, "bottom": insets.bottom, "leading": insets.leading, "trailing": insets.trailing]
            Probe.note("safeArea[\(page)]=\(insets.top),\(insets.bottom),\(insets.leading),\(insets.trailing)")
        }
    }
}

struct RowsPage: View {
    let title: String
    let seed: Int
    var body: some View {
        NavigationStack {
            ScrollView { Rows(seed: seed, filter: "") }
                .accessibilityIdentifier("scroll.\(title)")
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .modifier(SafeAreaReporter(page: title))
        }
    }
}

struct SearchPage: View {
    @Binding var query: String
    @Binding var presented: Bool
    var body: some View {
        NavigationStack {
            ScrollView { Rows(seed: 3, filter: query) }
                .accessibilityIdentifier("scroll.Search")
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.inline)
                .modifier(SafeAreaReporter(page: "Search"))
                .searchable(text: $query, isPresented: $presented)
        }
    }
}

struct SearchResultsPage: View {
    let query: String
    var body: some View {
        NavigationStack {
            ScrollView { Rows(seed: 3, filter: query) }
                .accessibilityIdentifier("scroll.Search")
                .navigationTitle("Search")
                .navigationBarTitleDisplayMode(.inline)
                .modifier(SafeAreaReporter(page: "Search"))
        }
    }
}

/// Self-driving steps for runs without XCUITest: `select:<value>@<s>`, `search:<on|off>@<s>`, `dump:<label>@<s>`, separated by `;`.
enum AutoScript {
    @MainActor static func run(select: @escaping (Int) -> Void, search: @escaping (Bool) -> Void) async {
        let steps = (Probe.value("--auto") ?? "").split(separator: ";").compactMap { step -> (Double, String, String)? in
            let parts = step.split(separator: "@")
            guard parts.count == 2, let time = Double(parts[1]) else { return nil }
            let action = parts[0].split(separator: ":", maxSplits: 1)
            return (time, String(action[0]), action.count > 1 ? String(action[1]) : "")
        }.sorted { $0.0 < $1.0 }
        let start = ProcessInfo.processInfo.systemUptime
        try? await Task.sleep(for: .seconds(2.5))
        Dumper.write("launch")
        for (time, verb, argument) in steps {
            let wait = time - (ProcessInfo.processInfo.systemUptime - start)
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            Probe.note("auto \(verb):\(argument)")
            switch verb {
            case "select": select(Int(argument) ?? 0)
            case "search": search(argument == "on")
            case "dump": Dumper.write(argument)
            default: break
            }
        }
    }
}

@MainActor enum Geometry {
    static func rect(_ r: CGRect) -> [Double] { [r.origin.x, r.origin.y, r.width, r.height].map { $0.isFinite ? (Double($0) * 1000).rounded() / 1000 : -99999 } }
    static func presentationFrame(_ view: UIView, in window: UIWindow) -> CGRect {
        guard let layer = view.layer.presentation() else { return view.convert(view.bounds, to: window) }
        return window.layer.convert(layer.bounds, from: layer)
    }
    static func effectiveAlpha(_ view: UIView) -> Double {
        var alpha: Float = 1
        var hidden = false
        var current: UIView? = view
        while let v = current {
            alpha *= v.layer.presentation()?.opacity ?? v.layer.opacity
            hidden = hidden || v.isHidden
            current = v.superview
        }
        return hidden ? 0 : Double(alpha)
    }
    static func rgba(_ color: UIColor?, _ traits: UITraitCollection) -> [Double] {
        guard let color = color?.resolvedColor(with: traits) else { return [] }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return [r, g, b, a].map { (Double($0) * 1000).rounded() / 1000 }
    }
    static func describe(_ view: UIView, window: UIWindow, full: Bool) -> [String: Any] {
        var row: [String: Any] = [
            "id": UInt(bitPattern: ObjectIdentifier(view).hashValue),
            "c": NSStringFromClass(type(of: view)),
            "f": rect(presentationFrame(view, in: window)),
            "a": (effectiveAlpha(view) * 1000).rounded() / 1000,
        ]
        if let label = view as? UILabel {
            row["text"] = label.text ?? ""
            row["textRGBA"] = rgba(label.textColor, view.traitCollection)
            row["font"] = "\(label.font.fontName) \(label.font.pointSize)"
        }
        if let image = view as? UIImageView {
            row["image"] = image.image.map { String(String(describing: $0).prefix(160)) } ?? ""
            row["tintRGBA"] = rgba(image.tintColor, view.traitCollection)
        }
        if let field = view as? UITextField {
            row["text"] = field.text ?? ""
            row["placeholder"] = field.placeholder ?? ""
            row["firstResponder"] = field.isFirstResponder
        }
        if let control = view as? UIControl { row["selected"] = control.isSelected }
        if full {
            row["modelFrame"] = rect(view.convert(view.bounds, to: window))
            row["cornerRadius"] = Double(view.layer.cornerRadius)
            row["tintRGBA"] = row["tintRGBA"] ?? rgba(view.tintColor, view.traitCollection)
            row["backgroundRGBA"] = rgba(view.backgroundColor, view.traitCollection)
            row["axLabel"] = view.accessibilityLabel ?? ""
            row["axTraits"] = view.accessibilityTraits.rawValue
            row["isAX"] = view.isAccessibilityElement
            if let scroll = view as? UIScrollView {
                row["offset"] = [Double(scroll.contentOffset.x), Double(scroll.contentOffset.y)]
                row["adjustedInset"] = [scroll.adjustedContentInset.top, scroll.adjustedContentInset.left, scroll.adjustedContentInset.bottom, scroll.adjustedContentInset.right].map(Double.init)
                row["safeArea"] = [scroll.safeAreaInsets.top, scroll.safeAreaInsets.left, scroll.safeAreaInsets.bottom, scroll.safeAreaInsets.right].map(Double.init)
            }
        }
        return row
    }
    static var windows: [UIWindow] {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    }
    static func isContentScroll(_ view: UIView) -> Bool {
        guard let scroll = view as? UIScrollView else { return false }
        return scroll.bounds.height > 300 && !(scroll is UITextView)
    }
    static func activeScroll() -> UIScrollView? {
        var found: [UIScrollView] = []
        func visit(_ view: UIView) {
            if isContentScroll(view), let scroll = view as? UIScrollView, scroll.window != nil, effectiveAlpha(scroll) > 0 {
                let frame = scroll.convert(scroll.bounds, to: nil)
                if frame.minX > -1, frame.minX < 1 { found.append(scroll) }
            }
            view.subviews.forEach(visit)
        }
        windows.forEach(visit)
        return found.last
    }
}

/// Per-frame samples of the bottom chrome, appended as JSON lines to `Documents/frames.jsonl`.
@MainActor final class Sampler: NSObject {
    static let shared = Sampler()
    private var link: CADisplayLink?
    private var handle: FileHandle?
    private var buffer = Data()
    private var startUptime = 0.0
    private var lastFlush = 0.0
    private var dumpCount = 0
    static var documents: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    func start() {
        let url = Sampler.documents.appendingPathComponent("frames.jsonl")
        try? FileManager.default.removeItem(at: url)
        for name in (try? FileManager.default.contentsOfDirectory(atPath: Sampler.documents.path)) ?? [] where name.hasPrefix("dump-") {
            try? FileManager.default.removeItem(at: Sampler.documents.appendingPathComponent(name))
        }
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try? FileHandle(forWritingTo: url)
        startUptime = ProcessInfo.processInfo.systemUptime
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { note in
            let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect) ?? .zero
            MainActor.assumeIsolated { Probe.keyboard = Geometry.rect(frame); Probe.note("keyboard=\(Geometry.rect(frame))") }
        }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }
    @objc func tick(_ link: CADisplayLink) {
        let uptime = ProcessInfo.processInfo.systemUptime
        if uptime - startUptime > Probe.duration {
            flush()
            link.invalidate()
            return
        }
        guard let screen = Geometry.windows.first?.screen.bounds else { return }
        var views: [[String: Any]] = []
        for window in Geometry.windows where !window.isHidden && !NSStringFromClass(type(of: window)).contains("Keyboard") && !NSStringFromClass(type(of: window)).contains("TextEffects") {
            func visit(_ view: UIView) {
                if view.isHidden || Geometry.isContentScroll(view) { return }
                let frame = Geometry.presentationFrame(view, in: window)
                let bottomChrome = frame.maxY > screen.height * 0.3 && frame.height < 420 && frame.width > 0
                let railChrome = frame.minX > screen.width - 110 && frame.width < 110 && frame.height > 0
                if bottomChrome || railChrome { views.append(Geometry.describe(view, window: window, full: false)) }
                view.subviews.forEach(visit)
            }
            visit(window)
        }
        var row: [String: Any] = [
            "t": uptime,
            "rel": uptime - startUptime,
            "selection": Probe.selection,
            "placement": Probe.placement,
            "searchPresented": Probe.searchPresented,
            "safeArea": Probe.safeArea,
            "keyboard": Probe.keyboard,
            "views": views,
        ]
        if !Probe.events.isEmpty {
            row["events"] = Probe.events
            let label = "e\(dumpCount)-" + Probe.events.joined(separator: "_").filter { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "=" }.prefix(60)
            dumpCount += 1
            Probe.events.removeAll()
            if uptime - startUptime > 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MainActor.assumeIsolated { Dumper.write(String(label)) } }
            }
        }
        if let scroll = Geometry.activeScroll() {
            row["offset"] = Double(scroll.contentOffset.y)
            row["adjustedInset"] = [scroll.adjustedContentInset.top, scroll.adjustedContentInset.bottom].map(Double.init)
            row["scrollSafeArea"] = [scroll.safeAreaInsets.top, scroll.safeAreaInsets.bottom].map(Double.init)
            row["dragging"] = scroll.isDragging
            row["decelerating"] = scroll.isDecelerating
        }
        if let data = try? JSONSerialization.data(withJSONObject: jsonSafe(row), options: []) {
            buffer.append(data)
            buffer.append(0x0A)
        }
        if uptime - lastFlush > 0.25 { flush(); lastFlush = uptime }
    }
    func flush() {
        guard !buffer.isEmpty else { return }
        handle?.write(buffer)
        buffer.removeAll(keepingCapacity: true)
    }
}

/// Replaces non-finite numbers, which `JSONSerialization` rejects with an exception, by `null`.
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

/// Full view hierarchy dumps, written to `Documents/dump-<label>.json`.
@MainActor enum Dumper {
    static func write(_ label: String) {
        var rows: [[String: Any]] = []
        for window in Geometry.windows {
            func visit(_ view: UIView, depth: Int) {
                var row = Geometry.describe(view, window: window, full: true)
                row["depth"] = depth
                row["window"] = NSStringFromClass(type(of: window))
                rows.append(row)
                view.subviews.forEach { visit($0, depth: depth + 1) }
            }
            visit(window, depth: 0)
        }
        let screen = Geometry.windows.first?.screen
        let packet: [String: Any] = [
            "label": label,
            "uptime": ProcessInfo.processInfo.systemUptime,
            "os": ProcessInfo.processInfo.operatingSystemVersionString,
            "model": UIDevice.current.model,
            "screen": screen.map { Geometry.rect($0.bounds) } ?? [],
            "scale": Double(screen?.scale ?? 0),
            "args": Probe.args,
            "contentSize": Geometry.windows.first?.traitCollection.preferredContentSizeCategory.rawValue ?? "",
            "selection": Probe.selection,
            "placement": Probe.placement,
            "safeArea": Probe.safeArea,
            "keyboard": Probe.keyboard,
            "views": rows,
        ]
        if let data = try? JSONSerialization.data(withJSONObject: jsonSafe(packet), options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: Sampler.documents.appendingPathComponent("dump-\(label).json"))
        }
    }
}
