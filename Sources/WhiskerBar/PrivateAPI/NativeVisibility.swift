// NativeVisibility.swift - macOS 27 icon hiding (private API) and the Accessibility inventory of menu bar icons.

import Cocoa
import ApplicationServices

// PRIVATE API NOTICE
// Hiding other apps' menu bar icons on macOS 27 relies on an undocumented Apple framework
// (MenuBarClientCore: MBAssessmentModeConfiguration / MBAssessmentModeAssertion), loaded at run time.
// If it is missing or changes, the app leaves the menu bar fully visible. See docs/HOW-IT-WORKS.md.

struct BarItem {
    let bundleID: String
    let minX: CGFloat
    let maxX: CGFloat
}

/// Lists the menu bar icons of other apps through Accessibility (needs the permission).
enum MenuBarInventory {
    static func read() -> [BarItem] {
        var out: [BarItem] = []
        for app in NSWorkspace.shared.runningApplications {
            guard let id = app.bundleIdentifier, app.bundleURL?.pathExtension == "app" else { continue }
            let el = AXUIElementCreateApplication(app.processIdentifier)
            _ = AXUIElementSetMessagingTimeout(el, 0.1)      // never wait long for a busy app
            var barRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(el, "AXExtrasMenuBar" as CFString, &barRef) == .success,
                  let bar = barRef else { continue }
            var kidsRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(bar as! AXUIElement, "AXChildren" as CFString, &kidsRef) == .success,
                  let kids = kidsRef as? [AXUIElement] else { continue }
            for k in kids {
                guard let p = value(k, "AXPosition", .cgPoint, CGPoint.zero),
                      let s = value(k, "AXSize", .cgSize, CGSize.zero), s.width > 0 else { continue }
                out.append(BarItem(bundleID: id, minX: p.x, maxX: p.x + s.width))
            }
        }
        return out
    }

    private static func value<T>(_ e: AXUIElement, _ attr: String, _ type: AXValueType, _ zero: T) -> T? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(e, attr as CFString, &ref) == .success,
              let v = ref, CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var result = zero
        return AXValueGetValue(v as! AXValue, type, &result) ? result : nil
    }
}

/// Wraps Apple's private "assessment mode" menu bar restriction (MenuBarClientCore).
/// Only apps on the allow-list keep their icons. The restriction lives as long as the
/// assertion object is kept; invalidating it (or quitting / crashing) restores the bar.
final class NativeVisibility {
    private var assertion: NSObject?

    private static let path = "/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore"
    private var loaded = false

    private func load() {
        guard !loaded else { return }
        loaded = true
        _ = dlopen(Self.path, RTLD_NOW)
    }

    var isAvailable: Bool {
        load()
        return NSClassFromString("MBAssessmentModeConfiguration") != nil
            && NSClassFromString("MBAssessmentModeAssertion") != nil
    }

    /// Keeps visible: macOS's own items (ids 0...8) and the given bundle identifiers.
    func hide(allowedBundleIDs: [String]) -> Bool {
        load()
        let initSel = NSSelectorFromString("initWithAllowedSystemItems:allowedBundleIdentifiers:")
        let activateSel = NSSelectorFromString("activateWithConfiguration:completionHandler:")
        guard let cfgClass = NSClassFromString("MBAssessmentModeConfiguration") as? NSObject.Type,
              let asrClass = NSClassFromString("MBAssessmentModeAssertion") as? NSObject.Type,
              let allocated = (cfgClass as AnyObject).perform(NSSelectorFromString("alloc"))?.takeUnretainedValue() as? NSObject,
              allocated.responds(to: initSel) else { return false }

        // The API wants NSArray (an NSSet raises an exception).
        let systemItems = (0...8).map { NSNumber(value: $0) } as NSArray
        let bundleIDs = allowedBundleIDs as NSArray
        guard let config = allocated.perform(initSel, with: systemItems, with: bundleIDs)?.takeUnretainedValue() else {
            return false
        }

        let fresh = asrClass.init()
        guard fresh.responds(to: activateSel) else { return false }
        // Completion handler: its arguments are unknown, so it takes a raw pointer and ignores it.
        let block: @convention(block) (UnsafeRawPointer?) -> Void = { _ in }
        let blockObject = unsafeBitCast(block, to: AnyObject.self)

        let previous = assertion
        assertion = fresh                      // must stay retained, otherwise the bar comes back
        _ = fresh.perform(activateSel, with: config, with: blockObject)

        // Drop the old restriction only AFTER the new one is active (no flash of the full bar).
        if let old = previous {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                _ = old.perform(NSSelectorFromString("invalidate"))
            }
        }
        return true
    }

    /// Gives the whole menu bar back.
    func show() {
        guard let a = assertion else { return }
        assertion = nil
        let sel = NSSelectorFromString("invalidate")
        if a.responds(to: sel) { _ = a.perform(sel) }
    }
}
