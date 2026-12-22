import SwiftUI

/// A copy of a music app's Search tab, to measure how its field rests, sticks
/// and opens. `drawer` in the arguments pins the field with a navigation bar
/// drawer, and `inline` puts the large title in the bar's row.
@main
struct MusicSearchProbe: App {
  @State private var tab = "search"
  @State private var text = ""
  @State private var searching = false
  private let drawer = CommandLine.arguments.contains("drawer")
  private let inline = CommandLine.arguments.contains("inline")

  var body: some Scene {
    WindowGroup {
      TabView(selection: $tab) {
        Tab("Home", systemImage: "house.fill", value: "home") { Color.clear }
        Tab("New", systemImage: "square.grid.2x2.fill", value: "new") { Color.clear }
        Tab("Library", systemImage: "music.note.list", value: "library") { Color.clear }
        Tab(value: "search", role: .search) {
          NavigationStack {
            page
              .navigationTitle("Search")
              .toolbarTitleDisplayMode(inline ? .inlineLarge : .large)
              .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                  Button {} label: { Image(systemName: "person.crop.circle.fill") }
                }
              }
          }
        }
      }
      .onAppear { Recorder.shared.start(open: { searching = $0 }) }
    }
  }

  @ViewBuilder private var page: some View {
    if drawer {
      grid.searchable(
        text: $text, isPresented: $searching,
        placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Artists, Songs, Lyrics, and More")
    } else {
      grid.searchable(
        text: $text, isPresented: $searching, prompt: "Artists, Songs, Lyrics, and More")
    }
  }

  private var grid: some View {
    ScrollView {
      LazyVGrid(columns: [GridItem(spacing: 12), GridItem()], spacing: 12) {
        ForEach(0..<30) { index in
          RoundedRectangle(cornerRadius: 14)
            .fill(Color(hue: Double(index) * 0.13.truncatingRemainder(dividingBy: 1), saturation: 0.6, brightness: 0.85))
            .frame(height: 98)
            .overlay(alignment: .bottomLeading) {
              Text("Category \(index)").font(.headline).foregroundStyle(.white).padding(12)
            }
        }
      }
      .padding(.horizontal, 20)
    }
  }
}
