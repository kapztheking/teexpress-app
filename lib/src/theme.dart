import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Colours taken from the Tee Xpress wordmark and the live storefront theme.
class Brand {
  static const ink = Color(0xFF141414);
  static const red = Color(0xFFE10614);
  static const blue = Color(0xFF0098E0);
  static const paper = Color(0xFFF4F1EC);
  static const card = Color(0xFFFFFFFF);
  static const muted = Color(0xFF6E6A64);
  static const line = Color(0xFFE4DFD6);
  static const cream = Color(0xFFFDF1E0);
  static const ok = Color(0xFF1F7A4D);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Brand.paper,
    fontFamily: 'Outfit',
    colorScheme: const ColorScheme.light(
      primary: Brand.red,
      onPrimary: Colors.white,
      secondary: Brand.blue,
      surface: Brand.card,
      onSurface: Brand.ink,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    platform: TargetPlatform.iOS,
    textTheme: base.textTheme.apply(bodyColor: Brand.ink, displayColor: Brand.ink, fontFamily: 'Outfit'),
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.card,
      foregroundColor: Brand.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    // iOS is the platform above, so page changes use the cupertino transition.
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

Color? swatchFor(String name) {
  const named = <String, Color>{
    'acid black': Color(0xFF1A1A1A),
    'faded black': Color(0xFF2A2A2A),
    'indigo blue': Color(0xFF2C3E86),
    'petrol blue': Color(0xFF1F5C6B),
    'pine green': Color(0xFF1F4D3A),
    'rainforest': Color(0xFF3E6B45),
    'charcoal': Color(0xFF3A3A3A),
    'chocolate': Color(0xFF5A3826),
    'carbon': Color(0xFF2A2A2A),
    'natural': Color(0xFFE7D7C3),
    'cream': Color(0xFFF3E6D0),
    'stone': Color(0xFFC8BBA8),
    'ecru': Color(0xFFF0E6D4),
    'khaki': Color(0xFF8A7A4A),
    'olive': Color(0xFF6B6A32),
    'maroon': Color(0xFF6E2430),
    'navy': Color(0xFF1C2C4C),
    'black': Color(0xFF161616),
    'white': Color(0xFFF7F7F7),
    'green': Color(0xFF2E6B45),
    'blue': Color(0xFF1E5AA8),
    'red': Color(0xFFB42318),
    'grey': Color(0xFF8A8A8A),
    'gray': Color(0xFF8A8A8A),
    'pink': Color(0xFFE7A3B5),
    'yellow': Color(0xFFE2B340),
    'orange': Color(0xFFE07A2F),
    'purple': Color(0xFF6A3D7A),
    'sand': Color(0xFFD9C7A6),
    'brown': Color(0xFF6B4A32),
  };
  final lower = name.toLowerCase();
  final keys = named.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  for (final key in keys) {
    if (lower.contains(key)) return named[key];
  }
  return null;
}
