import SwiftUI

struct ProbeScene: Equatable {
  var name: String
  var tabs = 4
  var activation = true
  var accessory = false
  var prominent = false
  var toolbar = false

  static let all: [ProbeScene] = [
    ProbeScene(name: "activation-4"),
    ProbeScene(name: "activation-3", tabs: 3),
    ProbeScene(name: "activation-2", tabs: 2),
    ProbeScene(name: "activation-4-accessory", accessory: true),
    ProbeScene(name: "plain-4", activation: false),
    ProbeScene(name: "plain-3", tabs: 3, activation: false),
    ProbeScene(name: "prominent-3", tabs: 3, prominent: true),
    ProbeScene(name: "toolbar-search", toolbar: true),
  ]
}

/// The state one shown scene binds; a scene being torn down keeps writing to its own.
@MainActor @Observable final class SceneState {
  var selection = 0
  var query = ""
  var presented = false
}

@MainActor @Observable final class ProbeModel {
  static let shared = ProbeModel()
  static let searchTab = 20
  var scene = ProbeScene.all[0]
  var generation = 0
  var state = SceneState()
  var headline = "Starting"
  var detail = ""
  var done: [String] = []

  func show(_ scene: ProbeScene) {
    state = SceneState()
    self.scene = scene
    generation += 1
  }
}

@main
struct SearchRoleProbeApp: App {
  var body: some Scene {
    WindowGroup {
      RootView().onAppear { Recorder.shared.start() }
    }
  }
}

struct RootView: View {
  let model = ProbeModel.shared

  var body: some View {
    SceneView(scene: model.scene, state: model.state).id(model.generation)
  }
}

struct SceneView: View {
  let scene: ProbeScene
  @Bindable var state: SceneState

  var body: some View {
    Group {
      if scene.toolbar {
        ToolbarScene(state: state)
      } else {
        accessory
      }
    }
  }

  @ViewBuilder var accessory: some View {
    if scene.accessory {
      searchable.tabViewBottomAccessory { Text("Accessory").frame(maxWidth: .infinity) }
    } else {
      searchable
    }
  }

  @ViewBuilder var searchable: some View {
    if scene.activation {
      tabs
        .searchable(text: $state.query, isPresented: $state.presented)
        .tabViewSearchActivation(.searchTabSelection)
    } else {
      tabs
    }
  }

  var tabs: some View {
    let symbols = ["house", "books.vertical", "square.grid.2x2", "gearshape"]
    let titles = ["Home", "Library", "Browse", "Settings"]
    return TabView(selection: $state.selection) {
      ForEach(0..<scene.tabs, id: \.self) { index in
        Tab(titles[index], systemImage: symbols[index], value: index) {
          Page(title: titles[index])
        }
      }
      if scene.prominent {
        Tab("Add", systemImage: "plus", value: 10, role: .prominent) { Page(title: "Add") }
      }
      Tab(value: ProbeModel.searchTab, role: .search) {
        if scene.activation {
          Page(title: "Search")
        } else {
          PlainSearchPage(state: state)
        }
      }
    }
    .tabBarMinimizeBehavior(.onScrollDown)
  }
}

struct PlainSearchPage: View {
  @Bindable var state: SceneState
  var body: some View {
    NavigationStack {
      Rows().navigationTitle("Search").navigationBarTitleDisplayMode(.inline)
        .searchable(text: $state.query, isPresented: $state.presented)
    }
  }
}

struct ToolbarScene: View {
  @Bindable var state: SceneState
  var body: some View {
    NavigationStack {
      Rows().navigationTitle("Toolbar").navigationBarTitleDisplayMode(.inline)
        .searchable(text: $state.query, isPresented: $state.presented)
        .toolbar {
          ToolbarItem(placement: .bottomBar) { Button("Filter", systemImage: "line.3.horizontal.decrease") {} }
          ToolbarSpacer(.flexible, placement: .bottomBar)
          DefaultToolbarItem(kind: .search, placement: .bottomBar)
          ToolbarSpacer(.flexible, placement: .bottomBar)
          ToolbarItem(placement: .bottomBar) { Button("New", systemImage: "square.and.pencil") {} }
        }
    }
  }
}

struct Page: View {
  let title: String
  var body: some View {
    NavigationStack {
      Rows().navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
  }
}

struct Rows: View {
  let model = ProbeModel.shared
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text(model.headline).font(.title3.bold())
        Text(model.detail).font(.callout)
        ForEach(model.done, id: \.self) { Label($0, systemImage: "checkmark.circle.fill").font(.footnote) }
        ForEach(0..<60, id: \.self) { row in
          Text("Row \(row)").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 12)
            .background(Color(hue: Double(row % 12) / 12, saturation: 0.35, brightness: 0.95), in: .rect(cornerRadius: 10))
        }
      }
      .padding(16)
    }
  }
}
