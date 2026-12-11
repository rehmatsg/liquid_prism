import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

void main() {
  PrismButton(label: 'Delete', destructive: true, onPressed: () {});
  PrismButton(label: 'Keep', destructive: false, onPressed: () {});
  PrismButton.icon(
    label: 'Delete',
    icon: const SizedBox(),
    destructive: true,
    onPressed: () {},
  );
  PrismButton.menu(
    label: 'More',
    menu: const PrismMenu(children: []),
    destructive: true,
  );

  final button = PrismButton.menu(
    label: 'More',
    menu: const PrismMenu(children: []),
    onSelected: (_) {},
  );
  button.onMenuSelected;
  final item = PrismToolbarItem.menu(
    label: 'More',
    menu: const PrismMenu(children: []),
    onSelected: (_) {},
  );
  item.onMenuSelected;

  const lens = PrismLensStyle(
    dispersion: 1,
    chromaticAberration: 2,
    chromaticBand: 3,
  );
  lens.copyWith(chromaticAberration: 1, rimLight: .5);

  PrismPlatform.supportsShaders;
  PrismEdgeBlur.preload();
}
