#import "FilterInputs.h"
#import <objc/runtime.h>

id Safe(id object, NSString *key) {
    @try { return [object valueForKey:key]; }
    @catch (NSException *e) { return nil; }
}

static void CollectInputs(id o, NSMutableSet *keys) {
    if ([o isKindOfClass:NSString.class]) {
        if ([o hasPrefix:@"input"]) [keys addObject:o];
    } else if ([o isKindOfClass:NSArray.class]) {
        for (id v in o) CollectInputs(v, keys);
    } else if ([o isKindOfClass:NSDictionary.class]) {
        for (id k in o) { CollectInputs(k, keys); CollectInputs(o[k], keys); }
    }
}

NSArray<NSString *> *FilterInputKeys(id filter) {
    NSMutableSet *keys = [NSMutableSet new];
    for (Class c = [filter class]; c; c = class_getSuperclass(c)) {
        unsigned n = 0;
        objc_property_t *properties = class_copyPropertyList(c, &n);
        for (unsigned i = 0; i < n; i++) CollectInputs(@(property_getName(properties[i])), keys);
        free(properties);
    }
    @try {
        NSData *archive = [NSKeyedArchiver archivedDataWithRootObject:filter requiringSecureCoding:NO error:nil];
        CollectInputs([NSPropertyListSerialization propertyListWithData:archive options:0 format:nil error:nil], keys);
    } @catch (NSException *e) {}
    return [keys.allObjects sortedArrayUsingSelector:@selector(compare:)];
}
