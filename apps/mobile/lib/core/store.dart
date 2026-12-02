// Depo: apps/web/src/core/store.ts ile aynı kurallar.
// - Ekle/güncelle sonrası veri doğrulanır; geçersizse reddedilir.
// - Silme, bağlı kayıt varken engellenir (değişmez kural 11).
// - Hata anahtarı (l10n) döner, başarıda null.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'sync.dart';
import 'validate.dart';

String makeId(String prefix) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final r = Random();
  final rand = List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  return '$prefix-$rand';
}

class Store extends ChangeNotifier {
  Store(this._adapter, {SonarData? initial, DateTime Function()? clock})
      : _data = initial ?? SonarData.empty(),
        _clock = clock ?? DateTime.now;

  final SyncAdapter _adapter;
  final DateTime Function() _clock;
  SonarData _data;
  void Function()? _unsubRemote;

  /// Uzak veri okunamadı/geçersizse true: yazmalar, verinin üzerine yazılmasın diye engellenir
  /// (içe aktarma [replaceAll] hariç, o bilinçli bir kurtarmadır).
  bool _blocked = false;
  bool get blocked => _blocked;

  SonarData get data => _data;
  SyncAdapter get adapter => _adapter;
  String get adapterLabel => _adapter.label;

  /// Yükler ve uzak değişikliklere abone olur. [fallback]: kaynakta hiç kayıt yoksa (null)
  /// oradaki geçerli veri (ör. yerel kayıt) ilk kez yüklenir ve kaynağa yazılır.
  Future<void> init({SyncAdapter? fallback}) async {
    SonarData? loaded;
    try {
      loaded = await _adapter.load();
    } catch (_) {
      // Okunamadı (bozuk veri ya da bağlantı yok): üzerine yazmamak için yazmaları kapat.
      _blocked = true;
      _adapter.reportInvalid();
      notifyListeners();
      return;
    }
    if (loaded != null) {
      if (validateData(loaded.toJson()).isEmpty) {
        _commit(loaded, persist: false);
      } else {
        _blocked = true;
        _adapter.reportInvalid();
        notifyListeners();
      }
    } else if (fallback != null) {
      final local = await fallback.load();
      if (local != null && validateData(local.toJson()).isEmpty && local.floors.isNotEmpty) {
        _commit(local);
      }
    }
    _unsubRemote = _adapter.subscribe((remote) {
      if (validateData(remote.toJson()).isNotEmpty) {
        _adapter.reportInvalid();
        return;
      }
      _commit(remote, persist: false);
    });
  }

  @override
  void dispose() {
    _unsubRemote?.call();
    _unsubRemote = null;
    super.dispose();
  }

  void _commit(SonarData next, {bool persist = true}) {
    _data = next;
    if (persist) _adapter.save(next);
    notifyListeners();
  }

  /// Geçerliyse kaydeder; geçersizse l10n hata anahtarı döner.
  String? _tryCommit(SonarData candidate) {
    if (_blocked) return 'err.sync_blocked';
    if (validateData(candidate.toJson()).isNotEmpty) return 'err.import_invalid';
    _commit(candidate);
    return null;
  }

  List<T> _upsert<T>(List<T> list, T item, String Function(T) idOf) {
    final id = idOf(item);
    return list.any((x) => idOf(x) == id)
        ? [for (final x in list) idOf(x) == id ? item : x]
        : [...list, item];
  }

  String? upsertFloor(Floor f) => _tryCommit(_data.copyWith(floors: _upsert(_data.floors, f, (x) => x.id)));

  String? upsertDepartment(Department d) =>
      _tryCommit(_data.copyWith(departments: _upsert(_data.departments, d, (x) => x.id)));

  String? upsertRoom(Room r) => _tryCommit(_data.copyWith(rooms: _upsert(_data.rooms, r, (x) => x.id)));

  String? upsertStaff(Staff s) => _tryCommit(_data.copyWith(staff: _upsert(_data.staff, s, (x) => x.id)));

  String? upsertAppLink(AppLink a) =>
      _tryCommit(_data.copyWith(appLinks: _upsert(_data.appLinks, a, (x) => x.id)));

  /// Silme; bağlı kayıt varsa engellenir.
  String? remove(Collection col, String id) {
    if (_blocked) return 'err.sync_blocked';
    final d = _data;
    switch (col) {
      case Collection.floors:
        if (d.departments.any((x) => x.floorId == id) || d.rooms.any((x) => x.floorId == id)) {
          return 'err.floor_not_empty';
        }
        _commit(d.copyWith(floors: d.floors.where((x) => x.id != id).toList()));
      case Collection.departments:
        if (d.staff.any((x) => x.departmentId == id) || d.appLinks.any((x) => x.departmentId == id)) {
          return 'err.dep_not_empty';
        }
        _commit(d.copyWith(departments: d.departments.where((x) => x.id != id).toList()));
      case Collection.rooms:
        _commit(d.copyWith(
          rooms: d.rooms.where((x) => x.id != id).toList(),
          staff: [for (final s in d.staff) s.roomId == id ? s.withoutRoom() : s],
        ));
      case Collection.staff:
        // Onay kaydı olan personel silinirse kayıtlar yetim kalır; engelle (değişmez kural 5).
        if (d.approvals.any((a) => a.requestedBy == id)) return 'err.staff_has_approvals';
        _commit(d.copyWith(
          staff: d.staff.where((x) => x.id != id).toList(),
          departments: [for (final x in d.departments) x.managerId == id ? x.withoutManager() : x],
        ));
      case Collection.appLinks:
        _commit(d.copyWith(appLinks: d.appLinks.where((x) => x.id != id).toList()));
    }
    return null;
  }

  /// Bekleyen onayı karara bağlar (onay kaydı kalıcıdır, silinmez).
  String? decideApproval(String id, ApprovalStatus decision) {
    assert(decision != ApprovalStatus.pending);
    final i = _data.approvals.indexWhere((a) => a.id == id);
    if (i < 0) return 'err.import_invalid';
    final current = _data.approvals[i];
    if (current.status != ApprovalStatus.pending) return 'err.approval_decided';
    final next = [..._data.approvals];
    next[i] = current.decided(decision, _clock().toUtc().toIso8601String());
    return _tryCommit(_data.copyWith(approvals: next));
  }

  /// Yeni onay talebi (bekliyor doğar). Web'deki `requestApproval` ile aynı kurallar.
  String? requestApproval({
    required ApprovalKind kind,
    required String summary,
    required String requestedBy,
  }) {
    final text = summary.trim();
    if (text.isEmpty) return 'err.summary_required';
    if (_data.staff.isEmpty) return 'err.need_staff';
    final item = Approval(
      id: makeId('onay'),
      kind: kind,
      status: ApprovalStatus.pending,
      requestedBy: requestedBy,
      summary: text,
      createdAt: _clock().toUtc().toIso8601String(),
    );
    return _tryCommit(_data.copyWith(approvals: [..._data.approvals, item]));
  }

  /// Dışa aktarma: şemaya uygun, okunabilir JSON.
  String exportJson() => const JsonEncoder.withIndent('  ').convert(_data.toJson());

  /// İçe aktarma (metin): hata listesi döner; boşsa uygulandı.
  List<String> importJson(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return ['err.import_invalid'];
    }
    return replaceAll(json);
  }

  /// İçe aktarma: hata listesi döner; boşsa uygulandı.
  List<String> replaceAll(Object? json) {
    final errs = validateData(json);
    if (errs.isNotEmpty) return errs;
    _blocked = false;
    _commit(SonarData.fromJson(json! as Map<String, dynamic>));
    return [];
  }
}
