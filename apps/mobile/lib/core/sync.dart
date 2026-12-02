// Senkron adaptörü sınırı (docs/01 K1; web: apps/web/src/core/sync.ts ile aynı sözleşme).
// Yerel (SharedPreferences) ve bulut (cloud_adapter.dart) adaptörleri uygular.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'validate.dart';

enum SyncStatus { idle, pending, error }

/// Uzak veri okunamadı ya da şemaya uymuyor. Depo bunu görünce yazmaları engeller
/// (yerel veri, bozuk/okunamayan uzak verinin üzerine yazılmaz).
class InvalidRemoteData implements Exception {
  const InvalidRemoteData([this.detail]);

  final String? detail;

  @override
  String toString() => 'InvalidRemoteData${detail == null ? '' : ': $detail'}';
}

abstract class SyncAdapter {
  String get label;

  /// Kayıt yoksa null. Okunamıyor/geçersizse [InvalidRemoteData] fırlatır.
  Future<SonarData?> load();
  Future<void> save(SonarData data);

  /// Uzak değişiklikleri bildirir; kendi yazmalarının yankısını BİLDİRMEZ.
  /// Dinlemeyi bırakan işlevi döner; desteklemeyen adaptör null döner.
  void Function()? subscribe(void Function(SonarData data) cb) => null;

  SyncStatus get status => SyncStatus.idle;

  void Function() onStatus(void Function(SyncStatus s) cb) => () {};

  /// Depo, uzak veriyi geçersiz bulduğunda çağırır.
  void reportInvalid() {}
}

/// Web'deki `sonar.data.v1` anahtarıyla aynı veriyi (JSON) bu cihazda saklar.
class LocalAdapter extends SyncAdapter {
  static const String key = 'sonar.data.v1';

  @override
  String get label => 'local';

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
class MemoryAdapter extends SyncAdapter {
  MemoryAdapter([this.stored]);

  SonarData? stored;
  int saveCount = 0;

  @override
  String get label => 'memory';

  @override
  Future<SonarData?> load() async => stored;

  @override
  Future<void> save(SonarData data) async {
    stored = data;
    saveCount++;
  }
}
