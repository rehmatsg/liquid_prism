import SwiftUI
import UIKit

@main
struct StretchMergeApp: App {
    init() {
        PrepareStretchMergeInspection()
    }

    var body: some Scene {
        WindowGroup {
            RootScene()
        }
    }
}

struct RootScene: View {
    private var mode: String {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "--mode"), i + 1 < args.count {
            return args[i + 1]
        }
        return "stretch"
    }

    private var spacing: CGFloat? {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "--spacing"), i + 1 < args.count, let v = Double(args[i + 1]) {
            return CGFloat(v)
        }
        return nil
    }

    private var gap: CGFloat {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "--gap"), i + 1 < args.count, let v = Double(args[i + 1]) {
            return CGFloat(v)
        }
        return 10
    }

    var body: some View {
        switch mode {
        case "stretch":
            StretchProbeView()
        case "sheet":
            SheetRubberBandView()
        case let name where name.hasPrefix("sheet-audit"):
            SheetAuditProbeView(options: Set(name.split(separator: "+").dropFirst().map(String.init)))
        case "rail-scroll":
            RailScrollProbeView()
        case "glow-dark":
            GlowProbeView(dark: true)
        case "glow-light":
            GlowProbeView(dark: false)
        case "merge":
            MergeProbeView(spacing: spacing, gap: gap)
        case "merge-tint":
            MergeTintProbeView(spacing: spacing ?? 40, gap: gap)
        case "merge-shapes":
            MergeShapesProbeView(spacing: spacing ?? 40, gap: gap)
        case "toolbar-merge":
            ToolbarMergeProbeView()
        case "tab-stretch":
            TabStretchProbeView()
        case "tab-sweep":
            HorizontalTabProbeView(count: 3)
        case "tab-sweep-5":
            HorizontalTabProbeView(count: 5)
        default:
            StretchProbeView()
        }
    }
}

struct StretchProbeView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(white: 0.92), Color(white: 0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 56) {
                Text("Circle 56")
                    .font(.caption2)
                    .frame(width: 56, height: 56)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityIdentifier("circle56")

                Text("Capsule 140x48")
                    .font(.callout)
                    .frame(width: 140, height: 48)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityIdentifier("capsule140")

                Text("Rect 200x100")
                    .font(.callout)
                    .frame(width: 200, height: 100)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
                    .accessibilityIdentifier("rect200")

                Button("Glass Button") {}
                    .buttonStyle(.glass)
                    .accessibilityIdentifier("glassButton")
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            DumpStretchMergeSpecs("stretch-initial")
            StartStretchMergeMotionLog("stretch", 18.0)
        }
    }
}

struct SheetRubberBandView: View {
    @State private var presented = false

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            Text("Host")
        }
        .sheet(isPresented: $presented) {
            VStack(spacing: 16) {
                Text("Sheet Drag Handle")
                    .font(.headline)
                    .padding(.top, 24)
                    .accessibilityIdentifier("sheetHeader")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            presented = true
            try? await Task.sleep(for: .milliseconds(700))
            DumpStretchMergeSpecs("sheet-initial")
            StartStretchMergeMotionLog("sheet", 12.0)
        }
    }
}

struct MergeProbeView: View {
    let spacing: CGFloat?
    let gap: CGFloat

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            VStack(spacing: 0) {
                ForEach(0..<44, id: \.self) { row in
                    Rectangle()
                        .fill(row % 2 == 0 ? Color(white: 0.96) : Color(white: 0.86))
                        .frame(height: 20)
                }
            }
            .ignoresSafeArea()

            if let spacing {
                GlassEffectContainer(spacing: spacing) {
                    HStack(spacing: gap) {
                        Color.clear
                            .frame(width: 60, height: 60)
                            .glassEffect(.regular, in: .circle)
                            .accessibilityIdentifier("leftCircle")
                        Color.clear
                            .frame(width: 60, height: 60)
                            .glassEffect(.regular, in: .circle)
                            .accessibilityIdentifier("rightCircle")
                    }
                }
            } else {
                GlassEffectContainer {
                    HStack(spacing: gap) {
                        Color.clear
                            .frame(width: 60, height: 60)
                            .glassEffect(.regular, in: .circle)
                            .accessibilityIdentifier("leftCircle")
                        Color.clear
                            .frame(width: 60, height: 60)
                            .glassEffect(.regular, in: .circle)
                            .accessibilityIdentifier("rightCircle")
                    }
                }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            let sLabel = spacing.map { String(format: "%.0f", $0) } ?? "default"
            DumpStretchMergeSpecs("merge-s\(sLabel)-g\(String(format: "%.0f", gap))")
        }
    }
}

struct MergeTintProbeView: View {
    let spacing: CGFloat
    let gap: CGFloat

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            GlassEffectContainer(spacing: spacing) {
                HStack(spacing: gap) {
                    Image(systemName: "star.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .glassEffect(.regular.tint(.blue), in: .circle)
                    Image(systemName: "heart.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 60, height: 60)
                        .glassEffect(.regular.tint(.pink), in: .circle)
                }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            DumpStretchMergeSpecs("merge-tint-s\(String(format: "%.0f", spacing))-g\(String(format: "%.0f", gap))")
        }
    }
}

struct MergeShapesProbeView: View {
    let spacing: CGFloat
    let gap: CGFloat

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            GlassEffectContainer(spacing: spacing) {
                VStack(spacing: 48) {
                    HStack(spacing: gap) {
                        Color.clear
                            .frame(width: 110, height: 52)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            .accessibilityIdentifier("cap1")
                        Color.clear
                            .frame(width: 52, height: 52)
                            .glassEffect(.regular.interactive(), in: .circle)
                            .accessibilityIdentifier("circ1")
                    }
                    HStack(spacing: gap) {
                        Color.clear
                            .frame(width: 80, height: 80)
                            .glassEffect(.regular, in: .rect(cornerRadius: 20))
                        Color.clear
                            .frame(width: 80, height: 80)
                            .glassEffect(.regular, in: .rect(cornerRadius: 20))
                    }
                }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            DumpStretchMergeSpecs("merge-shapes-s\(String(format: "%.0f", spacing))-g\(String(format: "%.0f", gap))")
            StartStretchMergeMotionLog("merge-interactive", 10.0)
        }
    }
}

struct ToolbarMergeProbeView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(white: 0.94), Color(white: 0.86)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                Text("Toolbar Merge Probe")
            }
            .navigationTitle("Toolbar")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {} label: { Image(systemName: "star") }
                        .accessibilityIdentifier("tbStar")
                    Button {} label: { Image(systemName: "heart") }
                        .accessibilityIdentifier("tbHeart")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {} label: { Image(systemName: "plus") }
                        .accessibilityIdentifier("tbPlus")
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {} label: { Image(systemName: "pencil") }
                        .accessibilityIdentifier("bbPencil")
                    Button {} label: { Image(systemName: "trash") }
                        .accessibilityIdentifier("bbTrash")
                }
                ToolbarItem(placement: .bottomBar) {
                    Button {} label: { Image(systemName: "square.and.arrow.up") }
                        .accessibilityIdentifier("bbShare")
                }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            DumpStretchMergeSpecs("toolbar-rest")
            StartStretchMergeMotionLog("toolbar-merge", 10.0)
        }
    }
}

struct TabStretchProbeView: View {
    var seconds = 14.0
    var extra = false
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            Color(white: 0.92).ignoresSafeArea()
                .tabItem { Label("First", systemImage: "house") }
                .tag(0)
            Color(white: 0.92).ignoresSafeArea()
                .tabItem { Label("Second", systemImage: "star") }
                .tag(1)
            Color(white: 0.92).ignoresSafeArea()
                .tabItem { Label("Third", systemImage: "person") }
                .tag(2)
            if extra {
                Color(white: 0.92).ignoresSafeArea()
                    .tabItem { Label("Fourth", systemImage: "gear") }
                    .tag(3)
                Color(white: 0.92).ignoresSafeArea()
                    .tabItem { Label("Fifth", systemImage: "bell") }
                    .tag(4)
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            DumpStretchMergeSpecs("tab-rest")
            StartStretchMergeMotionLog("tab-stretch", seconds)
        }
    }
}

struct HorizontalTabBar: UIViewRepresentable {
    let count: Int

    func makeUIView(context: Context) -> UITabBar {
        let bar = UITabBar()
        let names = ["First", "Second", "Third", "Fourth", "Fifth"]
        let symbols = ["house", "star", "person", "gear", "bell"]
        bar.items = (0..<count).map {
            UITabBarItem(title: names[$0], image: UIImage(systemName: symbols[$0]), tag: $0)
        }
        bar.selectedItem = bar.items?.first
        return bar
    }

    func updateUIView(_ uiView: UITabBar, context: Context) {}
}

struct HorizontalTabProbeView: View {
    let count: Int

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(white: 0.92).ignoresSafeArea()
            HorizontalTabBar(count: count)
                .frame(width: 380, height: 83)
                .padding(.bottom, 60)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            DumpStretchMergeSpecs("tab-rest")
            StartStretchMergeMotionLog("tab-stretch", 60)
        }
    }
}

struct SheetAuditProbeView: View {
    let options: Set<String>
    @State private var shown = false
    @State private var path: [Int] = []

    private var label: String { options.sorted().joined(separator: "+") }

    var body: some View {
        Color(white: 0.9).ignoresSafeArea()
            .task {
                try? await Task.sleep(for: .milliseconds(400))
                shown = true
                if options.contains("push") {
                    try? await Task.sleep(for: .milliseconds(900))
                    path = [1]
                }
                try? await Task.sleep(for: .milliseconds(1600))
                dump("rest")
                try? await Task.sleep(for: .milliseconds(3500))
                dump("scrolled")
            }
            .sheet(isPresented: $shown) {
                NavigationStack(path: $path) {
                    content
                        .navigationDestination(for: Int.self) { _ in content }
                }
                .presentationDetents(options.contains("medium") ? [.medium, .large] : [.large])
            }
    }

    @ViewBuilder
    private var content: some View {
        let list = List(0..<40, id: \.self) { Text("Row \($0)") }
            .accessibilityIdentifier("auditList")
            .navigationTitle("Sheet Title")
            .toolbar {
                if !options.contains("bare") {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") {}
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", systemImage: "checkmark") {}
                    }
                }
            }
        let titled = Group {
            if options.contains("subtitle") {
                list.navigationSubtitle("Sheet subtitle")
            } else {
                list
            }
        }
        if options.contains("large") {
            titled.toolbarTitleDisplayMode(.large)
        } else if options.contains("inline") {
            titled.toolbarTitleDisplayMode(.inline)
        } else if options.contains("inlineLarge") {
            titled.toolbarTitleDisplayMode(.inlineLarge)
        } else {
            titled
        }
    }

    private func dump(_ phase: String) {
        var labels: [[String: Any]] = []
        var bars: [[String: Any]] = []
        var buttons: [[String: Any]] = []
        var sheets: [[String: Any]] = []
        func rect(_ view: UIView, _ window: UIWindow) -> [CGFloat] {
            let frame = view.convert(view.bounds, to: window)
            return [frame.minX, frame.minY, frame.width, frame.height]
        }
        func walk(_ view: UIView, _ window: UIWindow, inBar: Bool) {
            let name = String(describing: type(of: view))
            var insideBar = inBar
            if let bar = view as? UINavigationBar {
                insideBar = true
                bars.append([
                    "frame": rect(bar, window),
                    "prefersLargeTitles": bar.prefersLargeTitles,
                ])
            }
            if name.contains("DropShadow") {
                sheets.append([
                    "frame": rect(view, window),
                    "cornerRadius": view.layer.cornerRadius,
                    "subviewCornerRadius": view.subviews.first?.layer.cornerRadius ?? 0,
                    "safeArea": [
                        view.safeAreaInsets.top, view.safeAreaInsets.left,
                        view.safeAreaInsets.bottom, view.safeAreaInsets.right,
                    ],
                ])
            }
            if let label = view as? UILabel,
               label.text == "Sheet Title" || label.text == "Sheet subtitle" {
                var visible = label.alpha
                var ancestor = label.superview
                while let current = ancestor {
                    visible *= current.alpha
                    if current.isHidden { visible = 0 }
                    ancestor = current.superview
                }
                labels.append([
                    "text": label.text ?? "",
                    "pointSize": label.font.pointSize,
                    "font": label.font.fontName,
                    "frame": rect(label, window),
                    "alpha": visible,
                    "inBar": insideBar,
                ])
            }
            if insideBar, name.contains("Platter") || name.contains("ButtonBarButton") {
                buttons.append(["class": name, "frame": rect(view, window)])
            }
            view.subviews.forEach { walk($0, window, inBar: insideBar) }
        }
        var windowSize: [CGFloat] = []
        var windowSafe: [CGFloat] = []
        for scene in UIApplication.shared.connectedScenes {
            guard let scene = scene as? UIWindowScene else { continue }
            for window in scene.windows {
                windowSize = [window.bounds.width, window.bounds.height]
                windowSafe = [
                    window.safeAreaInsets.top, window.safeAreaInsets.left,
                    window.safeAreaInsets.bottom, window.safeAreaInsets.right,
                ]
                walk(window, window, inBar: false)
            }
        }
        let result: [String: Any] = [
            "options": label,
            "phase": phase,
            "window": windowSize,
            "windowSafeArea": windowSafe,
            "horizontalSizeClass": UIScreen.main.traitCollection.horizontalSizeClass.rawValue,
            "labels": labels,
            "navigationBars": bars,
            "buttons": buttons,
            "sheets": sheets,
        ]
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("measurements")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONSerialization.data(withJSONObject: result, options: [.sortedKeys]) {
            try? data.write(to: dir.appendingPathComponent("sheet-audit-\(label.isEmpty ? "default" : label)-\(phase).json"))
        }
    }
}
struct RailScrollProbeView: View {
    private func cards(_ label: String) -> some View {
        HStack(spacing: 12) {
            ForEach(0..<12, id: \.self) { index in
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hue: Double(index) / 12, saturation: 0.7, brightness: 0.8))
                    .frame(width: 150, height: 84)
                    .overlay(Text("\(label) \(index)").font(.caption).foregroundStyle(.white))
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("1 plain nested ScrollView").font(.caption)
                    ScrollView(.horizontal) { cards("plain") }
                    Text("2 scrollClipDisabled").font(.caption)
                    ScrollView(.horizontal) { cards("unclipped") }
                        .scrollClipDisabled()
                    Text("3 padded parent, plain").font(.caption)
                    ScrollView(.horizontal) { cards("padded") }
                        .padding(.horizontal, 20)
                    Text("4 padded parent, contentMargins instead").font(.caption)
                    ScrollView(.horizontal) { cards("margins") }
                        .contentMargins(.horizontal, 20, for: .scrollContent)
                    Text("5 ignoresSafeArea horizontal + safeAreaPadding").font(.caption)
                    ScrollView(.horizontal) { cards("edge") }
                        .ignoresSafeArea(.container, edges: .horizontal)
                }
            }
            .navigationTitle("Rail scroll")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("One", systemImage: "star") {} }
                ToolbarItem(placement: .topBarTrailing) { Button("Two", systemImage: "heart") {} }
            }
        }

struct GlowProbeView: View {
    let dark: Bool

    var body: some View {
        ZStack {
            (dark ? Color.black : Color(white: 0.95)).ignoresSafeArea()
            VStack(spacing: 44) {
                Image(systemName: "star")
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityIdentifier("glow44")
                Text("Capsule")
                    .frame(width: 140, height: 48)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityIdentifier("glow140")
                Text("Wide capsule")
                    .frame(width: 300, height: 60)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityIdentifier("glow300")
                Text("Tinted")
                    .frame(width: 140, height: 48)
                    .glassEffect(.regular.tint(.blue).interactive(), in: .capsule)
                    .accessibilityIdentifier("glowTint")
            }
        }
        .preferredColorScheme(dark ? .dark : .light)
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            await GlowSampler.run(name: dark ? "dark" : "light", seconds: 38)
        }
    }
}

@MainActor
enum GlowSampler {
    static func run(name: String, seconds: Double) async {
        var frames: [[String: Any]] = []
        let start = CACurrentMediaTime()
        while CACurrentMediaTime() - start < seconds {
            var glows: [[String: Any]] = []
            for scene in UIApplication.shared.connectedScenes {
                guard let scene = scene as? UIWindowScene else { continue }
                for window in scene.windows {
                    collect(window, window, &glows)
                }
            }
            frames.append(["t": CACurrentMediaTime() - start, "glows": glows])
            if frames.count % 60 == 0 { write(frames, name) }
            try? await Task.sleep(for: .milliseconds(25))
        }
        write(frames, name)
    }

    private static func write(_ frames: [[String: Any]], _ name: String) {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("measurements")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONSerialization.data(withJSONObject: clean(frames), options: [.sortedKeys]) {
            try? data.write(to: dir.appendingPathComponent("glow-\(name).json"))
        }
    }

    private static func clean(_ value: Any) -> Any {
        if let list = value as? [Any] { return list.map(clean) }
        if let map = value as? [String: Any] { return map.mapValues(clean) }
        if let number = value as? Double { return number.isFinite ? number : 0 }
        if let number = value as? CGFloat { return number.isFinite ? Double(number) : 0 }
        if let number = value as? Float { return number.isFinite ? Double(number) : 0 }
        return value
    }

    private static func collect(_ view: UIView, _ window: UIWindow, _ out: inout [[String: Any]]) {
        if String(describing: type(of: view)).contains("Glow") {
            let host = view.superview
            let hostFrame = host.map { $0.convert($0.bounds, to: window) } ?? .zero
            out.append([
                "host": [hostFrame.minX, hostFrame.minY, hostFrame.width, hostFrame.height],
                "hostClass": host.map { String(describing: type(of: $0)) } ?? "",
                "tree": describe(view.layer.presentation() ?? view.layer, window.layer, depth: 0),
            ])
            return
        }
        view.subviews.forEach { collect($0, window, &out) }
    }

    private static func describe(_ layer: CALayer, _ root: CALayer, depth: Int) -> [String: Any] {
        let frame = layer.convert(layer.bounds, to: root.presentation() ?? root)
        var node: [String: Any] = [
            "class": String(describing: type(of: layer)),
            "frame": [frame.minX, frame.minY, frame.width, frame.height],
            "bounds": [layer.bounds.width, layer.bounds.height],
            "opacity": Double(layer.opacity),
            "cornerRadius": Double(layer.cornerRadius),
            "masksToBounds": layer.masksToBounds,
            "hidden": layer.isHidden,
            "hasContents": layer.contents != nil,
            "scale": [Double(layer.transform.m11), Double(layer.transform.m22)],
        ]
        if let filter = layer.compositingFilter { node["compositingFilter"] = String(describing: filter) }
        if let filters = layer.filters, !filters.isEmpty {
            node["filters"] = filters.map { String(describing: $0) }
        }
        if let color = layer.backgroundColor, let parts = color.components {
            node["backgroundColor"] = parts.map { Double($0) }
        }
        if let gradient = layer as? CAGradientLayer {
            node["gradientType"] = gradient.type.rawValue
            node["gradientColors"] = (gradient.colors ?? []).map { String(describing: $0) }
            node["gradientLocations"] = (gradient.locations ?? []).map { $0.doubleValue }
            node["gradientStart"] = [gradient.startPoint.x, gradient.startPoint.y]
            node["gradientEnd"] = [gradient.endPoint.x, gradient.endPoint.y]
        }
        if depth < 6 {
            node["sublayers"] = (layer.sublayers ?? []).map {
                describe($0.presentation() ?? $0, root, depth: depth + 1)
            }
        }
        return node
    }
}
