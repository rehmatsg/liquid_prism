import Foundation
#if LIQUID_PRISM_PRIVATE_IOS_APIS
import Darwin
import UIKit
#endif

enum DeviceGlass {
  #if LIQUID_PRISM_PRIVATE_IOS_APIS
  private typealias Getter = @convention(c) () -> Unmanaged<AnyObject>?

  private static var everyImage: UnsafeMutableRawPointer? { UnsafeMutableRawPointer(bitPattern: -2) }

  private static func symbol(_ name: String) -> UnsafeMutableRawPointer? {
    dlsym(everyImage, name)
  }

  private static let getter: Getter? = symbol("UIViewGlassGetTintAmount")
    .map { unsafeBitCast($0, to: Getter.self) }

  private static var tintObject: AnyObject? { getter?()?.takeUnretainedValue() }

  static var tintAmount: Double? {
    guard let number = tintObject as? NSNumber else { return nil }
    let value = number.doubleValue
    return value.isFinite ? value : nil
  }

  static let didChange: Notification.Name? = {
    guard let pointer = symbol("UIViewGlassTintAmountDidChangeNotification") else { return nil }
    let name = pointer.assumingMemoryBound(to: Unmanaged<NSString>?.self).pointee
    return name.map { Notification.Name($0.takeUnretainedValue() as String) }
  }()
  #else
  static var tintAmount: Double? { nil }
  static let didChange: Notification.Name? = nil
  #endif
}
