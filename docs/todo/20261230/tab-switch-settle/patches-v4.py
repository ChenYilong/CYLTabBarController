#!/usr/bin/env python3
"""Local-only, uncommitted edits for RUNPLAN-v4. Usage: patches-v4.py REPO trace|reload|dissolve|badge|delegate
Every edit asserts its anchor occurs exactly once. The runner backs up the files first and restores them."""
import sys

SEL = "CYLTabBarController/Swift/CYLTabBarController+CYLSelection.swift"
TAGS = "Example-Shared/CYLDemoTagList.swift"
BADGEVC = "Example/Classes/Module/CYLDemoBadgeTableViewController.swift"
GALLERY = "Example/Classes/Gallery/CYLGalleryModel.swift"
SUPPORT = "Example/Classes/Gallery/CYLGallerySupport.swift"
SCENE = "Example/SceneDelegate.swift"
PKG = "Package.swift"


def sub(repo, path, old, new):
    full = f"{repo}/{path}"
    text = open(full, encoding="utf-8").read()
    count = text.count(old)
    assert count == 1, f"{path}: anchor found {count} times: {old!r}"
    open(full, "w", encoding="utf-8").write(text.replace(old, new))


def trace(repo):
    sig = "    func cylTabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {\n"
    sub(repo, SEL, sig, sig + '        NSLog("CYLTRACE shouldSelect %.4f target=%@", CACurrentMediaTime(), String(describing: viewController.cyl_tabBarItemIdentifier))\n')
    head = "    @objc func reload() {\n"
    sub(repo, TAGS, head, head + '        NSLog("CYLTRACE reload start %.4f", CACurrentMediaTime())\n        defer { NSLog("CYLTRACE reload end %.4f", CACurrentMediaTime()) }\n')
    will = "        super.viewWillAppear(animated)\n        demoTagList?.reload()\n    }\n"
    sub(repo, BADGEVC, will, will + '\n    override func viewDidAppear(_ animated: Bool) {\n        super.viewDidAppear(animated)\n        NSLog("CYLTRACE didAppear %.4f %@", CACurrentMediaTime(), String(describing: type(of: self)))\n    }\n')
    did = "        super.viewDidAppear(animated)\n        textTimer?.invalidate()\n"
    sub(repo, GALLERY, did, '        super.viewDidAppear(animated)\n        NSLog("CYLTRACE didAppear %.4f gallery delegate=%@", CACurrentMediaTime(), String(describing: tabBarController?.delegate))\n        textTimer?.invalidate()\n')
    sub(repo, SCENE, "UIWindow(windowScene: windowScene)", "CYLTraceWindow(windowScene: windowScene)")
    with open(f"{repo}/{SCENE}", "a", encoding="utf-8") as scene:
        scene.write('''
final class CYLTraceWindow: UIWindow {
    private var link: CADisplayLink?
    // Video marker: flips black/white on every tap, so the tap frame is read from the recording itself.
    private let marker = UIView(frame: CGRect(x: 30, y: 80, width: 16, height: 16))
    private var flipped = false
    private var tapTime: CFTimeInterval = 0, last: CFTimeInterval = 0, maxGap: CFTimeInterval = 0

    override func layoutSubviews() {
        super.layoutSubviews()
        if marker.superview !== self { // black from launch, so the first tap is a visible flip
            marker.isUserInteractionEnabled = false
            marker.backgroundColor = .black
            addSubview(marker)
        }
        bringSubviewToFront(marker)
    }

    override func sendEvent(_ event: UIEvent) {
        if event.type == .touches, event.allTouches?.contains(where: { $0.phase == .ended }) == true { start() }
        super.sendEvent(event)
    }

    private func start() {
        link?.invalidate()
        flipped.toggle()
        marker.backgroundColor = flipped ? .white : .black
        bringSubviewToFront(marker)
        CATransaction.flush() // show the marker before a stall in the tap handling can hold the commit back
        tapTime = CACurrentMediaTime()
        last = tapTime
        maxGap = 0
        NSLog("CYLTRACE tap %.4f host=%.4f", tapTime, Date().timeIntervalSince1970)
        let new = CADisplayLink(target: self, selector: #selector(tick))
        new.add(to: .main, forMode: .common)
        link = new
    }

    @objc private func tick(_ displayLink: CADisplayLink) {
        let now = CACurrentMediaTime()
        maxGap = max(maxGap, now - last)
        last = now
        guard now - tapTime >= 1 else { return }
        NSLog("CYLTRACE maxgap_ms %.1f", maxGap * 1000)
        displayLink.invalidate()
        link = nil
    }
}
''')


def reload(repo):
    sub(repo, BADGEVC, "        demoTagList?.reload()\n    }\n", "        // demoTagList?.reload()\n    }\n")


def dissolve(repo):
    sub(repo, SEL, "cylCrossDissolveTabSwitch(to: viewController)\n", "// cylCrossDissolveTabSwitch(to: viewController)\n")


def badge(repo):
    old = 'resources: [.copy("CYLBadgeView/Resources/CYLBadge.bundle")]'
    sub(repo, PKG, old, old + ',\n            swiftSettings: [.define("CYL_BADGE_ANIMATION_DISABLED")]')


def delegate(repo):
    sub(repo, SUPPORT, "tabBarController.delegate = tabBarController as? (CYLTabBarControllerDelegate & CYLFlatDesignUITabBarControllerDelegate)",
        "tabBarController.delegate = tabBarController as CYLTabBarControllerDelegate")


if __name__ == "__main__":
    {"trace": trace, "reload": reload, "dissolve": dissolve, "badge": badge, "delegate": delegate}[sys.argv[2]](sys.argv[1])
