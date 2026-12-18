import Foundation
import WidgetKit

// v1.9：WidgetCenter 是 Swift-only API，ObjC 里 NSClassFromString 调不到
// （v1.3-v1.8 的 reloadAllTimelines 从没生效，小组件靠 15 分钟 timeline
// 兜底才更新，用户报「图标没有实时更换」）。主 App 编入这个 Swift
// helper，ObjC 运行时按类名调用。
@objc(PinWidgetReloader)
final class PinWidgetReloader: NSObject {
    @objc class func reloadAll() {
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // v3.14：只刷 URL 网格这一种。reloadAllTimelines 把直跳小组件也
    // 一起刷，白耗系统给的刷新预算（预算耗尽后保存也不再实时刷新，
    // 只能等 timeline 兜底——用户报新增跳转没同步的主因之一）。
    @objc class func reloadKind() {
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadTimelines(ofKind: "PinWidget")
        }
    }

    // 查桌面实际放的是哪种小组件（kind 列表），主 App 显示给用户：
    // PinWidget=旧 URL 小组件（回主 App 转跳·会闪），
    // PinWidgetDirect=iOS 27 直跳（不闪）。用户报「还回主 App」时
    // 一眼能分清是没换小组件还是直跳没生效。
    @objc class func currentKinds(_ completion: @escaping ([String]) -> Void) {
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.getCurrentConfigurations { result in
                let kinds = (try? result.get())?.map { $0.kind } ?? []
                DispatchQueue.main.async { completion(kinds) }
            }
        } else {
            completion([])
        }
    }
}
