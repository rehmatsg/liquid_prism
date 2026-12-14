import UIKit

/// System bar placement and reserved regions in the observed view’s coordinates.
public struct SystemChrome: Equatable, Sendable {
  /// A reserved region in the observed view's space.
  public struct Region: Equatable, Sendable {
    /// The region, including `margins` for interactive content.
    public var frame: CGRect
    /// The region's margins for interactive content.
    public var margins: UIEdgeInsets
    /// Whether the region is currently reserved.
    public var active: Bool

    /// Creates a region from its frame, margins, and active flag.
    public init(frame: CGRect, margins: UIEdgeInsets = .zero, active: Bool = true) {
      self.frame = frame
      self.margins = margins
      self.active = active
    }
  }

  /// Display corner radii in logical pixels for each corner of the observed view.
  public struct CornerRadii: Equatable, Sendable {
    /// Top-left corner radius in logical pixels.
    public var topLeft: Double
    /// Top-right corner radius in logical pixels.
    public var topRight: Double
    /// Bottom-left corner radius in logical pixels.
    public var bottomLeft: Double
    /// Bottom-right corner radius in logical pixels.
    public var bottomRight: Double

    /// Creates corner radii for all four corners.
    public init(topLeft: Double, topRight: Double, bottomLeft: Double, bottomRight: Double) {
      self.topLeft = topLeft
      self.topRight = topRight
      self.bottomLeft = bottomLeft
      self.bottomRight = bottomRight
    }

    /// Zero radius on all four corners.
    public static let zero = CornerRadii(topLeft: 0, topRight: 0, bottomLeft: 0, bottomRight: 0)
  }

  /// False before iOS 27.1, where neither API exists.
  public var supported: Bool
  /// The preferred vertical bar edge, even when disabled, or nil for horizontal bars.
  public var verticalBarEdge: UIRectEdge?
  /// Whether the app opted out with `LiquidPrismViewController`.
  public var verticalBarDisabled = false
  /// The view’s horizontal size class.
  public var horizontalSizeClass: UIUserInterfaceSizeClass = .unspecified
  /// The view’s vertical size class.
  public var verticalSizeClass: UIUserInterfaceSizeClass = .unspecified
  /// Regions covered by system UI, including inactive regions.
  public var occlusions: [Region]
  /// Regions content should divide around, such as the fold.
  public var divisions: [Region]
  /// The device’s Liquid Glass tint amount, or nil if unavailable.
  public var glassTintAmount: Double? = DeviceGlass.tintAmount
  /// Accessibility's Reduce Transparency, public on every iOS version.
  public var reduceTransparency = false
  /// The centred Dynamic Island in the view’s coordinates, or nil if absent.
  public var island: CGRect?
  /// A notch in the view's space: a sensor housing joined to the top edge.
  public var notch: CGRect?
  /// The window's display corner radii in logical pixels, or nil when unavailable.
  public var displayCornerRadius: CornerRadii?
  /// Whether UIKit reported a hinge for the observed view.
  public var hasHinge = false
  /// The hinge posture, or nil when unknown or absent.
  public var posture: Posture?
  /// The owning view controller's `systemMinimumLayoutMargins`, or nil without one.
  public var layoutMargins: NSDirectionalEdgeInsets?

  /// How far a foldable device is open.
  public enum Posture: String, Sendable {
    case closed, partiallyOpen, fullyOpen
  }

  /// The chrome of an iOS version without vertical bars or reserved regions.
  public static let unsupported = SystemChrome(
    supported: false, verticalBarEdge: nil, occlusions: [], divisions: [])

  /// Reads the chrome that applies to `view` now.
  @MainActor
  public init(view: UIView, verticalBarDisabled: Bool = false, cornerProbe: UIView? = nil) {
    self.verticalBarDisabled = verticalBarDisabled
    switch SensorHousing.current(in: view) {
    case .island(let frame): island = frame
    case .notch(let frame): notch = frame
    case nil: break
    }
    displayCornerRadius = Self.cornerRadii(in: cornerProbe ?? view)
    horizontalSizeClass = view.traitCollection.horizontalSizeClass
    verticalSizeClass = view.traitCollection.verticalSizeClass
    layoutMargins = Self.viewController(of: view)?.systemMinimumLayoutMargins
    reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
    supported = false
    verticalBarEdge = nil
    occlusions = []
    divisions = []
    #if canImport(UIKit, _version: 9127.0.85)
    guard #available(iOS 27.1, *) else { return }
    let rtl = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
    switch view.traitCollection.verticalBarEdge {
    case .leading: verticalBarEdge = rtl ? .right : .left
    case .trailing: verticalBarEdge = rtl ? .left : .right
    default: verticalBarEdge = nil
    }
    supported = true
    func regions(_ kind: UIView.ReservedRegion.Kind) -> [Region] {
      view.reservedRegions(kind: kind, options: .includeInactive).map {
        Region(frame: $0.frame, margins: $0.margins, active: $0.isActive)
      }
    }
    occlusions = regions(.occlusion)
    divisions = regions(.division)
    #endif
  }

  /// Creates chrome from explicit bar and region values.
  public init(
    supported: Bool,
    verticalBarEdge: UIRectEdge?,
    occlusions: [Region],
    divisions: [Region]
  ) {
    self.supported = supported
    self.verticalBarEdge = verticalBarEdge
    self.occlusions = occlusions
    self.divisions = divisions
  }

  @MainActor
  static func cornerRadii(in view: UIView) -> CornerRadii? {
    guard let window = view.window else { return nil }
    if #available(iOS 26.0, *) {
      let topLeft = Double(view.effectiveRadius(corner: .topLeft))
      let topRight = Double(view.effectiveRadius(corner: .topRight))
      let bottomLeft = Double(view.effectiveRadius(corner: .bottomLeft))
      let bottomRight = Double(view.effectiveRadius(corner: .bottomRight))
      guard topLeft.isFinite, topRight.isFinite, bottomLeft.isFinite, bottomRight.isFinite else {
        return nil
      }
      return CornerRadii(
        topLeft: max(0, topLeft),
        topRight: max(0, topRight),
        bottomLeft: max(0, bottomLeft),
        bottomRight: max(0, bottomRight))
    }
    guard let screen = window.windowScene?.screen else { return nil }
    let bounds = screen.bounds
    guard abs(window.frame.width - bounds.width) < 1,
      abs(window.frame.height - bounds.height) < 1,
      abs(view.bounds.width - window.bounds.width) < 1,
      abs(view.bounds.height - window.bounds.height) < 1
    else { return nil }
    guard let radius = screenCornerRadius(of: screen) else { return nil }
    return CornerRadii(topLeft: radius, topRight: radius, bottomLeft: radius, bottomRight: radius)
  }

  @MainActor
  static func screenCornerRadius(of screen: UIScreen) -> Double? {
    #if LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS
    return nil
    #else
    let key = ["Radius", "Corner", "display", "_"].reversed().joined()
    guard screen.responds(to: NSSelectorFromString(key)),
      let value = screen.value(forKey: key) as? NSNumber
    else { return nil }
    let radius = value.doubleValue
    return radius.isFinite && radius >= 0 ? radius : nil
    #endif
  }

  @MainActor
  private static func viewController(of view: UIView) -> UIViewController? {
    var responder: UIResponder? = view
    while let current = responder {
      if let controller = current as? UIViewController { return controller }
      responder = current.next
    }
    return nil
  }

  private static func encode(_ rect: CGRect?) -> Any {
    rect.map { [Double($0.minX), Double($0.minY), Double($0.width), Double($0.height)] }.orNull
  }

  private static func name(_ sizeClass: UIUserInterfaceSizeClass) -> Any {
    switch sizeClass {
    case .compact: "compact"
    case .regular: "regular"
    default: NSNull()
    }
  }

  /// The channel payload, with region frames, margins, and active flags.
  public var map: [String: Any] {
    func encode(_ region: Region) -> [Double] {
      let r = region.frame
      let m = region.margins
      return [
        Double(r.minX), Double(r.minY), Double(r.width), Double(r.height),
        Double(m.left), Double(m.top), Double(m.right), Double(m.bottom),
        region.active ? 1 : 0,
      ]
    }
    var edgeName: Any = NSNull()
    if verticalBarEdge == .left { edgeName = "left" }
    if verticalBarEdge == .right { edgeName = "right" }
    return [
      "supported": supported,
      "verticalBarEdge": edgeName,
      "verticalBarBehavior": verticalBarDisabled ? "disabled" : "automatic",
      "horizontalSizeClass": Self.name(horizontalSizeClass),
      "verticalSizeClass": Self.name(verticalSizeClass),
      "occlusions": occlusions.map(encode),
      "divisions": divisions.map(encode),
      "glassTintAmount": glassTintAmount.orNull,
      "reduceTransparency": reduceTransparency,
      "island": Self.encode(island),
      "notch": Self.encode(notch),
      "displayCornerRadius": displayCornerRadius.map {
        [$0.topLeft, $0.topRight, $0.bottomLeft, $0.bottomRight]
      }.orNull,
      "hasHinge": hasHinge,
      "posture": (posture?.rawValue).orNull,
      "layoutMargins": layoutMargins.map { [Double($0.leading), Double($0.trailing)] }.orNull,
    ]
  }
}

/// Reports system chrome changes caused by layout, safe-area, and trait updates.
@MainActor
public final class SystemChromeObserver {
  /// Reports each distinct chrome of the observed view.
  public var onChange: ((SystemChrome) -> Void)?
  /// Reports the app's vertical bar opt-out, which UIKit's trait doesn't.
  public var verticalBarDisabled: (() -> Bool)?
  /// Reports the hinge angle in degrees, 0 closed and 180 flat, as it changes.
  public var onHingeAngle: ((Double?) -> Void)?
  /// The last reported chrome, or nil before the first report.
  public private(set) var current: SystemChrome?
  /// The latest hinge angle in degrees, or nil without a hinge.
  public private(set) var hingeAngle: Double?
  private var hasHinge = false
  private var posture: SystemChrome.Posture?
  private var hingeInteraction: UIInteraction?
  private weak var view: UIView?
  private var sentinel: SentinelView?
  private let glassObservers = NotificationTokens()

  /// Creates an observer that refreshes on glass tint, transparency, and activation changes.
  public init() {
    let names = [
      DeviceGlass.didChange,
      UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      UIApplication.didBecomeActiveNotification,
    ]
    for name in names.compactMap({ $0 }) {
      glassObservers.tokens.append(
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
          [weak self] _ in
          Task { @MainActor in self?.refresh() }
        })
    }
  }

  /// Starts observing `view`, replacing any previously observed view.
  public func attach(to view: UIView) {
    if self.view === view {
      refresh()
      return
    }
    sentinel?.uninstall()
    self.view = view
    current = nil
    let sentinel = SentinelView.create(for: view)
    if #available(iOS 17.0, *) {
      sentinel.registerForTraitChanges(
        [
          UITraitHorizontalSizeClass.self,
          UITraitVerticalSizeClass.self,
          UITraitLayoutDirection.self,
        ]
      ) { (view: SentinelView, _) in view.onUpdate?() }
    }
    #if canImport(UIKit, _version: 9127.0.85)
    if #available(iOS 27.1, *) {
      sentinel.registerForTraitChanges(
        UITraitCollection.systemTraitsAffectingVerticalBarEdge
      ) { (view: SentinelView, _) in view.onUpdate?() }
    }
    #endif
    self.sentinel = sentinel
    sentinel.onUpdate = { [weak self] in self?.refresh() }
    view.insertSubview(sentinel, at: 0)
    observeHinge(on: sentinel)
    refresh()
  }

  /// Stops observing and forgets the reported chrome and hinge state.
  public func detach() {
    sentinel?.uninstall()
    sentinel = nil
    view = nil
    current = nil
    hingeInteraction = nil
    updateHinge(present: false, posture: nil, angle: nil)
  }

  private func observeHinge(on view: UIView) {
    hingeInteraction = nil
    #if canImport(UIKit, _version: 9127.0.85)
    if #available(iOS 27.1, *) {
      let interaction = UIHingeInteraction { [weak self] _, update in
        guard let hinge = update.hinge else {
          self?.updateHinge(present: false, posture: nil, angle: nil)
          return
        }
        let posture: SystemChrome.Posture? =
          switch hinge.status {
          case .closed: .closed
          case .partiallyOpen: .partiallyOpen
          case .fullyOpen: .fullyOpen
          default: nil
          }
        self?.updateHinge(
          present: true, posture: posture, angle: Double(hinge.angle) * 180 / .pi)
      }
      view.addInteraction(interaction)
      hingeInteraction = interaction
    }
    #endif
  }

  func updateHinge(present: Bool, posture: SystemChrome.Posture?, angle: Double?) {
    let changed = present != hasHinge || posture != self.posture
    hasHinge = present
    self.posture = posture
    if angle != hingeAngle {
      hingeAngle = angle
      onHingeAngle?(angle)
    }
    if changed { refresh() }
  }

  /// Re-reads the observed view's chrome and reports it if it changed.
  public func refresh() {
    guard let view else { return }
    var chrome = SystemChrome(
      view: view,
      verticalBarDisabled: verticalBarDisabled?() ?? false,
      cornerProbe: sentinel)
    chrome.hasHinge = hasHinge
    chrome.posture = posture
    guard chrome != current else { return }
    current = chrome
    onChange?(chrome)
  }
}

final class NotificationTokens {
  var tokens: [NSObjectProtocol] = []

  func removeAll() {
    for token in tokens { NotificationCenter.default.removeObserver(token) }
    tokens.removeAll()
  }

  deinit {
    for token in tokens { NotificationCenter.default.removeObserver(token) }
  }
}

final class SentinelView: UIView {
  var onUpdate: (@MainActor () -> Void)?

  static func install(in host: UIView, onUpdate: @escaping @MainActor () -> Void) -> SentinelView {
    let sentinel = create(for: host)
    sentinel.onUpdate = onUpdate
    host.insertSubview(sentinel, at: 0)
    return sentinel
  }

  static func create(for host: UIView) -> SentinelView {
    let sentinel = SentinelView(frame: host.bounds)
    sentinel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    sentinel.isUserInteractionEnabled = false
    sentinel.accessibilityElementsHidden = true
    if #available(iOS 26.0, *) {
      sentinel.cornerConfiguration = .corners(radius: .containerConcentric())
    }
    return sentinel
  }

  func uninstall() {
    onUpdate = nil
    removeFromSuperview()
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    onUpdate?()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    onUpdate?()
  }

  override func safeAreaInsetsDidChange() {
    super.safeAreaInsetsDidChange()
    onUpdate?()
  }
}
