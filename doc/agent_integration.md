# Agent guidance for apps using Liquid Prism

The [Liquid Prism skill](../skills/liquid-prism/SKILL.md) teaches coding agents
working in an app that depends on Liquid Prism how to find the installed
version, compose screens with the package's widgets, keep its native defaults
and diagnose glass that renders wrong. It is consumer guidance, separate from
the package's [maintainer instructions](https://github.com/rehmatsg/liquid_prism/blob/main/doc/agents/README.md).

## Install in a consuming project

The skill ships inside the package, at `skills/liquid-prism` in the package
root. Copy it from the version your app resolves, so the guidance matches the
installed API. From your app's root, after `flutter pub get`:

```sh
grep -A2 '"name": "liquid_prism"' .dart_tool/package_config.json
mkdir -p .agents/skills
cp -R <package root>/skills/liquid-prism .agents/skills/
```

The first command prints the package root as `rootUri` (a relative URI is
relative to `.dart_tool/`). Copy the **entire** directory; `SKILL.md` loads the
files in `references/` on demand. The skill has no tool dependencies and
reads the rest of the package's documentation from the installed package
root, not from links into this repository. For an agent that discovers skills
elsewhere, use its project skill directory, or link the skill from its project
instructions.

If the destination already exists, replace the folder rather than nesting a
second copy. Commit the copied skill with your app so all contributors receive
it, and copy it again when you update the dependency. The skill tells agents to
trust the installed sources over its own text when they differ.

Add this routing hint to your app's agent instructions if skills are not
selected automatically:

> For Liquid Prism work, read `.agents/skills/liquid-prism/SKILL.md` and the
> reference it points to before editing. Verify APIs against the app's
> resolved Liquid Prism dependency.

You can also request `$liquid-prism` in agents that support named skills.

## What it covers

- [Setup and theming](../skills/liquid-prism/references/setup-and-theming.md):
  imports, start-up, `PrismTheme` resolution, colours, the device Liquid Glass
  setting, frosted rendering and haptics.
- [Surfaces, shapes and groups](../skills/liquid-prism/references/surfaces.md):
  `PrismSurface`, shapes including concentric corners, `PrismGroup` and
  `PrismVisibility`.
- [Controls](../skills/liquid-prism/references/controls.md): buttons and their
  roles and variants, switch, slider, segmented control, search, forms, colour
  well, tooltip, badges and the standalone tab bar.
- [Bars and scaffolds](../skills/liquid-prism/references/bars-and-scaffolds.md):
  `PrismScaffold` composition and insets, titles, toolbars, the back button,
  tab bar placement, pull to refresh, scroll edges and `PrismSliverAppBar`.
- [Native menus](../skills/liquid-prism/references/menus.md): the menu model,
  triggers, primary actions, title menus and the fallback menu.
- [Accessibility and localization](../skills/liquid-prism/references/accessibility-and-localization.md):
  labels, the iOS display settings Prism follows and `PrismLocalizations`.
- [Troubleshooting and verification](../skills/liquid-prism/references/troubleshooting-and-verification.md):
  symptoms with causes and fixes, and how to check work on a real renderer.

The skill guides decisions and common tasks rather than listing every field.
For signatures and all options, it sends agents to the installed version's
[component guide](components.md), [customization guide](customization.md) and
[style reference](style_reference.md).
