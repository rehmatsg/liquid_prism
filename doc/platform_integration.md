# Platform integration

Liquid Prism is a Dart package with an iOS plugin. The glass, controls and app
chrome are drawn by Flutter on every platform. The iOS plugin adds the parts
that need UIKit: native popup menus, the colour picker, HDR rim lighting and
reports about the device and its system chrome.

## What each platform gets

| Platform | Glass | Popup menus | Colour well | Device integration |
| --- | --- | --- | --- | --- |
| iOS 15 or later | Shader glass (Impeller is iOS's only renderer) | Native `UIMenu` on iOS 17.4 and later; a Material popup menu before that | Native `UIColorPickerViewController` | Liquid Glass setting, Reduce Transparency, HDR rims, Dynamic Island and notch, iPhone Duo hinge and vertical bars, size classes |
| Android with Impeller | Shader glass | Material popup menu | Runs its `onFallback` callback | None; layout follows `MediaQuery` |
| Android without Impeller | Frosted fallback | Material popup menu | Runs its `onFallback` callback | None |
| macOS, Windows, Linux | Shader glass under Impeller, Flutter's default desktop renderer; frosted fallback otherwise | Material popup menu | Runs its `onFallback` callback | None |
| Web | Frosted fallback | Material popup menu | Runs its `onFallback` callback | None |

Shader glass is the full material: refraction, dispersion, rim lighting and
liquid merging. It runs wherever `Prism.isShaderSupported` is true, which is
whenever Flutter renders with Impeller. The frosted fallback is a tinted
backdrop blur with a hairline rim and a shadow. Content, layout, gestures,
semantics and motion are the same in both. You can choose the fallback on any
renderer with `PrismThemeData(renderMode: PrismRenderMode.frosted)`; see
[rendering](rendering.md).

Every platform gets the same iOS design: the package does not switch to
Material or another platform's look.

Haptics go through Flutter's `HapticFeedback`, so they play wherever the
platform supports it. Reduce Transparency and the Liquid Glass setting are read
from the device only on iOS; elsewhere set `reduceTransparency` and `glassTint`
in `PrismThemeData` yourself if you want them.

### What is supported

iOS and Android are the supported platforms. Continuous integration runs the
Dart tests, the example's tests and the iOS plugin's Swift tests, and builds
the example for the iOS simulator and as an Android APK. Nothing is built or
tested for macOS, Windows, Linux or web. They compile and run as described
above, but they are not part of the support contract, and a bug that only
shows there may not be fixed.

## Private UIKit values on iOS

The iOS plugin reads two values that UIKit does not expose as public API. The
maintainers chose to do this so the package can match the system where no
public API exists. The names are assembled at run time, and each lookup checks
that the value exists before using it.

### The device's Liquid Glass setting

What: the tint amount people choose under Settings > Appearance > Liquid
Glass, from clear to tinted. The plugin looks up a UIKit function that
returns the amount, and the name of the notification UIKit posts when it
changes, at run time.

Why: so glass follows the user's choice, as native glass does, without the
app asking for it.

Where it goes: the value reaches Dart as
`PrismSystemChrome.deviceGlassTintAmount` (from `primitives.dart`), and every
surface whose theme has no `glassTint` uses it.

If the lookup fails: when the function is absent (for example on an iOS
version without the setting) or returns something that is not a finite number,
the value is null and glass uses the theme's `glassTint`, or 0.5 when the theme
has none. 0.5 is the system's default position. When only the notification is
absent, the plugin still reads the value again on the next layout or when the
app becomes active, so a change shows up later instead of at once.

### The sensor housing

What: the rectangle of the Dynamic Island or notch. The plugin asks the screen
for it through a method UIKit does not declare publicly. It does this only on
iPhone, in portrait, in a full-screen window.

Why: so pull to refresh on a `PrismScaffold` can drop its indicator out of the
Dynamic Island or notch, as iOS does. The frame is also published as
`PrismSystemChrome.dynamicIsland`.

If the lookup fails: when the method is missing, returns something
unexpected or gives an empty rectangle, the plugin estimates the housing from
the window's public safe-area insets. A top inset from 51 to 79 points is read
as a Dynamic Island, from 44 to 50 points as a notch. When neither applies, as
on iPad, in landscape or in a split window, there is no housing and the refresh
indicator drops from the top edge of the screen instead.

### When the lookups run

Both run in the plugin's system chrome observer. It starts the first time Dart
asks for system chrome on iOS, which happens as soon as a glass surface or a
`PrismScaffold` is built. From then on the observer reads both values again on
every layout and safe-area change, when the app becomes active, when
Reduce Transparency changes and when the Liquid Glass notification fires. No
other private API is used.

### App Store review

Apple's App Review Guidelines allow apps to use only public APIs. Whether an
app that includes this plugin passes review is that app's responsibility. The
package makes no promise about review outcomes.

### Avoiding them

- To stop glass from depending on the device setting, set `glassTint` in your
  `PrismThemeData`. Glass then renders the same on every device, and the device
  value is ignored.
- The refresh indicator falls back to the safe-area estimate or the screen
  edge on its own; it needs no setting.
- There is currently no way to stop the plugin from performing the two
  lookups. Setting `glassTint` changes what glass draws, not whether the value
  is read.
