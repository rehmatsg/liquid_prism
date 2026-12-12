# Motion and lifted lenses

Default motion and optics preserve the native-reference behavior. Override only
what you need; partially specified objects inherit the rest.

Import `package:liquid_prism/liquid_prism.dart` for widgets, styles and motion,
and `package:liquid_prism/primitives.dart` for `PrismLensStyle` and `PrismOptics`.

## Reusable lens appearance

```dart
const quietLens = PrismLensStyle(
  shadowOpacity: .06,
  ringOpacity: .03,
  shadowBlur: 6,
  shape: PrismShape.rect(cornerRadius: 16),
);

PrismTheme(
  data: const PrismThemeData(lens: quietLens),
  child: myApp,
)
```

A component style's `lens` merges over this shared default. It controls material,
complete optics, blur, shape, underlay minification and shadows. `shadow: false`
disables both the resting slider shadow and lifted shadows. Ambient/ring opacity
are separate. Blur/offset/ring-width metrics scale with lens height relative to
37.2 points unless `scaleShadows: false`; opacity does not scale with size.

The default lens uses clear glass. Switch/segment/tab underlays minify, while the
slider's underlying track does not. `minifyUnderlay` explicitly overrides that
choice. Enlarging a slider knob is separate: `PrismSliderStyle.heldScale` controls
its bounds. Keep those two settings independent.

An explicit `optics` is a complete `PrismOptics` packet. Use its `copyWith`
against a chosen preset instead of assuming unspecified fields inherit the native
lens recipe. It replaces the computed optical settings; shadow/layout settings
remain independent. Setting blur to zero is an explicit override.

### Rim and face

`rimWidth`, `rimRefraction`, `rimLight` and `faceBlack` tune the lens rim and
face without replacing the whole packet; `heldContactShadow` keeps the resting
contact shadow under a lifted lens. Lengths are for a 37.2-point-high lens and
scale with its actual height. Explicit `optics` ignores the rim fields.

Every lifted lens defaults its rim to its own native refraction (amount /
width, points, at the lens height it was read at): slider 11.1 / 6.66 at 37.2,
switch 11.5 / 6.9 at 38⅓ and tab pill 10.5 / 7 at 70, their captured
glassBackground inputs, and segmented selection 8.8 / 7.04 at 44, the inputs
its measured displacement fits. The broad underlay minification of switch,
segment and tab lenses (displacement 9 over a 36-point field, native for all
three) is a separate pass, read at the depth the rim has already refracted the
sample to; changing the rim does not change its amount, and explicit `optics`
still drive both. See
[held lens displacement](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_controls_spec.md#held-lens-displacement).

The slider resolves these from the held small-lens capture in
[`native_controls_spec.json`](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_controls_spec.json). Measured: inner refraction height 6.66 and
amount 11.1, face color matrix black .1, the layer contact shadow (.14, radius 5,
offset 1) still present at the held frame, and the ring shadow geometry (width 4,
radius 3, offset 8). Mapping Apple's refraction height/amount onto this
renderer's rim band and displacement is an interpretation, not a recovered
algorithm. Fitted by eye against SwiftUI dark captures: rim light 1.0 (the
shared lens uses .6), ambient opacity .12 and ring opacity .2. The native
exterior key/fill darkening (color bias −.3) is only partly reproduced by the
existing side lobe. The switch (6.9 / 11.5, black .1) and segmented pill
captures also set those lenses' rims; their face black stays at the shared 0
unless set through their `lens`.

## Small-control timing

```dart
const relaxed = PrismControlMotion(
  travel: PrismSpring(response: Duration(milliseconds: 500), bounce: .1),
  lift: PrismSpring(response: Duration(milliseconds: 300), bounce: .2),
  release: PrismSpring(response: Duration(milliseconds: 550), bounce: .15),
  minimumLiftDuration: Duration(milliseconds: 300),
);

PrismSwitch(
  value: enabled,
  onChanged: changeEnabled,
  style: const PrismSwitchStyle(motion: relaxed),
)
```

Use `PrismThemeData.controlMotion` for switches, sliders and segmented
controls together, or a component style's `motion` for local overrides. Fields are:

| Field | Meaning |
| --- | --- |
| `travel` | Selection, tap and external-value travel spring |
| `tracking` | Drag spring for switch/segment; grabbed sliders remain direct |
| `lift` / `release` | Growth and lowering |
| `minimumLiftDuration` | Minimum contact-to-lowering window; zero disables it |
| `flex` | Velocity deformation/recoil spring |
| `flexStrength` | Displacement per point/second; zero disables velocity input |
| `maxStretch` | Maximum fractional target deformation |
| `velocityDecay` | Stationary-sample timeout before flex target returns to zero |

A `PrismSpring` accepts duration/bounce, or Flutter physics:

```dart
const spring = PrismSpring.physical(
  SpringDescription(mass: 1, stiffness: 300, damping: 26),
);
```

Import `package:flutter/physics.dart` if your widget library does not export that
type. `description` is the resolved Flutter spring. `copyWith()` preserves a
physical spring; passing duration/bounce creates a duration preset instead.
Use positive spring responses and nonnegative minimum/decay durations.

Default switch travel is .3 s with critical damping; sliders/segments travel at
.4 s with their own damping. Switch/slider lenses lift at .27 s / .625 damping and lower
at .5 s / .7; segmented lenses use .25 s with critical damping on both edges. Switches/segments have a 220 ms minimum lift; sliders do not delay
release by default. Native spec inputs and fitted flex coupling are distinguished
in [control measurements](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_controls_spec.md).

## Buttons, toolbar and tab travel

These use `PrismMotion`, independently from small-control motion:

```dart
const motion = PrismMotion(
  travel: PrismSpring(response: Duration(milliseconds: 450)),
  press: PrismSpring(response: Duration(milliseconds: 300)),
  release: PrismSpring(response: Duration(milliseconds: 400)),
  pressScale: 1.10,
);
```

Leave a field null for the native motion. On glass buttons and toolbars, `press`
and `release` replace the size-adaptive tracking and release springs and
`pressScale` replaces the size-adaptive growth; `pressScale: 1` also turns off
drag stretch, and `stretch` replaces the whole stretch physics. Tab travel uses
`travel`, press scale controls its spatial amplitude, and `dragProjection`
adjusts release prediction. The tab's captured lift, tracking,
housing and deformation timings remain separate native/fitted settings. Do not
assume a shared duration changes every optical or nonspatial leg.

The tab lens has an independent foreground filter. Configure its glyph displacement
and depth through `PrismTabBarStyle.contentRefraction` / `contentDepth`, or turn it
off with `refractContent: false`. The housing minification remains a lens setting.
The segmented control's held selection runs the same filter over its label row
(`PrismSegmentedStyle.refractContent`, `contentRefraction`, `contentDepth`).
`PrismLensStyle.dispersion` (default 1, 0–3) splits every lifted lens's rim
into colour as glass dispersion does, scaled by lift, in the backdrop and in the
refracted labels and icons of tabs and segments. Explicit zero disables it.
`refractContent: false` also disables it in the foreground. Tab `rimRefraction`
(default 1) scales it in both passes and the bright glint; 0 disables all three,
without disabling minification.

Dispersion is a share of the bend: red bends `0.2 × dispersion` less than the
rim and blue that much more. The renderer samples evenly along the bend, about
every 2 pixels, weighting red toward the less-bent end, blue toward the
more-bent end and green between, so the colours run continuously without steps.
Each sample also averages two reads across the bend, softening the bent image
by about a third of the split, so a strongly dispersing rim reads hazy.

## Interaction guarantees

Value callbacks remain prompt; slower animation does not postpone a tap's value
change. Boundary callbacks describe input, not animation completion. Recontact
retargets momentum and replaces the minimum-lift window. Cancel, disabling,
reordering and disposal stop stale work. Parent-rejected values settle back.
RTL reverses physical travel while logical values stay stable. Reduce Motion
removes lift, stretch and animated travel even when custom motion is supplied.

Only a touch that grabs the thumb or selection lifts on contact: the switch,
the slider thumb, the selected segment and any tab. A held slider track or an
unselected segment lifts nothing, as measured on iOS 27; a segment chosen that
way lifts only while the selection travels to it after release, keeping the
220 ms minimum lift from that moment. A track drag lifts the thumb when the
drag starts, under the finger.
