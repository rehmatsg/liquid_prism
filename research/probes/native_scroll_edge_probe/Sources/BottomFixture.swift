import SwiftUI

/// Bottom edge fixture (`--bottomEdge <bar>`): one scroll view under a bottom
/// `two` or `one` item toolbar, a `tabs` tab bar, a `safeAreaBar`, a 140 pt
/// `tallBar`, a `field` edited above the keyboard, or `none`.
/// `--content` is `rows`, `black` or `stripes` (2 pt), `--at` is `top`, `mid`
/// or `end`, and `--style` sets `automatic`, `soft` or `hard`; without it the page
/// sets no style. `--list` uses a `List`. It scrolls itself into place, then
/// dumps its layers.
/// `research/benchmarks/bottom_edge_main.dart` is the Flutter twin.
struct BottomFixture: View {
    @State private var position = ScrollPosition(edge: .top)
    @State private var text = ""
    @FocusState private var editing: Bool
    private var bar: String { arg("--bottomEdge") ?? "two" }
    private var content: String { arg("--content") ?? "rows" }
    private var at: String { arg("--at") ?? "mid" }
    private var mode: String { flag("--dark") ? "dark" : "light" }
    private var style: String { arg("--style") ?? "unset" }

    var body: some View {
        Group {
            if bar == "tabs" {
                TabView {
                    Tab("Home", systemImage: "house") { page }
                    Tab("Saved", systemImage: "bookmark") { Color.clear }
                    Tab("More", systemImage: "ellipsis") { Color.clear }
                }
            } else {
                page
            }
        }
        .preferredColorScheme(flag("--dark") ? .dark : .light)
    }

    private var page: some View {
        NavigationStack {
            scroll
                .scrollPosition($position)
                .modifier(EdgeStyle(name: style))
                .navigationTitle("Edge")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if bar == "two" {
                        ToolbarItem(placement: .bottomBar) { Button("Folder", systemImage: "folder") {} }
                        ToolbarSpacer(.flexible, placement: .bottomBar)
                    }
                    if bar == "two" || bar == "one" {
                        ToolbarItem(placement: .bottomBar) { Button("Compose", systemImage: "square.and.pencil") {} }
                    }
                }
                .safeAreaBar(edge: .bottom) {
                    if bar == "safeAreaBar" {
                        Button("Accessory") {}.buttonStyle(.glass).padding(.vertical, 8)
                    }
                    if bar == "field" {
                        TextField("Message", text: $text)
                            .focused($editing)
                            .padding(12)
                            .glassEffect()
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }
                    if bar == "tallBar" {
                        Button("Accessory") {}.buttonStyle(.glass).frame(height: 140)
                    }
                }
                .task {
                    editing = bar == "field"
                    try? await Task.sleep(for: .milliseconds(700))
                    if at == "mid" { position.scrollTo(y: 900) }
                    if at == "end" { position.scrollTo(edge: .bottom) }
                    try? await Task.sleep(for: .milliseconds(900))
                    ExtractScrollEdge("bottom-\(bar)-\(content)-\(at)-\(mode)-\(style)\(flag("--list") ? "-list" : "")", ["style": style, "bar": bar, "content": content, "at": at, "mode": mode])
                }
        }
    }

    @ViewBuilder private var scroll: some View {
        if flag("--list") {
            List(0..<60, id: \.self) { Text("Row \($0)").font(.system(size: 17, weight: .semibold)) }
        } else {
            ScrollView { fill }
        }
    }

    @ViewBuilder private var fill: some View {
        switch content {
        case "black": Color.black.frame(height: 3000)
        case "stripes":
            Canvas { context, size in
                for y in stride(from: 0.0, to: size.height, by: 4) {
                    context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 2)), with: .color(.black))
                }
            }
            .background(.white).frame(height: 3000)
        default:
            VStack(spacing: 0) {
                ForEach(0..<40, id: \.self) { i in
                    HStack(spacing: 14) {
                        Circle().fill(Color(hue: Double(i * 29 % 360) / 360, saturation: 0.6, brightness: 0.9)).frame(width: 40, height: 40)
                        Text("Row \(i)").font(.system(size: 17, weight: .semibold))
                        Spacer()
                    }
                    .padding(.horizontal, 16).frame(height: 64)
                }
            }
        }
    }
}

private struct EdgeStyle: ViewModifier {
    let name: String
    func body(content: Content) -> some View {
        switch name {
        case "automatic": content.scrollEdgeEffectStyle(.automatic, for: .all)
        case "soft": content.scrollEdgeEffectStyle(.soft, for: .all)
        case "hard": content.scrollEdgeEffectStyle(.hard, for: .all)
        default: content
        }
    }
}
