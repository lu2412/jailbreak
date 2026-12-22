// Makes every widget in this extension transparent: no panel, only its content on the wallpaper.
// This holds in the Default and Dark icon styles. In Clear and Tinted the Home Screen draws its own
// glass behind every widget from the phone's setting alone, without asking the widget, so it can't
// be turned off here. Don't add containerBackgroundRemovable(false): the glass stays, and the widget
// loses its Clear/Tinted (accented) support.
//
// WidgetKit describes each widget to the system with a CHSWidgetDescriptor. The descriptor
// has a background style that Apple uses for its own widgets but has no public API for:
//   0 = opaque, 1 = transparent (clear), 2 = blur.
// We set it at the moment the descriptor is encoded to be sent to the system, which covers
// every path WidgetKit uses. If Apple ever renames these, nothing here runs and the widget
// simply falls back to the standard background. Private API: fine for your own phone, not
// for the App Store.

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static const int64_t kTransparentStyle = 1;
static void (*originalEncode)(id, SEL, NSCoder *);

static BOOL setRaw(id object, const char *name, const void *value, size_t size) {
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (!ivar) return NO;
    memcpy((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar), value, size);
    return YES;
}

static void transparentEncode(id self, SEL _cmd, NSCoder *coder) {
    BOOL styled = setRaw(self, "_preferredBackgroundStyle", &kTransparentStyle, sizeof kTransparentStyle);
    if (!styled) NSLog(@"[Plain] transparent style unavailable");
    originalEncode(self, _cmd, coder);
}

__attribute__((constructor)) static void installTransparentStyle(void) {
    Class descriptor = objc_getClass("CHSWidgetDescriptor");
    Method encode = descriptor ? class_getInstanceMethod(descriptor, @selector(encodeWithCoder:)) : NULL;
    if (!encode) { NSLog(@"[Plain] transparent style unavailable: no descriptor class"); return; }
    originalEncode = (void (*)(id, SEL, NSCoder *))method_getImplementation(encode);
    method_setImplementation(encode, (IMP)transparentEncode);
}
