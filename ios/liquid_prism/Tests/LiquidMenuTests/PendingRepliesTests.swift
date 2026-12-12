import XCTest

@testable import liquid_prism

@MainActor
final class PendingRepliesTests: XCTestCase {
  private final class Replies {
    var resolvers: [@MainActor () -> Void] = []
  }

  func testReplyResumesOnlyItsWaiter() async {
    let replies = PendingReplies()
    let captured = Replies()
    let first = expectation(description: "first resumed")
    let second = expectation(description: "second resumed")
    second.isInverted = true

    Task {
      await replies.wait { captured.resolvers.append($0) }
      first.fulfill()
    }
    Task {
      await replies.wait { captured.resolvers.append($0) }
      second.fulfill()
    }
    while captured.resolvers.count < 2 { await Task.yield() }

    captured.resolvers[0]()
    await fulfillment(of: [first, second], timeout: 0.2)
    XCTAssertFalse(replies.isEmpty)
    replies.resumeAll()
  }

  func testResumeAllReleasesEveryWaiterAndIgnoresLateReplies() async {
    let replies = PendingReplies()
    let captured = Replies()
    let resumed = expectation(description: "both resumed")
    resumed.expectedFulfillmentCount = 2

    for _ in 0..<2 {
      Task {
        await replies.wait { captured.resolvers.append($0) }
        resumed.fulfill()
      }
    }
    while captured.resolvers.count < 2 { await Task.yield() }

    replies.resumeAll()
    await fulfillment(of: [resumed], timeout: 1)
    XCTAssertTrue(replies.isEmpty)
    captured.resolvers.forEach { $0() }
    XCTAssertTrue(replies.isEmpty)
  }
}
