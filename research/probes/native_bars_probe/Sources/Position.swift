import SwiftUI

/// Ways to hold the device, in the suggested order: each needs one small move from the one before.
enum Position: String, CaseIterable, Codable {
  case foldedUpright, foldedBarLeft, foldedBarRight
  case openSideways, halfSideways, openUpright, halfUpright
  case splitLeft, splitRight
  case phoneUpright, phoneSideways

  enum Fold { case folded, open, half, none }

  static let duo: [Position] = [
    .foldedUpright, .foldedBarLeft, .foldedBarRight, .openSideways, .halfSideways, .openUpright, .halfUpright,
    .splitLeft, .splitRight,
  ]
  static let phone: [Position] = [.phoneUpright, .phoneSideways]

  var optional: Bool { self == .splitLeft || self == .splitRight }
  var split: Bool { optional }
  var checksSettings: Bool { [.foldedUpright, .openSideways, .phoneUpright].contains(self) }

  var fold: Fold {
    switch self {
    case .foldedUpright, .foldedBarLeft, .foldedBarRight: .folded
    case .halfSideways, .halfUpright: .half
    case .phoneUpright, .phoneSideways: .none
    default: .open
    }
  }

  var upright: Bool { [.foldedUpright, .openUpright, .halfUpright, .phoneUpright].contains(self) }

  var name: String {
    switch self {
    case .foldedUpright: "Shut, upright"
    case .foldedBarLeft: "Shut, sideways, clock on the left"
    case .foldedBarRight: "Shut, sideways, clock on the right"
    case .openSideways: "Open flat, sideways"
    case .halfSideways: "Half folded, sideways"
    case .openUpright: "Open flat, upright"
    case .halfUpright: "Half folded, upright"
    case .splitLeft: "Two apps, this one on the left"
    case .splitRight: "Two apps, this one on the right"
    case .phoneUpright: "Upright"
    case .phoneSideways: "Sideways"
    }
  }

  /// The moves that lead here from `current`, leaving out what already matches.
  func moves(from current: Position?) -> [String] {
    if split {
      let side = self == .splitLeft ? "left" : "right"
      var steps: [String] = []
      if current?.fold != .open { steps.append("Open the phone flat and hold it sideways.") }
      steps.append(current?.split == true ? "Swap the two apps, so this one is on the \(side)." : "Put any other app beside this one.")
      if current?.split != true { steps.append("Keep this app on the \(side).") }
      return steps
    }
    var steps: [String] = []
    if current?.split == true { steps.append("Make this app full screen again.") }
    if current?.fold != fold {
      switch fold {
      case .folded: steps.append("Fold the phone shut.")
      case .open: steps.append("Open the phone until it is completely flat.")
      case .half: steps.append("Bend it about halfway, like a small laptop.")
      case .none: break
      }
    }
    if self == .foldedBarLeft || self == .foldedBarRight {
      let side = self == .foldedBarLeft ? "left" : "right"
      steps.append(
        current == .foldedBarLeft || current == .foldedBarRight
          ? "Turn it all the way around, so the clock is on the \(side)." : "Turn it sideways, so the clock is on the \(side).")
    } else if current == nil || current!.upright != upright {
      steps.append(upright ? "Hold it upright, taller than it is wide." : "Turn it sideways, wider than it is tall.")
    }
    return steps.isEmpty ? ["Stay as you are."] : steps
  }
}

struct Posture: Equatable {
  var window: CGSize
  var orientation: String
  var edge: String
  var hinge: String
  var angle: Double

  var key: String { "\(Int(window.width))x\(Int(window.height)) \(orientation) rail:\(edge) hinge:\(hinge)" }

  /// Everything but the angle, which drifts in the hand, and the edge, which iOS reports relative to the layout direction.
  func matches(_ other: Posture) -> Bool { window == other.window && orientation == other.orientation && hinge == other.hinge }

  func position(on screen: CGSize) -> Position? {
    let sideways = window.width > window.height
    if hinge == "noHinge" { return sideways ? .phoneSideways : .phoneUpright }
    if hinge == "closed" {
      if !sideways { return .foldedUpright }
      return edge == "leading" ? .foldedBarLeft : .foldedBarRight
    }
    if window.width < screen.width * 0.8 {
      guard screen.width > screen.height else { return nil }
      return edge == "leading" ? .splitLeft : .splitRight
    }
    if hinge == "partiallyOpen" { return sideways ? .halfSideways : .halfUpright }
    if hinge == "fullyOpen" { return sideways ? .openSideways : .openUpright }
    return nil
  }
}

/// Short jobs only a finger or a fold can do, recorded frame by frame.
enum HandTask: String, CaseIterable, Codable {
  case shrinkBar, largeTitle, foldSearching, unfoldSearching, turnSearching

  var start: Position {
    switch self {
    case .shrinkBar: .openUpright
    case .largeTitle: .openUpright
    case .turnSearching: .openUpright
    case .foldSearching: .openSideways
    case .unfoldSearching: .foldedUpright
    }
  }

  static let order: [HandTask] = [.shrinkBar, .largeTitle, .turnSearching, .foldSearching, .unfoldSearching]

  var name: String {
    switch self {
    case .shrinkBar: "Scroll to shrink the bar"
    case .largeTitle: "Scroll the large title"
    case .turnSearching: "Turn while searching"
    case .foldSearching: "Fold while searching"
    case .unfoldSearching: "Open while searching"
    }
  }

  var steps: [String] {
    switch self {
    case .shrinkBar: ["Scroll the list up until the tab bar shrinks.", "Scroll all the way back to the top."]
    case .largeTitle: ["Slowly scroll until the big title becomes small.", "Slowly scroll back to the top.", "Pull the list down past the top, then let go."]
    case .turnSearching: ["Tap the search button.", "Turn the phone sideways.", "Tap X."]
    case .foldSearching: ["Tap the search button.", "Fold the phone shut.", "Tap X."]
    case .unfoldSearching: ["Tap the search button.", "Open the phone flat.", "Tap X."]
    }
  }

  var scene: ProbeScene {
    switch self {
    case .shrinkBar: ProbeScene(name: "hand-shrink", tabs: 4, accessory: true, minimizes: true, search: .tabField)
    case .largeTitle: ProbeScene(name: "hand-large-title", title: .large, top: .grouped)
    default: ProbeScene(name: "hand-search", top: .grouped, tabs: 4, search: .tabField)
    }
  }
}
