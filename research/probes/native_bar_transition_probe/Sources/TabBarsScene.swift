import SwiftUI
import UIKit

/// The navigation bar of one tab in a tab-switch scene.
///
/// `trailing` lists glass groups: items in one inner array share a capsule, and a fixed toolbar spacer
/// separates the groups. An item named `text:<title>` is a text button; any other name is an SF Symbol.
struct TabBarConfig {
    var title: String? = nil
    var large = false
    var subtitle: String? = nil
    var menu = false
    var principal: String? = nil
    var leading: [String] = []
    var trailing: [[String]] = []
    var prominent: String? = nil
    var bottom: [String] = []
}

/// The two tabs of each `tab-<case>` scene; tab A is selected at launch.
enum TabBarCases {
    static func pair(_ scene: String) -> (TabBarConfig, TabBarConfig) {
        let name = String(scene.dropFirst("tab-".count))
        let library = TabBarConfig(title: "Library")
        func acts(_ a: [[String]], _ b: [[String]]) -> (TabBarConfig, TabBarConfig) {
            var first = library, second = library
            first.trailing = a
            second.trailing = b
            return (first, second)
        }
        switch name {
        case "title-inline-none": return (TabBarConfig(title: "Inbox"), TabBarConfig())
        case "title-large-none": return (TabBarConfig(title: "Inbox", large: true), TabBarConfig())
        case "title-inline-inline": return (TabBarConfig(title: "Inbox"), TabBarConfig(title: "Settings and Privacy"))
        case "title-inline-same": return (TabBarConfig(title: "Library"), TabBarConfig(title: "Library"))
        case "title-large-large": return (TabBarConfig(title: "Inbox", large: true), TabBarConfig(title: "Settings", large: true))
        case "title-large-same": return (TabBarConfig(title: "Library", large: true), TabBarConfig(title: "Library", large: true))
        case "title-large-inline": return (TabBarConfig(title: "Inbox", large: true), TabBarConfig(title: "Settings"))
        case "title-subtitle": return (TabBarConfig(title: "Inbox", subtitle: "12 unread"), TabBarConfig(title: "Settings"))
        case "title-large-subtitle": return (TabBarConfig(title: "Inbox", large: true, subtitle: "12 unread"), TabBarConfig(title: "Settings", large: true))
        case "title-menu": return (TabBarConfig(title: "Inbox", menu: true), TabBarConfig(title: "Settings"))
        case "title-principal": return (TabBarConfig(title: "Inbox", principal: "Mailboxes"), TabBarConfig(title: "Settings"))
        case "title-long": return (TabBarConfig(title: "A much longer title that has to truncate in the bar"), TabBarConfig(title: "Inbox"))
        case "lead-none": return (TabBarConfig(title: "Inbox", leading: ["xmark"]), TabBarConfig(title: "Settings"))
        case "lead-same": return (TabBarConfig(title: "Inbox", leading: ["line.3.horizontal"]), TabBarConfig(title: "Settings", leading: ["line.3.horizontal"]))
        case "lead-swap": return (TabBarConfig(title: "Inbox", leading: ["xmark"]), TabBarConfig(title: "Settings", leading: ["gear"]))
        case "act-same": return acts([["square.and.arrow.up"]], [["square.and.arrow.up"]])
        case "act-swap": return acts([["star"]], [["bell"]])
        case "act-drop": return acts([["star", "heart"]], [])
        case "act-grow": return acts([["star"]], [["star", "heart"]])
        case "act-split": return acts([["star", "heart"]], [["star"], ["heart"]])
        case "act-group-swap": return acts([["star", "heart"]], [["bell", "gear"]])
        case "act-groups": return acts([["star", "heart"], ["ellipsis"]], [["star"]])
        case "act-text": return acts([["text:Edit"]], [["square.and.pencil"]])
        case "act-text-same": return acts([["text:Edit"]], [["text:Edit"]])
        case "act-prominent":
            let (plain, b) = acts([["star"]], [["star"]])
            var a = plain
            a.prominent = "checkmark"
            return (a, b)
        case "bar-full":
            return (
                TabBarConfig(title: "Inbox", large: true, leading: ["xmark"], trailing: [["star", "heart"], ["ellipsis"]]),
                TabBarConfig(title: "Settings", leading: ["gear"], trailing: [["bell"]])
            )
        case "bottom":
            var a = library
            a.bottom = ["folder", "|", "square.and.pencil"]
            return (a, library)
        default: return (TabBarConfig(title: "Inbox"), TabBarConfig())
        }
    }
}

/// A two-tab view for measuring what the navigation bar does when the selected tab changes.
///
/// Each tab is its own `NavigationStack`, configured from `TabBarCases`. The selection is logged as a
/// `selection` event.
struct TabBarsScene: View {
    @State private var selection = "a"

    var body: some View {
        let (a, b) = TabBarCases.pair(Args.scene)
        TabView(selection: $selection) {
            Tab("Alpha", systemImage: "a.circle", value: "a") { TabBarsPage(name: "Alpha", bar: a) }
            Tab("Beta", systemImage: "b.circle", value: "b") { TabBarsPage(name: "Beta", bar: b) }
        }
        .onChange(of: selection) { _, new in Sampler.shared.mark("selection", ["value": new]) }
    }
}

struct TabBarsPage: View {
    let name: String
    let bar: TabBarConfig

    var body: some View {
        NavigationStack {
            StripeRowsList(name: name)
                .modifier(TabBarTitle(bar: bar))
                .navigationBarTitleDisplayMode(bar.large ? .large : .inline)
                .toolbar { TabBarToolbar(bar: bar) }
        }
    }
}

struct TabBarTitle: ViewModifier {
    let bar: TabBarConfig

    func body(content: Content) -> some View {
        switch (bar.title, bar.subtitle, bar.menu) {
        case let (title?, subtitle?, _): content.navigationTitle(title).navigationSubtitle(subtitle)
        case let (title?, nil, true): content.navigationTitle(title).toolbarTitleMenu {
            Button("Inbox", systemImage: "tray") {}
            Button("Archive", systemImage: "archivebox") {}
        }
        case let (title?, nil, false): content.navigationTitle(title)
        default: content
        }
    }
}

struct TabBarToolbar: ToolbarContent {
    let bar: TabBarConfig

    var body: some ToolbarContent {
        if let principal = bar.principal {
            ToolbarItem(placement: .principal) {
                Label(principal, systemImage: "tray.2").labelStyle(.titleAndIcon).font(.headline)
            }
        }
        ForEach(bar.leading, id: \.self) { name in
            ToolbarItem(id: "lead-\(name)", placement: .topBarLeading) { TabBarButton(name: name) }
        }
        ForEach(Array(bar.trailing.enumerated()), id: \.offset) { index, group in
            if index > 0 {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
            ForEach(group, id: \.self) { name in
                ToolbarItem(id: "trail-\(name)", placement: .topBarTrailing) { TabBarButton(name: name) }
            }
        }
        if let prominent = bar.prominent {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", systemImage: prominent) {}.accessibilityIdentifier("item-done")
            }
        }
        ForEach(Array(bar.bottom.enumerated()), id: \.offset) { _, name in
            if name == "|" {
                ToolbarSpacer(.flexible, placement: .bottomBar)
            } else {
                ToolbarItem(id: "bottom-\(name)", placement: .bottomBar) { TabBarButton(name: name) }
            }
        }
    }
}

struct TabBarButton: View {
    let name: String

    var body: some View {
        if name.hasPrefix("text:") {
            let title = String(name.dropFirst("text:".count))
            Button(title) {}.accessibilityIdentifier("item-\(title)")
        } else {
            Button(name, systemImage: name) {}.accessibilityIdentifier("item-\(name)")
        }
    }
}
