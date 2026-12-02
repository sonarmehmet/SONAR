// assets/ içindeki kopyalar shared/ ile aynı olmalı (tool/sync_shared.sh) ve tokenlar yüklenebilmeli.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonar_mobile/core/tokens.dart';

void main() {
  test('l10n ve token kopyaları shared/ ile aynı', () {
    expect(
      File('assets/l10n/tr.json').readAsStringSync(),
      File('../../shared/l10n/tr.json').readAsStringSync(),
    );
    expect(
      File('assets/design-tokens.json').readAsStringSync(),
      File('../../shared/design-tokens.json').readAsStringSync(),
    );
  });

  test('mobil l10n anahtarları ortak anahtarlarla çakışmaz', () {
    final shared = jsonDecode(File('assets/l10n/tr.json').readAsStringSync()) as Map<String, dynamic>;
    final mobile = jsonDecode(File('assets/l10n/mobile.tr.json').readAsStringSync()) as Map<String, dynamic>;
    expect(mobile.keys.toSet().intersection(shared.keys.toSet()), isEmpty);
  });

  test('tokenlar renge çevrilir ve tema üretilir', () {
    final tk = Tokens(jsonDecode(File('assets/design-tokens.json').readAsStringSync()) as Map<String, dynamic>);
    expect(tk.color('accent').toARGB32(), 0xFF2ECC71);
    expect(() => tk.color('yok'), throwsArgumentError);
    expect(tk.theme().useMaterial3, isTrue);
  });
}
