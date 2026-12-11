import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'scaffold_slivers_test.dart' show phone;

const _report = bool.fromEnvironment('PRISM_MOTION_REPORT');

const _swapHeight = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0095),
  (0.0667, 1.0740),
  (0.0833, 1.1134),
  (0.1000, 1.1501),
  (0.1167, 1.1861),
  (0.1333, 1.2031),
  (0.1500, 1.2003),
  (0.1667, 1.1874),
  (0.1833, 1.1651),
  (0.2000, 1.1375),
  (0.2167, 1.1079),
  (0.2667, 1.0117),
  (0.2833, 0.9976),
  (0.3000, 0.9875),
  (0.3167, 0.9811),
  (0.3333, 0.9776),
  (0.3500, 0.9766),
  (0.3667, 0.9774),
  (0.3833, 0.9792),
  (0.4000, 0.9819),
  (0.4167, 0.9849),
  (0.4333, 0.9884),
];

const _swapWidth = <(double, double)>[
  (0.0000, 0.0002),
  (0.0167, 0.0002),
  (0.0333, 0.0453),
  (0.0500, 0.0458),
  (0.0667, 0.3567),
  (0.0833, 0.5519),
  (0.1000, 0.7352),
  (0.1167, 0.9145),
  (0.1333, 1.0251),
  (0.1500, 1.0882),
  (0.1667, 1.1083),
  (0.1833, 1.0480),
  (0.2000, 0.9310),
  (0.2167, 0.7797),
  (0.2667, 0.1589),
  (0.2833, 0.0482),
  (0.3000, -0.0386),
  (0.3167, -0.1019),
  (0.3333, -0.1437),
  (0.3500, -0.1693),
  (0.3667, -0.1740),
  (0.3833, -0.1695),
  (0.4000, -0.1560),
  (0.4167, -0.1366),
  (0.4333, -0.1121),
];

const _swapOutScale = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 0.9882),
  (0.0667, 0.8968),
  (0.0833, 0.8276),
  (0.1000, 0.7495),
  (0.1167, 0.6513),
  (0.1333, 0.5713),
  (0.1500, 0.5113),
  (0.1667, 0.4422),
  (0.1833, 0.3803),
  (0.2000, 0.3277),
  (0.2167, 0.2849),
  (0.2667, 0.1944),
  (0.2833, 0.1858),
  (0.3000, 0.1806),
  (0.3167, 0.1780),
  (0.3333, 0.1773),
];

const _swapOutOpacity = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 0.9770),
  (0.0667, 0.8120),
  (0.0833, 0.7040),
  (0.1000, 0.5920),
  (0.1167, 0.4640),
  (0.1333, 0.3670),
  (0.1500, 0.2980),
  (0.1667, 0.2230),
  (0.1833, 0.1600),
  (0.2000, 0.1090),
  (0.2167, 0.0680),
  (0.2667, -0.0130),
  (0.2833, -0.0200),
  (0.3000, -0.0230),
  (0.3167, -0.0240),
  (0.3333, -0.0230),
];

const _swapInScale = <(double, double)>[
  (0.0000, 0.2000),
  (0.0333, 0.2203),
  (0.0667, 0.3697),
  (0.0833, 0.4743),
  (0.1000, 0.5856),
  (0.1167, 0.7167),
  (0.1333, 0.8166),
  (0.1500, 0.8876),
  (0.1667, 0.9603),
  (0.1833, 1.0112),
  (0.2000, 1.0424),
  (0.2167, 1.0577),
  (0.2667, 1.0352),
  (0.2833, 1.0235),
  (0.3000, 1.0127),
  (0.3167, 1.0037),
  (0.3333, 0.9968),
  (0.3500, 0.9912),
  (0.3667, 0.9886),
  (0.3833, 0.9877),
  (0.4000, 0.9877),
  (0.4167, 0.9887),
  (0.4333, 0.9906),
];

const _swapInOpacity = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0230),
  (0.0667, 0.1880),
  (0.0833, 0.2960),
  (0.1000, 0.4080),
  (0.1167, 0.5360),
  (0.1333, 0.6330),
  (0.1500, 0.7020),
  (0.1667, 0.7770),
  (0.1833, 0.8400),
  (0.2000, 0.8910),
  (0.2167, 0.9320),
  (0.2667, 1.0000),
  (0.2833, 1.0000),
  (0.3000, 1.0000),
  (0.3167, 1.0000),
  (0.3333, 1.0000),
  (0.3500, 1.0000),
  (0.3667, 1.0000),
  (0.3833, 1.0000),
  (0.4000, 1.0000),
  (0.4167, 1.0000),
  (0.4333, 1.0000),
];

const _growCentre = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0000),
  (0.0500, 0.0080),
  (0.0833, 0.1749),
  (0.1000, 0.2853),
  (0.1167, 0.3985),
  (0.1333, 0.5076),
  (0.1500, 0.6208),
  (0.1667, 0.6922),
  (0.1833, 0.7699),
  (0.2000, 0.8348),
  (0.2167, 0.8911),
  (0.2333, 0.9316),
  (0.2500, 0.9626),
  (0.2667, 0.9893),
  (0.2833, 1.0044),
  (0.3000, 1.0128),
  (0.3167, 1.0194),
  (0.3333, 1.0229),
  (0.3500, 1.0240),
  (0.3667, 1.0234),
  (0.3833, 1.0217),
  (0.4000, 1.0189),
  (0.4167, 1.0168),
  (0.4333, 1.0141),
];

const _growHeight = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0000),
  (0.0500, 1.0095),
  (0.0833, 1.0740),
  (0.1000, 1.1134),
  (0.1167, 1.1501),
  (0.1333, 1.1808),
  (0.1500, 1.2009),
  (0.1667, 1.1965),
  (0.1833, 1.1826),
  (0.2000, 1.1599),
  (0.2167, 1.1323),
  (0.2333, 1.1030),
  (0.2500, 1.0746),
  (0.2667, 1.0479),
  (0.2833, 1.0261),
  (0.3000, 1.0092),
  (0.3167, 0.9958),
  (0.3333, 0.9863),
  (0.3500, 0.9803),
  (0.3667, 0.9772),
  (0.3833, 0.9765),
  (0.4000, 0.9775),
  (0.4167, 0.9795),
  (0.4333, 0.9823),
];

const _dropOpacity = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 0.9770),
  (0.0333, 0.9080),
  (0.0500, 0.7910),
  (0.0667, 0.6810),
  (0.0833, 0.5700),
  (0.1000, 0.4640),
  (0.1167, 0.3670),
  (0.1333, 0.2980),
  (0.1500, 0.2230),
  (0.1667, 0.1490),
  (0.1833, 0.1000),
  (0.2000, 0.0610),
  (0.2167, 0.0320),
  (0.2333, 0.0110),
  (0.2667, -0.0130),
  (0.2833, -0.0200),
  (0.3000, -0.0230),
  (0.3167, -0.0240),
  (0.3333, -0.0230),
  (0.3500, -0.0210),
  (0.3667, -0.0190),
  (0.3833, -0.0170),
  (0.4000, -0.0140),
];

const _dropHeight = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0047),
  (0.0333, 1.0184),
  (0.0500, 1.0418),
  (0.0667, 1.0637),
  (0.0833, 1.0860),
  (0.1000, 1.1072),
  (0.1167, 1.1265),
  (0.1333, 1.1403),
  (0.1500, 1.1554),
  (0.1667, 1.1702),
  (0.1833, 1.1800),
  (0.2000, 1.1877),
  (0.2167, 1.1936),
  (0.2333, 1.1979),
  (0.2667, 1.2026),
  (0.2833, 1.2039),
  (0.3000, 1.2047),
  (0.3167, 1.2048),
  (0.3333, 1.2046),
  (0.3500, 1.2043),
  (0.3667, 1.2038),
  (0.3833, 1.2034),
  (0.4000, 1.2028),
];

const _addOpacity = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0230),
  (0.0333, 0.0920),
  (0.0500, 0.1880),
  (0.0667, 0.2960),
  (0.0833, 0.4300),
  (0.1000, 0.5360),
  (0.1167, 0.6330),
  (0.1333, 0.7020),
  (0.1500, 0.7770),
  (0.1667, 0.8400),
  (0.1833, 0.8910),
  (0.2000, 0.9390),
  (0.2167, 0.9680),
  (0.2333, 0.9890),
  (0.2500, 1.0000),
  (0.2667, 1.0000),
  (0.2833, 1.0000),
  (0.3000, 1.0000),
  (0.3167, 1.0000),
  (0.3333, 1.0000),
  (0.3500, 1.0000),
  (0.3667, 1.0000),
  (0.3833, 1.0000),
  (0.4000, 1.0000),
];

const _addHeight = <(double, double)>[
  (0.0000, 1.2000),
  (0.0167, 1.1953),
  (0.0333, 1.1816),
  (0.0500, 1.1624),
  (0.0667, 1.1407),
  (0.0833, 1.1140),
  (0.1000, 1.0928),
  (0.1167, 1.0735),
  (0.1333, 1.0597),
  (0.1500, 1.0446),
  (0.1667, 1.0320),
  (0.1833, 1.0217),
  (0.2000, 1.0123),
  (0.2167, 1.0064),
  (0.2333, 1.0021),
  (0.2500, 0.9991),
  (0.2667, 0.9974),
  (0.2833, 0.9961),
  (0.3000, 0.9954),
  (0.3167, 0.9952),
  (0.3333, 0.9954),
  (0.3500, 0.9957),
  (0.3667, 0.9962),
  (0.3833, 0.9966),
  (0.4000, 0.9972),
];

const _backInOpacity = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0920),
  (0.0500, 0.2090),
  (0.0667, 0.3190),
  (0.0833, 0.4300),
  (0.1000, 0.5360),
  (0.1167, 0.6330),
  (0.1333, 0.7020),
  (0.1500, 0.7770),
  (0.1667, 0.8510),
  (0.1833, 0.9000),
  (0.2000, 0.9390),
  (0.2167, 0.9680),
  (0.2333, 0.9890),
  (0.2500, 1.0000),
  (0.2667, 1.0000),
  (0.2833, 1.0000),
  (0.3000, 1.0000),
  (0.3167, 1.0000),
  (0.3333, 1.0000),
  (0.3500, 1.0000),
  (0.3667, 1.0000),
  (0.3833, 1.0000),
  (0.4000, 1.0000),
];

const _backInSize = <(double, double)>[
  (0.0000, 1.2000),
  (0.0333, 1.1816),
  (0.0500, 1.1582),
  (0.0667, 1.1362),
  (0.0833, 1.1140),
  (0.1000, 1.0928),
  (0.1167, 1.0735),
  (0.1333, 1.0597),
  (0.1500, 1.0446),
  (0.1667, 1.0298),
  (0.1833, 1.0200),
  (0.2000, 1.0123),
  (0.2167, 1.0064),
  (0.2333, 1.0021),
  (0.2500, 0.9991),
  (0.2667, 0.9974),
  (0.2833, 0.9961),
  (0.3000, 0.9953),
  (0.3167, 0.9952),
  (0.3333, 0.9954),
  (0.3500, 0.9957),
  (0.3667, 0.9962),
  (0.3833, 0.9966),
  (0.4000, 0.9972),
];

const _backOutOpacity = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 0.9770),
  (0.0333, 0.8900),
  (0.0500, 0.7910),
  (0.0667, 0.6810),
  (0.0833, 0.5700),
  (0.1000, 0.4640),
  (0.1167, 0.3670),
  (0.1333, 0.2980),
  (0.1500, 0.2230),
  (0.1667, 0.1490),
  (0.1833, 0.1000),
  (0.2000, 0.0610),
  (0.2167, 0.0320),
  (0.2333, 0.0110),
  (0.2667, -0.0130),
  (0.2833, -0.0200),
  (0.3000, -0.0230),
  (0.3167, -0.0240),
  (0.3333, -0.0230),
  (0.3500, -0.0210),
  (0.3667, -0.0190),
  (0.3833, -0.0170),
  (0.4000, -0.0140),
];

const _leadingWidth = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0000),
  (0.0500, 1.0370),
  (0.0667, 1.0740),
  (0.0833, 1.1134),
  (0.1000, 1.1501),
  (0.1167, 1.1861),
  (0.1333, 1.2079),
  (0.1500, 1.2198),
  (0.1667, 1.2235),
  (0.1833, 1.2110),
  (0.2000, 1.1872),
  (0.2167, 1.1567),
  (0.2333, 1.1165),
  (0.2500, 1.0837),
  (0.2833, 1.0323),
  (0.3000, 1.0100),
  (0.3167, 0.9926),
  (0.3333, 0.9798),
  (0.3500, 0.9715),
  (0.3667, 0.9663),
  (0.3833, 0.9654),
  (0.4000, 0.9663),
  (0.4167, 0.9690),
  (0.4333, 0.9729),
];

const _leadingHeight = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0000),
  (0.0500, 1.0370),
  (0.0667, 1.0740),
  (0.0833, 1.1134),
  (0.1000, 1.1501),
  (0.1167, 1.1861),
  (0.1333, 1.2031),
  (0.1500, 1.2003),
  (0.1667, 1.1874),
  (0.1833, 1.1651),
  (0.2000, 1.1375),
  (0.2167, 1.1079),
  (0.2333, 1.0735),
  (0.2500, 1.0517),
  (0.2833, 1.0117),
  (0.3000, 0.9976),
  (0.3167, 0.9875),
  (0.3333, 0.9811),
  (0.3500, 0.9776),
  (0.3667, 0.9766),
  (0.3833, 0.9774),
  (0.4000, 0.9792),
  (0.4167, 0.9819),
  (0.4333, 0.9849),
];

const _reducedIn = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0230),
  (0.0667, 0.1880),
  (0.0833, 0.2960),
  (0.1000, 0.4300),
  (0.1167, 0.5360),
  (0.1333, 0.6330),
  (0.1500, 0.7020),
  (0.1667, 0.7770),
  (0.1833, 0.8400),
  (0.2000, 0.8910),
  (0.2167, 0.9320),
  (0.2333, 0.9890),
  (0.2500, 0.9680),
  (0.2667, 1.0000),
  (0.2833, 1.0000),
  (0.3000, 1.0000),
  (0.3167, 1.0000),
  (0.3333, 1.0000),
];

const _reducedOut = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 0.9770),
  (0.0667, 0.8120),
  (0.0833, 0.7040),
  (0.1000, 0.5700),
  (0.1167, 0.4640),
  (0.1333, 0.3670),
  (0.1500, 0.2980),
  (0.1667, 0.2230),
  (0.1833, 0.1600),
  (0.2000, 0.1090),
  (0.2167, 0.0680),
  (0.2333, 0.0110),
  (0.2500, 0.0320),
  (0.2667, -0.0130),
  (0.2833, -0.0200),
  (0.3000, -0.0230),
  (0.3167, -0.0240),
  (0.3333, -0.0230),
  (0.3500, -0.0210),
  (0.3667, -0.0190),
  (0.3833, -0.0170),
  (0.4000, -0.0140),
];

const _reducedGrowCentre = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0080),
  (0.0667, 0.1750),
  (0.0833, 0.3080),
  (0.1000, 0.4208),
  (0.1167, 0.5284),
  (0.1333, 0.6209),
  (0.1500, 0.6922),
  (0.1667, 0.7699),
  (0.1833, 0.8349),
  (0.2000, 0.8911),
  (0.2167, 0.9385),
  (0.2333, 0.9678),
  (0.2500, 0.9893),
  (0.2667, 1.0044),
  (0.2833, 1.0128),
  (0.3000, 1.0194),
  (0.3167, 1.0229),
  (0.3333, 1.0239),
  (0.3500, 1.0231),
  (0.3667, 1.0213),
  (0.4000, 1.0189),
  (0.4167, 1.0141),
  (0.4333, 1.0115),
];

const _sameOutScale = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 0.9724),
  (0.0500, 0.9111),
  (0.0667, 0.8776),
  (0.0833, 0.8454),
  (0.1000, 0.8158),
  (0.1167, 0.7895),
  (0.1333, 0.7669),
  (0.1500, 0.7480),
  (0.1667, 0.7326),
  (0.1833, 0.7205),
  (0.2000, 0.7112),
  (0.2167, 0.7043),
  (0.2500, 0.6961),
  (0.2667, 0.6941),
  (0.2833, 0.6931),
  (0.3000, 0.6928),
  (0.3167, 0.6930),
  (0.3333, 0.6935),
];

const _sameOutOpacity = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 0.9080),
  (0.0500, 0.7040),
  (0.0667, 0.5920),
  (0.0833, 0.4850),
  (0.1000, 0.3860),
  (0.1167, 0.2980),
  (0.1333, 0.2230),
  (0.1500, 0.1600),
  (0.1667, 0.1090),
  (0.1833, 0.0680),
  (0.2000, 0.0370),
  (0.2167, 0.0140),
  (0.2500, -0.0130),
  (0.2667, -0.0200),
  (0.2833, -0.0230),
  (0.3000, -0.0240),
  (0.3167, -0.0230),
  (0.3333, -0.0220),
];

const _sameInScale = <(double, double)>[
  (0.0000, 0.7000),
  (0.0333, 0.7276),
  (0.0500, 0.7889),
  (0.0667, 0.8224),
  (0.0833, 0.8546),
  (0.1000, 0.8842),
  (0.1167, 0.9105),
  (0.1333, 0.9331),
  (0.1500, 0.9520),
  (0.1667, 0.9674),
  (0.1833, 0.9795),
  (0.2000, 0.9888),
  (0.2167, 0.9957),
  (0.2333, 1.0000),
  (0.2500, 1.0039),
  (0.2667, 1.0059),
  (0.2833, 1.0069),
  (0.3000, 1.0072),
  (0.3167, 1.0070),
  (0.3333, 1.0065),
  (0.3500, 1.0059),
  (0.3667, 1.0051),
  (0.3833, 1.0043),
  (0.4000, 1.0035),
  (0.4167, 1.0028),
  (0.4333, 1.0021),
];

const _sameInOpacity = <(double, double)>[
  (0.0000, 0.0000),
  (0.0167, 0.0000),
  (0.0333, 0.0920),
  (0.0500, 0.2960),
  (0.0667, 0.4080),
  (0.0833, 0.5150),
  (0.1000, 0.6140),
  (0.1167, 0.7020),
  (0.1333, 0.7770),
  (0.1500, 0.8400),
  (0.1667, 0.8910),
  (0.1833, 0.9320),
  (0.2000, 0.9630),
  (0.2167, 0.9860),
  (0.2333, 1.0000),
  (0.2500, 1.0000),
  (0.2667, 1.0000),
  (0.2833, 1.0000),
  (0.3000, 1.0000),
  (0.3167, 1.0000),
  (0.3333, 1.0000),
  (0.3500, 1.0000),
  (0.3667, 1.0000),
  (0.3833, 1.0000),
  (0.4000, 1.0000),
  (0.4167, 1.0000),
  (0.4333, 1.0000),
];

const _bottomSwapWidth = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0095),
  (0.0500, 1.0819),
  (0.0667, 1.1211),
  (0.0833, 1.1568),
  (0.1000, 1.1861),
  (0.1167, 1.2079),
  (0.1333, 1.2198),
  (0.1500, 1.2235),
  (0.1667, 1.2110),
  (0.1833, 1.1816),
  (0.2000, 1.1501),
  (0.2167, 1.1166),
  (0.2500, 1.0536),
  (0.2667, 1.0323),
  (0.2833, 1.0100),
  (0.3000, 0.9896),
  (0.3167, 0.9779),
  (0.3333, 0.9703),
  (0.3500, 0.9663),
  (0.3667, 0.9654),
  (0.3833, 0.9663),
  (0.4000, 0.9690),
  (0.4167, 0.9729),
  (0.4333, 0.9786),
];

const _bottomSwapHeight = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0000),
  (0.0333, 1.0095),
  (0.0500, 1.0819),
  (0.0667, 1.1211),
  (0.0833, 1.1568),
  (0.1000, 1.1861),
  (0.1167, 1.2031),
  (0.1333, 1.2003),
  (0.1500, 1.1874),
  (0.1667, 1.1651),
  (0.1833, 1.1316),
  (0.2000, 1.1020),
  (0.2167, 1.0735),
  (0.2500, 1.0292),
  (0.2667, 1.0117),
  (0.2833, 0.9976),
  (0.3000, 0.9860),
  (0.3167, 0.9801),
  (0.3333, 0.9772),
  (0.3500, 0.9766),
  (0.3667, 0.9774),
  (0.3833, 0.9792),
  (0.4000, 0.9819),
  (0.4167, 0.9849),
  (0.4333, 0.9889),
];

const _bottomDropOpacity = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 0.9240),
  (0.0333, 0.8330),
  (0.0500, 0.7260),
  (0.0667, 0.6140),
  (0.0833, 0.5060),
  (0.1000, 0.4050),
  (0.1167, 0.3150),
  (0.1333, 0.2370),
  (0.1500, 0.1720),
  (0.1667, 0.1180),
  (0.1833, 0.0760),
  (0.2000, 0.0430),
  (0.2167, 0.0180),
  (0.2333, 0.0010),
  (0.2500, -0.0110),
  (0.2667, -0.0180),
  (0.2833, -0.0220),
  (0.3000, -0.0240),
  (0.3333, -0.0220),
  (0.3500, -0.0200),
  (0.3667, -0.0170),
  (0.3833, -0.0150),
  (0.4000, -0.0120),
];

const _bottomDropSize = <(double, double)>[
  (0.0000, 1.0000),
  (0.0167, 1.0151),
  (0.0333, 1.0335),
  (0.0500, 1.0548),
  (0.0667, 1.0771),
  (0.0833, 1.0989),
  (0.1000, 1.1190),
  (0.1167, 1.1370),
  (0.1333, 1.1526),
  (0.1500, 1.1657),
  (0.1667, 1.1764),
  (0.1833, 1.1849),
  (0.2000, 1.1914),
  (0.2167, 1.1963),
  (0.2333, 1.1998),
  (0.2500, 1.2022),
  (0.2667, 1.2037),
  (0.2833, 1.2045),
  (0.3000, 1.2048),
  (0.3167, 1.2047),
  (0.3333, 1.2044),
  (0.3500, 1.2040),
  (0.3667, 1.2035),
  (0.3833, 1.2030),
  (0.4000, 1.2024),
];

const PrismToolbarFlightSlot _trailing = PrismToolbarFlightSlot.trailing;
const PrismToolbarFlightSlot _leading = PrismToolbarFlightSlot.leading;
const PrismToolbarFlightSlot _bottom = PrismToolbarFlightSlot.bottom;

PrismToolbarItem _item(String label, IconData symbol) =>
    PrismToolbarItem(label: label, icon: Icon(symbol), onPressed: () {});

PrismToolbarGroup _group(List<(String, IconData)> items) => PrismToolbarGroup(
  items: [for (final (label, symbol) in items) _item(label, symbol)],
);

const (String, IconData) _star = ('Star', CupertinoIcons.star);
const (String, IconData) _heart = ('Heart', CupertinoIcons.heart);
const (String, IconData) _bell = ('Bell', CupertinoIcons.bell);

PrismToolbarItem _bottomItem(
  String label,
  IconData symbol,
  PrismToolbarPlacement placement,
) => PrismToolbarItem(
  label: label,
  icon: Icon(symbol),
  placement: placement,
  onPressed: () {},
);

List<PrismToolbarContent> _bottomBar(IconData leading) => [
  _bottomItem('Files', leading, PrismToolbarPlacement.bottomLeading),
  _bottomItem(
    'Compose',
    CupertinoIcons.square_pencil,
    PrismToolbarPlacement.bottomTrailing,
  ),
];

Widget _page({
  List<PrismToolbarContent> toolbar = const [],
  bool close = false,
  Widget? bottomBar,
}) => PrismScaffold(
  title: const Text('Page'),
  bottomBar: bottomBar,
  toolbar: [
    if (close)
      PrismToolbarItem(
        label: 'Close',
        icon: const Icon(CupertinoIcons.xmark),
        placement: PrismToolbarPlacement.topLeading,
        onPressed: () {},
      ),
    ...toolbar,
  ],
  body: const SizedBox.expand(),
);

Finder _flight(PrismToolbarFlightSlot slot) => find.byKey(ValueKey(slot));

Finder _glass(PrismToolbarFlightSlot slot) =>
    find.descendant(of: _flight(slot), matching: find.byType(RawPrismSurface));

Finder _icon(PrismToolbarFlightSlot slot, IconData symbol) =>
    find.descendant(of: _flight(slot), matching: find.byIcon(symbol));

double _opacity(WidgetTester tester, Finder icon) => tester
    .widget<PrismContentPresence>(
      find
          .ancestor(of: icon, matching: find.byType(PrismContentPresence))
          .first,
    )
    .presence
    .clamp(0.0, 1.0);

double _glassOpacity(WidgetTester tester, Finder glass) =>
    PrismPresence.of(tester.element(glass));

Future<GlobalKey<NavigatorState>> _app(
  WidgetTester tester,
  Widget home, {
  bool reduced = false,
}) async {
  phone(tester);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(
      navigatorKey: navigator,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
  return navigator;
}

void _push(GlobalKey<NavigatorState> navigator, Widget page) => navigator
    .currentState!
    .push<void>(CupertinoPageRoute(builder: (_) => page));

typedef _Reading = Map<String, double>;

Future<Map<double, _Reading>> _record(
  WidgetTester tester,
  List<List<(double, double)>> tables,
  _Reading Function() read,
) async {
  final times = {
    for (final table in tables)
      for (final (time, _) in table) time,
  }.toList()..sort();
  await tester.pump();
  await tester.pump();
  var now = 0.0;
  final readings = <double, _Reading>{};
  for (final time in times) {
    if (time > now) {
      await tester.pump(Duration(microseconds: ((time - now) * 1e6).round()));
      now = time;
    }
    readings[time] = read();
  }
  return readings;
}

List<double> _read(
  List<(double, double)> table,
  Map<double, _Reading> readings,
  double Function(_Reading reading, double time) value,
) => [for (final (time, _) in table) value(readings[time]!, time)];

void _compare(
  String name,
  List<(double, double)> native,
  List<double> prism, {
  required double tolerance,
}) {
  var worst = 0.0;
  var at = 0.0;
  for (var i = 0; i < native.length; i++) {
    final error = (prism[i] - native[i].$2).abs();
    if (error > worst) {
      worst = error;
      at = native[i].$1;
    }
  }
  if (_report) {
    stdout.writeln(
      '$name: worst ${worst.toStringAsFixed(4)} at '
      '${(at * 1000).toStringAsFixed(0)} ms (tolerance $tolerance)',
    );
  }
  expect(
    worst,
    lessThanOrEqualTo(tolerance),
    reason: '$name differs from native by $worst at ${at * 1000} ms',
  );
}

void main() {
  testWidgets('swap: the shared capsule bulges and the glyphs cross at 0.2 '
      'scale on their own springs', (tester) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final fromWidth = tester.getSize(find.byType(RawPrismSurface).last).width;
    final heartRest = tester.getSize(find.byIcon(CupertinoIcons.heart)).width;
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
    );
    final readings = await _record(
      tester,
      [_swapHeight, _swapWidth, _swapOutScale, _swapOutOpacity, _swapInScale],
      () {
        final heart = _icon(_trailing, CupertinoIcons.heart);
        final bell = _icon(_trailing, CupertinoIcons.bell);
        final glass = tester.getRect(_glass(_trailing));
        final present = heart.evaluate().isNotEmpty;
        return {
          'width': glass.width,
          'height': glass.height,
          'heart': present ? tester.getRect(heart).width : 0,
          'heartOpacity': present ? _opacity(tester, heart) : 0,
          'bell': tester.getRect(bell).width,
          'bellOpacity': _opacity(tester, bell),
        };
      },
    );
    await tester.pumpAndSettle();
    final rest = tester.getSize(find.byType(RawPrismSurface).last);
    final bellRest = tester.getSize(find.byIcon(CupertinoIcons.bell)).width;
    _compare(
      'swap capsule height',
      _swapHeight,
      _read(_swapHeight, readings, (r, _) => r['height']! / rest.height),
      tolerance: .03,
    );
    _compare(
      'swap capsule width bulge',
      _swapWidth,
      _read(_swapWidth, readings, (r, time) {
        final base =
            fromWidth +
            (rest.width - fromWidth) * NativeMotion.barItemFrame.progress(time);
        return (r['width']! - base) / 16;
      }),
      tolerance: .15,
    );
    _compare(
      'swap outgoing glyph scale',
      _swapOutScale,
      _read(_swapOutScale, readings, (r, _) => r['heart']! / heartRest),
      tolerance: .05,
    );
    _compare(
      'swap outgoing glyph opacity',
      _swapOutOpacity,
      _read(_swapOutOpacity, readings, (r, _) => r['heartOpacity']!),
      tolerance: .05,
    );
    _compare(
      'swap incoming glyph scale',
      _swapInScale,
      _read(_swapInScale, readings, (r, _) => r['bell']! / bellRest),
      tolerance: .05,
    );
    _compare(
      'swap incoming glyph opacity',
      _swapInOpacity,
      _read(_swapInOpacity, readings, (r, _) => r['bellOpacity']!),
      tolerance: .05,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('grow: a capsule gains an item on the frame spring', (
    tester,
  ) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star]),
        ],
      ),
    );
    final from = tester.getRect(find.byType(RawPrismSurface).last);
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final readings = await _record(tester, [_growCentre, _growHeight], () {
      final glass = tester.getRect(_glass(_trailing));
      return {'centre': glass.center.dx, 'height': glass.height};
    });
    await tester.pumpAndSettle();
    final to = tester.getRect(find.byType(RawPrismSurface).last);
    _compare(
      'grow capsule centre',
      _growCentre,
      _read(
        _growCentre,
        readings,
        (r, _) =>
            (from.center.dx - r['centre']!) / (from.center.dx - to.center.dx),
      ),
      tolerance: .04,
    );
    _compare(
      'grow capsule height',
      _growHeight,
      _read(_growHeight, readings, (r, _) => r['height']! / to.height),
      tolerance: .05,
    );
  });

  testWidgets('drop and add: a capsule with no counterpart dematerializes '
      'and materializes in place', (tester) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final rest = tester.getRect(find.byType(RawPrismSurface).last);
    _push(navigator, _page());
    final dropping = await _record(tester, [_dropOpacity, _dropHeight], () {
      final glass = _glass(_trailing);
      final rect = tester.getRect(glass);
      expect(rect.center.dx, closeTo(rest.center.dx, .01));
      return {'opacity': _glassOpacity(tester, glass), 'height': rect.height};
    });
    _compare(
      'drop capsule opacity',
      _dropOpacity,
      _read(_dropOpacity, dropping, (r, _) => r['opacity']!),
      tolerance: .06,
    );
    _compare(
      'drop capsule height',
      _dropHeight,
      _read(_dropHeight, dropping, (r, _) => r['height']! / rest.height),
      tolerance: .02,
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    final empty = await _app(tester, _page());
    _push(
      empty,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final adding = await _record(tester, [_addOpacity, _addHeight], () {
      final glass = _glass(_trailing);
      final rect = tester.getRect(glass);
      expect(rect.center.dx, closeTo(rest.center.dx, .01));
      return {'opacity': _glassOpacity(tester, glass), 'height': rect.height};
    });
    _compare(
      'add capsule opacity',
      _addOpacity,
      _read(_addOpacity, adding, (r, _) => r['opacity']!),
      tolerance: .05,
    );
    _compare(
      'add capsule height',
      _addHeight,
      _read(_addHeight, adding, (r, _) => r['height']! / rest.height),
      tolerance: .02,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('the back button materializes on push and dematerializes on '
      'pop in place', (tester) async {
    final navigator = await _app(tester, _page());
    _push(navigator, _page());
    final appearing = await _record(tester, [_backInOpacity, _backInSize], () {
      final glass = _glass(_leading);
      return {
        'opacity': _glassOpacity(tester, glass),
        'width': tester.getSize(glass).width,
      };
    });
    await tester.pumpAndSettle();
    final rest = tester.getSize(find.byType(RawPrismSurface).first).width;
    _compare(
      'back button opacity on push',
      _backInOpacity,
      _read(_backInOpacity, appearing, (r, _) => r['opacity']!),
      tolerance: .06,
    );
    _compare(
      'back button size on push',
      _backInSize,
      _read(_backInSize, appearing, (r, _) => r['width']! / rest),
      tolerance: .02,
    );
    navigator.currentState!.pop();
    final leaving = await _record(tester, [_backOutOpacity], () {
      final glass = _glass(_leading);
      return {'opacity': _glassOpacity(tester, glass)};
    });
    _compare(
      'back button opacity on pop',
      _backOutOpacity,
      _read(_backOutOpacity, leaving, (r, _) => r['opacity']!),
      tolerance: .06,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('a leading item and the back button bulge one capsule', (
    tester,
  ) async {
    final navigator = await _app(tester, _page(close: true));
    final rest = tester.getSize(find.byType(RawPrismSurface).first);
    _push(navigator, _page());
    final readings = await _record(tester, [_leadingWidth, _leadingHeight], () {
      final glass = tester.getSize(_glass(_leading));
      return {'width': glass.width, 'height': glass.height};
    });
    _compare(
      'leading capsule width',
      _leadingWidth,
      _read(_leadingWidth, readings, (r, _) => r['width']! / rest.width),
      tolerance: .02,
    );
    _compare(
      'leading capsule height',
      _leadingHeight,
      _read(_leadingHeight, readings, (r, _) => r['height']! / rest.height),
      tolerance: .02,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Reduce Motion pins the items and cross-fades them at fixed '
      'size', (tester) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
      reduced: true,
    );
    final heartRest = tester.getRect(find.byIcon(CupertinoIcons.heart));
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
    );
    final readings = await _record(tester, [_reducedIn, _reducedOut], () {
      final heart = _icon(_trailing, CupertinoIcons.heart);
      final bell = _icon(_trailing, CupertinoIcons.bell);
      expect(tester.getSize(_glass(_trailing)).height, 44);
      expect(tester.getRect(heart).width, closeTo(heartRest.width, .01));
      expect(tester.getRect(bell).width, closeTo(heartRest.width, .01));
      return {'in': _opacity(tester, bell), 'out': _opacity(tester, heart)};
    });
    _compare(
      'reduced incoming opacity',
      _reducedIn,
      _read(_reducedIn, readings, (r, _) => r['in']!),
      tolerance: .1,
    );
    _compare(
      'reduced outgoing opacity',
      _reducedOut,
      _read(_reducedOut, readings, (r, _) => r['out']!),
      tolerance: .1,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('an identical item shows no change', (tester) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star]),
        ],
      ),
    );
    final glass = tester.getRect(find.byType(RawPrismSurface).last);
    final star = tester.getRect(find.byIcon(CupertinoIcons.star));
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star]),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    for (var frame = 0; frame < 28; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      final flying = _icon(_trailing, CupertinoIcons.star);
      if (flying.evaluate().isEmpty) break;
      expect(tester.getRect(_glass(_trailing)), glass);
      expect(tester.getRect(flying), star);
      expect(_opacity(tester, flying), 1);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('a longer route does not stretch the morph', (tester) async {
    Future<List<double>> run(Duration duration) async {
      final navigator = await _app(
        tester,
        _page(
          toolbar: [
            _group([_star, _heart]),
          ],
        ),
      );
      navigator.currentState!.push<void>(
        PageRouteBuilder(
          transitionDuration: duration,
          pageBuilder: (_, _, _) => _page(
            toolbar: [
              _group([_star, _bell]),
            ],
          ),
          transitionsBuilder: (_, animation, secondary, child) =>
              CupertinoPageTransition(
                primaryRouteAnimation: animation,
                secondaryRouteAnimation: secondary,
                linearTransition: false,
                child: child,
              ),
        ),
      );
      final readings = await _record(tester, [_swapInOpacity], () {
        final glass = tester.getRect(_glass(_trailing));
        return {
          'bell': _opacity(tester, _icon(_trailing, CupertinoIcons.bell)),
          'height': glass.height,
        };
      });
      await tester.pumpAndSettle();
      return [
        for (final (time, _) in _swapInOpacity)
          if (time < .3) ...[
            readings[time]!['bell']!,
            readings[time]!['height']!,
          ],
      ];
    }

    final short = await run(const Duration(milliseconds: 500));
    final long = await run(const Duration(milliseconds: 1200));
    for (var i = 0; i < short.length; i++) {
      expect(long[i], closeTo(short[i], 1e-6));
    }
  });

  testWidgets('every frame keeps one capsule per item, fades smoothly and '
      'hands off to the resting bar without a jump', (tester) async {
    Future<void> check(
      Widget from,
      Widget to,
      List<IconData> symbols, {
      required PrismToolbarFlightSlot slot,
      Duration? duration,
    }) async {
      final navigator = await _app(tester, from);
      for (final pop in [false, true]) {
        if (pop) {
          navigator.currentState!.pop();
        } else if (duration == null) {
          _push(navigator, to);
        } else {
          navigator.currentState!.push<void>(
            PageRouteBuilder(
              transitionDuration: duration,
              reverseTransitionDuration: duration,
              pageBuilder: (_, _, _) => to,
              transitionsBuilder: (_, animation, secondary, child) =>
                  CupertinoPageTransition(
                    primaryRouteAnimation: animation.drive(
                      CurveTween(curve: Curves.easeOutCubic),
                    ),
                    secondaryRouteAnimation: secondary,
                    linearTransition: true,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: child,
                    ),
                  ),
            ),
          );
        }
        await tester.pump();
        await tester.pump();
        final opacities = <IconData, double>{};
        Rect? lastGlass;
        final lastGlyphs = <IconData, Rect>{};
        int? count;
        for (var frame = 0; frame < 90; frame++) {
          await tester.pump(const Duration(microseconds: 16667));
          final glass = _glass(slot);
          if (_flight(slot).evaluate().isEmpty) break;
          count ??= glass.evaluate().length;
          expect(glass.evaluate().length, count, reason: 'frame $frame');
          final rects = [
            for (final element in glass.evaluate())
              tester.getRect(find.byElementPredicate((e) => e == element)),
          ];
          for (var a = 0; a < rects.length; a++) {
            for (var b = a + 1; b < rects.length; b++) {
              final overlap = rects[a].intersect(rects[b]);
              expect(
                overlap.width <= 0 || overlap.height <= 0,
                isTrue,
                reason: 'glass stacked at frame $frame',
              );
            }
          }
          if (rects.length == 1) lastGlass = rects.single;
          for (final symbol in symbols) {
            final icon = _icon(slot, symbol);
            for (final element in icon.evaluate()) {
              final one = find.byElementPredicate((e) => e == element);
              final opacity = _opacity(tester, one);
              final previous = opacities[symbol];
              if (previous != null) {
                expect(
                  (opacity - previous).abs(),
                  lessThan(.25),
                  reason: '$symbol jumps at frame $frame',
                );
              }
              opacities[symbol] = opacity;
              if (opacity > .99) lastGlyphs[symbol] = tester.getRect(one);
            }
          }
        }
        expect(_flight(slot), findsNothing, reason: 'the flight ends');
        if (lastGlass != null) {
          final resting = tester.getRect(
            slot == _leading
                ? find.byType(RawPrismSurface).first
                : find.byType(RawPrismSurface).last,
          );
          expect(
            (resting.center - lastGlass.center).distance,
            lessThan(1.5),
            reason: 'capsule hand-off',
          );
          expect((resting.width - lastGlass.width).abs(), lessThan(1.5));
          expect((resting.height - lastGlass.height).abs(), lessThan(1.5));
        }
        for (final MapEntry(key: symbol, value: rect) in lastGlyphs.entries) {
          final resting = find.byIcon(symbol);
          if (resting.evaluate().isEmpty) continue;
          expect(
            (tester.getRect(resting.last).center - rect.center).distance,
            lessThan(1.5),
            reason: '$symbol hand-off',
          );
        }
        await tester.pumpAndSettle();
      }
    }

    const icons = [
      CupertinoIcons.star,
      CupertinoIcons.heart,
      CupertinoIcons.bell,
    ];
    await check(
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
      icons,
      slot: _trailing,
    );
    await check(
      _page(
        toolbar: [
          _group([_star]),
        ],
      ),
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
      icons,
      slot: _trailing,
    );
    for (final duration in const [
      Duration(milliseconds: 150),
      Duration.zero,
      Duration(milliseconds: 1200),
    ]) {
      await check(
        _page(
          toolbar: [
            _group([_star]),
          ],
        ),
        _page(
          toolbar: [
            _group([_star, _heart]),
          ],
        ),
        icons,
        slot: _trailing,
        duration: duration,
      );
    }
    await check(_page(close: true), _page(), const [
      CupertinoIcons.xmark,
      CupertinoIcons.chevron_back,
    ], slot: _leading);
    await check(
      _page(toolbar: _bottomBar(CupertinoIcons.folder)),
      _page(toolbar: _bottomBar(CupertinoIcons.trash)),
      const [CupertinoIcons.folder, CupertinoIcons.trash],
      slot: _bottom,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a push interrupted by a pop turns back without a jump', (
    tester,
  ) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final rest = tester.getRect(find.byType(RawPrismSurface).last);
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    Rect? glass;
    double? heart;
    for (var frame = 0; frame < 60; frame++) {
      if (frame == 8) navigator.currentState!.pop();
      await tester.pump(const Duration(microseconds: 16667));
      if (_flight(_trailing).evaluate().isEmpty) break;
      final rect = tester.getRect(_glass(_trailing));
      final icon = _icon(_trailing, CupertinoIcons.heart);
      final opacity = icon.evaluate().isEmpty ? 0.0 : _opacity(tester, icon);
      if (glass != null) {
        expect((rect.height - glass.height).abs(), lessThan(3));
        expect((rect.width - glass.width).abs(), lessThan(5));
        expect((opacity - heart!).abs(), lessThan(.25));
      }
      glass = rect;
      heart = opacity;
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(RawPrismSurface).last), rest);
    expect(
      (tester.getRect(find.byType(RawPrismSurface).last).center - glass!.center)
          .distance,
      lessThan(1.5),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduce Motion springs a width change without a bulge', (
    tester,
  ) async {
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          _group([_star]),
        ],
      ),
      reduced: true,
    );
    final from = tester.getRect(find.byType(RawPrismSurface).last);
    final star = tester.getSize(find.byIcon(CupertinoIcons.star));
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _heart]),
        ],
      ),
    );
    final readings = await _record(tester, [_reducedGrowCentre], () {
      final glass = tester.getRect(_glass(_trailing));
      expect(glass.height, from.height);
      expect(
        tester.getRect(_icon(_trailing, CupertinoIcons.star)).width,
        closeTo(star.width, .01),
      );
      return {'centre': glass.center.dx};
    });
    await tester.pumpAndSettle();
    final to = tester.getRect(find.byType(RawPrismSurface).last);
    _compare(
      'reduced grow capsule centre',
      _reducedGrowCentre,
      _read(
        _reducedGrowCentre,
        readings,
        (r, _) =>
            (from.center.dx - r['centre']!) / (from.center.dx - to.center.dx),
      ),
      tolerance: .06,
    );
  });

  testWidgets('an identical bottom item cross-fades its glyph at 0.7 scale '
      'in a capsule that stays', (tester) async {
    final navigator = await _app(
      tester,
      _page(toolbar: _bottomBar(CupertinoIcons.folder)),
    );
    final folder = tester.getRect(find.byIcon(CupertinoIcons.folder));
    final capsules = [
      for (final element in find.byType(RawPrismSurface).evaluate())
        tester.getRect(find.byElementPredicate((e) => e == element)),
    ].where((rect) => rect.top > 600).toList();
    _push(navigator, _page(toolbar: _bottomBar(CupertinoIcons.folder)));
    final readings = await _record(
      tester,
      [_sameOutScale, _sameOutOpacity, _sameInScale, _sameInOpacity],
      () {
        final glass = _glass(_bottom);
        expect(glass, findsNWidgets(capsules.length));
        for (final element in glass.evaluate()) {
          final rect = tester.getRect(
            find.byElementPredicate((e) => e == element),
          );
          expect(capsules, contains(rect));
        }
        final icons = _icon(_bottom, CupertinoIcons.folder);
        expect(icons, findsNWidgets(2));
        final old = icons.first;
        final next = icons.last;
        expect((tester.getCenter(old) - folder.center).distance, lessThan(.01));
        expect(
          (tester.getCenter(next) - folder.center).distance,
          lessThan(.01),
        );
        return {
          'out': tester.getRect(old).width / folder.width,
          'outOpacity': _opacity(tester, old),
          'in': tester.getRect(next).width / folder.width,
          'inOpacity': _opacity(tester, next),
        };
      },
    );
    _compare(
      'same bottom glyph out scale',
      _sameOutScale,
      _read(_sameOutScale, readings, (r, _) => r['out']!),
      tolerance: .03,
    );
    _compare(
      'same bottom glyph out opacity',
      _sameOutOpacity,
      _read(_sameOutOpacity, readings, (r, _) => r['outOpacity']!),
      tolerance: .06,
    );
    _compare(
      'same bottom glyph in scale',
      _sameInScale,
      _read(_sameInScale, readings, (r, _) => r['in']!),
      tolerance: .03,
    );
    _compare(
      'same bottom glyph in opacity',
      _sameInOpacity,
      _read(_sameInOpacity, readings, (r, _) => r['inOpacity']!),
      tolerance: .06,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a changed bottom item bulges its capsule and swaps glyphs at '
      '0.2 scale', (tester) async {
    final navigator = await _app(
      tester,
      _page(toolbar: _bottomBar(CupertinoIcons.folder)),
    );
    final rest = tester.getRect(
      find.ancestor(
        of: find.byIcon(CupertinoIcons.folder),
        matching: find.byType(RawPrismSurface),
      ),
    );
    _push(navigator, _page(toolbar: _bottomBar(CupertinoIcons.trash)));
    final readings = await _record(
      tester,
      [_bottomSwapWidth, _bottomSwapHeight],
      () {
        final glass = _glass(_bottom).evaluate().map(
          (element) =>
              tester.getRect(find.byElementPredicate((e) => e == element)),
        );
        final leading = glass.reduce((a, b) => a.left < b.left ? a : b);
        expect(leading.center.dx, closeTo(rest.center.dx, .01));
        final trash = _icon(_bottom, CupertinoIcons.trash);
        expect(tester.getRect(trash).width, lessThanOrEqualTo(30));
        return {'width': leading.width, 'height': leading.height};
      },
    );
    _compare(
      'bottom swap capsule width',
      _bottomSwapWidth,
      _read(_bottomSwapWidth, readings, (r, _) => r['width']! / rest.width),
      tolerance: .06,
    );
    _compare(
      'bottom swap capsule height',
      _bottomSwapHeight,
      _read(_bottomSwapHeight, readings, (r, _) => r['height']! / rest.height),
      tolerance: .06,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bottom bar on one page only dematerializes and '
      'materializes in place', (tester) async {
    final navigator = await _app(
      tester,
      _page(toolbar: _bottomBar(CupertinoIcons.folder)),
    );
    final rest = tester.getRect(
      find.ancestor(
        of: find.byIcon(CupertinoIcons.folder),
        matching: find.byType(RawPrismSurface),
      ),
    );
    _push(navigator, _page());
    final readings = await _record(
      tester,
      [_bottomDropOpacity, _bottomDropSize],
      () {
        final glass = _glass(_bottom)
            .evaluate()
            .map((element) => find.byElementPredicate((e) => e == element));
        final first = glass.reduce(
          (a, b) => tester.getRect(a).left < tester.getRect(b).left ? a : b,
        );
        final rect = tester.getRect(first);
        expect(rect.center.dx, closeTo(rest.center.dx, .01));
        expect(rect.center.dy, closeTo(rest.center.dy, .01));
        expect(_icon(_bottom, CupertinoIcons.folder), findsOneWidget);
        return {'opacity': _glassOpacity(tester, first), 'size': rect.width};
      },
    );
    _compare(
      'bottom drop opacity',
      _bottomDropOpacity,
      _read(_bottomDropOpacity, readings, (r, _) => r['opacity']!),
      tolerance: .06,
    );
    _compare(
      'bottom drop size',
      _bottomDropSize,
      _read(_bottomDropSize, readings, (r, _) => r['size']! / rest.width),
      tolerance: .03,
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final rect = tester.getRect(
      _glass(_bottom)
          .evaluate()
          .map((element) => find.byElementPredicate((e) => e == element))
          .reduce(
            (a, b) => tester.getRect(a).left < tester.getRect(b).left ? a : b,
          ),
    );
    expect(rect.center.dx, closeTo(rest.center.dx, .01));
    expect(rect.width, greaterThan(rest.width));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(
        find.ancestor(
          of: find.byIcon(CupertinoIcons.folder),
          matching: find.byType(RawPrismSurface),
        ),
      ),
      rest,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a toolbar bottom bar flies and other content slides', (
    tester,
  ) async {
    Widget toolbar(IconData symbol) =>
        _page(bottomBar: PrismToolbar.group(items: [_item('Files', symbol)]));
    final navigator = await _app(tester, toolbar(CupertinoIcons.folder));
    _push(navigator, toolbar(CupertinoIcons.trash));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_icon(_bottom, CupertinoIcons.folder), findsOneWidget);
    expect(_icon(_bottom, CupertinoIcons.trash), findsOneWidget);
    await tester.pumpAndSettle();

    final custom = await _app(
      tester,
      _page(bottomBar: const SizedBox(height: 40, child: Text('A'))),
    );
    _push(
      custom,
      _page(bottomBar: const SizedBox(height: 40, child: Text('B'))),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_flight(_bottom), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is Hero && w.tag == _bottom),
      findsNothing,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page without a bottom bar keeps its insets with the flight '
      'anchor', (tester) async {
    late EdgeInsets padding;
    await _app(
      tester,
      PrismScaffold(
        title: const Text('Page'),
        body: Builder(
          builder: (context) {
            padding = MediaQuery.paddingOf(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    expect(
      find.byWidgetPredicate((w) => w is Hero && w.tag == _bottom),
      findsOneWidget,
    );
    expect(padding.bottom, 34);
  });

  testWidgets('Reduce Motion cross-fades an identical bottom item at fixed '
      'size', (tester) async {
    final navigator = await _app(
      tester,
      _page(toolbar: _bottomBar(CupertinoIcons.folder)),
      reduced: true,
    );
    final folder = tester.getRect(find.byIcon(CupertinoIcons.folder));
    _push(navigator, _page(toolbar: _bottomBar(CupertinoIcons.folder)));
    await tester.pump();
    await tester.pump();
    double? last;
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      final icons = _icon(_bottom, CupertinoIcons.folder);
      if (icons.evaluate().isEmpty) break;
      for (final element in icons.evaluate()) {
        expect(
          tester.getRect(find.byElementPredicate((e) => e == element)),
          folder,
        );
      }
      final incoming = _opacity(tester, icons.last);
      if (last != null) expect(incoming, greaterThanOrEqualTo(last - 1e-9));
      last = incoming;
    }
    await tester.pumpAndSettle();
  });

  testWidgets('the morph finishes over the resting bar after the route, which '
      'stays tappable, and gives way to the next push', (tester) async {
    var taps = 0;
    final navigator = await _app(
      tester,
      _page(
        toolbar: [
          PrismToolbarGroup(
            items: [
              PrismToolbarItem(
                label: 'Star',
                icon: const Icon(CupertinoIcons.star),
                onPressed: () => taps++,
              ),
              _item(_heart.$1, _heart.$2),
            ],
          ),
        ],
      ),
    );
    final star = tester.getCenter(find.byIcon(CupertinoIcons.star));
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    expect(navigator.currentState!.canPop(), isFalse);
    expect(_flight(_trailing), findsOneWidget, reason: 'the morph continues');
    expect(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is Hero && w.tag == _trailing),
        matching: find.byWidgetPredicate((w) => w is Visibility && !w.visible),
      ),
      findsOneWidget,
      reason: 'the resting bar is covered while the morph finishes',
    );
    await tester.tapAt(star);
    expect(taps, 1);
    _push(
      navigator,
      _page(
        toolbar: [
          _group([_star, _bell]),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (w) => w is PrismGroup && w.key == const ValueKey(_trailing),
      ),
      findsOneWidget,
      reason: 'the old morph gives way to the new flight',
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
