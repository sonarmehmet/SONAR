// Renkler shared/design-tokens.json dosyasından gelir; kodda sabit renk yok.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Tokens {
  Tokens(Map<String, dynamic> json)
      : _color = (json['color'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as String)),
        radiusSm = (json['radius']['sm'] as num).toDouble(),
        radiusMd = (json['radius']['md'] as num).toDouble();

  final Map<String, String> _color;
  final double radiusSm;
  final double radiusMd;

  static late Tokens instance;

  static Future<void> load([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString('assets/design-tokens.json');
    instance = Tokens(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Color parseHex(String hex) {
    final h = hex.replaceFirst('#', '');
    return Color(int.parse(h.length == 6 ? 'FF$h' : h, radix: 16));
  }

  Color color(String name) {
    final hex = _color[name];
    if (hex == null) throw ArgumentError('Bilinmeyen renk tokeni: $name');
    return parseHex(hex);
  }

  ThemeData theme() {
    final scheme = ColorScheme.dark(
      surface: color('surface'),
      primary: color('accent'),
      onPrimary: color('bg'),
      secondary: color('accentDim'),
      error: color('danger'),
      onSurface: color('text'),
      outline: color('line'),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: color('bg'),
      canvasColor: color('surface'),
      dividerColor: color('line'),
      appBarTheme: AppBarTheme(
        backgroundColor: color('surface'),
        foregroundColor: color('text'),
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: color('surface'),
        indicatorColor: color('accentDim'),
      ),
      cardTheme: CardThemeData(
        color: color('surfaceAlt'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: color('line')),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSm)),
      ),
    );
  }
}
