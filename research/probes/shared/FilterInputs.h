#import <Foundation/Foundation.h>
// Research only. Never ship: reads private Core Animation objects.
NS_ASSUME_NONNULL_BEGIN

/// The value for `key`, or nil where key-value coding throws.
id _Nullable Safe(id _Nullable object, NSString *key);

/// Every `input...` key of a CAFilter, from its class properties and its
/// keyed archive, in alphabetical order.
NSArray<NSString *> *FilterInputKeys(id filter);

NS_ASSUME_NONNULL_END
