#import "Extractor.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

static id Safe(id o, NSString *key) {
    @try { return [o valueForKey:key]; }
    @catch (NSException *e) { return nil; }
}

static id Sanitize(id o) {
    if (!o || o == [NSNull null]) return [NSNull null];
    if ([o isKindOfClass:NSNumber.class]) {
        double x = [o doubleValue];
        return isfinite(x) ? o : (isnan(x) ? @"NaN" : (x > 0 ? @"+Infinity" : @"-Infinity"));
    }
    if ([o isKindOfClass:NSString.class]) return o;
    if ([o isKindOfClass:NSArray.class]) {
        NSMutableArray *a = [NSMutableArray new];
        for (id v in o) [a addObject:Sanitize(v)];
        return a;
    }
    if ([o isKindOfClass:NSDictionary.class]) {
        NSMutableDictionary *d = [NSMutableDictionary new];
        for (id k in o) d[[k description]] = Sanitize(o[k]);
        return d;
    }
    return [o description];
}

static id Encode(id o) {
    if (!o) return [NSNull null];
    if ([o isKindOfClass:NSNumber.class]) {
        double x = [o doubleValue];
        return isfinite(x) ? o : @"nonfinite";
    }
    if ([o isKindOfClass:NSString.class]) return o;
    if ([o isKindOfClass:NSValue.class]) {
        const char *t = [o objCType];
        NSUInteger size = 0;
        NSGetSizeAndAlignment(t, &size, NULL);
        if (size == 80) {
            float m[20];
            [o getValue:m size:80];
            NSMutableArray *a = [NSMutableArray new];
            for (int i = 0; i < 20; i++) [a addObject:Encode(@(m[i]))];
            return @{@"objCType": @(t), @"float32": a};
        }
        return @{@"objCType": @(t), @"value": [o description]};
    }
    if ([o isKindOfClass:UIColor.class]) {
        CGFloat r = 0, g = 0, b = 0, a = 0;
        if ([o getRed:&r green:&g blue:&b alpha:&a]) {
            return @{@"rgba": @[@(r), @(g), @(b), @(a)], @"description": [o description]};
        }
    }
    if ([NSStringFromClass([o class]) containsString:@"CGColor"]) {
        CGColorRef c = (__bridge CGColorRef)o;
        size_t n = CGColorGetNumberOfComponents(c);
        const CGFloat *v = CGColorGetComponents(c);
        NSMutableArray *a = [NSMutableArray new];
        for (size_t i = 0; i < n; i++) [a addObject:@(v[i])];
        return a;
    }
    if ([o isKindOfClass:NSDictionary.class]) {
        NSMutableDictionary *d = [NSMutableDictionary new];
        for (id k in o) d[[k description]] = Encode(o[k]);
        return d;
    }
    if ([o isKindOfClass:NSArray.class]) {
        NSMutableArray *a = [NSMutableArray new];
        for (id v in o) [a addObject:Encode(v)];
        return a;
    }
    return [o description];
}

static NSDictionary *ObjectProperties(id o) {
    NSMutableDictionary *out = [NSMutableDictionary new];
    for (Class c = [o class]; c && c != UIView.class && c != CALayer.class && c != NSObject.class; c = class_getSuperclass(c)) {
        unsigned n = 0;
        objc_property_t *ps = class_copyPropertyList(c, &n);
        for (unsigned i = 0; i < n; i++) {
            NSString *k = @(property_getName(ps[i]));
            if ([@[@"description", @"debugDescription", @"superclass", @"hash", @"nextResponder"] containsObject:k]) continue;
            id v = Safe(o, k);
            if (v) out[k] = Encode(v);
        }
        free(ps);
    }
    return out;
}

static id DeepSpecs(id o, int depth) {
    if (!o) return [NSNull null];
    NSString *cls = NSStringFromClass([o class]);
    BOOL inspect = [cls containsString:@"Spec"] || [cls containsString:@"Settings"] ||
                   [cls containsString:@"AnimationBehavior"] || [cls containsString:@"Animatable"] ||
                   [cls containsString:@"Flex"] || [cls containsString:@"SDF"] ||
                   [cls containsString:@"Glass"] || [cls containsString:@"Rubber"] ||
                   [cls containsString:@"Sheet"] || [cls containsString:@"Detent"];
    if (depth > 5 || !inspect) return Encode(o);
    NSMutableDictionary *props = [NSMutableDictionary new];
    for (Class c = [o class]; c && c != NSObject.class && c != UIView.class && c != NSClassFromString(@"PTSettings"); c = class_getSuperclass(c)) {
        unsigned n = 0;
        objc_property_t *ps = class_copyPropertyList(c, &n);
        for (unsigned i = 0; i < n; i++) {
            NSString *key = @(property_getName(ps[i]));
            if ([@[@"description", @"debugDescription", @"superclass", @"hash", @"nextResponder", @"delegate", @"superlayer", @"sublayers"] containsObject:key]) continue;
            id v = Safe(o, key);
            if (v) props[key] = DeepSpecs(v, depth + 1);
        }
        free(ps);
    }
    return @{@"class": cls, @"properties": props};
}

static void Keys(id o, NSMutableSet *keys) {
    if ([o isKindOfClass:NSString.class] && [o hasPrefix:@"input"]) [keys addObject:o];
    else if ([o isKindOfClass:NSArray.class]) for (id v in o) Keys(v, keys);
    else if ([o isKindOfClass:NSDictionary.class]) for (id k in o) { Keys(k, keys); Keys(o[k], keys); }
}

static NSDictionary *FilterDict(id f) {
    NSMutableSet *keys = [NSMutableSet new];
    for (Class c = [f class]; c; c = class_getSuperclass(c)) {
        unsigned int n = 0;
        objc_property_t *p = class_copyPropertyList(c, &n);
        for (unsigned int i = 0; i < n; i++) {
            NSString *k = @(property_getName(p[i]));
            if ([k hasPrefix:@"input"]) [keys addObject:k];
        }
        free(p);
    }
    @try {
        NSData *d = [NSKeyedArchiver archivedDataWithRootObject:f requiringSecureCoding:NO error:nil];
        id plist = [NSPropertyListSerialization propertyListWithData:d options:0 format:nil error:nil];
        Keys(plist, keys);
    } @catch (NSException *e) {}
    NSMutableDictionary *d = [@{@"class": NSStringFromClass([f class]), @"name": Encode(Safe(f, @"name")), @"description": [f description]} mutableCopy];
    NSMutableDictionary *inputs = [NSMutableDictionary new];
    for (NSString *k in [[keys allObjects] sortedArrayUsingSelector:@selector(compare:)]) {
        id v = Safe(f, k);
        if (v) inputs[k] = Encode(v);
    }
    d[@"inputs"] = inputs;
    return d;
}

static void WalkLayer(CALayer *l, CALayer *win, NSString *path, NSMutableArray *out) {
    CALayer *p = l.presentationLayer ?: l;
    CGRect w = [p convertRect:p.bounds toLayer:win.presentationLayer ?: win];
    CATransform3D tr = p.transform;
    NSString *cls = NSStringFromClass(l.class);
    NSMutableDictionary *d = [@{
        @"path": path,
        @"id": [NSString stringWithFormat:@"%p", l],
        @"class": cls,
        @"name": l.name ?: @"",
        @"delegate": l.delegate ? NSStringFromClass([l.delegate class]) : @"",
        @"win": @[@(w.origin.x), @(w.origin.y), @(w.size.width), @(w.size.height)],
        @"bounds": @[@(p.bounds.size.width), @(p.bounds.size.height)],
        @"position": @[@(p.position.x), @(p.position.y)],
        @"transform": @[@(tr.m11), @(tr.m12), @(tr.m21), @(tr.m22), @(tr.m41), @(tr.m42)],
        @"cornerRadius": @(p.cornerRadius),
        @"cornerCurve": p.cornerCurve ?: @"",
        @"opacity": @(p.opacity),
        @"hidden": @(p.hidden),
        @"shadowOpacity": @(p.shadowOpacity),
        @"shadowRadius": @(p.shadowRadius),
        @"shadowOffset": @[@(p.shadowOffset.width), @(p.shadowOffset.height)],
    } mutableCopy];
    if ([cls containsString:@"SDF"] || [cls containsString:@"Glass"] || [cls containsString:@"Backdrop"]) {
        d[@"extraProperties"] = ObjectProperties(l);
        if (l.presentationLayer) {
            d[@"presExtraProperties"] = ObjectProperties(l.presentationLayer);
        }
    }
    NSMutableArray *fs = [NSMutableArray new];
    for (id x in p.filters) [fs addObject:FilterDict(x)];
    if (fs.count) d[@"filters"] = fs;
    if (l.compositingFilter) d[@"compositingFilter"] = [l.compositingFilter isKindOfClass:NSString.class] ? l.compositingFilter : FilterDict(l.compositingFilter);
    id effect = Safe(l, @"effect");
    if (effect) d[@"effect"] = DeepSpecs(effect, 0);
    if ([l.delegate isKindOfClass:UIView.class]) {
        UIView *v = (UIView *)l.delegate;
        if (v.accessibilityIdentifier.length) d[@"accessibilityIdentifier"] = v.accessibilityIdentifier;
        NSMutableArray *ints = [NSMutableArray new];
        for (id inter in v.interactions) [ints addObject:DeepSpecs(inter, 0)];
        if (ints.count) d[@"interactions"] = ints;
    }
    [out addObject:d];
    int i = 0;
    for (CALayer *s in l.sublayers) WalkLayer(s, win, [path stringByAppendingFormat:@"/%d", i++], out);
    if (l.mask) WalkLayer(l.mask, win, [path stringByAppendingString:@"/mask"], out);
}

static NSMutableArray *TimingCalls;
static CFTimeInterval MotionStart = 0;

static void TimingRecord(id obj, NSString *method, NSDictionary *args) {
    if (!TimingCalls) TimingCalls = [NSMutableArray new];
    if (TimingCalls.count > 3000) return;
    [TimingCalls addObject:@{
        @"t": @(CACurrentMediaTime() - MotionStart),
        @"method": method,
        @"object": DeepSpecs(obj, 0),
        @"arguments": args,
        @"stack": [[NSThread callStackSymbols] subarrayWithRange:NSMakeRange(0, MIN(12UL, [NSThread callStackSymbols].count))]
    }];
}

static void InstallTimingHooks(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class behavior = NSClassFromString(@"UIViewSpringAnimationBehavior");
        if (behavior) {
            SEL initSel = NSSelectorFromString(@"initWithDampingRatio:response:");
            Method bm = class_getInstanceMethod(behavior, initSel);
            if (bm) {
                IMP bo = method_getImplementation(bm);
                method_setImplementation(bm, imp_implementationWithBlock(^id(id self, double damping, double response) {
                    id obj = ((id(*)(id, SEL, double, double))bo)(self, initSel, damping, response);
                    TimingRecord(obj, @"UIViewSpringAnimationBehavior.init", @{@"dampingRatio": @(damping), @"response": @(response)});
                    return obj;
                }));
            }
            SEL setSel = NSSelectorFromString(@"setDampingRatio:response:");
            Method setM = class_getInstanceMethod(behavior, setSel);
            if (setM) {
                IMP setO = method_getImplementation(setM);
                method_setImplementation(setM, imp_implementationWithBlock(^(id self, double ratio, double response) {
                    ((void(*)(id, SEL, double, double))setO)(self, setSel, ratio, response);
                    TimingRecord(self, @"UIViewSpringAnimationBehavior.set", @{@"dampingRatio": @(ratio), @"response": @(response)});
                }));
            }
            SEL trackSel = NSSelectorFromString(@"setTrackingDampingRatio:response:dampingRatioSmoothing:responseSmoothing:");
            Method trackM = class_getInstanceMethod(behavior, trackSel);
            if (trackM) {
                IMP trackO = method_getImplementation(trackM);
                method_setImplementation(trackM, imp_implementationWithBlock(^(id self, double ratio, double response, double rs, double rps) {
                    ((void(*)(id, SEL, double, double, double, double))trackO)(self, trackSel, ratio, response, rs, rps);
                    TimingRecord(self, @"UIViewSpringAnimationBehavior.tracking", @{@"dampingRatio": @(ratio), @"response": @(response), @"dampingRatioSmoothing": @(rs), @"responseSmoothing": @(rps)});
                }));
            }
        }
    });
}

static NSDictionary *RootSpecs(void) {
    NSMutableDictionary *out = [NSMutableDictionary new];
    unsigned count = 0;
    Class *classes = objc_copyClassList(&count);
    NSMutableArray *names = [NSMutableArray new];
    NSMutableDictionary *sdfCatalog = [NSMutableDictionary new];
    for (unsigned i = 0; i < count; i++) {
        NSString *n = NSStringFromClass(classes[i]);
        if ([n containsString:@"SettingsDomain"] && ([n containsString:@"Flex"] || [n containsString:@"Glass"] || [n containsString:@"SDF"] || [n containsString:@"Solarium"] || [n containsString:@"Sheet"] || [n containsString:@"Rubber"] || [n containsString:@"Fluid"] || [n containsString:@"Lens"])) {
            [names addObject:n];
        }
        if ([n containsString:@"CASDF"] || [n containsString:@"UIGlass"] || [n containsString:@"FlexInteraction"] || [n containsString:@"Solarium"]) {
            unsigned mc = 0;
            objc_property_t *ps = class_copyPropertyList(classes[i], &mc);
            NSMutableArray *props = [NSMutableArray new];
            for (unsigned j = 0; j < mc; j++) [props addObject:@(property_getName(ps[j]))];
            free(ps);
            Method *ms = class_copyMethodList(classes[i], &mc);
            NSMutableArray *meths = [NSMutableArray new];
            for (unsigned j = 0; j < mc; j++) [meths addObject:NSStringFromSelector(method_getName(ms[j]))];
            free(ms);
            sdfCatalog[n] = @{@"super": NSStringFromClass(class_getSuperclass(classes[i])) ?: @"", @"properties": props, @"methods": meths};
        }
    }
    free(classes);
    for (NSString *name in names) {
        Class c = NSClassFromString(name);
        SEL sel = NSSelectorFromString(@"rootSettings");
        if ([c respondsToSelector:sel]) {
            id obj = ((id(*)(id, SEL))objc_msgSend)(c, sel);
            out[name] = DeepSpecs(obj, 0);
            if ([name containsString:@"FlexInteraction"]) {
                id spec = Safe(obj, @"interactionSpec");
                SEL dynSel = NSSelectorFromString(@"dynamicWithSize:");
                if (spec && [spec respondsToSelector:dynSel]) {
                    NSMutableDictionary *dyn = [NSMutableDictionary new];
                    CGSize sizes[] = {
                        CGSizeMake(44, 44), CGSizeMake(56, 56), CGSizeMake(80, 44),
                        CGSizeMake(140, 48), CGSizeMake(160, 160), CGSizeMake(200, 100),
                        CGSizeMake(300, 60), CGSizeMake(300, 200)
                    };
                    for (int si = 0; si < 8; si++) {
                        CGSize sz = sizes[si];
                        id res = ((id(*)(id, SEL, CGSize))objc_msgSend)(spec, dynSel, sz);
                        NSString *key = [NSString stringWithFormat:@"%.0fx%.0f", sz.width, sz.height];
                        dyn[key] = DeepSpecs(res, 0);
                    }
                    out[@"_flexDynamicSizes"] = dyn;
                }
            }
        }
    }
    out[@"_catalog"] = sdfCatalog;
    return out;
}

void PrepareStretchMergeInspection(void) {
    MotionStart = CACurrentMediaTime();
    InstallTimingHooks();
}

void DumpStretchMergeSpecs(NSString *name) {
    NSMutableArray *layers = [NSMutableArray new];
    int i = 0;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) {
            for (UIWindow *w in [(UIWindowScene *)s windows]) {
                WalkLayer(w.layer, w.layer, [NSString stringWithFormat:@"window%d", i++], layers);
            }
        }
    }
    NSDictionary *d = @{
        @"name": name,
        @"os": NSProcessInfo.processInfo.operatingSystemVersionString,
        @"scale": @(UIScreen.mainScreen.scale),
        @"screenBounds": NSStringFromCGRect(UIScreen.mainScreen.bounds),
        @"rootSpecs": RootSpecs(),
        @"layers": layers,
        @"timingCalls": TimingCalls ?: @[],
    };
    NSURL *dir = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:@"measurements"];
    [[NSFileManager defaultManager] createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *json = [NSJSONSerialization dataWithJSONObject:Sanitize(d) options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    [json writeToURL:[dir URLByAppendingPathComponent:[NSString stringWithFormat:@"spec-%@.json", name]] atomically:YES];
}

static NSMutableArray *Frames, *Touches, *Animations, *Marks;
static NSMutableSet *SeenAnimations;
static NSString *MotionName;
static double MotionSeconds;
static CFTimeInterval TouchStart = -1;
static CADisplayLink *Link;

static NSNumber *Num(double x) { return @(isfinite(x) ? x : 0); }

static void SampleFlexAndTargets(UIView *v, UIWindow *win, NSMutableArray *flexOut, NSMutableArray *viewsOut) {
    NSString *cls = NSStringFromClass(v.class);
    for (id inter in v.interactions) {
        NSString *icls = NSStringFromClass([inter class]);
        if ([icls containsString:@"Flex"] || [icls containsString:@"Glass"] || [icls containsString:@"Interactive"]) {
            NSMutableDictionary *d = [@{
                @"view": cls,
                @"id": [NSString stringWithFormat:@"%p", v.layer],
                @"interaction": icls,
                @"props": ObjectProperties(inter),
            } mutableCopy];
            for (NSString *k in @[@"scaleX", @"scaleY", @"driftX", @"driftY", @"translationX", @"translationY"]) {
                id a = Safe(inter, k);
                if (a) {
                    d[k] = @{
                        @"value": Encode(Safe(a, @"value")),
                        @"presentationValue": Encode(Safe(a, @"presentationValue")),
                        @"velocity": Encode(Safe(a, @"velocity")),
                    };
                }
            }
            [flexOut addObject:d];
        }
    }
    CALayer *p = v.layer.presentationLayer ?: v.layer;
    CATransform3D m = p.transform;
    BOOL interesting = v.accessibilityIdentifier.length > 0 ||
                       [cls containsString:@"Glass"] ||
                       [cls containsString:@"SDF"] ||
                       [cls containsString:@"DropShadowView"] ||
                       [cls containsString:@"Sheet"] ||
                       [cls containsString:@"Platter"] ||
                       fabs(m.m11 - 1.0) > 1e-4 || fabs(m.m22 - 1.0) > 1e-4 ||
                       fabs(m.m41) > 1e-3 || fabs(m.m42) > 1e-3;
    if (interesting) {
        CGRect winRect = [p convertRect:p.bounds toLayer:win.layer.presentationLayer ?: win.layer];
        [viewsOut addObject:@{
            @"id": [NSString stringWithFormat:@"%p", v.layer],
            @"class": cls,
            @"aid": v.accessibilityIdentifier ?: @"",
            @"win": @[Num(winRect.origin.x), Num(winRect.origin.y), Num(winRect.size.width), Num(winRect.size.height)],
            @"bounds": @[Num(p.bounds.size.width), Num(p.bounds.size.height)],
            @"pos": @[Num(p.position.x), Num(p.position.y)],
            @"m": @[Num(m.m11), Num(m.m12), Num(m.m21), Num(m.m22), Num(m.m41), Num(m.m42)],
            @"opacity": Num(p.opacity),
        }];
    }
    for (UIView *s in v.subviews) SampleFlexAndTargets(s, win, flexOut, viewsOut);
}

static void SampleSDFLayers(CALayer *l, CALayer *winPres, NSMutableArray *out, CFTimeInterval t) {
    NSString *cls = NSStringFromClass(l.class);
    CALayer *p = l.presentationLayer ?: l;
    CATransform3D m = p.transform;
    if ([cls containsString:@"SDF"] || [cls containsString:@"Glass"] ||
        fabs(m.m11 - 1.0) > 1e-4 || fabs(m.m22 - 1.0) > 1e-4 ||
        fabs(m.m41) > 1e-3 || fabs(m.m42) > 1e-3) {
        CGRect wr = [p convertRect:p.bounds toLayer:winPres];
        [out addObject:@{
            @"id": [NSString stringWithFormat:@"%p", l],
            @"class": cls,
            @"win": @[Num(wr.origin.x), Num(wr.origin.y), Num(wr.size.width), Num(wr.size.height)],
            @"bounds": @[Num(p.bounds.size.width), Num(p.bounds.size.height)],
            @"pos": @[Num(p.position.x), Num(p.position.y)],
            @"m": @[Num(m.m11), Num(m.m12), Num(m.m21), Num(m.m22), Num(m.m41), Num(m.m42)],
            @"cr": Num(p.cornerRadius),
            @"opacity": Num(p.opacity),
            @"extra": ([cls containsString:@"SDF"] || [cls containsString:@"Glass"]) ? ObjectProperties(p) : @{},
        }];
    }
    for (NSString *k in l.animationKeys) {
        NSString *seen = [NSString stringWithFormat:@"%p|%@", l, k];
        if (![SeenAnimations containsObject:seen]) {
            [SeenAnimations addObject:seen];
            CAAnimation *a = [l animationForKey:k];
            if (a) {
                NSMutableDictionary *ad = [@{@"t": @(t), @"layer": [NSString stringWithFormat:@"%p", l], @"class": cls, @"animClass": NSStringFromClass(a.class), @"key": k, @"duration": @(a.duration)} mutableCopy];
                if ([a isKindOfClass:CAPropertyAnimation.class]) {
                    ad[@"keyPath"] = [(CAPropertyAnimation *)a keyPath] ?: @"";
                    ad[@"additive"] = @([(CAPropertyAnimation *)a isAdditive]);
                }
                if ([a isKindOfClass:CABasicAnimation.class]) {
                    ad[@"from"] = Encode([(CABasicAnimation *)a fromValue]) ?: [NSNull null];
                    ad[@"to"] = Encode([(CABasicAnimation *)a toValue]) ?: [NSNull null];
                }
                if (a.timingFunction) ad[@"timing"] = [a.timingFunction description];
                if ([a isKindOfClass:CASpringAnimation.class]) {
                    CASpringAnimation *s = (CASpringAnimation *)a;
                    ad[@"mass"] = @(s.mass);
                    ad[@"stiffness"] = @(s.stiffness);
                    ad[@"damping"] = @(s.damping);
                    ad[@"initialVelocity"] = @(s.initialVelocity);
                    if ([s respondsToSelector:@selector(perceptualDuration)]) {
                        ad[@"perceptualDuration"] = @(s.perceptualDuration);
                        ad[@"bounce"] = @(s.bounce);
                    }
                }
                [Animations addObject:ad];
            }
        }
    }
    for (CALayer *s in l.sublayers) SampleSDFLayers(s, winPres, out, t);
}

static void FlushMotionLog(void) {
    if (!MotionName || !Frames) return;
    NSDictionary *d = @{
        @"name": MotionName,
        @"os": NSProcessInfo.processInfo.operatingSystemVersionString,
        @"scale": @(UIScreen.mainScreen.scale),
        @"frames": Frames,
        @"touches": Touches ?: @[],
        @"marks": Marks ?: @[],
        @"animations": Animations ?: @[],
        @"timingCalls": TimingCalls ?: @[],
    };
    NSURL *dir = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject URLByAppendingPathComponent:@"measurements"];
    [[NSFileManager defaultManager] createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
    NSData *json = [NSJSONSerialization dataWithJSONObject:Sanitize(d) options:NSJSONWritingSortedKeys error:nil];
    [json writeToURL:[dir URLByAppendingPathComponent:[NSString stringWithFormat:@"motion-%@.json", MotionName]] atomically:YES];
}

@interface StretchMotionTick : NSObject
@end
@implementation StretchMotionTick
- (void)tick:(CADisplayLink *)link {
    CFTimeInterval t = link.timestamp - MotionStart;
    NSMutableArray *flex = [NSMutableArray new];
    NSMutableArray *views = [NSMutableArray new];
    NSMutableArray *sdfs = [NSMutableArray new];
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) {
            for (UIWindow *w in [(UIWindowScene *)s windows]) {
                SampleFlexAndTargets(w, w, flex, views);
                SampleSDFLayers(w.layer, w.layer.presentationLayer ?: w.layer, sdfs, t);
            }
        }
    }
    [Frames addObject:@{@"t": Num(t), @"flex": flex, @"views": views, @"sdfs": sdfs}];
    if (Frames.count % 60 == 0) FlushMotionLog();
    if (TouchStart >= 0 && t - TouchStart >= MotionSeconds) {
        StopStretchMergeMotionLog();
    }
}
@end

@interface UIWindow (StretchMergeTouches)
- (void)sm_sendEvent:(UIEvent *)event;
@end
@implementation UIWindow (StretchMergeTouches)
- (void)sm_sendEvent:(UIEvent *)event {
    [self sm_sendEvent:event];
    if (!Touches || !Link) return;
    for (UITouch *touch in event.allTouches) {
        if (TouchStart < 0 && touch.phase == UITouchPhaseBegan) TouchStart = touch.timestamp - MotionStart;
        CGPoint p = [touch locationInView:nil];
        [Touches addObject:@{
            @"t": Num(touch.timestamp - MotionStart),
            @"phase": @(touch.phase),
            @"x": Num(p.x),
            @"y": Num(p.y),
        }];
    }
}
@end

void StartStretchMergeMotionLog(NSString *name, double seconds) {
    StopStretchMergeMotionLog();
    PrepareStretchMergeInspection();
    Frames = [NSMutableArray new];
    Touches = [NSMutableArray new];
    Animations = [NSMutableArray new];
    Marks = [NSMutableArray new];
    SeenAnimations = [NSMutableSet new];
    MotionName = [name copy];
    MotionSeconds = seconds;
    MotionStart = CACurrentMediaTime();
    TouchStart = -1;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        method_exchangeImplementations(
            class_getInstanceMethod(UIWindow.class, @selector(sendEvent:)),
            class_getInstanceMethod(UIWindow.class, @selector(sm_sendEvent:))
        );
    });
    static StretchMotionTick *target;
    target = [StretchMotionTick new];
    Link = [CADisplayLink displayLinkWithTarget:target selector:@selector(tick:)];
    Link.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
    [Link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

void StopStretchMergeMotionLog(void) {
    if (Link) {
        [Link invalidate];
        Link = nil;
    }
    FlushMotionLog();
}

void MarkStretchMergeMotion(NSString *name) {
    if (!Marks) return;
    [Marks addObject:@{@"t": Num(CACurrentMediaTime() - MotionStart), @"name": name}];
}
