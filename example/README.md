# Liquid Prism examples

`lib/main.dart` is a single-file example of the main APIs: shared
`PrismThemeData`, local `Prism*Style` overrides, lens styling, controlled
values, and app-owned search suggestions. It needs no assets, and it is the
example pub.dev shows.

`lib/showcase_main.dart` runs Prism, a small messaging app built only from the
package's public API, with four tabs:

- **Chats**: conversations with search, pinned contacts, native context menus,
  pull to refresh, and a chat screen with a floating glass composer and a
  simulated assistant whose replies stream in. No network or AI service is used.
- **Components**: a searchable catalogue with one page per public component.
  Each page shows a live preview over a wallpaper, its variants and states, and
  its key options as live controls.
- **Studio**: a full-screen lens playground. Drag anywhere to move the lens,
  pinch to resize, and shape every optical setting from the collapsible panel.
- **Settings**: appearance, accent, glass material and tint, tab labels and a
  Reduce Motion preview, applied app-wide at once.

Run from `example/`:

```sh
flutter pub get
flutter run -t lib/showcase_main.dart -d <device-id>
flutter run -d <device-id>
```

Use `flutter devices` to find a device or simulator. Dart changes support hot
reload; shader changes require a rebuild. Native popup menus require iOS.

## Layout

| Path | Contents |
| --- | --- |
| `lib/app/` | The app, its settings, scope and tab shell |
| `lib/data/` | Contacts, seed conversations, canned replies, wallpapers |
| `lib/features/chats/` | The conversation list |
| `lib/features/chat/` | The chat screen, composer and streaming |
| `lib/features/components/` | The catalogue, its page template, demos and full pages |
| `lib/features/studio/` | The lens playground |
| `lib/features/settings/` | Settings and image credits |
| `lib/shared/` | The design scale and shared widgets |
| `assets/` | Wallpapers and avatars; see `assets/ATTRIBUTION.md` |

The photographs are from Unsplash, used under the Unsplash License and credited
in [`assets/ATTRIBUTION.md`](assets/ATTRIBUTION.md). They are not part of the
published package; the published archive holds only `lib/main.dart`.

See the [migration guide](../doc/migration-1.0.md),
[components](../doc/components.md), and [customization](../doc/customization.md).

```sh
dart --suppress-analytics format lib test
dart --suppress-analytics analyze
flutter test
```
