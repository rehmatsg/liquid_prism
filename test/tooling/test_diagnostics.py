"""Public value classes and widgets describe themselves to DevTools and test dumps."""

from pathlib import Path
import re
import tempfile
import unittest


SOURCE = Path(__file__).resolve().parents[2]
BARRELS = ['lib/liquid_prism.dart', 'lib/primitives.dart', 'lib/testing.dart']

NOT_DIAGNOSTICABLE = {
    'Prism': 'static shader and cache entry points, no instance state',
    'PrismPlatform': 'static platform queries, no instances',
    'PrismEdgeFade': 'static fade helpers, no instances',
    'PrismMenus': 'stateless facade over the native menu channel',
    'PrismLocalizations': 'string table, not a value',
    'PrismDefaultLocalizations': 'string table, not a value',
    'PrismLocalizationsDelegate': 'a LocalizationsDelegate, which prints its type',
    'PrismFadeCurve': 'a Curve, which describes itself by type',
    'PrismOSVersion': 'prints as its version number',
    'PrismSearchController': 'a TextEditingController, which has its own toString',
    'PrismRefreshController': 'a mutable ChangeNotifier',
    'PrismTabReselection': 'a mutable ChangeNotifier',
    'PrismTipSequence': 'a mutable ChangeNotifier',
    'PrismPageTransitions': 'static page transition theme helpers, no instances',
    'PrismPageRoute': 'a PageRoute, which describes itself via debugLabel',
    'PrismPage': 'a Page, which inherits RouteSettings.toString',
    'PrismTesting': 'static test harness entry points, no instances',
    'PrismFakeMenuPlatform': 'stateful test fake for native menus',
    'PrismFakeColorPicker': 'stateful test fake for native color pickers',
}

WIDGET_BASES = {
    'StatelessWidget',
    'StatefulWidget',
    'FormField',
    'ImplicitlyAnimatedWidget',
}
STATE_BASES = {'State', 'FormFieldState', 'AnimatedWidgetBaseState'}

DECLARATION = re.compile(
    r'^(?P<modifiers>(?:(?:abstract|base|final|interface|sealed|mixin)\s+)*)'
    r'(?P<kind>class|enum|mixin|typedef|extension type|extension)\s+'
    r'(?P<name>\w+)',
    re.M,
)


def mask(source):
    """Blanks comments and string contents, keeping every offset in place."""
    out = list(source)
    i, n = 0, len(source)
    stack = []

    def blank(start, end):
        for k in range(start, end):
            if out[k] != '\n':
                out[k] = ' '

    while i < n:
        if stack and stack[-1][0] == 'string':
            _, quote, raw = stack[-1]
            if source.startswith(quote, i):
                stack.pop()
                i += len(quote)
            elif not raw and source[i] == '\\':
                blank(i, min(i + 2, n))
                i += 2
            elif not raw and source.startswith('${', i):
                stack.append(('code', 0))
                i += 2
            else:
                blank(i, i + 1)
                i += 1
            continue
        if source.startswith('//', i):
            end = source.find('\n', i)
            end = n if end < 0 else end
            blank(i, end)
            i = end
            continue
        if source.startswith('/*', i):
            depth, j = 1, i + 2
            while j < n and depth:
                if source.startswith('/*', j):
                    depth, j = depth + 1, j + 2
                elif source.startswith('*/', j):
                    depth, j = depth - 1, j + 2
                else:
                    j += 1
            blank(i, j)
            i = j
            continue
        match = re.match(r"(r?)('''|\"\"\"|'|\")", source[i:])
        if match:
            stack.append(('string', match.group(2), bool(match.group(1))))
            i += match.end()
            continue
        if stack and stack[-1][0] == 'code':
            if source[i] == '{':
                stack[-1] = ('code', stack[-1][1] + 1)
            elif source[i] == '}':
                if stack[-1][1] == 0:
                    stack.pop()
                else:
                    stack[-1] = ('code', stack[-1][1] - 1)
        i += 1
    return ''.join(out)


def matching(masked, start, opening='{', closing='}'):
    """Offset just past the bracket that closes the one at [start]."""
    depth = 0
    for i in range(start, len(masked)):
        if masked[i] == opening:
            depth += 1
        elif masked[i] == closing:
            depth -= 1
            if depth == 0:
                return i + 1
    raise ValueError('unbalanced brackets')


def top_level_statements(masked, start, end):
    """Yields (start, end) of each member at the outer depth of a class body."""
    i = start
    while i < end:
        while i < end and masked[i].isspace():
            i += 1
        if i >= end:
            return
        j, depth = i, 0
        while j < end:
            c = masked[j]
            if c in '([':
                depth += 1
            elif c in ')]':
                depth -= 1
            elif c == ';' and depth <= 0:
                j += 1
                break
            elif c == '{' and depth <= 0:
                j = matching(masked, j)
                rest = masked[j:end].lstrip()
                if not rest.startswith(('.', '(', ';', '?', ':', ',')):
                    break
                continue
            j += 1
        yield i, j
        i = j


class DartClass:
    def __init__(self, path, source, masked, match):
        self.path = path
        self.name = match.group('name')
        self.modifiers = match.group('modifiers').split()
        brace = masked.index('{', match.end())
        self.header = ' '.join(masked[match.end():brace].split())
        self.body_start = brace + 1
        self.body_end = matching(masked, brace) - 1
        self.source = source
        self.masked = masked

    @property
    def clauses(self):
        """The header after the class's own type parameters."""
        header = self.header
        if header.startswith('<'):
            header = header[matching(header, 0, '<', '>'):]
        return header.strip()

    @property
    def superclass(self):
        found = re.match(r'extends\s+(\w+)', self.clauses)
        return found.group(1) if found else None

    @property
    def mixins(self):
        found = re.search(r'\bwith\s+(.+?)(?:\bimplements\b|$)', self.clauses)
        if not found:
            return []
        return [re.sub(r'<.*', '', m).strip() for m in found.group(1).split(',')]

    def members(self):
        for start, end in top_level_statements(
            self.masked, self.body_start, self.body_end
        ):
            yield self.masked[start:end], self.source[start:end]

    def typed_fields(self):
        """(name, type) of each `final` instance field, in declaration order."""
        found = []
        for masked, _ in self.members():
            text = re.sub(r'@\w+(?:\.\w+)*(?:\([^)]*\))?\s*', '', masked).strip()
            if not re.match(r'(?:late\s+)?final\s', text):
                continue
            declaration = text.split('=', 1)[0].rstrip(';').strip()
            declaration = ' '.join(re.sub(r'^(?:late\s+)?final\s+', '', declaration).split())
            name = re.findall(r'\w+', declaration)[-1]
            found.append((name, declaration[:declaration.rfind(name)].strip()))
        return found

    def fields(self):
        return [name for name, _ in self.typed_fields()]

    def debug_fill_properties(self):
        for masked, original in self.members():
            if re.search(r'\bvoid\s+debugFillProperties\s*\(', masked):
                return original
        return None


def classes_in(path):
    source = path.read_text()
    masked = mask(source)
    return {
        match.group('name'): DartClass(path, source, masked, match)
        for match in DECLARATION.finditer(masked)
        if match.group('kind') == 'class'
    }


def exported(root=SOURCE):
    """Every class the public barrels export, keyed by name."""
    found = {}
    for barrel in BARRELS:
        text = (root / barrel).read_text()
        for match in re.finditer(r"export\s+'([^']*)'\s+show\s+([^;]+);", text):
            declared = classes_in(root / 'lib' / match.group(1))
            for name in re.findall(r'\w+', match.group(2)):
                if name in declared:
                    found[name] = declared[name]
    return found


def is_diagnosticable(cls, known):
    while cls is not None:
        if 'Diagnosticable' in cls.mixins:
            return True
        cls = known.get(cls.superclass)
    return False


def undescribed_fields(cls):
    """Fields of [cls] with no property of the same name in debugFillProperties."""
    fields = cls.fields()
    method = cls.debug_fill_properties()
    if method is None:
        return fields
    named = set(re.findall(r"'(\w+)'", method))
    return [f for f in fields if f.lstrip('_') not in named]


def is_child(name, kind):
    """Whether a widget field holds content, which widgets do not describe."""
    return 'Widget' in kind or kind.rstrip('?').endswith('Builder') or name in {
        'child', 'sliver'}


def describes_itself(widget, classes_in_file):
    """Whether [widget] or its State overrides debugFillProperties."""
    if widget.debug_fill_properties() is not None:
        return True
    return any(
        cls.superclass == 'State'
        and re.match(r'extends\s+State<' + widget.name + r'\b', cls.clauses)
        and cls.debug_fill_properties() is not None
        for cls in classes_in_file.values()
    )


def widgets_and_values(classes):
    widgets, values = {}, {}
    for name, cls in classes.items():
        if cls.superclass in STATE_BASES:
            continue
        if cls.superclass in WIDGET_BASES:
            widgets[name] = cls
        elif name not in NOT_DIAGNOSTICABLE:
            values[name] = cls
    return widgets, values


class DiagnosticsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.classes = exported()
        cls.widgets, cls.values = widgets_and_values(cls.classes)

    def test_finds_the_public_surface(self):
        for name in ['PrismThemeData', 'PrismButtonStyle', 'PrismShape',
                     'PrismOptics', 'PrismMenuAction', 'PrismToolbarItem']:
            self.assertIn(name, self.values)
        for name in ['PrismScaffold', 'PrismSlider', 'PrismTextFormField']:
            self.assertIn(name, self.widgets)
        self.assertGreater(len(self.values), 40)
        self.assertGreater(len(self.widgets), 30)
        self.assertEqual(
            self.classes['PrismOptics'].fields()[:3],
            ['edgeWidth', 'refraction', 'frost'],
        )

    def test_exemptions_are_still_exported(self):
        self.assertLessEqual(set(NOT_DIAGNOSTICABLE), set(self.classes))

    def test_every_public_value_class_is_diagnosticable(self):
        missing = [
            name for name, cls in sorted(self.values.items())
            if not is_diagnosticable(cls, self.classes)
        ]
        self.assertEqual(missing, [], 'mix in Diagnosticable, or list the '
                         'class in NOT_DIAGNOSTICABLE with a reason')

    def test_every_value_field_is_a_diagnostic_property(self):
        gaps = {
            name: undescribed_fields(cls)
            for name, cls in sorted(self.values.items())
            if undescribed_fields(cls)
        }
        self.assertEqual(gaps, {}, 'add a property named after each field '
                         'to debugFillProperties')

    def test_every_public_widget_describes_its_properties(self):
        missing = [
            name for name, cls in sorted(self.widgets.items())
            if any(not is_child(*field) for field in cls.typed_fields())
            and not describes_itself(cls, classes_in(cls.path))
        ]
        self.assertEqual(missing, [], 'override debugFillProperties with the '
                         "widget's properties other than its children")


class ParserTest(unittest.TestCase):
    SOURCE = '''
/// A {brace} in a comment.
@immutable
final class PrismThing with Diagnosticable {
  const new({this.width, required this.label, this.onTap})
    : assert(width == null || width >= 0, 'width must be {positive}.');

  const PrismThing.named() : this(label: '}');

  static const PrismThing empty = PrismThing(label: '');

  @internal
  final double? width;

  final String label;

  final void Function(Map<String, int> values)? onTap;

  double get half => (width ?? 0) / 2;

  String get text => '${label}{';

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('width', width, defaultValue: null))
      ..add(StringProperty('label', label));
  }
}

sealed class PrismBase with Diagnosticable {
  const PrismBase();
}

final class PrismLeaf extends PrismBase {
  const PrismLeaf();
}

class PrismPicker<T extends Map<String, Object>> extends StatefulWidget {
  const PrismPicker({super.key, required this.value, required this.child});

  final T value;

  final Widget child;

  @override
  State<PrismPicker<T>> createState() => _PrismPickerState<T>();
}

class _PrismPickerState<T extends Map<String, Object>>
    extends State<PrismPicker<T>> {
  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
  }
}
'''

    def parse(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'thing.dart'
            path.write_text(self.SOURCE)
            return classes_in(path)

    def test_reads_fields_in_order_through_new_constructors_and_strings(self):
        thing = self.parse()['PrismThing']
        self.assertEqual(thing.fields(), ['width', 'label', 'onTap'])
        self.assertEqual(thing.mixins, ['Diagnosticable'])

    def test_reports_a_field_missing_from_debug_fill_properties(self):
        self.assertEqual(undescribed_fields(self.parse()['PrismThing']), ['onTap'])

    def test_follows_diagnosticable_through_a_sealed_base(self):
        classes = self.parse()
        self.assertTrue(is_diagnosticable(classes['PrismLeaf'], classes))
        self.assertEqual(undescribed_fields(classes['PrismLeaf']), [])

    def test_reads_generic_widgets_and_their_state(self):
        classes = self.parse()
        picker = classes['PrismPicker']
        self.assertEqual(picker.superclass, 'StatefulWidget')
        self.assertEqual(
            [is_child(*field) for field in picker.typed_fields()], [False, True])
        self.assertTrue(describes_itself(picker, classes))


if __name__ == '__main__':
    unittest.main()
