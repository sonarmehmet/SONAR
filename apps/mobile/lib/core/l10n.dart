// Metinler shared/l10n/tr.json (+ mobil ek anahtarlar assets/l10n/mobile.tr.json) dosyalarından gelir.
import 'dart:convert';

import 'package:flutter/services.dart';

class L10n {
  L10n(this._table);

  final Map<String, String> _table;

  static L10n instance = L10n({});

  static Future<void> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final table = <String, String>{};
    for (final path in ['assets/l10n/tr.json', 'assets/l10n/mobile.tr.json']) {
      final raw = jsonDecode(await b.loadString(path)) as Map<String, dynamic>;
      raw.forEach((k, v) => table[k] = v as String);
    }
    instance = L10n(table);
  }

  String call(String key, [Map<String, String>? vars]) {
    var s = _table[key];
    if (s == null) return key;
    vars?.forEach((k, v) => s = s!.replaceAll('{$k}', v));
    return s!;
  }
}

/// Kısayol: t('btn.save'), t('warn.overflow', {'names': 'A, B'}).
String t(String key, [Map<String, String>? vars]) => L10n.instance(key, vars);
