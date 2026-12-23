import Foundation

/// The launch argument that follows `name`.
func arg(_ name: String) -> String? {
    let arguments = ProcessInfo.processInfo.arguments
    guard let i = arguments.firstIndex(of: name), i + 1 < arguments.count else { return nil }
    return arguments[i + 1]
}

/// Whether the app was launched with `name`.
func flag(_ name: String) -> Bool { ProcessInfo.processInfo.arguments.contains(name) }
