import SwiftUI

enum TitleKind { case inline, large }
enum SearchKind { case none, tabField, tabPlain, top, topAlways, bottom }
enum TopItems { case none, grouped, separate, priority, text, prominent, badge, both, overflowMenu }

/// One arrangement of native bars. `counts` repeats the scene with 1, 2, 3… of its counted thing.
struct ProbeScene: Equatable {
  enum Counted { case top, bottom, tabs }
  var name: String
  var title = TitleKind.inline
  var titleText = "Title"
  var subtitle = false
  var titleMenu = false
  var customTitle = false
  var pushed = false
  var top = TopItems.none
  var topCount = 2
  var bottomCount = 0
  var tabs = 0
  var longLabels = false
  var tabBadges = false
  var prominentTab = false
  var accessory = false
  var minimizes = false
  var search = SearchKind.none
  var counted: Counted?
  var counts: ClosedRange<Int> = 0...0
  var scrolls = false
  var textSize: UIContentSizeCategory?
  var rightToLeft = false
  var boldText = false

  static let longTitle = "A Very Long Page Title That Cannot Fit"

  func with(_ count: Int) -> ProbeScene {
    var copy = self
    switch counted {
    case .top: copy.topCount = count
    case .bottom: copy.bottomCount = count
    case .tabs: copy.tabs = count
    case nil: break
    }
    return copy
  }

  static let main: [ProbeScene] = [
    ProbeScene(name: "title-inline"),
    ProbeScene(name: "title-inline-long", titleText: longTitle, top: .grouped),
    ProbeScene(name: "title-inline-long-back", titleText: longTitle, pushed: true, top: .grouped, topCount: 3),
    ProbeScene(name: "title-inline-subtitle", subtitle: true, top: .grouped),
    ProbeScene(name: "title-menu", titleMenu: true, top: .grouped),
    ProbeScene(name: "title-custom", customTitle: true, top: .grouped),
    ProbeScene(name: "title-large", title: .large, top: .grouped, scrolls: true),
    ProbeScene(name: "title-large-long", title: .large, titleText: longTitle),
    ProbeScene(name: "title-large-subtitle", title: .large, subtitle: true, scrolls: true),
    ProbeScene(name: "back", pushed: true),
    ProbeScene(name: "top-text", top: .text),
    ProbeScene(name: "top-prominent", top: .prominent),
    ProbeScene(name: "top-badge", top: .badge),
    ProbeScene(name: "top-both-sides", top: .both),
    ProbeScene(name: "top-overflow-menu", top: .overflowMenu),
    ProbeScene(name: "limit-top-grouped", top: .grouped, counted: .top, counts: 1...10),
    ProbeScene(name: "limit-top-separate", top: .separate, counted: .top, counts: 1...6),
    ProbeScene(name: "limit-top-priority", top: .priority, counted: .top, counts: 5...9),
    ProbeScene(name: "limit-bottom", counted: .bottom, counts: 1...8),
    ProbeScene(name: "limit-tabs", counted: .tabs, counts: 1...6),
    ProbeScene(name: "tabs-long-labels", tabs: 4, longLabels: true),
    ProbeScene(name: "tabs-badges", tabs: 4, tabBadges: true),
    ProbeScene(name: "tabs-prominent", tabs: 3, prominentTab: true),
    ProbeScene(name: "tabs-accessory", tabs: 4, accessory: true),
    ProbeScene(name: "tab-search", tabs: 4, search: .tabField),
    ProbeScene(name: "tab-search-two", tabs: 2, search: .tabField),
    ProbeScene(name: "tab-search-accessory", tabs: 4, accessory: true, search: .tabField),
    ProbeScene(name: "tab-search-plain", tabs: 3, search: .tabPlain),
    ProbeScene(name: "top-search", search: .top, scrolls: true),
    ProbeScene(name: "top-search-large", title: .large, search: .top, scrolls: true),
    ProbeScene(name: "top-search-actions", top: .grouped, search: .top),
    ProbeScene(name: "top-search-actions-many", top: .grouped, topCount: 4, search: .top),
    ProbeScene(name: "top-search-always", top: .grouped, search: .topAlways, scrolls: true),
    ProbeScene(name: "bottom-search", search: .bottom),
    ProbeScene(name: "bottom-search-actions", bottomCount: 2, search: .bottom),
    ProbeScene(name: "all-bars", title: .large, top: .grouped, bottomCount: 2, tabs: 4, scrolls: true),
    ProbeScene(name: "all-bars-crowded", pushed: true, top: .grouped, bottomCount: 3, tabs: 5, counted: .top, counts: 1...6),
    ProbeScene(name: "all-bars-search", title: .large, top: .grouped, tabs: 4, accessory: true, search: .tabField),
  ]

  static let settings: [ProbeScene] = [
    ProbeScene(name: "large-text-bars", title: .large, top: .grouped, tabs: 4, scrolls: true, textSize: .extraExtraExtraLarge),
    ProbeScene(name: "largest-text-bars", title: .large, top: .grouped, tabs: 4, textSize: .accessibilityExtraExtraExtraLarge),
    ProbeScene(name: "large-text-search", tabs: 4, search: .tabField, textSize: .extraExtraExtraLarge),
    ProbeScene(name: "rtl-bars", title: .large, pushed: true, top: .grouped, tabs: 4, rightToLeft: true),
    ProbeScene(name: "rtl-search", tabs: 4, search: .tabField, rightToLeft: true),
    ProbeScene(name: "bold-bars", title: .large, top: .grouped, tabs: 4, boldText: true),
  ]
}

/// What one shown scene binds; a scene being torn down keeps writing to its own.
@MainActor @Observable final class SceneState {
  var selection = 0
  var query = ""
  var presented = false
  var path: [Int] = []
}

@MainActor @Observable final class Stage {
  static let shared = Stage()
  static let searchTab = 20
  var scene = ProbeScene(name: "blank")
  var generation = 0
  var state = SceneState()

  func show(_ scene: ProbeScene) {
    state = SceneState()
    if scene.pushed { state.path = [1] }
    self.scene = scene
    generation += 1
  }
}

@main
struct BarsProbeApp: App {
  var body: some Scene {
    WindowGroup {
      StageView().onAppear { Director.shared.start() }
    }
  }
}

struct StageView: View {
  let stage = Stage.shared
  var body: some View {
    SceneView(scene: stage.scene, state: stage.state).id(stage.generation)
  }
}

struct SceneView: View {
  let scene: ProbeScene
  @Bindable var state: SceneState

  var body: some View {
    if scene.tabs == 0 {
      page("Title")
    } else if scene.accessory {
      searchable.tabViewBottomAccessory { Text("Accessory").frame(maxWidth: .infinity) }
    } else {
      searchable
    }
  }

  @ViewBuilder var searchable: some View {
    if scene.search == .tabField {
      tabs.searchable(text: $state.query, isPresented: $state.presented).tabViewSearchActivation(.searchTabSelection)
    } else {
      tabs
    }
  }

  var tabs: some View {
    let symbols = ["house", "books.vertical", "square.grid.2x2", "gearshape", "person", "star"]
    let short = ["Home", "Library", "Browse", "Settings", "Profile", "Saved"]
    let long = ["Recommendations", "Subscriptions", "Notifications", "Preferences", "Profile", "Saved"]
    return TabView(selection: $state.selection) {
      ForEach(0..<scene.tabs, id: \.self) { index in
        Tab((scene.longLabels ? long : short)[index], systemImage: symbols[index], value: index) { page("Title") }
          .badge(scene.tabBadges ? (index == 1 ? 3 : index == 2 ? 128 : 0) : 0)
      }
      if scene.prominentTab {
        Tab("Add", systemImage: "plus", value: 10, role: .prominent) { page("Add") }
      }
      if scene.search == .tabField || scene.search == .tabPlain {
        Tab(value: Stage.searchTab, role: .search) {
          if scene.search == .tabPlain {
            NavigationStack {
              Rows().navigationTitle("Search").navigationBarTitleDisplayMode(.inline)
                .searchable(text: $state.query, isPresented: $state.presented)
            }
          } else {
            page("Search")
          }
        }
      }
    }
    .tabBarMinimizeBehavior(scene.minimizes ? .onScrollDown : .never)
  }

  func page(_ name: String) -> some View {
    NavigationStack(path: $state.path) {
      content(name).navigationDestination(for: Int.self) { _ in content(name) }
    }
  }

  @ViewBuilder func content(_ name: String) -> some View {
    let base = Rows()
      .navigationTitle(scene.titleText)
      .navigationBarTitleDisplayMode(scene.title == .large ? .large : .inline)
      .navigationSubtitle(scene.subtitle ? "Subtitle" : "")
      .toolbar { BarItems(scene: scene) }
    let menued = Group {
      if scene.titleMenu { base.toolbarTitleMenu { Button("One") {}; Button("Two") {} } } else { base }
    }
    switch scene.search {
    case .top, .bottom: menued.searchable(text: $state.query, isPresented: $state.presented)
    case .topAlways:
      menued.searchable(
        text: $state.query, isPresented: $state.presented, placement: .navigationBarDrawer(displayMode: .always))
    default: menued
    }
  }
}

/// Item symbols are numbered, so a capture shows which items stayed visible.
struct BarItems: ToolbarContent {
  let scene: ProbeScene

  func button(_ index: Int, bottom: Bool = false) -> some View {
    Button("Item \(index)", systemImage: "\(index).\(bottom ? "square" : "circle")") {}
  }

  @ToolbarContentBuilder var body: some ToolbarContent {
    if scene.customTitle {
      ToolbarItem(placement: .principal) { Text("Custom centred title").frame(width: 240, height: 44).background(.yellow) }
    }
    topItems
    bottomItems
  }

  @ToolbarContentBuilder var topItems: some ToolbarContent {
    if scene.top == .grouped || scene.top == .both || scene.top == .overflowMenu {
      ToolbarItemGroup(placement: .topBarTrailing) { ForEach(1...max(1, scene.topCount), id: \.self) { button($0) } }
    }
    if scene.top == .separate { SeparateItems(count: scene.topCount) }
    if scene.top == .priority { PriorityItems(count: scene.topCount) }
    if scene.top == .both { ToolbarItem(placement: .topBarLeading) { button(8) } }
    if scene.top == .overflowMenu { ToolbarOverflowMenu { Button("More one") {}; Button("More two") {} } }
    if scene.top == .text { ToolbarItem(placement: .topBarTrailing) { Button("Edit") {} } }
    if scene.top == .prominent { ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} } }
    if scene.top == .badge { ToolbarItem(placement: .topBarTrailing) { button(1).badge(3) } }
  }

  @ToolbarContentBuilder var bottomItems: some ToolbarContent {
    if scene.search == .bottom {
      if scene.bottomCount > 0 {
        ToolbarItem(placement: .bottomBar) { button(1, bottom: true) }
        ToolbarSpacer(.flexible, placement: .bottomBar)
      }
      DefaultToolbarItem(kind: .search, placement: .bottomBar)
      if scene.bottomCount > 1 {
        ToolbarSpacer(.flexible, placement: .bottomBar)
        ToolbarItem(placement: .bottomBar) { button(2, bottom: true) }
      }
    } else if scene.bottomCount > 0 {
      ToolbarItemGroup(placement: .bottomBar) {
        ForEach(1...scene.bottomCount, id: \.self) { button($0, bottom: true) }
      }
    }
  }
}

struct SeparateItem: ToolbarContent {
  let index: Int
  let count: Int
  var body: some ToolbarContent {
    if index <= count {
      if index > 1 { ToolbarSpacer(.fixed, placement: .topBarTrailing) }
      ToolbarItem(placement: .topBarTrailing) { Button("Item \(index)", systemImage: "\(index).circle") {} }
    }
  }
}

struct SeparateItems: ToolbarContent {
  let count: Int
  var body: some ToolbarContent {
    SeparateItem(index: 1, count: count)
    SeparateItem(index: 2, count: count)
    SeparateItem(index: 3, count: count)
    SeparateItem(index: 4, count: count)
    SeparateItem(index: 5, count: count)
    SeparateItem(index: 6, count: count)
  }
}

/// Ordinary items followed by item 9, which asks to be kept.
struct PriorityItems: ToolbarContent {
  let count: Int
  var body: some ToolbarContent {
    ToolbarItemGroup(placement: .topBarTrailing) {
      ForEach(1...max(1, count - 1), id: \.self) { Button("Item \($0)", systemImage: "\($0).circle") {} }
    }
    ToolbarItem(placement: .topBarTrailing) { Button("Item 9", systemImage: "9.circle") {} }.visibilityPriority(.high)
  }
}

struct Rows: View {
  var body: some View {
    ScrollView {
      VStack(spacing: 12) {
        ForEach(0..<60, id: \.self) { row in
          Text("Row \(row)").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 12)
            .background(Color(hue: Double(row % 12) / 12, saturation: 0.3, brightness: 0.95), in: .rect(cornerRadius: 10))
        }
      }
      .padding(16)
    }
  }
}
