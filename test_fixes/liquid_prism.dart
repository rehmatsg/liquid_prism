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
  PrismButton.icon(
    label: 'Keep',
    icon: const SizedBox(),
    destructive: false,
    onPressed: () {},
  );
  PrismButton.menu(
    label: 'More',
    menu: const PrismMenu(children: []),
    destructive: true,
  );
  PrismButton.menu(
    label: 'Safe',
    menu: const PrismMenu(children: []),
    destructive: false,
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

  const motion = PrismMotion(
    response: Duration(milliseconds: 450),
    bounce: .2,
    pressResponse: Duration(milliseconds: 300),
    releaseBounce: .4,
    pressScale: 1.05,
  );
  const PrismMotion(
    bounce: .1,
    pressBounce: .3,
    releaseResponse: Duration(milliseconds: 420),
  );
  motion.copyWith(
    response: const Duration(milliseconds: 400),
    bounce: .25,
  );
  motion.copyWith(
    pressResponse: const Duration(milliseconds: 250),
    pressBounce: .3,
  );
  motion.copyWith(
    releaseResponse: const Duration(milliseconds: 380),
    releaseBounce: .45,
  );

  final well = PrismColorWell(
    color: const Color(0xFF000000),
    onChanged: (_) {},
    fallback: () {},
  );
  well.fallback;
  final sized = PrismToolbarItem(label: 'Add', onPressed: () {}, width: 60);
  sized.width;
  PrismToolbarItem.menu(label: 'More', menu: const PrismMenu([]), width: 60);
  const PrismToolbarItem.custom(child: SizedBox(), width: 60);
}
