#import <AVFoundation/AVFoundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>

// PleaseDontStopTheMusic — substrate-free jailed implementation.
//
// Inject this dylib into the app whose audio should be allowed to play alongside
// existing music. When another audio source is already playing, force this
// app's AVAudioSession to MixWithOthers. Do not change the background music
// app's session: it remains the primary Now Playing source.
//
// This applies uniformly to every app; there is no TikTok-specific exception.

typedef BOOL (*PDSTMSetCategoryErrorIMP)(id, SEL, NSString *, NSError **);
typedef BOOL (*PDSTMSetCategoryModeOptionsErrorIMP)(id, SEL, NSString *, NSString *, AVAudioSessionCategoryOptions, NSError **);
typedef BOOL (*PDSTMSetCategoryModePolicyOptionsErrorIMP)(id, SEL, NSString *, NSString *, AVAudioSessionRouteSharingPolicy, AVAudioSessionCategoryOptions, NSError **);
typedef BOOL (*PDSTMSetCategoryWithOptionsErrorIMP)(id, SEL, NSString *, AVAudioSessionCategoryOptions, NSError **);
typedef BOOL (*PDSTMSetActiveErrorIMP)(id, SEL, BOOL, NSError **);
typedef BOOL (*PDSTMSetActiveOptionsErrorIMP)(id, SEL, BOOL, AVAudioSessionSetActiveOptions, NSError **);

static PDSTMSetCategoryErrorIMP gOrigSetCategoryError = NULL;
static PDSTMSetCategoryModeOptionsErrorIMP gOrigSetCategoryModeOptionsError = NULL;
static PDSTMSetCategoryModePolicyOptionsErrorIMP gOrigSetCategoryModePolicyOptionsError = NULL;
static PDSTMSetCategoryWithOptionsErrorIMP gOrigSetCategoryWithOptionsError = NULL;
static PDSTMSetActiveErrorIMP gOrigSetActiveError = NULL;
static PDSTMSetActiveOptionsErrorIMP gOrigSetActiveOptionsError = NULL;

static IMP PDSTMHookInstanceMethod(Class cls, SEL selector, IMP replacement) {
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return NULL;

    IMP original = method_getImplementation(method);
    const char *types = method_getTypeEncoding(method);

    // If inherited, install a class-local override so unrelated classes are
    // not affected. Otherwise replace this class's own implementation.
    if (class_addMethod(cls, selector, replacement, types)) return original;

    Method ownMethod = class_getInstanceMethod(cls, selector);
    return method_setImplementation(ownMethod, replacement);
}

// Only alter the incoming app when another app is already producing audio.
// This preserves the music app as the primary Now Playing session.
static BOOL PDSTMShouldMix(AVAudioSession *session) {
    return session != nil && session.isOtherAudioPlaying;
}

static NSString *PDSTMCategoryForMixing(NSString *category) {
    // SoloAmbient cannot mix. Ambient is the compatible equivalent for this
    // purpose; Playback and PlayAndRecord retain their original categories.
    if ([category isEqualToString:AVAudioSessionCategorySoloAmbient])
        return AVAudioSessionCategoryAmbient;
    return category;
}

static void PDSTMApplyMix(AVAudioSession *session) {
    if (!session || !PDSTMShouldMix(session)) return;

    NSString *category = PDSTMCategoryForMixing(session.category);
    AVAudioSessionCategoryOptions options =
        session.categoryOptions | AVAudioSessionCategoryOptionMixWithOthers;
    NSString *mode = session.mode ?: AVAudioSessionModeDefault;

    if (gOrigSetCategoryModeOptionsError) {
        gOrigSetCategoryModeOptionsError(session,
            @selector(setCategory:mode:options:error:),
            category, mode, options, nil);
    } else if (gOrigSetCategoryError &&
               [category isEqualToString:AVAudioSessionCategoryAmbient]) {
        // Ambient is inherently mixable even on systems without the options
        // selector. Do not silently downgrade Playback as a fallback.
        gOrigSetCategoryError(session, @selector(setCategory:error:), category, nil);
    }
}

static BOOL PDSTMSetCategoryError(id self, SEL cmd,
                                  NSString *category, NSError **error) {
    AVAudioSession *session = (AVAudioSession *)self;
    if (PDSTMShouldMix(session)) {
        category = PDSTMCategoryForMixing(category);
        if ([category isEqualToString:AVAudioSessionCategoryPlayback] &&
            gOrigSetCategoryModeOptionsError) {
            return gOrigSetCategoryModeOptionsError(self,
                @selector(setCategory:mode:options:error:),
                category, AVAudioSessionModeDefault,
                AVAudioSessionCategoryOptionMixWithOthers, error);
        }
    }
    return gOrigSetCategoryError ? gOrigSetCategoryError(self, cmd, category, error) : NO;
}

static BOOL PDSTMSetCategoryModeOptionsError(id self, SEL cmd,
                                              NSString *category, NSString *mode,
                                              AVAudioSessionCategoryOptions options,
                                              NSError **error) {
    if (PDSTMShouldMix((AVAudioSession *)self)) {
        category = PDSTMCategoryForMixing(category);
        options |= AVAudioSessionCategoryOptionMixWithOthers;
    }
    return gOrigSetCategoryModeOptionsError ?
        gOrigSetCategoryModeOptionsError(self, cmd, category, mode, options, error) : NO;
}

static BOOL PDSTMSetCategoryModePolicyOptionsError(id self, SEL cmd,
                                                    NSString *category, NSString *mode,
                                                    AVAudioSessionRouteSharingPolicy policy,
                                                    AVAudioSessionCategoryOptions options,
                                                    NSError **error) {
    if (PDSTMShouldMix((AVAudioSession *)self)) {
        category = PDSTMCategoryForMixing(category);
        options |= AVAudioSessionCategoryOptionMixWithOthers;
    }
    return gOrigSetCategoryModePolicyOptionsError ?
        gOrigSetCategoryModePolicyOptionsError(self, cmd, category, mode, policy, options, error) : NO;
}

static BOOL PDSTMSetCategoryWithOptionsError(id self, SEL cmd,
                                              NSString *category,
                                              AVAudioSessionCategoryOptions options,
                                              NSError **error) {
    if (PDSTMShouldMix((AVAudioSession *)self)) {
        category = PDSTMCategoryForMixing(category);
        options |= AVAudioSessionCategoryOptionMixWithOthers;
    }
    return gOrigSetCategoryWithOptionsError ?
        gOrigSetCategoryWithOptionsError(self, cmd, category, options, error) : NO;
}

static BOOL PDSTMSetActiveError(id self, SEL cmd, BOOL active, NSError **error) {
    // Some apps configure their category before background music starts.
    // Re-check immediately before activation so the incoming session still
    // receives MixWithOthers when it becomes active.
    if (active) PDSTMApplyMix((AVAudioSession *)self);
    return gOrigSetActiveError ? gOrigSetActiveError(self, cmd, active, error) : NO;
}

static BOOL PDSTMSetActiveOptionsError(id self, SEL cmd, BOOL active,
                                        AVAudioSessionSetActiveOptions options,
                                        NSError **error) {
    if (active) PDSTMApplyMix((AVAudioSession *)self);
    return gOrigSetActiveOptionsError ?
        gOrigSetActiveOptionsError(self, cmd, active, options, error) : NO;
}

static void PDSTMInstallHooks(void) {
    Class cls = objc_getClass("AVAudioSession");
    if (!cls) {
        NSLog(@"[PleaseDontStopTheMusic] AVAudioSession class unavailable; hooks not installed");
        return;
    }

    gOrigSetCategoryError = (PDSTMSetCategoryErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setCategory:error:), (IMP)PDSTMSetCategoryError);
    gOrigSetCategoryModeOptionsError = (PDSTMSetCategoryModeOptionsErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setCategory:mode:options:error:), (IMP)PDSTMSetCategoryModeOptionsError);
    gOrigSetCategoryModePolicyOptionsError = (PDSTMSetCategoryModePolicyOptionsErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setCategory:mode:routeSharingPolicy:options:error:),
        (IMP)PDSTMSetCategoryModePolicyOptionsError);
    gOrigSetCategoryWithOptionsError = (PDSTMSetCategoryWithOptionsErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setCategory:withOptions:error:), (IMP)PDSTMSetCategoryWithOptionsError);
    gOrigSetActiveError = (PDSTMSetActiveErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setActive:error:), (IMP)PDSTMSetActiveError);
    gOrigSetActiveOptionsError = (PDSTMSetActiveOptionsErrorIMP)PDSTMHookInstanceMethod(
        cls, @selector(setActive:withOptions:error:), (IMP)PDSTMSetActiveOptionsError);

    NSLog(@"[PleaseDontStopTheMusic] AVAudioSession hooks installed");
}

__attribute__((constructor))
static void PDSTMInit(void) {
    @autoreleasepool {
        PDSTMInstallHooks();
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier] ?: @"?";
        NSLog(@"[PleaseDontStopTheMusic] loaded (bundle=%@)", bundleID);
    }
}
