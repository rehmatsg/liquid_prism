import SwiftUI
import UIKit

/// A sidebar-adaptable tab view with two sections, for issue 190.
struct TabSectionsScene: View {
    @State private var selection = "home"
    @State private var customization = TabSectionsScene.load()
    private var customizable: Bool { Args.scene != "sections" }
    private var hiddenDefault: Bool { Args.scene == "sectionsHidden" }

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: "home") { TabPage(name: "Home") }
                .customizationID("tab.home")
            Tab("Search", systemImage: "magnifyingglass", value: "search", role: .search) { TabPage(name: "Search") }
                .customizationID("tab.search")
            TabSection("Library") {
                Tab("Albums", systemImage: "square.stack", value: "albums") { TabPage(name: "Albums") }
                    .customizationID("tab.albums")
                Tab("Songs", systemImage: "music.note", value: "songs") { TabPage(name: "Songs") }
                    .customizationID("tab.songs")
                    .customizationBehavior(Args.flag("--lockSongs") ? .disabled : .automatic, for: .sidebar, .tabBar)
                Tab("Artists", systemImage: "music.microphone", value: "artists") { TabPage(name: "Artists") }
                    .customizationID("tab.artists")
            }
            .customizationID("section.library")
            TabSection("Playlists") {
                Tab("Favourites", systemImage: "heart", value: "favourites") { TabPage(name: "Favourites") }
                    .customizationID("tab.favourites")
                Tab("Recent", systemImage: "clock", value: "recent") { TabPage(name: "Recent") }
                    .customizationID("tab.recent")
                    .defaultVisibility(hiddenDefault ? .hidden : .automatic, for: .sidebar, .tabBar)
            }
            .customizationID("section.playlists")
            Tab("Settings", systemImage: "gear", value: "settings") { TabPage(name: "Settings") }
                .customizationID("tab.settings")
        }
        .tabViewStyle(.sidebarAdaptable)
        .modifier(CustomizationModifier(enabled: customizable, customization: $customization))
        .onChange(of: selection) { _, new in Sampler.shared.mark("selection", ["value": new]) }
        .onChange(of: customization) { _, new in Self.dump(new); Self.save(new) }
        .onAppear {
            Self.dump(customization)
        }
    }

    static func load() -> TabViewCustomization {
        if Args.flag("--reset") { UserDefaults.standard.removeObject(forKey: "customization") }
        guard let data = UserDefaults.standard.data(forKey: "customization"),
              let value = try? JSONDecoder().decode(TabViewCustomization.self, from: data) else { return TabViewCustomization() }
        return value
    }

    static func save(_ value: TabViewCustomization) {
        if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: "customization") }
    }

    static func dump(_ value: TabViewCustomization) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(value) else { return }
        let text = String(decoding: data, as: UTF8.self)
        Sampler.shared.mark("customization", ["json": text])
        let url = Sampler.shared.directory.appendingPathComponent("customization-\(Args.run).json")
        try? FileManager.default.createDirectory(at: Sampler.shared.directory, withIntermediateDirectories: true)
        try? data.write(to: url)
    }
}

struct CustomizationModifier: ViewModifier {
    let enabled: Bool
    @Binding var customization: TabViewCustomization
    @ViewBuilder func body(content: Content) -> some View {
        if enabled { content.tabViewCustomization($customization) } else { content }
    }
}

struct TabPage: View {
    let name: String
    var body: some View {
        NavigationStack {
            StripeRowsList(name: name)
                .navigationTitle(name)
        }
    }
}

struct StripeRowsList: View {
    let name: String
    var body: some View {
        ScrollView {
            StripeRows(hueOffset: Double(name.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 100) / 100, label: name)
        }
    }
}
