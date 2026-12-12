import UIKit

@MainActor
final class ColorPickerPresenter: NSObject {
  private(set) var currentId: String?

  private(set) var picker: UIColorPickerViewController?

  private var onChange: (@MainActor (UIColor) -> Void)?
  private var onFinish: (@MainActor (UIColor) -> Void)?
  private var generation = 0

  var isPresented: Bool { currentId != nil }

  @discardableResult
  func present(
    _ request: ColorPickerRequest,
    in host: UIView,
    onChange: @escaping @MainActor (UIColor) -> Void,
    onFinish: @escaping @MainActor (UIColor) -> Void
  ) -> Bool {
    guard let root = host.window?.rootViewController else { return false }
    let previous = picker
    finish()

    let picker = UIColorPickerViewController()
    picker.selectedColor = request.color
    picker.supportsAlpha = request.supportsAlpha
    picker.title = request.title
    picker.overrideUserInterfaceStyle = request.appearance
    picker.delegate = self
    picker.modalPresentationStyle = .popover
    if let popover = picker.popoverPresentationController {
      popover.sourceView = host
      popover.sourceRect = request.anchor.sourceRect
      popover.delegate = self
    }

    self.picker = picker
    currentId = request.pickerId
    self.onChange = onChange
    self.onFinish = onFinish
    let gen = generation
    if let previous, previous.presentingViewController != nil {
      previous.dismiss(animated: false) { [weak self, weak root] in
        guard let self, let root, self.generation == gen, let picker = self.picker else { return }
        Self.topController(from: root).present(picker, animated: true)
        if picker.presentingViewController == nil { self.finish() }
      }
      return true
    }
    Self.topController(from: root).present(picker, animated: true)
    guard picker.presentingViewController != nil else {
      clearState()
      return false
    }
    return true
  }

  @discardableResult
  func dismiss(pickerId: String) -> Bool {
    guard pickerId == currentId else { return false }
    dismiss()
    return true
  }

  func dismiss() {
    guard let picker else { return }
    finish()
    if picker.presentingViewController != nil {
      picker.dismiss(animated: true)
    }
  }

  private func clearState() {
    generation += 1
    currentId = nil
    picker = nil
    onChange = nil
    onFinish = nil
  }

  private func finish() {
    guard let picker else { return }
    let onFinish = self.onFinish
    clearState()
    onFinish?(picker.selectedColor)
  }

  private static func topController(from root: UIViewController) -> UIViewController {
    var top = root
    while let next = top.presentedViewController, !next.isBeingDismissed {
      top = next
    }
    return top
  }
}

extension ColorPickerPresenter: UIColorPickerViewControllerDelegate {
  func colorPickerViewController(
    _ viewController: UIColorPickerViewController,
    didSelect color: UIColor,
    continuously: Bool
  ) {
    guard viewController === picker else { return }
    onChange?(color)
  }

  func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
    guard viewController === picker else { return }
    finish()
  }
}

extension ColorPickerPresenter: UIPopoverPresentationControllerDelegate {
  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    guard presentationController.presentedViewController === picker else { return }
    finish()
  }
}
