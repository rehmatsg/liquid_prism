import UIKit

final class MenuAnchorControl: UIButton {
  private let attachmentUnitPoint: CGPoint

  var onWillPresent: (@MainActor () -> Void)?
  var onWillDismiss: (@MainActor () -> Void)?

  init(frame: CGRect, attachmentUnitPoint: CGPoint) {
    self.attachmentUnitPoint = attachmentUnitPoint
    super.init(frame: frame)
    showsMenuAsPrimaryAction = true
    isOpaque = false
    backgroundColor = .clear
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  override func menuAttachmentPoint(for configuration: UIContextMenuConfiguration) -> CGPoint {
    CGPoint(
      x: bounds.minX + attachmentUnitPoint.x * bounds.width,
      y: bounds.minY + attachmentUnitPoint.y * bounds.height
    )
  }

  override func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    willDisplayMenuFor configuration: UIContextMenuConfiguration,
    animator: (any UIContextMenuInteractionAnimating)?
  ) {
    super.contextMenuInteraction(
      interaction,
      willDisplayMenuFor: configuration,
      animator: animator
    )
    onWillPresent?()
  }

  override func contextMenuInteraction(
    _ interaction: UIContextMenuInteraction,
    willEndFor configuration: UIContextMenuConfiguration,
    animator: (any UIContextMenuInteractionAnimating)?
  ) {
    super.contextMenuInteraction(
      interaction,
      willEndFor: configuration,
      animator: animator
    )
    onWillDismiss?()
  }
}
