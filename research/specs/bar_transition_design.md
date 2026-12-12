# Design: bar items across push and pop

Design note for #139. Native behaviour is measured in
[native_bar_transition_spec.md](native_bar_transition_spec.md) (iPhone 17 Pro
simulator, iOS 27.0).

## What exists today

The issue predates the toolbar flight. `PrismScaffold` already carries its
top action capsules across ordinary pushes and pops
(`lib/src/navigation/toolbar_route_transition.dart`): one flight per route
for the trailing capsules, and one for the Duo rail. A surviving capsule
anchors new and departing glass, replaced icons cross-fade through blur, and
Reduce Motion turns the flight off. So this is not a new architecture. The
work is to close the gaps between that flight and the measured behaviour.

## Gaps

| Native (measured) | Prism today | Change |
| --- | --- | --- |
| A leading item and the back button share one capsule at the leading edge: the xmark shrinks out and the chevron grows in | Only trailing and rail slots fly; the leading capsule slides with its page | Add a leading flight slot |
| The back button materializes in place on push and dematerializes on pop (1.2x, fading) | It slides in with the page when it has no rail anchor | Covered by the leading slot |
| Bottom toolbar items stay in place; an identical item cross-fades its glyph at 0.7 scale, a changed one swaps at 0.2 scale | `bottomBar` slides with its page | Add a bottom flight slot |
| A persisting capsule whose content changes bulges about 16 pt wider and 1.2x taller, peaks 0.13 to 0.17 s after the slide starts, settles by about 0.57 s | The capsule interpolates between its two rects with the route's progress | Drive the bulge and the glyph swap from their own springs, started by the transition |
| A capsule with no counterpart fades in from, or out to, 1.2x height and 16 pt extra width, in place | It grows from or shrinks into the nearest capsule, or materializes | Match the measured start size and timing when there is no neighbour |
| Glyphs that leave shrink to 0.2 scale about their centre; glyphs that arrive grow from 0.2 at their final centre; they cross about 0.12 s in | Icons cross-fade through blur | Add the scale to the existing cross-fade |
| Reduce Motion: items cross-fade at fixed size; width changes spring without a bulge | The flight is off, so capsules slide with the page | Keep the items pinned and cross-fade them |
| A cover or sheet slides over the bars, which do not change | The same (a presented route is not a flight target) | None; add a test |
| An identical item on both pages shows no change | The same | None |

## Interactive back swipe

The simulator's scripted swipe showed bar items holding still while the
finger moved, with the morph running after release; only a width change of a
persisting capsule tracked the drag, at about half the gesture's progress.

Scripted gestures had misled once in this round of captures (the tab bar's
restore at the top edge), so the swipe was recorded by hand on a phone, in
the probe and in Apple Music (spec, "By hand on a phone"). The hand capture
confirms the scripted result: glyphs and materialization wait for the
release, and persisting glass follows part of the gesture, neighbours that
end as one capsule merging on the way. The flight now does that: while the
finger is down, persisting capsules move 0.48 of the gesture progress toward
their destination with the outgoing glyphs riding at full opacity and size,
and everything else holds; a completed release runs the phase 2 morph from
the held geometry 0.07 s after touch-up; a cancelled one returns with the
page and changes nothing else.

## Pitfalls from the issue

- Presented routes must cover pinned chrome: flights run only between page
  routes of one navigator; dialogs, covers and sheets are never a flight end.
  Covered by a test with `showDialog` and a full-screen route.
- Zero-duration routes must not notify during build: the flight reads its
  rects in the shuttle builder, after layout; a zero-duration route skips the
  flight and shows the destination.
- Spring-driven routes must not compress the morph: the bulge and glyph
  springs run on their own clock from the transition's start, so a longer or
  shorter route animation does not stretch them.
- Two morphing glass items must not sample each other: every flying capsule
  of one bar is in one `PrismGroup`, as the resting toolbar is.
- Interactive back swipes: see above.

## Phases

1. Leading slot: the leading item and back button fly and morph in one
   capsule; the back button materializes in place.
2. Bulge and glyph motion: own-clock springs for the capsule bulge and the
   0.2-scale glyph swap, the measured start sizes for capsules with no
   counterpart, and the Reduce Motion cross-fade.
3. Bottom bar slot: `bottomBar` items stay in place and cross-fade.
4. Interactive swipe: captured by hand on a phone, which confirmed the
   scripted result; the flight holds items during the drag and morphs after
   release.

Starting values for the springs are the fitted ones in the spec (back button
size: response 0.375 s, damping 0.78; incoming glyph: 0.28 s, 0.69; outgoing
glyph: 0.42 s, 0.74). They describe one simulator run and are tuned against a
device capture when phase 2 is built.

## Not covered

Text items, tinted or prominent items and groups of three or more were not
measured natively; the existing rule stays (a prominent capsule materializes
in place and never morphs into glass of another tint). Large-title motion is
out of scope.
