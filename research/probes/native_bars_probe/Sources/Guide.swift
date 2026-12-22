import SwiftUI
import UIKit

/// Shows the instructions above the measured window without ever becoming part of it.
final class GuideWindow: UIWindow {
  static var buttons: [String: CGRect] = [:]

  override init(windowScene: UIWindowScene) {
    super.init(windowScene: windowScene)
    windowLevel = .alert + 1
    backgroundColor = .clear
    let host = UIHostingController(rootView: GuideView())
    host.view.backgroundColor = .clear
    rootViewController = host
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  override var canBecomeKey: Bool { false }

  /// While a finger job runs only the guide's own buttons take touches; otherwise the guide takes them all.
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    if case .hand = Director.shared.mode, !GuideView.showsProgress.value,
      !Self.buttons.values.contains(where: { $0.insetBy(dx: -8, dy: -8).contains(point) })
    { return nil }
    return super.hitTest(point, with: event)
  }
}

@MainActor @Observable final class Flag { var value = false }

struct GuideView: View {
  static let showsProgress = Flag()
  let director = Director.shared
  @State private var flag = GuideView.showsProgress

  var body: some View {
    ZStack {
      switch director.mode {
      case .starting: EmptyView()
      case .settling(let hint): SettlingPill(hint: hint)
      case .measuring(let position): MeasuringPill(position: position)
      case .move(let position, let task): MoveCard(target: position, task: task)
      case .hand(let task, let step): HandCard(task: task, step: step)
      case .finished: FinishedCard()
      }
      if flag.value { ProgressScreen(close: { flag.value = false }) }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .environment(\.dynamicTypeSize, .large)
    .environment(\.layoutDirection, .leftToRight)
  }
}

struct GuideButton: View {
  let title: String
  var prominent = false
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Text(title).font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 9)
        .foregroundStyle(prominent ? Color.white : Color.blue)
        .background(prominent ? Color.blue : Color.blue.opacity(0.12), in: .capsule)
    }
    .buttonStyle(.plain)
    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { GuideWindow.buttons[title] = $0 }
    .onDisappear { GuideWindow.buttons[title] = nil }
  }
}

struct Card<Content: View>: View {
  @ViewBuilder var content: Content
  var body: some View {
    content.padding(18).frame(maxWidth: 380)
      .background(Color(uiColor: .systemBackground), in: .rect(cornerRadius: 26))
      .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
      .padding(10)
  }
}

struct SettlingPill: View {
  let hint: String?
  var body: some View {
    Card {
      Label(hint ?? "Hold it there…", systemImage: hint == nil ? "hand.raised.fill" : "arrow.triangle.2.circlepath").font(.headline)
    }
  }
}

struct MeasuringPill: View {
  let director = Director.shared
  let position: Position
  var body: some View {
    let total = ProgressStore.all(for: position).count
    let done = director.progress.doneCount(position)
    Card {
      VStack(spacing: 10) {
        Label("Hold still", systemImage: "hand.raised.fill").font(.title3.bold())
        ProgressView(value: Double(done), total: Double(total)).frame(width: 220)
        Text("\(position.name)\n\(done) of \(total), \(director.timeLeft(position))")
          .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        Text("The screen changes by itself. You'll feel a buzz when it's done.")
          .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        GuideButton(title: "See progress") { GuideView.showsProgress.value = true }
      }
    }
    .frame(maxWidth: 290)
  }
}

struct MoveCard: View {
  let director = Director.shared
  let target: Position
  let task: HandTask?

  var body: some View {
    let short = (Capture.window?.bounds.height ?? 800) < 500
    let layout = short ? AnyLayout(HStackLayout(spacing: 18)) : AnyLayout(VStackLayout(spacing: 14))
    ZStack {
      Color(uiColor: .secondarySystemBackground).ignoresSafeArea()
      Card {
        layout {
          VStack(spacing: 8) {
            if let finished = director.justFinished {
              Label("Done: \(finished)", systemImage: "checkmark.circle.fill").font(.footnote.bold()).foregroundStyle(.green)
            }
            DevicePicture(position: target).frame(height: short ? 120 : 150)
          }
          VStack(alignment: .leading, spacing: 10) {
            Text(task == nil ? "Step \(min(director.stepsDone + 1, director.stepCount)) of \(director.stepCount)\(target.optional ? ", optional" : "")" : "Get ready: \(task!.name)")
              .font(.caption.bold()).foregroundStyle(.blue)
            ForEach(Array(target.moves(from: director.current).enumerated()), id: \.offset) { index, move in
              Label { Text(move).font(.title3.bold()) } icon: { Text("\(index + 1)").font(.headline).foregroundStyle(.blue) }
            }
            Text("Now: \(director.current?.name ?? "not recognised yet")").font(.footnote).foregroundStyle(.secondary)
            if task == nil {
              Text("Any other order is fine too. A position that still needs measuring starts by itself.")
                .font(.footnote).foregroundStyle(.secondary)
            }
            HStack {
              GuideButton(title: "See progress") { GuideView.showsProgress.value = true }
              GuideButton(title: "Skip this") { director.skip() }
            }
          }
          .fixedSize(horizontal: false, vertical: true)
        }
      }
      .frame(maxWidth: short ? 560 : 400)
    }
  }
}

struct HandCard: View {
  let director = Director.shared
  let task: HandTask
  let step: Int
  var body: some View {
    Card {
      VStack(alignment: .leading, spacing: 8) {
        Text("Your turn: \(task.name)").font(.caption.bold()).foregroundStyle(.blue)
        ForEach(Array(task.steps.enumerated()), id: \.offset) { index, text in
          Label {
            Text(text).font(index == step ? .headline : .subheadline).foregroundStyle(index == step ? .primary : .secondary)
          } icon: {
            Image(systemName: index < step ? "checkmark.circle.fill" : index == step ? "arrow.right.circle.fill" : "circle")
              .foregroundStyle(index < step ? .green : index == step ? .blue : .secondary)
          }
        }
        HStack {
          GuideButton(title: "See progress") { GuideView.showsProgress.value = true }
          GuideButton(title: "Skip this") { director.skip() }
        }
      }
    }
    .frame(maxWidth: 300)
    .opacity(0.94)
  }
}

struct FinishedCard: View {
  let director = Director.shared
  var body: some View {
    ZStack {
      Color(uiColor: .secondarySystemBackground).ignoresSafeArea()
      Card {
        VStack(spacing: 12) {
          Image(systemName: "checkmark.seal.fill").font(.system(size: 54)).foregroundStyle(.green)
          Text("All done").font(.title.bold())
          Text("Leave the app open for a minute so the results reach your Mac.").font(.subheadline).multilineTextAlignment(.center)
          GuideButton(title: "See progress") { GuideView.showsProgress.value = true }
        }
      }
    }
  }
}

struct ProgressScreen: View {
  let director = Director.shared
  let close: () -> Void

  var body: some View {
    let remaining = director.positions.filter(director.isOpen)
    let covered = director.positions.filter { !director.isOpen($0) }
    VStack(spacing: 0) {
      HStack {
        VStack(alignment: .leading) {
          Text("\(Int((director.fraction * 100).rounded(.down)))% covered").font(.title2.bold())
          Text("\(director.stepsDone) of \(director.stepCount) steps").font(.footnote).foregroundStyle(.secondary)
        }
        Spacer()
        GuideButton(title: "Close", prominent: true, action: close)
      }
      .padding(.horizontal, 20).padding(.vertical, 12)
      ProgressView(value: director.fraction).padding(.horizontal, 20)
      List {
        if !remaining.isEmpty { Section("Still to measure") { ForEach(remaining, id: \.self, content: row) } }
        if !director.tasks.isEmpty {
          Section("Jobs by hand") {
            ForEach(director.tasks, id: \.self) { task in
              let done = director.progress.tasks.contains(task), open = director.isOpen(task)
              line(task.name, done ? "Done" : open ? "To do" : "Skipped", done: done) { open ? nil : { director.redo(task) } }
            }
          }
        }
        if !covered.isEmpty { Section("Covered") { ForEach(covered, id: \.self, content: row) } }
        Section("By topic, across all positions") {
          ForEach(Area.allCases, id: \.self) { area in
            let counts = count(area)
            line(area.rawValue, "\(counts.done) of \(counts.total)", done: counts.done == counts.total) { nil }
          }
        }
      }
    }
    .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
  }

  private func count(_ area: Area) -> (done: Int, total: Int) {
    var done = 0, total = 0
    for position in director.positions {
      let finished = director.progress.scenes[position.rawValue] ?? []
      for scene in ProgressStore.all(for: position) where Area.of(scene) == area {
        total += 1
        if finished.contains(scene.name) { done += 1 }
      }
    }
    return (done, total)
  }

  private func row(_ position: Position) -> some View {
    let done = director.progress.doneCount(position), total = ProgressStore.all(for: position).count
    let status =
      done == total ? "Done"
      : !director.isOpen(position) ? "Skipped" : done > 0 ? "\(done) of \(total)" : position.optional ? "Optional" : "To do"
    return line(position.name, status, done: done == total) { director.isOpen(position) ? nil : { director.redo(position) } }
  }

  private func line(_ name: String, _ status: String, done: Bool, redo: () -> (() -> Void)?) -> some View {
    let again = redo()
    return HStack {
      Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? .green : .secondary)
      Text(name)
      Spacer()
      Text(status).foregroundStyle(.secondary).monospacedDigit()
      if let again { Button("Redo", action: again).buttonStyle(.borderless) }
    }
    .font(.subheadline)
  }
}

/// A simple picture of how to hold the device; the shaded strip is the side with the clock.
struct DevicePicture: View {
  let position: Position

  var body: some View {
    let upright = position.upright
    switch position.fold {
    case .none, .folded:
      body(width: upright ? 78 : 116, height: upright ? 116 : 78, strip: strip)
    case .open: open(bend: 0)
    case .half: open(bend: 38)
    }
  }

  private var strip: Edge? {
    switch position {
    case .foldedUpright, .foldedBarRight, .openSideways, .halfSideways: .trailing
    case .foldedBarLeft: .leading
    default: nil
    }
  }

  private func body(width: CGFloat, height: CGFloat, strip: Edge?) -> some View {
    RoundedRectangle(cornerRadius: 14).fill(Color.blue.opacity(0.14))
      .overlay(alignment: strip == .leading ? .leading : .trailing) {
        if strip != nil { Rectangle().fill(Color.blue.opacity(0.45)).frame(width: 16) }
      }
      .clipShape(.rect(cornerRadius: 14))
      .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color.primary, lineWidth: 4) }
      .frame(width: width, height: height)
  }

  private func open(bend: Double) -> some View {
    let sideways = !position.upright
    let layout = sideways ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
    let size = sideways ? CGSize(width: 86, height: 118) : CGSize(width: 118, height: 86)
    let axis: (x: CGFloat, y: CGFloat, z: CGFloat) = sideways ? (0, 1, 0) : (1, 0, 0)
    return layout {
      half(first: true).frame(width: size.width, height: size.height)
        .rotation3DEffect(.degrees(sideways ? bend : -bend), axis: axis, anchor: sideways ? .trailing : .bottom, perspective: 0.6)
      half(first: false).frame(width: size.width, height: size.height)
        .rotation3DEffect(.degrees(sideways ? -bend : bend), axis: axis, anchor: sideways ? .leading : .top, perspective: 0.6)
    }
  }

  private func half(first: Bool) -> some View {
    let this = position == .splitLeft ? first : position == .splitRight ? !first : true
    return RoundedRectangle(cornerRadius: 6).fill(this ? Color.blue.opacity(position.split ? 0.5 : 0.14) : Color.gray.opacity(0.2))
      .overlay(alignment: .trailing) {
        if strip != nil, !first { Rectangle().fill(Color.blue.opacity(0.45)).frame(width: 16) }
      }
      .overlay { RoundedRectangle(cornerRadius: 6).stroke(Color.primary, lineWidth: 3) }
      .overlay {
        if position.split { Text(this ? "This app" : "Other").font(.caption2.bold()) }
      }
  }
}
