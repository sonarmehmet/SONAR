// Senkron adaptörü sınırı (docs/01 K1). Şimdi yalnız yerel adaptör vardır;
// bulut adaptörü aynı arayüzü uygulayacak.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'validate.dart';

abstract class SyncAdapter {
  String get label;
  Future<SonarData?> load();
  Future<void> save(SonarData data);

  /// Uzaktan değişiklik dinleme (yerel adaptörde yok).
  Stream<SonarData>? get changes => null;
}

/// Web'deki `sonar.data.v1` anahtarıyla aynı veriyi (JSON) bu cihazda saklar.
class LocalAdapter implements SyncAdapter {
  static const String key = 'sonar.data.v1';

  @override
  String get label => 'local';

  @override
  Stream<SonarData>? get changes => null;

  @override
  Future<SonarData?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final json = jsonDecode(raw);
      if (validateData(json).isNotEmpty) return null;
      return SonarData.fromJson(json as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(SonarData data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(data.toJson()));
    } catch (_) {
      // depolama kapalı olabilir
    }
  }
}

/// Testler için bellek içi adaptör.
class MemoryAdapter implements SyncAdapter {
  MemoryAdapter([this.stored]);

  SonarData? stored;
  int saveCount = 0;

  @override
  String get label => 'memory';

  @override
  Stream<SonarData>? get changes => null;

  @override
  Future<SonarData?> load() async => stored;

  @override
  Future<void> save(SonarData data) async {
    stored = data;
    saveCount++;
  }
}
