import Foundation

@MainActor
final class PendingReplies {
  private var nextToken = 0
  private var waiting: [Int: CheckedContinuation<Void, Never>] = [:]

  var isEmpty: Bool { waiting.isEmpty }

  func wait(for start: (_ reply: @escaping @MainActor () -> Void) -> Void) async {
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      let token = nextToken
      nextToken += 1
      waiting[token] = continuation
      start { [weak self] in self?.waiting.removeValue(forKey: token)?.resume() }
    }
  }

  func resumeAll() {
    let continuations = waiting.values
    waiting.removeAll()
    for continuation in continuations { continuation.resume() }
  }
}
