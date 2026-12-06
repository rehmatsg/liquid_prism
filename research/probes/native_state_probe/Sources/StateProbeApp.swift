import SwiftUI

func arg(_ name: String) -> String? {
    let a = ProcessInfo.processInfo.arguments
    guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
    return a[i + 1]
}

func flag(_ name: String) -> Bool { ProcessInfo.processInfo.arguments.contains(name) }

struct Backdrop: View {
    var body: some View {
        switch arg("--bg") ?? "stripes" {
        case "white": Color.white
        case "black": Color.black
        case "grey": Color(white: 0.5)
        case "system": Color(uiColor: .systemBackground)
        case "grouped": Color(uiColor: .systemGroupedBackground)
        default:
            GeometryReader { g in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { i in
                        Color(hue: Double(i) / 8, saturation: 0.9, brightness: i % 2 == 0 ? 0.95 : 0.45)
                            .frame(width: g.size.width / 8)
                    }
                }
            }
        }
    }
}

struct Controls: View {
    @State var on = true
    @State var off = false
    @State var value = 0.5
    @State var pick = 1
    var body: some View {
        VStack(spacing: 28) {
            HStack(spacing: 24) {
                Toggle("", isOn: $on).labelsHidden()
                Toggle("", isOn: $off).labelsHidden()
                Toggle("", isOn: $on).labelsHidden().disabled(true)
                Toggle("", isOn: $off).labelsHidden().disabled(true)
            }
            Slider(value: $value)
            Slider(value: $value).disabled(true)
            Picker("", selection: $pick) {
                Text("One").tag(0); Text("Two").tag(1); Text("Three").tag(2)
            }.pickerStyle(.segmented)
            Picker("", selection: $pick) {
                Text("One").tag(0); Text("Two").tag(1); Text("Three").tag(2)
            }.pickerStyle(.segmented).disabled(true)
            HStack(spacing: 16) {
                Button("Glass") {}.buttonStyle(.glass)
                Button("Glass") {}.buttonStyle(.glass).disabled(true)
                Button("Tint") {}.buttonStyle(.glassProminent)
                Button("Tint") {}.buttonStyle(.glassProminent).disabled(true)
            }
        }
        .padding(.horizontal, 24)
    }
}

struct Ticks: View {
    @State var values: [Double] = [0.5, 0.5, 0.4, 0.5, 0.5, 0.5, 0.5, 0.5]
    let steps: [Double] = [2, 4, 5, 10, 20, 40, 50, 100]
    var body: some View {
        VStack(spacing: 22) {
            ForEach(0..<steps.count, id: \.self) { i in
                Slider(value: $values[i], in: 0...1, step: 1 / steps[i])
                    .disabled(flag("--disabled"))
            }
        }
        .padding(.horizontal, 24)
    }
}

struct Toggles: View {
    @State var on = true
    @State var off = false
    var body: some View {
        VStack(spacing: 24) {
            List {
                Toggle("Wi-Fi", isOn: $on)
                Toggle("Bluetooth", isOn: $off)
                Toggle(isOn: $on) { Label("Airplane Mode", systemImage: "airplane") }
            }
            .frame(height: 260)
            .scrollContentBackground(.hidden)
            HStack(spacing: 16) {
                Toggle("Bold", isOn: $on).toggleStyle(.button)
                Toggle("Bold", isOn: $off).toggleStyle(.button)
                Toggle(isOn: $on) { Image(systemName: "bold") }.toggleStyle(.button)
                Toggle(isOn: $off) { Image(systemName: "bold") }.toggleStyle(.button)
            }
            HStack(spacing: 16) {
                Toggle("Bold", isOn: $on).toggleStyle(.button).buttonStyle(.glass)
                Toggle("Bold", isOn: $off).toggleStyle(.button).buttonStyle(.glass)
                Toggle(isOn: $on) { Image(systemName: "bold") }.toggleStyle(.button).buttonStyle(.glass)
                Toggle(isOn: $off) { Image(systemName: "bold") }.toggleStyle(.button).buttonStyle(.glass)
            }
        }
    }
}

struct Margins: View {
    @State private var report = ""
    var body: some View {
        NavigationStack {
            List {
                Section { Text(report).font(.caption.monospaced()) }
                Section { ForEach(0..<30, id: \.self) { Text("Row \($0)") } }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = scene.windows.first, let root = window.rootViewController else { return }
            func find(_ view: UIView) -> UINavigationBar? {
                if let bar = view as? UINavigationBar { return bar }
                for child in view.subviews { if let bar = find(child) { return bar } }
                return nil
            }
            let bar = find(window)
            report = "window \(window.bounds.size)\nroot margins \(root.view.directionalLayoutMargins)\nsystem min \(root.systemMinimumLayoutMargins)\nbar frame \(bar?.frame ?? .zero)\nbar margins \(bar?.directionalLayoutMargins ?? .zero)\nsafe \(window.safeAreaInsets)"
        }
    }
}

struct Bars: View {
    let variant = arg("--variant") ?? "confirm"
    var body: some View {
        NavigationStack {
            ZStack {
                Backdrop().ignoresSafeArea()
                if flag("--list") {
                    List(0..<40, id: \.self) { Text("Row \($0)") }.scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Inbox")
            .navigationBarTitleDisplayMode(flag("--large") ? .large : .inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if variant == "close" {
                        Button(role: .close) {}
                    } else if variant == "cancel" {
                        Button(role: .cancel) {}
                    } else {
                        Button {} label: { Image(systemName: "chevron.left") }
                    }
                }
                if variant == "avatar" {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {} label: { Image(systemName: "person.crop.circle.fill").font(.system(size: 30)) }
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {} label: { Image(systemName: "square.and.arrow.up") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {} label: { Image(systemName: "ellipsis") }
                }
                if variant == "confirm" || variant == "close" || variant == "cancel" {
                    ToolbarItem(placement: .topBarTrailing) {
                        if flag("--text") { Button("Done", role: .confirm) {} } else { Button(role: .confirm) {} }
                    }
                }
                if variant == "prominent" {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {} label: { Image(systemName: "plus") }.buttonStyle(.glassProminent)
                    }
                }
                if flag("--bottom") {
                    ToolbarItem(placement: .bottomBar) { Button {} label: { Image(systemName: "trash") } }
                    ToolbarItem(placement: .bottomBar) { Button {} label: { Image(systemName: "folder") } }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button {} label: { Image(systemName: "square.and.pencil") }.buttonStyle(.glassProminent)
                    }
                }
            }
            .modifier(TitleMenu(enabled: flag("--titlemenu")))
        }
    }
}

struct TitleMenu: ViewModifier {
    let enabled: Bool
    func body(content: Content) -> some View {
        if enabled {
            content.toolbarTitleMenu {
                Button("Rename") {}
                Button("Move") {}
            }
        } else {
            content
        }
    }
}

struct UIKitTicks: UIViewRepresentable {
    let ticks: Int
    func makeUIView(context: Context) -> UISlider {
        let s = UISlider()
        s.value = 0.5
        s.trackConfiguration = UISlider.TrackConfiguration(allowsTickValuesOnly: true, numberOfTicks: ticks)
        s.isEnabled = !flag("--disabled")
        return s
    }
    func updateUIView(_ v: UISlider, context: Context) {}
}

struct KitTicks: View {
    @State var v = 0.5
    var body: some View {
        VStack(spacing: 22) {
            ForEach([3, 5, 6, 11, 21, 41, 51, 101], id: \.self) { n in UIKitTicks(ticks: n).frame(height: 30) }
        }
        .padding(.horizontal, 24)
    }
}

struct KitButton: UIViewRepresentable {
    let prominent: Bool
    let enabled: Bool
    func makeUIView(context: Context) -> UIButton {
        var c = prominent ? UIButton.Configuration.prominentGlass() : UIButton.Configuration.glass()
        c.title = prominent ? "Tint" : "Glass"
        let b = UIButton(configuration: c)
        b.isEnabled = enabled
        return b
    }
    func updateUIView(_ v: UIButton, context: Context) {}
}

struct KitButtons: View {
    @State var on = true
    var body: some View {
        VStack(spacing: 28) {
            HStack(spacing: 16) {
                KitButton(prominent: false, enabled: true).fixedSize()
                KitButton(prominent: false, enabled: false).fixedSize()
                KitButton(prominent: true, enabled: true).fixedSize()
                KitButton(prominent: true, enabled: false).fixedSize()
            }
            HStack(spacing: 16) {
                Button("Glass") {}.buttonStyle(.glass)
                Button("Plain") {}
                Button("Bordered") {}.buttonStyle(.bordered)
                Button("Filled") {}.buttonStyle(.borderedProminent)
            }
            Text("reduceTransparency \(UIAccessibility.isReduceTransparencyEnabled ? "on" : "off")  onOff \(UIAccessibility.isOnOffSwitchLabelsEnabled ? "on" : "off")  contrast \(UIAccessibility.isDarkerSystemColorsEnabled ? "on" : "off")").font(.caption)
            HStack(spacing: 24) {
                Toggle("", isOn: $on).labelsHidden()
                Toggle("", isOn: .constant(false)).labelsHidden()
            }
        }
    }
}

struct LabelSwitch: UIViewRepresentable {
    let on: Bool
    let enabled: Bool
    let rtl: Bool
    func makeUIView(context: Context) -> UISwitch {
        let s = UISwitch()
        s.isOn = on
        s.isEnabled = enabled
        if rtl { s.semanticContentAttribute = .forceRightToLeft }
        let sel = NSSelectorFromString("_setAlwaysShowsOnOffLabel:")
        if s.responds(to: sel) {
            typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Void
            unsafeBitCast(s.method(for: sel), to: Setter.self)(s, sel, true)
        }
        return s
    }
    func updateUIView(_ v: UISwitch, context: Context) {}
}

struct OnOff: View {
    var body: some View {
        VStack(spacing: 28) {
            HStack(spacing: 24) {
                LabelSwitch(on: true, enabled: true, rtl: false).fixedSize()
                LabelSwitch(on: false, enabled: true, rtl: false).fixedSize()
                LabelSwitch(on: true, enabled: false, rtl: false).fixedSize()
                LabelSwitch(on: false, enabled: false, rtl: false).fixedSize()
            }
            HStack(spacing: 24) {
                LabelSwitch(on: true, enabled: true, rtl: true).fixedSize()
                LabelSwitch(on: false, enabled: true, rtl: true).fixedSize()
            }
        }
    }
}

struct Tabs: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") { Bars() }
            Tab("Search", systemImage: "magnifyingglass") { Backdrop().ignoresSafeArea() }
            Tab("Library", systemImage: "books.vertical.fill") { Backdrop().ignoresSafeArea() }
            Tab("Profile", systemImage: "person.fill") { Backdrop().ignoresSafeArea() }
        }
    }
}

struct KitWell: UIViewRepresentable {
    let color: UIColor?
    let enabled: Bool
    func makeUIView(context: Context) -> UIColorWell {
        let w = UIColorWell()
        w.title = "Accent"
        w.selectedColor = color
        w.isEnabled = enabled
        return w
    }
    func updateUIView(_ v: UIColorWell, context: Context) {}
}

struct KitWells: View {
    @State var info = ""
    let wells: [(UIColor?, Bool)] = [
        (.systemBlue, true), (UIColor.systemBlue.withAlphaComponent(0.5), true),
        (UIColor.systemBlue.withAlphaComponent(0), true), (nil, true), (.systemBlue, false),
    ]
    var body: some View {
        VStack(spacing: 28) {
            HStack(spacing: 24) {
                ForEach(wells.indices, id: \.self) { i in KitWell(color: wells[i].0, enabled: wells[i].1).fixedSize() }
            }
            HStack(spacing: 24) {
                ColorPicker("", selection: .constant(Color.blue)).labelsHidden()
                ColorPicker("", selection: .constant(Color.blue.opacity(0.5))).labelsHidden()
            }
            Text(info).font(.caption).multilineTextAlignment(.center)
        }
        .onAppear {
            let w = UIColorWell()
            w.selectedColor = .systemBlue
            info = "intrinsic \(w.intrinsicContentSize)  label \(w.accessibilityLabel ?? "nil")  value \(w.accessibilityValue ?? "nil")  traits \(w.accessibilityTraits.rawValue)"
        }
    }
}

@main
struct StateProbeApp: App {
    var body: some Scene {
        WindowGroup {
            switch arg("--scene") ?? "controls" {
            case "bars": Bars()
            case "margins": Margins()
            case "kitticks": ZStack { Backdrop().ignoresSafeArea(); KitTicks() }
            case "kitwells": ZStack { Backdrop().ignoresSafeArea(); KitWells() }
            case "kitbuttons": ZStack { Backdrop().ignoresSafeArea(); KitButtons() }
            case "onoff": ZStack { Backdrop().ignoresSafeArea(); OnOff() }
            case "tabs": Tabs()
            case "ticks": ZStack { Backdrop().ignoresSafeArea(); Ticks() }
            case "toggles": ZStack { Backdrop().ignoresSafeArea(); Toggles() }
            default: ZStack { Backdrop().ignoresSafeArea(); Controls() }
            }
        }
    }
}
