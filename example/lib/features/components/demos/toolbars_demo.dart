import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Toolbars: shared capsules, items that come and go, sizes and the rail.
class ToolbarsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ToolbarsDemo> createState() => _ToolbarsDemoState();
}

class _ToolbarsDemoState extends State<ToolbarsDemo> {
  var _extra = false;
  var _actions = 0;
  var _bottom = false;
  var _liked = false;

  void _act() => setState(() => _actions++);

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'toolbars',
    wallpaper: 3,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismToolbar(
          key: const ValueKey('toolbars-preview'),
          size: _bottom ? PrismToolbarSize.bottom : PrismToolbarSize.navigation,
          content: [
            PrismToolbarGroup(
              items: [
                if (_extra)
                  PrismToolbarItem(
                    icon: const Icon(CupertinoIcons.star),
                    label: 'Star',
                    onPressed: _act,
                  ),
              ],
            ),
            PrismToolbarGroup(
              items: [
                PrismToolbarItem(
                  key: const ValueKey('toolbars-toggle'),
                  icon: Icon(
                    _extra
                        ? CupertinoIcons.minus_circle
                        : CupertinoIcons.plus_circle,
                  ),
                  label: _extra ? 'Remove actions' : 'Add actions',
                  onPressed: () => setState(() => _extra = !_extra),
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.share),
                  label: 'Share',
                  onPressed: _act,
                ),
                if (_extra)
                  PrismToolbarItem(
                    icon: const Icon(CupertinoIcons.square_pencil),
                    label: 'Compose',
                    onPressed: _act,
                  ),
                PrismToolbarItem.menu(
                  icon: const Icon(CupertinoIcons.ellipsis),
                  label: 'More',
                  menu: PrismMenu(
                    children: [
                      PrismMenuAction<String>(
                        id: 'toolbar-duplicate',
                        title: 'Duplicate',
                        icon: const PrismMenuSfSymbol('plus.square.on.square'),
                        onSelected: _act,
                      ),
                      PrismMenuAction<String>(
                        id: 'toolbar-archive',
                        title: 'Archive',
                        icon: const PrismMenuSfSymbol('archivebox'),
                        onSelected: _act,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: Space.l),
        WallpaperCaption(
          '$_actions ${_actions == 1 ? 'action' : 'actions'}. Tap the plus '
          'to add a capsule.',
        ),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        children: [
          VariantRow(
            label: 'Shared capsule',
            child: PrismToolbar.group(
              items: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.chevron_left),
                  label: 'Previous',
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.chevron_right),
                  label: 'Next',
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Text and badge',
            child: PrismToolbar.group(
              items: [
                PrismToolbarItem(label: 'Select', onPressed: _act),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.bell),
                  label: 'Activity',
                  badge: const PrismBadge.dot(),
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Prominent',
            child: PrismToolbar(
              content: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.share),
                  label: 'Share',
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.checkmark),
                  label: 'Done',
                  prominent: true,
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Roles',
            child: PrismToolbar(
              content: [
                PrismToolbarItem(
                  label: 'Close',
                  role: PrismButtonRole.close,
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.trash),
                  label: 'Delete',
                  role: PrismButtonRole.destructive,
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  label: 'Done',
                  role: PrismButtonRole.confirm,
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Without glass',
            child: PrismToolbar(
              content: [
                PrismToolbarItem(
                  icon: const Icon(
                    CupertinoIcons.person_crop_circle_fill,
                    size: 30,
                  ),
                  label: 'Account',
                  sharedBackground: false,
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.square_pencil),
                  label: 'Compose',
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Overflow menu',
            child: PrismToolbar(
              content: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.share),
                  label: 'Share',
                  overflow: PrismToolbarOverflow.never,
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  label: 'Archive',
                  overflow: PrismToolbarOverflow.always,
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  label: 'Delete',
                  role: PrismButtonRole.destructive,
                  overflow: PrismToolbarOverflow.always,
                  onPressed: _act,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Selected',
            child: PrismToolbar.group(
              items: [
                PrismToolbarItem(
                  icon: Icon(
                    _liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                  ),
                  label: 'Like',
                  selected: _liked,
                  onPressed: () => setState(() => _liked = !_liked),
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Rail',
            child: PrismToolbar.group(
              axis: Axis.vertical,
              items: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.heart),
                  label: 'Like',
                  onPressed: _act,
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.bookmark),
                  label: 'Bookmark',
                  onPressed: _act,
                ),
              ],
            ),
          ),
          const VariantRow(
            label: 'Disabled',
            child: PrismToolbar.group(
              items: [
                PrismToolbarItem(
                  icon: Icon(CupertinoIcons.star),
                  label: 'Unavailable star',
                  onPressed: null,
                ),
                PrismToolbarItem(
                  icon: Icon(CupertinoIcons.share),
                  label: 'Unavailable share',
                  onPressed: null,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Back button',
            child: PrismBackButton(onPressed: _act),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Items match by key or label, so additions materialize while the '
          'capsule widens. An empty group draws nothing.',
        ),
        children: [
          SwitchRow(
            label: 'Bottom Size',
            value: _bottom,
            onChanged: (value) => setState(() => _bottom = value),
          ),
        ],
      ),
    ],
  );
}
