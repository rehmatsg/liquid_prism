import UIKit
import XCTest

@MainActor
func makeWindowHost() throws -> (UIWindow, UIView) {
  let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
  guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
  else {
    throw XCTSkip("No window scene in test host")
  }
  let window = UIWindow(windowScene: scene)
  window.frame = scene.screen.bounds
  let root = UIViewController()
  window.rootViewController = root
  window.makeKeyAndVisible()
  let host = UIView(frame: window.bounds)
  host.isUserInteractionEnabled = false
  root.view.addSubview(host)
  window.layoutIfNeeded()
  return (window, host)
}
