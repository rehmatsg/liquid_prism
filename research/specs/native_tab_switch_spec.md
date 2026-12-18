# Native navigation bars across a tab switch

Measured with `research/probes/native_bar_transition_probe` (scenes `tab-<case>`,
tests `TabBarsTests`) on an iPhone 17 Pro simulator, iOS 27.0 (24A434), light
mode, default text size. Each scene is a two-tab `TabView` whose tabs are their
own `NavigationStack`; the cases are listed in `Sources/TabBarsScene.swift`.
Per-frame samples were summarised with `tab_switch.py`; runs, summaries and
screen recordings are in `artifacts/native_tab_bars/` (`rest/`, `scrolled/`).

## Result

A tab switch replaces the whole navigation bar, and the bottom toolbar, on one
frame, together with the page. Nothing in either bar animates: no fade, no
blur, no movement, no capsule resize, no morph between glass groups. This holds
for all 27 cases, in both directions, and in the 6 runs that scrolled tab A
first:

| Area | Cases | What changes on the tap |
| --- | --- | --- |
| Inline title | to no title, to another title, to the same title, long truncating title | the old label is removed and the new one shown on the same frame; an identical title in both tabs is still two labels swapped, not one kept |
| Large title | to no title, large to large, large to inline, same large title | the large title is part of the page's scroll content and swaps with the page |
| Subtitle, title menu, principal view | each against a plain title | swap with the title |
| Leading button | added, same symbol, different symbol | the capsule and glyph swap; a capsule at the same place is a new capsule |
| Trailing actions | same, swapped symbol, dropped, grown group, one group split into two, group of two to another group of two, two groups to one, text to symbol, text to text, prominent plus plain to plain | capsules and glyphs swap; a group never resizes or splits in place |
| Bottom toolbar | items to none and back | items swap with the page |

Each tab keeps its own bar state. A tab scrolled until its large title
collapsed comes back collapsed (small title in the bar); the other tab shows
its large title at the top.

The first time a tab is selected, the main thread spends about 60 to 110 ms
building it. No frame is drawn in that time: the screen holds the old tab, and
the next frame shows the new tab complete, bar included. On later selections
the new tab appears on the frame of the tap.

The per-frame samples show no page for one sample on the tap frame of a first
selection, but the screen recordings never show a frame without a page: the
sampler read the view tree between removing the old tab and adding the new one.

## iPhone Duo, folded

The same 27 cases and 6 scrolled runs on an iPhone Duo simulator, iOS 27.1
(24A94232), folded (466 × 678 pt), give the same result
(`artifacts/native_tab_bars_duo/`). Leading buttons, actions and the bottom
toolbar live in the vertical rail at the right edge, next to the tab bar; they
swap with the page on one frame, and where the rail reuses a capsule (a group
of two becoming two single capsules and back) its size changes on that frame
too. The title sits at the leading edge, x 20; a large title (34 pt) is part of
the navigation bar rather than the page and still swaps on one frame. Only the
tab bar's selection animates.

## Not measured here

Dark mode, larger text sizes, Reduce Motion, iPad and the unfolded Duo. A tab
switch made by an app changing the selection without a tap was not measured.
