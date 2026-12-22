// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import UIKit

/// Opens another app. By bundle ID first (private API, so it works for any installed app with no
/// URL scheme needed), then by URL scheme for the apps we know one for.
@MainActor
enum Launcher {
    static func open(_ bundleID: String) async -> Bool {
        if openByBundleID(bundleID) { return true }
        guard let url = Catalogue.scheme(for: bundleID) else { return false }
        return await UIApplication.shared.open(url)
    }

    private static func openByBundleID(_ bundleID: String) -> Bool {
        let shared = NSSelectorFromString("defaultWorkspace")
        let open = NSSelectorFromString("openApplicationWithBundleID:")
        guard let type = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
              type.responds(to: shared),
              let workspace = type.perform(shared)?.takeUnretainedValue() as? NSObject,
              workspace.responds(to: open), let method = workspace.method(for: open) else { return false }
        typealias Open = @convention(c) (NSObject, Selector, NSString) -> Bool
        return unsafeBitCast(method, to: Open.self)(workspace, open, bundleID as NSString)
    }
}
