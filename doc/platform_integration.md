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

The iOS plugin reads up to three values that UIKit does not expose as public
API. The maintainers chose to do this so the package can match the system where
no public API exists. The names are assembled at run time, and each lookup
checks that the value exists before using it.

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

### The display corner radius (before iOS 26)

What: the hardware display corner radius on `UIScreen`, read only on iOS
versions prior to iOS 26 when the observed view fills a full-screen window. On
iOS 26 and later, the plugin uses UIKit's public `UIView.cornerConfiguration`
(`.containerConcentric()`) and `UIView.effectiveRadius(corner:)` APIs instead
and never invokes this lookup.

Why: so `PrismPageRoute`, `PrismPageTransitions`, and
`PrismSystemChrome.displayCornerRadius` can round transitioning pages to the
device's physical corners on older iOS versions without a separate device
lookup table.

If the lookup fails: the value is null and page transitions fall back to
`PrismPageTransitionStyle.fallbackCornerRadius` (or square corners when none is
configured).

### When the lookups run

All of these run in the plugin's system chrome observer. It starts the first
time Dart asks for system chrome on iOS, which happens as soon as a glass
surface, a `PrismScaffold`, or a display-corner page transition is built. From
then on the observer reads them again on every layout, trait, and safe-area
change, when the app becomes active, when Reduce Transparency changes and when
the Liquid Glass notification fires. No other private API is used.

### App Store review

Apple's App Review Guidelines allow apps to use only public APIs. Whether an
app that includes this plugin passes review is that app's responsibility. The
package makes no promise about review outcomes.

### Avoiding them

- To stop glass from depending on the device setting, set `glassTint` in your
  `PrismThemeData`. Glass then renders the same on every device, and the device
  value is ignored. The plugin still reads the value.
- The refresh indicator falls back to the safe-area estimate or the screen
  edge on its own; it needs no setting.
- To build the plugin without the lookups, turn them off as described below.

### Turning them off

When the `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS` environment variable is set to
any non-empty value while the plugin's build is set up, the plugin compiles
without both lookups and their names. Glass then behaves as on a device
without the setting: `PrismSystemChrome.deviceGlassTintAmount` stays null and
glass uses the theme's `glassTint`, or 0.5. The sensor housing comes from the
safe-area estimate. The plugin's `Package.swift` and podspec read the variable,
so where you set it depends on how your app builds plugins.

With CocoaPods, set it at the top of `ios/Podfile`, next to the line Flutter's
template already has there:

```ruby
ENV['LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS'] = '1'
```

The podspec adds the condition to the plugin's pod target when `pod install`
runs, and Flutter runs `pod install` again on the next build because the
Podfile changed. The setting lives in the Podfile, so every machine and CI job
that builds the app gets it. Delete the line to turn the lookups back on.

With Swift Package Manager, Xcode reads the variable from its own environment
when it evaluates the plugin's `Package.swift`. Flutter generates the package
that depends on the plugin, so there is no project file to put it in; it has to
be in the environment of every build:

```sh
export LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS=1
flutter clean --include-xcode-workspace
flutter build ipa
```

Limits of the Swift Package Manager route:

- Xcode keeps the manifest it evaluated with the build and does not evaluate it
  again when only the environment changes. Clean the Xcode build, as above
  (`--include-xcode-workspace` runs `xcodebuild clean`), whenever you set or
  clear the variable.
- Builds started from Xcode's own window see Xcode's environment, which does
  not include variables exported in a shell when Xcode is opened from the Dock
  or Finder. Make the builds you ship from the command line.
- A clean build without the variable, on another machine or in CI, compiles the
  lookups back in. Set it wherever release builds run.

To check a build, run it on an iOS 27 device: with the lookups compiled out,
`PrismSystemChrome.deviceGlassTintAmount` stays null.
