import SwiftUI
import TipKit

struct ProbeTip: Tip {
  var id: String
  var title: Text { Text("Save as a Favorite") }
  var message: Text? { Text("Your favorite trails always appear at the top of the list.") }
  var image: Image? { Image(systemName: "star") }
  var actions: [Action] { id.contains("actions") ? [Action(id: "more", title: "Learn More")] : [] }
}

/// Shows Apple's popover and inline tips one after another on a fixed
/// timeline and logs what is on screen on every display refresh.
@main
struct TipProbe: App {
  @State private var step = 0
  private let steps = ["top", "bottom", "corner", "actions"]

  init() {
    try? Tips.resetDatastore()
    try? Tips.configure([.displayFrequency(.immediate)])
    Tips.showAllTipsForTesting()
  }

  private func tip(_ name: String) -> ProbeTip? {
    step > 0 && steps[(step - 1) / 2] == name && step % 2 == 1 ? ProbeTip(id: name) : nil
  }

  var body: some Scene {
    WindowGroup {
      ZStack {
        LinearGradient(colors: [.orange, .pink, .indigo], startPoint: .top, endPoint: .bottom)
          .ignoresSafeArea()
        VStack {
          Button("Top") {}.buttonStyle(.borderedProminent).popoverTip(tip("top"))
          HStack {
            Spacer()
            Button {} label: { Image(systemName: "star") }.buttonStyle(.borderedProminent)
              .popoverTip(tip("corner"))
          }.padding()
          TipView(ProbeTip(id: "inline"), arrowEdge: .bottom).padding()
          Spacer()
          Button("Actions") {}.buttonStyle(.borderedProminent).popoverTip(tip("actions"))
          Button("Bottom") {}.buttonStyle(.borderedProminent).popoverTip(tip("bottom"))
        }
      }
      .task {
        try? await Task.sleep(for: .seconds(2))
        Recorder.shared.start()
        for next in 1...8 {
          step = next
          Recorder.shared.phase = "\(steps[(next - 1) / 2])-\(next % 2 == 1 ? "in" : "out")"
          try? await Task.sleep(for: .seconds(next % 2 == 1 ? 1.8 : 1.2))
        }
        Recorder.shared.stop()
      }
    }
  }
}
