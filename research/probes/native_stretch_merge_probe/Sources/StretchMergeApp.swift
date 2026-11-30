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
        case "form-light":
            FormProbeView(dark: false)
        case "form-dark":
            FormProbeView(dark: true)
        case "rail-scroll":
            RailScrollProbeView()
        case "merge":
            MergeProbeView(spacing: spacing, gap: gap)
        case let name where name.hasPrefix("transition"):
            TransitionProbeView(
                options: Set(name.split(separator: "+").dropFirst().map(String.init)),
                spacing: spacing ?? 20,
                gap: gap
            )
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
    }
}

struct TransitionProbeView: View {
    let options: Set<String>
    let spacing: CGFloat
    let gap: CGFloat
    @State private var shown = false
    @Namespace private var namespace

    private var label: String {
        (["transition"] + options.sorted()).joined(separator: "-")
    }

    private var transition: GlassEffectTransition? {
        if options.contains("materialize") { return .materialize }
        if options.contains("identity") { return .identity }
        if options.contains("matched") { return .matchedGeometry }
        return nil
    }

    @ViewBuilder
    private func glass<V: View>(_ view: V, id: String) -> some View {
        let tagged = options.contains("noid")
            ? AnyView(view.glassEffect(.regular, in: .capsule))
            : AnyView(view.glassEffect(.regular, in: .capsule).glassEffectID(id, in: namespace))
        if let transition {
            tagged.glassEffectTransition(transition)
        } else {
            tagged
        }
    }

    @ViewBuilder
    private var row: some View {
        let axis: Axis = options.contains("vertical") ? .vertical : .horizontal
        let layout = axis == .vertical
            ? AnyLayout(VStackLayout(spacing: gap))
            : AnyLayout(HStackLayout(spacing: gap))
        layout {
            glass(Image(systemName: "pencil").frame(width: 60, height: 48), id: "base")
                .accessibilityIdentifier("base")
            if shown {
                glass(Image(systemName: "eraser.fill").frame(width: 60, height: 48), id: "extra")
                    .accessibilityIdentifier("extra")
                if options.contains("three") {
                    glass(Image(systemName: "trash").frame(width: 60, height: 48), id: "third")
                }
            }
        }
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            VStack(spacing: 0) {
                ForEach(0..<44, id: \.self) { index in
                    Rectangle()
                        .fill(index % 2 == 0 ? Color(white: 0.96) : Color(white: 0.6))
                        .frame(height: 20)
                }
            }
            .ignoresSafeArea()
            if options.contains("bare") {
                row
            } else {
                GlassEffectContainer(spacing: spacing) { row }
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            DumpStretchMergeSpecs("\(label)-hidden")
            StartStretchMergeMotionLog(label, 60)
            try? await Task.sleep(for: .milliseconds(500))
            for round in 0..<2 {
                MarkStretchMergeMotion("show-\(round)")
                if options.contains("slow") {
                    withAnimation(.linear(duration: 2)) { shown = true }
                } else {
                    withAnimation { shown = true }
                }
                try? await Task.sleep(for: .milliseconds(options.contains("slow") ? 3000 : 1800))
                if round == 0 { DumpStretchMergeSpecs("\(label)-shown") }
                MarkStretchMergeMotion("hide-\(round)")
                if options.contains("slow") {
                    withAnimation(.linear(duration: 2)) { shown = false }
                } else {
                    withAnimation { shown = false }
                }
                try? await Task.sleep(for: .milliseconds(options.contains("slow") ? 3000 : 1800))
            }
            MarkStretchMergeMotion("done")
            StopStretchMergeMotionLog()
        }
    }
}

struct FormProbeView: View {
    let dark: Bool
    @State private var name = ""
    @State private var filled = "Maya Chen"
    @State private var secret = "secret"
    @State private var notes = "First line\nSecond line"
    @State private var loose = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    TextField("Filled", text: $filled)
                    SecureField("Password", text: $secret)
                    LabeledContent("Email") {
                        TextField("you@example.com", text: $name)
                            .multilineTextAlignment(.trailing)
                    }
                } header: {
                    Text("Account")
                } footer: {
                    Text("Footer text explains the section.")
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                Section {
                    TextField("Rounded border", text: $loose)
                        .textFieldStyle(.roundedBorder)
                }
            }
            .navigationTitle("Form")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(dark ? .dark : .light)
        .task {
            try? await Task.sleep(for: .milliseconds(1500))
            dump()
        }
    }

    private func dump() {
        var items: [[String: Any]] = []
        func rgba(_ color: UIColor?, _ traits: UITraitCollection) -> [Double] {
            guard let color else { return [] }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            return [Double(r), Double(g), Double(b), Double(a)]
        }
        func walk(_ view: UIView, _ window: UIWindow, _ depth: Int) {
            let frame = view.convert(view.bounds, to: window)
            let name = String(describing: type(of: view))
            var item: [String: Any] = [
                "class": name,
                "frame": [Double(frame.minX), Double(frame.minY), Double(frame.width), Double(frame.height)],
                "depth": depth,
            ]
            var keep = false
            if let label = view as? UILabel, let text = label.text, !text.isEmpty {
                item["text"] = text
                item["pointSize"] = Double(label.font.pointSize)
                item["font"] = label.font.fontName
                item["color"] = rgba(label.textColor, view.traitCollection)
                keep = true
            }
            if let field = view as? UITextField {
                item["text"] = field.text ?? ""
                item["placeholder"] = field.placeholder ?? ""
                item["pointSize"] = Double(field.font?.pointSize ?? 0)
                item["font"] = field.font?.fontName ?? ""
                item["color"] = rgba(field.textColor, view.traitCollection)
                item["borderStyle"] = field.borderStyle.rawValue
                keep = true
            }
            if let text = view as? UITextView {
                item["text"] = text.text ?? ""
                item["pointSize"] = Double(text.font?.pointSize ?? 0)
                item["inset"] = [Double(text.textContainerInset.top), Double(text.textContainerInset.left)]
                keep = true
            }
            if name.contains("Cell") || name.contains("Background") || name.contains("Separator")
                || view is UICollectionView || view is UITableView {
                item["cornerRadius"] = Double(view.layer.cornerRadius)
                item["background"] = rgba(view.backgroundColor, view.traitCollection)
                keep = true
            }
            if keep, frame.width > 0, frame.height > 0 { items.append(item) }
            view.subviews.forEach { walk($0, window, depth + 1) }
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let scene = scene as? UIWindowScene else { continue }
            scene.windows.forEach { walk($0, $0, 0) }
        }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("measurements")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONSerialization.data(withJSONObject: items, options: [.sortedKeys]) {
            try? data.write(to: dir.appendingPathComponent("form-\(dark ? "dark" : "light").json"))
        }
    }
}
