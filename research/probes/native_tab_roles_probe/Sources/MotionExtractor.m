#import "MotionExtractor.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <dlfcn.h>

static NSFileHandle *Out;
static NSMutableData *Buffer;
static CFTimeInterval Start = 0;
static double Seconds = 40;
static CADisplayLink *Link;
static NSMutableDictionary<NSString *, NSString *> *LastLayer;
static NSMutableSet<NSString *> *LastIds;
static NSMutableDictionary<NSString *, NSArray *> *FilterKeys;
static NSUInteger AnimationCount = 0;
static NSUInteger SpringCount = 0;
static BOOL Running = NO;

static id Safe(id o, NSString *key) {
    @try { return [o valueForKey:key]; }
    @catch (NSException *e) { return nil; }
}

static NSNumber *Num(double x) { return @(isfinite(x) ? round(x * 10000.0) / 10000.0 : 0); }

static id Encode(id o, int depth) {
    if (!o) return [NSNull null];
    if (depth > 4) return [o description];
    if ([o isKindOfClass:NSNumber.class]) {
        double x = [o doubleValue];
        return isfinite(x) ? o : @"nonfinite";
    }
    if ([o isKindOfClass:NSString.class]) return o;
    if ([o isKindOfClass:NSValue.class]) {
        const char *t = [o objCType];
        if (strncmp(t, "{CGRect", 7) == 0) { CGRect r = [o CGRectValue]; return @[Num(r.origin.x), Num(r.origin.y), Num(r.size.width), Num(r.size.height)]; }
        if (strncmp(t, "{CGPoint", 8) == 0) { CGPoint p = [o CGPointValue]; return @[Num(p.x), Num(p.y)]; }
        if (strncmp(t, "{CGSize", 7) == 0) { CGSize s = [o CGSizeValue]; return @[Num(s.width), Num(s.height)]; }
        if (strncmp(t, "{CATransform3D", 14) == 0) {
            CATransform3D m = [o CATransform3DValue];
            return @{@"m": @[Num(m.m11), Num(m.m12), Num(m.m21), Num(m.m22), Num(m.m41), Num(m.m42), Num(m.m33), Num(m.m43)]};
        }
        return @{@"objCType": @(t), @"value": [o description]};
    }
    if ([o isKindOfClass:UIColor.class]) {
        CGFloat r = 0, g = 0, b = 0, a = 0;
        if ([o getRed:&r green:&g blue:&b alpha:&a]) return @{@"rgba": @[Num(r), Num(g), Num(b), Num(a)]};
    }
    if (CFGetTypeID((__bridge CFTypeRef)o) == CGColorGetTypeID()) {
        CGColorRef c = (__bridge CGColorRef)o;
        size_t n = CGColorGetNumberOfComponents(c);
        const CGFloat *v = CGColorGetComponents(c);
        NSMutableArray *a = [NSMutableArray new];
        for (size_t i = 0; i < n; i++) [a addObject:Num(v[i])];
        return @{@"cg": a};
    }
    if ([o isKindOfClass:NSDictionary.class]) {
        NSMutableDictionary *d = [NSMutableDictionary new];
        for (id k in o) d[[k description]] = Encode(o[k], depth + 1);
        return d;
    }
    if ([o isKindOfClass:NSArray.class]) {
        NSMutableArray *a = [NSMutableArray new];
        NSUInteger i = 0;
        for (id v in o) { if (i++ > 40) break; [a addObject:Encode(v, depth + 1)]; }
        return a;
    }
    return [NSString stringWithFormat:@"<%@>", NSStringFromClass([o class])];
}

static NSDictionary *ObjectProperties(id o) {
    NSMutableDictionary *out = [NSMutableDictionary new];
    for (Class c = [o class]; c && c != UIView.class && c != CALayer.class && c != NSObject.class; c = class_getSuperclass(c)) {
        unsigned n = 0;
        objc_property_t *ps = class_copyPropertyList(c, &n);
        for (unsigned i = 0; i < n; i++) {
            NSString *k = @(property_getName(ps[i]));
            if ([@[@"description", @"debugDescription", @"superclass", @"hash", @"nextResponder", @"delegate", @"superlayer", @"sublayers", @"layer", @"view"] containsObject:k]) continue;
            id v = Safe(o, k);
            if (v) out[k] = Encode(v, 1);
        }
        free(ps);
    }
    return out;
}

static id Sanitize(id o) {
    if (!o || o == [NSNull null]) return [NSNull null];
    if ([o isKindOfClass:NSNumber.class]) {
        double x = [o doubleValue];
        return isfinite(x) ? o : @"nonfinite";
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

static void Flush(void) {
    if (!Out) return;
    @synchronized (Buffer) {
        if (Buffer.length == 0) return;
        [Out writeData:Buffer];
        [Buffer setLength:0];
    }
}

static void Emit(NSDictionary *d) {
    if (!Running) return;
    NSData *json = [NSJSONSerialization dataWithJSONObject:Sanitize(d) options:0 error:nil];
    if (!json) return;
    @synchronized (Buffer) {
        [Buffer appendData:json];
        [Buffer appendBytes:"\n" length:1];
    }
}

static double Now(void) { return CACurrentMediaTime() - Start; }

static NSArray *Stack(NSUInteger skip, NSUInteger count) {
    NSArray<NSNumber *> *addresses = [NSThread callStackReturnAddresses];
    NSMutableArray *out = [NSMutableArray new];
    for (NSUInteger i = skip; i < addresses.count && out.count < count; i++) {
        void *address = (void *)addresses[i].unsignedLongValue;
        Dl_info info;
        if (dladdr(address, &info) && info.dli_sname) {
            const char *image = info.dli_fname ? strrchr(info.dli_fname, '/') : NULL;
            [out addObject:[NSString stringWithFormat:@"%s %s + %ld", image ? image + 1 : "?", info.dli_sname, (long)((char *)address - (char *)info.dli_saddr)]];
        } else {
            [out addObject:[NSString stringWithFormat:@"%p", address]];
        }
    }
    return out;
}

static BOOL FromScrollPockets(void) {
    NSArray<NSNumber *> *addresses = [NSThread callStackReturnAddresses];
    for (NSUInteger i = 2; i < MIN(8UL, addresses.count); i++) {
        Dl_info info;
        if (dladdr((void *)addresses[i].unsignedLongValue, &info) && info.dli_sname && strstr(info.dli_sname, "_updatePockets")) return YES;
    }
    return NO;
}

static NSString *ViewChain(CALayer *l) {
    NSMutableArray *names = [NSMutableArray new];
    for (CALayer *c = l; c && names.count < 6; c = c.superlayer) {
        id d = c.delegate;
        if ([d isKindOfClass:UIView.class]) [names addObject:NSStringFromClass([d class])];
    }
    return [names componentsJoinedByString:@"<"];
}

static NSDictionary *TimingDict(CAMediaTimingFunction *f) {
    if (!f) return nil;
    float a[2], b[2];
    [f getControlPointAtIndex:1 values:a];
    [f getControlPointAtIndex:2 values:b];
    return @{@"c1": @[@(a[0]), @(a[1])], @"c2": @[@(b[0]), @(b[1])]};
}

static NSDictionary *AnimationDict(CAAnimation *a, int depth) {
    NSMutableDictionary *d = [@{
        @"class": NSStringFromClass(a.class),
        @"duration": @(a.duration),
        @"beginTime": @(a.beginTime),
        @"speed": @(a.speed),
        @"timeOffset": @(a.timeOffset),
        @"fillMode": a.fillMode ?: @"",
    } mutableCopy];
    if (a.timingFunction) d[@"timing"] = TimingDict(a.timingFunction);
    if ([a isKindOfClass:CAPropertyAnimation.class]) {
        CAPropertyAnimation *p = (CAPropertyAnimation *)a;
        d[@"keyPath"] = p.keyPath ?: @"";
        d[@"additive"] = @(p.additive);
    }
    if ([a isKindOfClass:CABasicAnimation.class]) {
        CABasicAnimation *b = (CABasicAnimation *)a;
        d[@"from"] = Encode(b.fromValue, 0);
        d[@"to"] = Encode(b.toValue, 0);
        d[@"by"] = Encode(b.byValue, 0);
    }
    if ([a isKindOfClass:CASpringAnimation.class]) {
        CASpringAnimation *s = (CASpringAnimation *)a;
        d[@"mass"] = @(s.mass);
        d[@"stiffness"] = @(s.stiffness);
        d[@"damping"] = @(s.damping);
        d[@"initialVelocity"] = @(s.initialVelocity);
        d[@"settlingDuration"] = @(s.settlingDuration);
        double omega = sqrt(s.stiffness / s.mass);
        d[@"response"] = @(2 * M_PI / omega);
        d[@"dampingRatio"] = @(s.damping / (2 * sqrt(s.stiffness * s.mass)));
    }
    if ([a isKindOfClass:CAKeyframeAnimation.class]) {
        CAKeyframeAnimation *k = (CAKeyframeAnimation *)a;
        d[@"valueCount"] = @(k.values.count);
        if (k.values.count) {
            d[@"firstValue"] = Encode(k.values.firstObject, 0);
            d[@"lastValue"] = Encode(k.values.lastObject, 0);
            if (k.values.count <= 64) d[@"values"] = Encode(k.values, 0);
        }
        if (k.keyTimes.count) d[@"keyTimes"] = Encode(k.keyTimes, 0);
        d[@"calculationMode"] = k.calculationMode ?: @"";
    }
    if ([a isKindOfClass:CAAnimationGroup.class] && depth < 3) {
        NSMutableArray *children = [NSMutableArray new];
        for (CAAnimation *c in [(CAAnimationGroup *)a animations]) [children addObject:AnimationDict(c, depth + 1)];
        d[@"animations"] = children;
    }
    if (![a isKindOfClass:CABasicAnimation.class] && ![a isKindOfClass:CAKeyframeAnimation.class] && ![a isKindOfClass:CAAnimationGroup.class] && ![a isKindOfClass:CATransition.class]) {
        d[@"properties"] = ObjectProperties(a);
    }
    return d;
}

static void RecordSpring(id obj, NSString *method, NSDictionary *args) {
    if (!Running || SpringCount++ > 20000 || FromScrollPockets()) return;
    Emit(@{@"kind": @"spring", @"t": @(Now()), @"method": method, @"object": NSStringFromClass([obj class] ?: NSObject.class), @"ptr": [NSString stringWithFormat:@"%p", obj], @"args": args, @"stack": Stack(2, 24)});
}

static void InstallHooks(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        {
            SEL sel = @selector(addAnimation:forKey:);
            Method m = class_getInstanceMethod(CALayer.class, sel);
            IMP orig = method_getImplementation(m);
            method_setImplementation(m, imp_implementationWithBlock(^(CALayer *self, CAAnimation *anim, NSString *key) {
                ((void(*)(id, SEL, id, id))orig)(self, sel, anim, key);
                if (!Running || AnimationCount++ > 40000 || !anim) return;
                CALayer *pres = self.presentationLayer ?: self;
                UIWindow *win = nil;
                for (CALayer *c = self; c; c = c.superlayer) if ([c.delegate isKindOfClass:UIWindow.class]) { win = (UIWindow *)c.delegate; break; }
                CGRect r = win ? [pres convertRect:pres.bounds toLayer:win.layer.presentationLayer ?: win.layer] : CGRectZero;
                Emit(@{
                    @"kind": @"anim",
                    @"t": @(Now()),
                    @"layer": [NSString stringWithFormat:@"%p", self],
                    @"layerClass": NSStringFromClass(self.class),
                    @"delegate": self.delegate ? NSStringFromClass([self.delegate class]) : @"",
                    @"chain": ViewChain(self),
                    @"win": @[Num(r.origin.x), Num(r.origin.y), Num(r.size.width), Num(r.size.height)],
                    @"key": key ?: @"",
                    @"anim": AnimationDict(anim, 0),
                    @"stack": Stack(2, 28),
                });
            }));
        }
        Class behavior = NSClassFromString(@"UIViewSpringAnimationBehavior");
        if (behavior) {
            SEL initSel = NSSelectorFromString(@"initWithDampingRatio:response:");
            Method bm = class_getInstanceMethod(behavior, initSel);
            if (bm) {
                IMP bo = method_getImplementation(bm);
                method_setImplementation(bm, imp_implementationWithBlock(^id(id self, double damping, double response) {
                    id obj = ((id(*)(id, SEL, double, double))bo)(self, initSel, damping, response);
                    RecordSpring(obj, @"UIViewSpringAnimationBehavior.init", @{@"dampingRatio": @(damping), @"response": @(response)});
                    return obj;
                }));
            }
            SEL setSel = NSSelectorFromString(@"setDampingRatio:response:");
            Method setM = class_getInstanceMethod(behavior, setSel);
            if (setM) {
                IMP setO = method_getImplementation(setM);
                method_setImplementation(setM, imp_implementationWithBlock(^(id self, double ratio, double response) {
                    ((void(*)(id, SEL, double, double))setO)(self, setSel, ratio, response);
                    RecordSpring(self, @"UIViewSpringAnimationBehavior.set", @{@"dampingRatio": @(ratio), @"response": @(response)});
                }));
            }
            SEL trackSel = NSSelectorFromString(@"setTrackingDampingRatio:response:dampingRatioSmoothing:responseSmoothing:");
            Method trackM = class_getInstanceMethod(behavior, trackSel);
            if (trackM) {
                IMP trackO = method_getImplementation(trackM);
                method_setImplementation(trackM, imp_implementationWithBlock(^(id self, double ratio, double response, double rs, double rps) {
                    ((void(*)(id, SEL, double, double, double, double))trackO)(self, trackSel, ratio, response, rs, rps);
                    RecordSpring(self, @"UIViewSpringAnimationBehavior.tracking", @{@"dampingRatio": @(ratio), @"response": @(response), @"dampingRatioSmoothing": @(rs), @"responseSmoothing": @(rps)});
                }));
            }
        }
        {
            Class c = UISpringTimingParameters.class;
            SEL sel = @selector(initWithMass:stiffness:damping:initialVelocity:);
            Method m = class_getInstanceMethod(c, sel);
            IMP orig = method_getImplementation(m);
            method_setImplementation(m, imp_implementationWithBlock(^id(id self, CGFloat mass, CGFloat stiffness, CGFloat damping, CGVector velocity) {
                id obj = ((id(*)(id, SEL, CGFloat, CGFloat, CGFloat, CGVector))orig)(self, sel, mass, stiffness, damping, velocity);
                RecordSpring(obj, @"UISpringTimingParameters.initWithMass", @{@"mass": @(mass), @"stiffness": @(stiffness), @"damping": @(damping), @"initialVelocity": NSStringFromCGVector(velocity)});
                return obj;
            }));
            SEL ratioSel = @selector(initWithDampingRatio:initialVelocity:);
            Method rm = class_getInstanceMethod(c, ratioSel);
            IMP ratioOrig = method_getImplementation(rm);
            method_setImplementation(rm, imp_implementationWithBlock(^id(id self, CGFloat damping, CGVector velocity) {
                id obj = ((id(*)(id, SEL, CGFloat, CGVector))ratioOrig)(self, ratioSel, damping, velocity);
                RecordSpring(obj, @"UISpringTimingParameters.initWithDampingRatio", @{@"dampingRatio": @(damping), @"initialVelocity": NSStringFromCGVector(velocity)});
                return obj;
            }));
            SEL bounceSel = NSSelectorFromString(@"initWithDuration:bounce:initialVelocity:");
            Method bm = class_getInstanceMethod(c, bounceSel);
            if (bm) {
                IMP bounceOrig = method_getImplementation(bm);
                method_setImplementation(bm, imp_implementationWithBlock(^id(id self, NSTimeInterval duration, CGFloat bounce, CGVector velocity) {
                    id obj = ((id(*)(id, SEL, NSTimeInterval, CGFloat, CGVector))bounceOrig)(self, bounceSel, duration, bounce, velocity);
                    RecordSpring(obj, @"UISpringTimingParameters.initWithDuration:bounce", @{@"duration": @(duration), @"bounce": @(bounce), @"initialVelocity": NSStringFromCGVector(velocity)});
                    return obj;
                }));
            }
        }
        {
            Class c = UIViewPropertyAnimator.class;
            SEL sel = @selector(initWithDuration:timingParameters:);
            Method m = class_getInstanceMethod(c, sel);
            IMP orig = method_getImplementation(m);
            method_setImplementation(m, imp_implementationWithBlock(^id(id self, NSTimeInterval duration, id timing) {
                id obj = ((id(*)(id, SEL, NSTimeInterval, id))orig)(self, sel, duration, timing);
                NSMutableDictionary *args = [@{@"duration": @(duration), @"timingClass": NSStringFromClass([timing class])} mutableCopy];
                if ([timing isKindOfClass:UISpringTimingParameters.class]) args[@"timing"] = ObjectProperties(timing);
                if ([timing isKindOfClass:UICubicTimingParameters.class]) {
                    UICubicTimingParameters *cubic = timing;
                    args[@"curve"] = @(cubic.animationCurve);
                    args[@"c1"] = Encode([NSValue valueWithCGPoint:cubic.controlPoint1], 0);
                    args[@"c2"] = Encode([NSValue valueWithCGPoint:cubic.controlPoint2], 0);
                }
                RecordSpring(obj, @"UIViewPropertyAnimator.initWithDuration:timingParameters", args);
                return obj;
            }));
        }
        {
            Class meta = object_getClass(UIView.class);
            SEL sel = @selector(animateWithDuration:delay:usingSpringWithDamping:initialSpringVelocity:options:animations:completion:);
            Method m = class_getInstanceMethod(meta, sel);
            IMP orig = method_getImplementation(m);
            method_setImplementation(m, imp_implementationWithBlock(^(id self, NSTimeInterval duration, NSTimeInterval delay, CGFloat damping, CGFloat velocity, UIViewAnimationOptions options, id animations, id completion) {
                RecordSpring(self, @"UIView.animateWithDuration:usingSpringWithDamping", @{@"duration": @(duration), @"delay": @(delay), @"damping": @(damping), @"velocity": @(velocity), @"options": @(options)});
                ((void(*)(id, SEL, NSTimeInterval, NSTimeInterval, CGFloat, CGFloat, UIViewAnimationOptions, id, id))orig)(self, sel, duration, delay, damping, velocity, options, animations, completion);
            }));
            SEL basicSel = @selector(animateWithDuration:delay:options:animations:completion:);
            Method bm = class_getInstanceMethod(meta, basicSel);
            IMP basicOrig = method_getImplementation(bm);
            method_setImplementation(bm, imp_implementationWithBlock(^(id self, NSTimeInterval duration, NSTimeInterval delay, UIViewAnimationOptions options, id animations, id completion) {
                RecordSpring(self, @"UIView.animateWithDuration:delay:options", @{@"duration": @(duration), @"delay": @(delay), @"options": @(options)});
                ((void(*)(id, SEL, NSTimeInterval, NSTimeInterval, UIViewAnimationOptions, id, id))basicOrig)(self, basicSel, duration, delay, options, animations, completion);
            }));
            SEL bounceSel = @selector(animateWithSpringDuration:bounce:initialSpringVelocity:delay:options:animations:completion:);
            Method sm = class_getInstanceMethod(meta, bounceSel);
            if (sm) {
                IMP bounceOrig = method_getImplementation(sm);
                method_setImplementation(sm, imp_implementationWithBlock(^(id self, NSTimeInterval duration, CGFloat bounce, CGFloat velocity, NSTimeInterval delay, UIViewAnimationOptions options, id animations, id completion) {
                    RecordSpring(self, @"UIView.animateWithSpringDuration:bounce", @{@"duration": @(duration), @"bounce": @(bounce), @"velocity": @(velocity), @"delay": @(delay), @"options": @(options)});
                    ((void(*)(id, SEL, NSTimeInterval, CGFloat, CGFloat, NSTimeInterval, UIViewAnimationOptions, id, id))bounceOrig)(self, bounceSel, duration, bounce, velocity, delay, options, animations, completion);
                }));
            }
        }
    });
}

static id DeepSpecs(id o, int depth) {
    if (!o) return [NSNull null];
    NSString *cls = NSStringFromClass([o class]);
    BOOL inspect = [cls containsString:@"Settings"] || [cls containsString:@"Spring"] || [cls containsString:@"Behavior"] || [cls containsString:@"Parameters"];
    if (depth > 5 || !inspect) return Encode(o, 0);
    NSMutableDictionary *props = [NSMutableDictionary new];
    for (Class c = [o class]; c && c != NSObject.class && c != NSClassFromString(@"PTSettings"); c = class_getSuperclass(c)) {
        unsigned n = 0;
        objc_property_t *ps = class_copyPropertyList(c, &n);
        for (unsigned i = 0; i < n; i++) {
            NSString *key = @(property_getName(ps[i]));
            if ([@[@"description", @"debugDescription", @"superclass", @"hash", @"delegate"] containsObject:key]) continue;
            id v = Safe(o, key);
            if (v) props[key] = DeepSpecs(v, depth + 1);
        }
        free(ps);
    }
    return @{@"class": cls, @"properties": props};
}

static NSDictionary *Catalog(void) {
    NSMutableDictionary *out = [NSMutableDictionary new];
    NSMutableDictionary *settings = [NSMutableDictionary new];
    NSMutableArray *kitNames = [NSMutableArray new];
    unsigned count = 0;
    Class *classes = objc_copyClassList(&count);
    for (unsigned i = 0; i < count; i++) {
        NSString *n = NSStringFromClass(classes[i]);
        BOOL animation = [n containsString:@"SpringAnimation"] || [n containsString:@"AnimationBehavior"] || [n containsString:@"AnimatableProperty"] || [n isEqualToString:@"UIView"];
        BOOL tab = [n hasPrefix:@"_UITab"] || [n hasPrefix:@"UITab"] || [n containsString:@"TabHostedSearch"] || [n containsString:@"LiquidLens"] || [n containsString:@"Morph"];
        const char *image = class_getImageName(classes[i]);
        BOOL animationKit = image && strstr(image, "AnimationKit");
        if (animationKit && ![n containsString:@"Morph"] && ![n containsString:@"Spring"]) { [kitNames addObject:n]; continue; }
        if (([n containsString:@"Settings"] || [n containsString:@"Spring"]) && [classes[i] respondsToSelector:NSSelectorFromString(@"rootSettings")] && ([n containsString:@"Spring"] || [n containsString:@"Tab"] || [n containsString:@"Morph"] || animationKit)) {
            @try { settings[n] = DeepSpecs(((id(*)(id, SEL))objc_msgSend)(classes[i], NSSelectorFromString(@"rootSettings")), 0); } @catch (NSException *e) {}
        }
        if (!animation && !tab && !animationKit) continue;
        NSMutableArray *methods = [NSMutableArray new];
        for (int meta = 0; meta < 2; meta++) {
            Class c = meta ? object_getClass(classes[i]) : classes[i];
            unsigned mc = 0;
            Method *ms = class_copyMethodList(c, &mc);
            for (unsigned j = 0; j < mc; j++) {
                NSString *name = NSStringFromSelector(method_getName(ms[j]));
                NSString *lower = name.lowercaseString;
                BOOL keep = (animationKit || [n containsString:@"Morph"]) ? YES : animation ? ([lower containsString:@"spring"] || [lower containsString:@"animat"] || [lower hasPrefix:@"init"] || [lower containsString:@"damping"] || [lower containsString:@"response"])
                                      : ([lower containsString:@"animat"] || [lower containsString:@"minimiz"] || [lower containsString:@"spring"] || [lower containsString:@"collaps"] || [lower containsString:@"expand"] || [lower containsString:@"search"] || [lower containsString:@"press"] || [lower containsString:@"highlight"]);
                if (keep) [methods addObject:[NSString stringWithFormat:@"%@%@ %s", meta ? @"+" : @"-", name, method_getTypeEncoding(ms[j])]];
            }
            free(ms);
        }
        NSMutableArray *properties = [NSMutableArray new];
        unsigned pc = 0;
        objc_property_t *ps = class_copyPropertyList(classes[i], &pc);
        for (unsigned j = 0; j < pc; j++) [properties addObject:[NSString stringWithFormat:@"%s %s", property_getName(ps[j]), property_getAttributes(ps[j])]];
        free(ps);
        if (methods.count || properties.count) out[n] = @{@"super": NSStringFromClass(class_getSuperclass(classes[i])) ?: @"", @"methods": methods, @"properties": properties};
    }
    free(classes);
    out[@"_settings"] = settings;
    out[@"_animationKitClasses"] = kitNames;
    return out;
}

static NSArray *FilterInputs(NSArray *filters) {
    if (!filters.count) return nil;
    NSMutableArray *out = [NSMutableArray new];
    for (id f in filters) {
        if (![f isKindOfClass:NSObject.class]) continue;
        NSString *name = [Safe(f, @"name") description] ?: NSStringFromClass([f class]);
        NSString *type = [Safe(f, @"type") description] ?: @"";
        NSString *cacheKey = [NSString stringWithFormat:@"%@|%@", type, name];
        NSArray *keys = FilterKeys[cacheKey];
        if (!keys) {
            NSMutableSet *set = [NSMutableSet new];
            @try {
                NSData *d = [NSKeyedArchiver archivedDataWithRootObject:f requiringSecureCoding:NO error:nil];
                id plist = d ? [NSPropertyListSerialization propertyListWithData:d options:0 format:nil error:nil] : nil;
                NSMutableArray *stack = [NSMutableArray arrayWithObject:plist ?: @[]];
                while (stack.count) {
                    id o = stack.lastObject;
                    [stack removeLastObject];
                    if ([o isKindOfClass:NSString.class] && [o hasPrefix:@"input"]) [set addObject:o];
                    else if ([o isKindOfClass:NSArray.class]) [stack addObjectsFromArray:o];
                    else if ([o isKindOfClass:NSDictionary.class]) { [stack addObjectsFromArray:[o allKeys]]; [stack addObjectsFromArray:[o allValues]]; }
                }
            } @catch (NSException *e) {}
            [set addObjectsFromArray:@[@"inputRadius", @"inputAmount", @"inputScale", @"inputNormalizeEdges"]];
            keys = [[set allObjects] sortedArrayUsingSelector:@selector(compare:)];
            FilterKeys[cacheKey] = keys;
        }
        NSMutableDictionary *inputs = [NSMutableDictionary new];
        for (NSString *k in keys) {
            id v = Safe(f, k);
            if (v) inputs[k] = Encode(v, 1);
        }
        [out addObject:@{@"name": name, @"type": type, @"inputs": inputs}];
    }
    return out;
}

static BOOL IsContentScroll(id d, CGRect r) {
    if (![d isKindOfClass:UIScrollView.class] || [d isKindOfClass:UITextView.class]) return NO;
    return r.size.height > 300;
}

static void SampleLayer(CALayer *l, CALayer *winPres, CGSize screen, NSMutableArray *changed, NSMutableSet *ids, NSMutableArray *scrolls, NSMutableArray *flex) {
    CALayer *p = l.presentationLayer ?: l;
    CGRect r = [p convertRect:p.bounds toLayer:winPres];
    id del = l.delegate;
    if (IsContentScroll(del, r)) {
        UIScrollView *s = del;
        [scrolls addObject:@{@"id": [NSString stringWithFormat:@"%p", l], @"win": @[Num(r.origin.x), Num(r.origin.y), Num(r.size.width), Num(r.size.height)], @"offset": Num(s.contentOffset.y), @"inset": @[Num(s.adjustedContentInset.top), Num(s.adjustedContentInset.bottom)], @"dragging": @(s.isDragging), @"tracking": @(s.isTracking), @"decelerating": @(s.isDecelerating)}];
        return;
    }
    BOOL bottom = CGRectGetMaxY(r) > screen.height * 0.3 && r.size.height < 420 && r.size.width > 0;
    BOOL rail = r.origin.x > screen.width - 110 && r.size.width < 110 && r.size.height > 0;
    if (bottom || rail) {
        NSString *pid = [NSString stringWithFormat:@"%p", l];
        CATransform3D m = p.transform;
        NSString *cls = NSStringFromClass(l.class);
        NSMutableDictionary *d = [@{
            @"id": pid,
            @"parent": [NSString stringWithFormat:@"%p", l.superlayer],
            @"cls": cls,
            @"del": del ? NSStringFromClass([del class]) : @"",
            @"win": @[Num(r.origin.x), Num(r.origin.y), Num(r.size.width), Num(r.size.height)],
            @"b": @[Num(p.bounds.size.width), Num(p.bounds.size.height)],
            @"p": @[Num(p.position.x), Num(p.position.y)],
            @"m": @[Num(m.m11), Num(m.m12), Num(m.m21), Num(m.m22), Num(m.m41), Num(m.m42)],
            @"o": Num(p.opacity),
            @"cr": Num(p.cornerRadius),
            @"h": @(p.hidden),
        } mutableCopy];
        if (l.name.length) d[@"name"] = l.name;
        NSArray *fs = FilterInputs(p.filters);
        if (fs) d[@"filters"] = fs;
        if (l.compositingFilter && ![l.compositingFilter isKindOfClass:NSString.class]) d[@"cfilter"] = FilterInputs(@[l.compositingFilter]);
        if ([cls containsString:@"SDF"] || [cls containsString:@"Glass"] || [cls containsString:@"Backdrop"] || [cls containsString:@"Portal"]) d[@"x"] = ObjectProperties(p);
        if (l.mask) d[@"mask"] = [NSString stringWithFormat:@"%p", l.mask];
        if ([del isKindOfClass:UIView.class]) {
            UIView *v = del;
            if (v.accessibilityIdentifier.length) d[@"aid"] = v.accessibilityIdentifier;
            if ([v isKindOfClass:UILabel.class]) d[@"text"] = [(UILabel *)v text] ?: @"";
            if ([v isKindOfClass:UIImageView.class]) d[@"img"] = [[[(UIImageView *)v image] description] substringToIndex:MIN(90UL, [[[(UIImageView *)v image] description] length])] ?: @"";
            for (id inter in v.interactions) {
                NSString *icls = NSStringFromClass([inter class]);
                if (![icls containsString:@"Flex"]) continue;
                NSMutableDictionary *fd = [@{@"id": pid, @"view": NSStringFromClass(v.class), @"interaction": icls} mutableCopy];
                for (NSString *k in @[@"scaleX", @"scaleY", @"driftX", @"driftY", @"translationX", @"translationY", @"lift", @"liftAmount"]) {
                    id a = Safe(inter, k);
                    if (a) fd[k] = @[Encode(Safe(a, @"value"), 1), Encode(Safe(a, @"presentationValue"), 1), Encode(Safe(a, @"velocity"), 1)];
                }
                [flex addObject:fd];
            }
        }
        [ids addObject:pid];
        NSData *sig = [NSJSONSerialization dataWithJSONObject:Sanitize(d) options:0 error:nil];
        NSString *s = sig ? [[NSString alloc] initWithData:sig encoding:NSUTF8StringEncoding] : @"";
        if (![LastLayer[pid] isEqualToString:s]) {
            LastLayer[pid] = s;
            [changed addObject:d];
        }
    }
    if (p.hidden) return;
    for (CALayer *s in l.sublayers) SampleLayer(s, winPres, screen, changed, ids, scrolls, flex);
    if (l.mask) SampleLayer(l.mask, winPres, screen, changed, ids, scrolls, flex);
}

@interface TabMotionTick : NSObject
@end
@implementation TabMotionTick
- (void)tick:(CADisplayLink *)link {
    double t = Now();
    if (t > Seconds) {
        [link invalidate];
        Link = nil;
        Emit(@{@"kind": @"end", @"t": @(t)});
        Flush();
        Running = NO;
        return;
    }
    NSMutableArray *changed = [NSMutableArray new];
    NSMutableSet *ids = [NSMutableSet new];
    NSMutableArray *scrolls = [NSMutableArray new];
    NSMutableArray *flex = [NSMutableArray new];
    CGSize screen = UIScreen.mainScreen.bounds.size;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:UIWindowScene.class]) continue;
        screen = [(UIWindowScene *)s coordinateSpace].bounds.size;
        for (UIWindow *w in [(UIWindowScene *)s windows]) {
            if (w.hidden) continue;
            SampleLayer(w.layer, w.layer.presentationLayer ?: w.layer, screen, changed, ids, scrolls, flex);
        }
    }
    NSMutableSet *gone = [LastIds mutableCopy] ?: [NSMutableSet new];
    [gone minusSet:ids];
    for (NSString *g in gone) [LastLayer removeObjectForKey:g];
    LastIds = ids;
    NSMutableDictionary *frame = [@{@"kind": @"frame", @"t": @(t), @"ts": @(link.timestamp - Start), @"tt": @(link.targetTimestamp - Start), @"layers": changed, @"scrolls": scrolls} mutableCopy];
    if (gone.count) frame[@"gone"] = [gone allObjects];
    if (flex.count) frame[@"flex"] = flex;
    Emit(frame);
    static double lastFlush = 0;
    if (t - lastFlush > 0.25) { Flush(); lastFlush = t; }
}
@end

@interface UIWindow (TabMotionTouches)
- (void)tm_sendEvent:(UIEvent *)event;
@end
@implementation UIWindow (TabMotionTouches)
- (void)tm_sendEvent:(UIEvent *)event {
    [self tm_sendEvent:event];
    if (!Running || event.type != UIEventTypeTouches) return;
    for (UITouch *touch in event.allTouches) {
        CGPoint p = [touch locationInView:nil];
        Emit(@{@"kind": @"touch", @"t": @(Now()), @"tsTouch": @(touch.timestamp - Start), @"phase": @(touch.phase), @"x": Num(p.x), @"y": Num(p.y)});
    }
}
@end

static void ObserveKeyboard(void) {
    for (NSString *name in @[UIKeyboardWillShowNotification, UIKeyboardDidShowNotification, UIKeyboardWillHideNotification, UIKeyboardDidHideNotification, UIKeyboardWillChangeFrameNotification, UIKeyboardDidChangeFrameNotification]) {
        [[NSNotificationCenter defaultCenter] addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
            Emit(@{@"kind": @"keyboard", @"t": @(Now()), @"name": note.name, @"userInfo": Encode(note.userInfo, 0)});
        }];
    }
}

void StartTabMotionLog(double seconds) {
    if (Running) return;
    Start = CACurrentMediaTime();
    Seconds = seconds;
    Buffer = [NSMutableData new];
    LastLayer = [NSMutableDictionary new];
    LastIds = [NSMutableSet new];
    FilterKeys = [NSMutableDictionary new];
    NSURL *dir = [[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *url = [dir URLByAppendingPathComponent:@"motion.jsonl"];
    [[NSFileManager defaultManager] removeItemAtURL:url error:nil];
    [[NSFileManager defaultManager] createFileAtPath:url.path contents:nil attributes:nil];
    Out = [NSFileHandle fileHandleForWritingAtPath:url.path];
    Running = YES;
    Emit(@{
        @"kind": @"header",
        @"t": @(0),
        @"start": @(Start),
        @"os": NSProcessInfo.processInfo.operatingSystemVersionString,
        @"args": NSProcessInfo.processInfo.arguments,
        @"scale": @(UIScreen.mainScreen.scale),
        @"screen": NSStringFromCGRect(UIScreen.mainScreen.bounds),
        @"reduceMotion": @(UIAccessibilityIsReduceMotionEnabled()),
        @"catalog": Catalog(),
    });
    Flush();
    InstallHooks();
    ObserveKeyboard();
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        method_exchangeImplementations(class_getInstanceMethod(UIWindow.class, @selector(sendEvent:)), class_getInstanceMethod(UIWindow.class, @selector(tm_sendEvent:)));
    });
    static TabMotionTick *target;
    target = [TabMotionTick new];
    Link = [CADisplayLink displayLinkWithTarget:target selector:@selector(tick:)];
    Link.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
    [Link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

void MarkTabMotion(NSString *name) {
    Emit(@{@"kind": @"mark", @"t": @(Now()), @"abs": @(CACurrentMediaTime()), @"name": name});
}
