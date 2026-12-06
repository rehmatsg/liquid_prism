# Native control states (iOS 27.1)

Measured on the iPhone Duo simulator (iOS 27.1, folded, 3x) from lossless
screenshots of `research/probes/native_state_probe`. Values are points unless
marked px. Scene names are the probe's `--scene` argument.

## Disabled controls (`controls`)

`UISwitch`, `UISlider` and `UISegmentedControl` composite the whole control at
0.5 opacity when disabled. Every element halves toward the backdrop together:
over black a white thumb reads 128, a slider fill (0, 136, 255) reads
(0, 68, 128), a segmented pill 255 reads 128; over white the on track
(52, 199, 89) reads (153, 227, 172). The thumb does not show the track through
itself, so this is one group opacity, not per-element alpha.

A disabled glass button keeps its glass body unchanged (250 over white, 132
over black in light mode; 183 and 32 in dark mode) and only dims its label. A
disabled prominent glass button replaces the tint with a neutral body (224 over
white, 135 over black in light mode; 177 and 55 in dark mode).

## Glass button labels (`kitbuttons`)

A regular glass button draws its label in the label colour, black in light
mode and white in dark mode, in both `UIButton.Configuration.glass()` and
SwiftUI `.buttonStyle(.glass)`. Plain and bordered buttons use the tint.
Prominent glass is white on the tint. The scene's "Plain" button has no
button style, so it is SwiftUI's `.automatic`, which is `.borderless` on iOS,
not `.plain`.

## Flat buttons (not yet measured)

`PrismButtonVariant.bordered`, `borderless` and `plain` take only their label
colours from the capture above. These values are stand-ins in
`NativeButton` (`lib/src/controls/prism_button.dart`) until captured:

| Property | Stand-in | Taken from |
| --- | --- | --- |
| Bordered fill, default tint | `tertiarySystemFill` | the segmented track fill |
| Bordered fill, explicit tint or destructive | the tint at `tertiarySystemFill`'s alpha (.12 light, .24 dark) | the same fill's opacity |
| Bordered shape | capsule, the glass button's | glass button |
| Held opacity, all three | .5 of the whole button | the disabled `UIControl` group opacity |
| Disabled | disabled label colour; bordered returns to the neutral fill | disabled glass and prominent glass buttons |
| `.plain` label | label colour (the style leaves its content undecorated) | not captured |
| Content padding and height | the glass button's size presets | glass button |

## Slider ticks (`ticks`, `kitticks`)

SwiftUI `Slider(value:in:step:)` draws no tick marks on iOS 27.1 for any step
count from 2 to 100, in light or dark mode. Ticks appear only when asked for:
`UISlider.trackConfiguration` with `numberOfTicks`.

| Property | Value |
| --- | --- |
| Shape | 3 pt dot |
| Vertical position | centred 8.5 pt below the track centre (4 pt gap under a 6 pt track) |
| Horizontal span | the thumb centre's travel: track width minus the 36.67 pt thumb width, first and last tick at the two end positions |
| Colour | opaque (198, 198, 200) light, (56, 56, 58) dark, the same over black and white backdrops |
| Active side | no tint; ticks left of the thumb match ticks right of it |
| Disabled | not measured; the probe's `--disabled` flag did not reach the UIKit sliders |
| Count | no limit; 101 ticks are all drawn and overlap into a dotted line |
| Under the thumb | hidden by the thumb, which draws above them |

## Switch on/off labels (`onoff`)

Forced with the private `-[UISwitch _setAlwaysShowsOnOffLabel:]`; the
simulator has no command for the On/Off Labels setting. The switch is
63 x 28.

| Glyph | Geometry | Colour |
| --- | --- | --- |
| On | vertical bar 1 wide, 10 tall, centred vertically, centre 14.5 from the leading edge | white in both modes |
| Off | ring 10 outer diameter, 1 stroke, centred vertically, centre 15.2 from the trailing edge | (179, 179, 179) in both modes |

Both glyphs sit on the track under the thumb's opposite side and are always
present; the thumb covers the one on its own side. Forcing right-to-left with
`semanticContentAttribute` did not mirror the switch, so mirrored placement is
not measured.

## Toggle rows and toggle buttons (`toggles`)

`Toggle("Wi-Fi", isOn:)` in a list is an ordinary row: label at the leading
edge, switch at the trailing edge, vertically centred. A glass toggle button
(`.toggleStyle(.button)` with `.buttonStyle(.glass)`) is a regular glass
button with a label-coloured label when off and a prominent tinted button with
a white label when on.

## Prominent toolbar items (`bars`)

Captured on the folded Duo, where toolbars are a vertical rail. A `.confirm`
role button and a `.glassProminent` button each sit alone in a 48 pt tinted
circle (flat tint (0, 136, 255) in light mode, white glyph). The gap to the
neighbouring capsule is 12 pt, the same as between two ordinary groups. The
`.confirm` role supplies a checkmark glyph and `.close` an xmark when no label
is given. Horizontal bars were not captured.

## Navigation title menu (`bars --titlemenu`)

`toolbarTitleMenu` adds an indicator after the inline title: a filled circle
17.33 in diameter, 8 from the title text's trailing edge and centred on the
text, holding a chevron about 9 wide and 5 tall. Circle fill (233, 233, 234)
in light mode and (38, 38, 41) in dark mode; chevron (130, 130, 134) light and
(156, 156, 163) dark. A large title shows no indicator.

## Reduce Transparency and Increase Contrast

Reference captures only, not yet reduced to numbers here: the probe's
`controls`, `bars` and `tabs` scenes over striped, white and black backdrops
with each setting on. Reduce Transparency is switched with
`simctl spawn <id> defaults write com.apple.Accessibility EnhancedBackgroundContrastEnabled -bool YES`
and Increase Contrast with `simctl ui <id> increase_contrast enabled`.
