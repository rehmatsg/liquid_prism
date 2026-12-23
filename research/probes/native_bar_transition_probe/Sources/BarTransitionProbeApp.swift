import SwiftUI
import UIKit

@main
struct BarTransitionProbeApp: App {
    var body: some Scene {
        WindowGroup {
            Root()
                .preferredColorScheme(Args.dark ? .dark : .light)
                .task { Sampler.shared.start() }
        }
    }
}

struct Root: View {
    var body: some View {
        switch Args.scene {
        case "sections", "sectionsCustom", "sectionsHidden": TabSectionsScene()
        case let scene where scene.hasPrefix("tab-"): TabBarsScene()
        default: BarScene(scene: Args.scene)
        }
    }
}

/// Toolbar layout of one page in a scene; a leading `*` marks a prominent item.
struct PageBars {
    var trailing: [String] = []
    var leading: [String] = []
    var bottom: [String] = []
}

/// The toolbar of page A and page B for each scene name.
enum SceneBars {
    static func bars(_ scene: String, page: Int) -> PageBars {
        let a = page == 0
        switch scene {
        case "same": return PageBars(trailing: ["square.and.arrow.up"])
        case "same2": return PageBars(trailing: ["star", "heart"])
        case "swap": return PageBars(trailing: a ? ["star", "heart"] : ["star", "bell"])
        case "drop": return PageBars(trailing: a ? ["star", "heart"] : [])
        case "add": return PageBars(trailing: a ? [] : ["star", "heart"])
        case "grow": return PageBars(trailing: a ? ["star"] : ["star", "heart"])
        case "promOne": return PageBars(trailing: a ? ["*checkmark"] : ["ellipsis"])
        case "promSame": return PageBars(trailing: a ? ["*checkmark"] : ["checkmark"])
        case "promLeave": return PageBars(trailing: a ? ["plus", "*checkmark"] : ["plus"])
        case "promStay": return PageBars(trailing: a ? ["plus", "*checkmark"] : ["*checkmark"])
        case "promSwap": return PageBars(trailing: a ? ["plus", "*checkmark"] : ["ellipsis"])
        case "leading": return PageBars(trailing: [], leading: a ? ["xmark"] : [])
        case "leadingBoth": return PageBars(trailing: ["square.and.arrow.up"], leading: a ? ["xmark"] : [])
        case "bottomSame": return PageBars(bottom: ["folder", "|", "square.and.pencil"])
        case "bottomSwap": return PageBars(bottom: a ? ["folder", "|", "square.and.pencil"] : ["trash", "|", "square.and.pencil"])
        case "bottomDrop": return PageBars(bottom: a ? ["folder", "|", "square.and.pencil"] : [])
        case "cover", "sheet": return PageBars(trailing: ["star", "heart"], bottom: ["|", "square.and.pencil"])
        default: return PageBars()
        }
    }
}

struct BarScene: View {
    let scene: String
    @State private var path: [Int] = []
    @State private var cover = false
    @State private var sheet = false
    var body: some View {
        NavigationStack(path: $path) {
            Page(scene: scene, page: 0, present: present)
                .navigationDestination(for: Int.self) { page in
                    Page(scene: scene, page: page, present: present)
                }
        }
        .onChange(of: path) { _, new in Sampler.shared.mark("path", ["count": new.count]) }
        .onChange(of: cover) { _, new in Sampler.shared.mark("cover", ["shown": new]) }
        .onChange(of: sheet) { _, new in Sampler.shared.mark("sheet", ["shown": new]) }
        .fullScreenCover(isPresented: $cover) { Presented(title: "Cover") { cover = false } }
        .sheet(isPresented: $sheet) { Presented(title: "Sheet") { sheet = false } }
        .onAppear { if flag("--startB") { path = [1] } }
    }
    private func present() {
        if scene == "sheet" { sheet = true } else { cover = true }
    }
}

struct Presented: View {
    let title: String
    let close: () -> Void
    var body: some View {
        NavigationStack {
            Stripes(hueOffset: 0.33, label: title)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Close", systemImage: "checkmark", action: close).accessibilityIdentifier("close")
                    }
                }
        }
    }
}

struct Page: View {
    let scene: String
    let page: Int
    let present: () -> Void
    var body: some View {
        let bars = SceneBars.bars(scene, page: page)
        ScrollView {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    NavigationLink(value: page + 1) {
                        Text("Push").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("push")
                    if scene == "cover" || scene == "sheet" {
                        Button(action: present) {
                            Text("Present").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("present")
                    }
                }
                .padding(16)
                StripeRows(hueOffset: page == 0 ? 0 : 0.5, label: page == 0 ? "A" : "B")
            }
        }
        .background(PageBackground(page: page))
        .navigationTitle(page == 0 ? "Page A" : "Page B")
        .navigationBarTitleDisplayMode(flag("--large") ? .large : .inline)
        .toolbar { PageToolbar(bars: bars) }
        .onAppear { Sampler.shared.mark("appear", ["page": page]) }
        .onDisappear { Sampler.shared.mark("disappear", ["page": page]) }
    }
}

struct PageToolbar: ToolbarContent {
    let bars: PageBars
    var body: some ToolbarContent {
        ForEach(bars.leading, id: \.self) { name in
            ToolbarItem(id: "lead-\(name)", placement: .topBarLeading) {
                Button(name, systemImage: name) {}.accessibilityIdentifier("item-\(name)")
            }
        }
        ForEach(bars.trailing, id: \.self) { name in
            ToolbarItem(id: "trail-\(name)", placement: .topBarTrailing) {
                if name.hasPrefix("*") {
                    Button(name, systemImage: String(name.dropFirst())) {}.buttonStyle(.glassProminent)
                } else {
                    Button(name, systemImage: name) {}.accessibilityIdentifier("item-\(name)")
                }
            }
        }
        ForEach(Array(bars.bottom.enumerated()), id: \.offset) { _, name in
            if name == "|" {
                ToolbarSpacer(.flexible, placement: .bottomBar)
            } else {
                ToolbarItem(id: "bottom-\(name)", placement: .bottomBar) {
                    Button(name, systemImage: name) {}.accessibilityIdentifier("item-\(name)")
                }
            }
        }
    }
}

struct StripeRows: View {
    let hueOffset: Double
    let label: String
    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(0..<60) { row in
                ZStack {
                    Rectangle().fill(Color(hue: (hueOffset + Double(row) * 0.07).truncatingRemainder(dividingBy: 1), saturation: 0.8, brightness: 0.9))
                    Text("\(label) row \(row)").font(.title3.bold()).foregroundStyle(.white)
                }
                .frame(height: 64)
            }
        }
    }
}

struct Stripes: View {
    let hueOffset: Double
    let label: String
    var body: some View {
        ScrollView {
            HStack {
                Text(label).font(.largeTitle.bold())
                Spacer()
            }
            .padding(16)
            StripeRows(hueOffset: hueOffset, label: label)
        }
    }
}

/// A saturated gradient that fills the page, including the area under the bars.
struct PageBackground: View {
    let page: Int
    var body: some View {
        let colors: [Color] = flag("--plain") ? [Color(white: 0.92), Color(white: 0.92)] : [.pink, .orange, .yellow, .green, .teal, .blue, .purple]
        LinearGradient(colors: page == 0 ? colors : colors.reversed(), startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}
