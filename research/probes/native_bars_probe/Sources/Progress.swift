import Foundation

/// What is recorded so far, kept across launches.
struct ProgressStore: Codable {
  /// Bumped when scenes change meaning, so stale progress is dropped.
  static let version = 1
  var version = ProgressStore.version
  var scenes: [String: Set<String>] = [:]
  var tasks: Set<HandTask> = []
  var skippedPositions: Set<Position> = []
  var skippedTasks: Set<HandTask> = []

  static let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  private static let file = folder.appendingPathComponent("progress.json")

  static func load() -> ProgressStore {
    guard let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode(ProgressStore.self, from: data),
      saved.version == version
    else {
      for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where name.hasSuffix(".jsonl") {
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
      }
      return ProgressStore()
    }
    return saved
  }

  func save() { try? JSONEncoder().encode(self).write(to: Self.file, options: .atomic) }

  static func all(for position: Position) -> [ProbeScene] {
    ProbeScene.main + (position.checksSettings ? ProbeScene.settings : [])
  }
  func remaining(_ position: Position) -> [ProbeScene] {
    let done = scenes[position.rawValue] ?? []
    return Self.all(for: position).filter { !done.contains($0.name) }
  }
  func doneCount(_ position: Position) -> Int { Self.all(for: position).count - remaining(position).count }
  func complete(_ position: Position) -> Bool { remaining(position).isEmpty }
}

enum Area: String, CaseIterable {
  case title = "Title bar"
  case toolbar = "Toolbar buttons"
  case search = "Search"
  case tabs = "Tab bar"
  case together = "All bars together"
  case settings = "Large text, right-to-left, bold"

  static func of(_ scene: ProbeScene) -> Area {
    let name = scene.name
    if ProbeScene.settings.contains(where: { $0.name == name }) { return .settings }
    if name.contains("search") { return .search }
    if name.hasPrefix("title") || name == "back" { return .title }
    if name.hasPrefix("all-bars") { return .together }
    if name.contains("tabs") { return .tabs }
    return .toolbar
  }
}
