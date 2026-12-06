import UIKit

func arg(_ name: String) -> String? {
    let a = ProcessInfo.processInfo.arguments
    guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
    return a[i + 1]
}
func flag(_ name: String) -> Bool { ProcessInfo.processInfo.arguments.contains(name) }

final class Backdrop: UIView {
    var base = UIColor.black { didSet { setNeedsDisplay() } }
    var over = UIColor.white { didSet { setNeedsDisplay() } }
    var splitX: CGFloat = 0 { didSet { setNeedsDisplay() } }
    var bandTop: CGFloat = 0 { didSet { setNeedsDisplay() } }
    var bandHeight: CGFloat = 0 { didSet { setNeedsDisplay() } }
    var bandInverse = false { didSet { setNeedsDisplay() } }
    var stripeOffset: CGFloat = -1 { didSet { setNeedsDisplay() } }
    var stripePeriod: CGFloat = 600
    var step = 0 { didSet { setNeedsDisplay() } }
    override func draw(_ rect: CGRect) {
        let c = UIGraphicsGetCurrentContext()!
        c.setFillColor(base.cgColor); c.fill(bounds)
        c.setFillColor(over.cgColor)
        if stripeOffset >= 0 {
            var y = -stripePeriod + stripeOffset.truncatingRemainder(dividingBy: stripePeriod)
            while y < bounds.height { c.fill(CGRect(x: 0, y: y, width: bounds.width, height: stripePeriod / 2)); y += stripePeriod }
        } else if bandHeight > 0 {
            if bandInverse {
                c.fill(bounds); c.setFillColor(base.cgColor)
            }
            c.fill(CGRect(x: 0, y: bandTop, width: bounds.width, height: bandHeight))
        } else if splitX > 0 {
            c.fill(CGRect(x: 0, y: 0, width: bounds.width * splitX, height: bounds.height))
        }
        let s: CGFloat = 10, y0 = bounds.midY - 5, x0: CGFloat = 20
        for bit in 0..<8 {
            c.setFillColor(((step >> bit) & 1 == 1 ? UIColor.white : UIColor.black).cgColor)
            c.fill(CGRect(x: x0 + CGFloat(bit) * s, y: y0, width: s, height: s))
        }
        c.setFillColor(UIColor.red.cgColor); c.fill(CGRect(x: x0 - s, y: y0, width: s, height: s))
        c.setFillColor(UIColor.blue.cgColor); c.fill(CGRect(x: x0 + 8 * s, y: y0, width: s, height: s))
    }
}

final class ProbeVC: UIViewController {
    let backdrop = Backdrop()
    var schedule: [(Double, () -> Void)] = []
    override func viewDidLoad() {
        super.viewDidLoad()
        backdrop.frame = view.bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backdrop.isOpaque = true
        view.addSubview(backdrop)
        title = "Adapt"
        let icon = UIImage(systemName: "square.fill")
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(image: icon, style: .plain, target: nil, action: nil),
            UIBarButtonItem(image: UIImage(systemName: "circle.fill"), style: .plain, target: nil, action: nil),
        ]
        navigationItem.leftBarButtonItem = UIBarButtonItem(image: icon, style: .plain, target: nil, action: nil)
        toolbarItems = [
            UIBarButtonItem(image: icon, style: .plain, target: nil, action: nil),
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(image: icon, style: .plain, target: nil, action: nil),
        ]
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.setToolbarHidden(flag("--tabs"), animated: false)
        build()
        var t = 2.0
        for (hold, action) in schedule {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in
                action(); self?.backdrop.step += 1
            }
            t += hold
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + t + 1) { [weak self] in
            self?.backdrop.base = .red
        }
    }
    func gray(_ g: CGFloat) -> UIColor { UIColor(red: g, green: g, blue: g, alpha: 1) }
    func build() {
        let mode = arg("--mode") ?? "ramp"
        let hold = Double(arg("--hold") ?? "1.0")!
        let n = Int(arg("--steps") ?? "32")!
        let b = backdrop
        switch mode {
        case "ramp":
            let hue = arg("--hue") ?? "gray"
            func col(_ v: CGFloat) -> UIColor {
                switch hue {
                case "red": return UIColor(red: v, green: 0, blue: 0, alpha: 1)
                case "green": return UIColor(red: 0, green: v, blue: 0, alpha: 1)
                case "blue": return UIColor(red: 0, green: 0, blue: v, alpha: 1)
                case "yellow": return UIColor(red: v, green: v, blue: 0, alpha: 1)
                case "cyan": return UIColor(red: 0, green: v, blue: v, alpha: 1)
                case "magenta": return UIColor(red: v, green: 0, blue: v, alpha: 1)
                default: return gray(v)
                }
            }
            for i in 0...n { let v = CGFloat(i) / CGFloat(n); schedule.append((hold, { b.base = col(v) })) }
            for i in stride(from: n, through: 0, by: -1) { let v = CGFloat(i) / CGFloat(n); schedule.append((hold, { b.base = col(v) })) }
        case "step":
            let lo = CGFloat(Double(arg("--lo") ?? "0")!), hi = CGFloat(Double(arg("--hi") ?? "1")!)
            for _ in 0..<4 {
                schedule.append((hold, { b.base = self.gray(hi) }))
                schedule.append((hold, { b.base = self.gray(lo) }))
            }
        case "split":
            for i in 0...n { let v = CGFloat(i) / CGFloat(n); schedule.append((hold, { b.base = .black; b.over = .white; b.splitX = max(v, 0.0001) })) }
            for i in stride(from: n, through: 0, by: -1) { let v = CGFloat(i) / CGFloat(n); schedule.append((hold, { b.splitX = max(v, 0.0001) })) }
        case "band":
            let inverse = flag("--inverse")
            let heights: [CGFloat] = [20, 40, 60, 80, 100, 120, 160, 200, 300, 400]
            for h in heights {
                schedule.append((hold, { b.base = .black; b.over = .white; b.bandInverse = inverse; b.bandTop = 0; b.bandHeight = h }))
                schedule.append((hold, { b.bandHeight = 0.0001 }))
            }
        case "stripes":
            let speed = CGFloat(Double(arg("--speed") ?? "120")!)
            b.stripePeriod = CGFloat(Double(arg("--period") ?? "600")!)
            let frames = Int(Double(arg("--seconds") ?? "20")! * 60)
            for i in 0..<frames { schedule.append((1.0 / 60.0, { b.base = .black; b.over = .white; b.stripeOffset = CGFloat(i) * speed / 60 })) }
        default: break
        }
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let ws = scene as? UIWindowScene else { return }
        let w = UIWindow(windowScene: ws)
        w.overrideUserInterfaceStyle = flag("--light") ? .light : .dark
        let nav = UINavigationController(rootViewController: ProbeVC())
        if flag("--tabs") {
            let tabs = UITabBarController()
            nav.tabBarItem = UITabBarItem(title: "One", image: UIImage(systemName: "square.fill"), tag: 0)
            let b = UIViewController(); b.tabBarItem = UITabBarItem(title: "Two", image: UIImage(systemName: "circle.fill"), tag: 1)
            let c = UIViewController(); c.tabBarItem = UITabBarItem(title: "Three", image: UIImage(systemName: "triangle.fill"), tag: 2)
            tabs.viewControllers = [nav, b, c]
            w.rootViewController = tabs
        } else {
            w.rootViewController = nav
        }
        w.makeKeyAndVisible()
        window = w
    }
}
final class Delegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: session.role)
        c.delegateClass = SceneDelegate.self
        return c
    }
}
UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self))
