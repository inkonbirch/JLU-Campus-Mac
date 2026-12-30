#import <AppKit/AppKit.h>
#include <IOKit/ps/IOPowerSources.h>
#include <IOKit/pwr_mgt/IOPMLib.h>
#include "MacPower.hpp"

struct MacPower::Impl {
    id sleepToken = nil;
    id wakeToken = nil;
    CFRunLoopSourceRef source = nullptr;
    IOPMAssertionID assertion = kIOPMNullAssertionID;
    std::function<void(Event)> handler;
    static void powerChanged(void *opaque) {
        static_cast<Impl *>(opaque)->handler(Event::Power);
    }
};
MacPower::MacPower(std::function<void(Event)> notify) : state(new Impl) {
    state->handler = std::move(notify);
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    auto *ctx = state.get();
    state->sleepToken = [center addObserverForName:NSWorkspaceWillSleepNotification
        object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *) {
            ctx->handler(Event::Sleep);
        }];
    state->wakeToken = [center addObserverForName:NSWorkspaceDidWakeNotification
        object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *) {
            ctx->handler(Event::Wake);
        }];
    state->source = IOPSNotificationCreateRunLoopSource(Impl::powerChanged,ctx);
    if (state->source) CFRunLoopAddSource(CFRunLoopGetMain(),state->source,kCFRunLoopCommonModes);
}
MacPower::~MacPower() {
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    [center removeObserver:state->sleepToken];
    [center removeObserver:state->wakeToken];
    if (state->source) {
        CFRunLoopSourceInvalidate(state->source);
        CFRelease(state->source);
    }
    setIdleBlock(false);
}
bool MacPower::onAC() const {
    CFTypeRef snapshot = IOPSCopyPowerSourcesInfo();
    if (!snapshot) return false;
    CFStringRef type = IOPSGetProvidingPowerSourceType(snapshot);
    bool external = type && CFEqual(type,CFSTR(kIOPMACPowerKey));
    CFRelease(snapshot);
    return external;
}
bool MacPower::setIdleBlock(bool enable) {
    auto &idRef=state->assertion;
    if (!enable) {
        if (idRef != kIOPMNullAssertionID) {
            auto status=IOPMAssertionRelease(idRef);
            idRef=kIOPMNullAssertionID;
            return status == kIOReturnSuccess;
        }
        return true;
    }
    if (idRef != kIOPMNullAssertionID) return true;
    if (IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep,
        kIOPMAssertionLevelOn, CFSTR("JLU Campus • 保持校园网在线"), &idRef)==kIOReturnSuccess) return true;
    idRef=kIOPMNullAssertionID;
    return false;
}

// Cross-build uses NSProcessInfo runtime checks instead of the compiler-rt availability helper.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
#import <ServiceManagement/SMAppService.h>
MacPower::LoginStatus MacPower::loginStatus() {
    if ([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:NSOperatingSystemVersion{13,0,0}]) {
        switch (SMAppService.mainAppService.status) {
            case SMAppServiceStatusEnabled: return LoginStatus::On;
            case SMAppServiceStatusRequiresApproval: return LoginStatus::Approval;
            case SMAppServiceStatusNotRegistered: return LoginStatus::Off;
            case SMAppServiceStatusNotFound: return LoginStatus::Missing;
            default: return LoginStatus::Missing;
        }
    }
    return LoginStatus::Unsupported;
}
bool MacPower::setLogin(bool enable, std::string &message) {
    if ([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:NSOperatingSystemVersion{13,0,0}]) {
        if (enable) {
            NSString *path=NSBundle.mainBundle.bundlePath;
            if ([path hasPrefix:@"/Volumes/"] || [path containsString:@"/AppTranslocation/"]) {
                message="请先将应用拖到「应用程序」，再从那里打开。";
                return false;
            }
        }
        SMAppService *service=SMAppService.mainAppService;
        NSError *error=nil;
        BOOL ok=enable ? [service registerAndReturnError:&error] : [service unregisterAndReturnError:&error];
        if (!ok && error.localizedDescription.UTF8String) message=error.localizedDescription.UTF8String;
        return ok;
    }
    return false;
}
void MacPower::openLoginSettings() {
    if ([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:NSOperatingSystemVersion{13,0,0}]) [SMAppService openSystemSettingsLoginItems];
    else [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preferences.users"]];
}
bool MacPower::setMenuOnly(bool enabled) {
    auto policy=enabled ? NSApplicationActivationPolicyAccessory : NSApplicationActivationPolicyRegular;
    return NSApp.activationPolicy==policy || [NSApp setActivationPolicy:policy];
}
void MacPower::activate() {
    if ([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:NSOperatingSystemVersion{14,0,0}]) [NSApp activate];
    else [NSApp activateIgnoringOtherApps:YES];
}
#pragma clang diagnostic pop
