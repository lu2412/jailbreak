// v3.33 直跳网格透明背景（用户 2026-12-22 令参考 sennnen/plain 做透明部件；
// plain 为 MIT，只学方法改写、不整段抄，来源 https://github.com/sennnen/plain ）。
//
// 原理（plain README/Transparent.m 实证说法）：iOS 26+ 系统给每个小组件
// 画一层背景，containerBackground 只能改背景里面的内容、去不掉那层。
// WidgetKit 把小组件描述成私有 CHSWidgetDescriptor 发给系统，descriptor
// 带私有 preferredBackgroundStyle（0 不透明 / 1 透明 / 2 模糊，苹果自家
// 小组件用 1）。在扩展进程里 swizzle -[CHSWidgetDescriptor encodeWithCoder:]，
// 编码发出前把样式改成 1，系统就不再画背景，内容直接落在壁纸上。
// 默认/深色图标样式下全透明；透明/着色图标样式下系统照样画玻璃层、
// 不问小组件，那种样式去不掉（plain 明示的限制）。
//
// v3.35 起本扩展只剩直跳网格一个小组件（URL 小组件全面删除），
// 与 plain 一样 swizzle 无差别全透明，不再扫 kind 认人。
// 类/方法/ivar 任一找不到都
// 静默回退，不闪退。私有接口：自用签装没问题，系统大版本改名就失效、
// 回退正常背景，小组件本身照常能用。

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <string.h>

static const int64_t kTransparentStyle = 1;
static void (*originalEncode)(id, SEL, NSCoder *);

static BOOL setBackgroundStyle(id object) {
    Ivar ivar = class_getInstanceVariable(object_getClass(object),
                                          "_preferredBackgroundStyle");
    if (!ivar) return NO;
    memcpy((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar),
           &kTransparentStyle, sizeof kTransparentStyle);
    return YES;
}

static void directTransparentEncode(id self, SEL _cmd, NSCoder *coder) {
    if (!setBackgroundStyle(self)) {
        NSLog(@"[PinWidget] transparent style unavailable");
    }
    originalEncode(self, _cmd, coder);
}

__attribute__((constructor, used)) static void installDirectTransparent(void) {
    Class descriptor = objc_getClass("CHSWidgetDescriptor");
    Method encode = descriptor
        ? class_getInstanceMethod(descriptor, @selector(encodeWithCoder:))
        : NULL;
    if (!encode) {
        NSLog(@"[PinWidget] transparent style unavailable: no descriptor class");
        return;
    }
    originalEncode = (void (*)(id, SEL, NSCoder *))method_getImplementation(encode);
    method_setImplementation(encode, (IMP)directTransparentEncode);
}
