// Bulut SyncAdapter'ı — apps/web/src/core/cloudAdapter.ts'in Dart portu. Veri yerleşimi:
//   sonar_companies/{cid}                      -> { schemaVersion, company }
//   sonar_companies/{cid}/{koleksiyon}/{id}    -> kaydın kendisi
// Kurallar: firebase/sonar.rules.fragment
import 'dart:convert';

import 'cloud.dart';
import 'models.dart';
import 'sync.dart';

const List<String> collections = ['floors', 'departments', 'rooms', 'staff', 'appLinks', 'approvals'];
const int maxBatch = 500;

/// Anahtar sırasından bağımsız karşılaştırma için kararlı metin.
String stable(Object? v) {
  if (v is List) return '[${v.map(stable).join(',')}]';
  if (v is Map) {
    final keys = v.keys.map((k) => k as String).where((k) => v[k] != null).toList()..sort();
    return '{${keys.map((k) => '${jsonEncode(k)}:${stable(v[k])}').join(',')}}';
  }
  return jsonEncode(v);
}

Rec _rootOf(SonarData d) => {'schemaVersion': SonarData.schemaVersion, 'company': d.company.toJson()};

List<Rec> _recs(SonarData d, String col) => (d.toJson()[col] as List).cast<Rec>();

Map<String, String> _byId(List<Rec> list) => {for (final x in list) x['id'] as String: stable(x)};

/// [known] -> [next] için gereken yazma işlemleri.
List<WriteOp> diff(SonarData? known, SonarData next, String cid) {
  final base = 'sonar_companies/$cid';
  final ops = <WriteOp>[];
  if (known == null || stable(_rootOf(known)) != stable(_rootOf(next))) {
    ops.add(WriteOp.set(base, _rootOf(next)));
  }
  for (final col in collections) {
    final before = known == null ? <String, String>{} : _byId(_recs(known, col));
    final after = _recs(next, col);
    final ids = <String>{};
    for (final item in after) {
      final id = item['id'] as String;
      ids.add(id);
      if (before[id] != stable(item)) ops.add(WriteOp.set('$base/$col/$id', item));
    }
    for (final id in before.keys) {
      if (!ids.contains(id)) ops.add(WriteOp.delete('$base/$col/$id'));
    }
  }
  return ops;
}

List<List<T>> chunk<T>(List<T> list, int size) => [
      for (var i = 0; i < list.length; i += size) list.sublist(i, i + size > list.length ? list.length : i + size),
    ];

class CloudAdapter extends SyncAdapter {
  CloudAdapter(this._backend, this._companyId);

  final CloudBackend _backend;
  final String _companyId;

  SonarData? _known;
  final Map<String, Map<String, Rec>> _cache = {};
  final Set<String> _seen = {};
  int _pending = 0;
  bool _dirty = false;
  Future<void> _queue = Future<void>.value();
  SyncStatus _state = SyncStatus.idle;
  final Set<void Function(SyncStatus)> _statusCbs = {};
  void Function(SonarData)? _remoteCb;
  bool _adopting = false;
  bool _adoptAgain = false;

  String get _base => 'sonar_companies/$_companyId';

  @override
  String get label => 'cloud';

  @override
  SyncStatus get status => _state;

  @override
  void Function() onStatus(void Function(SyncStatus s) cb) {
    _statusCbs.add(cb);
    return () => _statusCbs.remove(cb);
  }

  @override
  void reportInvalid() => _setState(SyncStatus.error);

  void _setState(SyncStatus s) {
    if (_state == s) return;
    _state = s;
    for (final cb in [..._statusCbs]) {
      cb(s);
    }
  }

  @override
  Future<SonarData?> load() async {
    final root = await _backend.getDoc(_base);
    if (root == null) return null;
    final lists = await Future.wait(collections.map((c) => _backend.listDocs('$_base/$c')));
    for (var i = 0; i < collections.length; i++) {
      _cache[collections[i]] = {for (final d in lists[i]) d.id: d.data};
    }
    final built = _tryBuild(root);
    if (built == null) throw const InvalidRemoteData('şemaya uymuyor');
    _known = built;
    return built;
  }

  /// Önbellekten SonarData kurar; bilinen sırayı korur, yeni kayıtları id sırasıyla ekler.
  /// Kurulamıyorsa (bozuk alan/tür) null döner.
  SonarData? _tryBuild(Rec root) {
    if (root['schemaVersion'] != SonarData.schemaVersion) return null;
    final out = <String, dynamic>{'schemaVersion': root['schemaVersion'], 'company': root['company']};
    for (final col in collections) {
      final m = _cache[col] ?? const <String, Rec>{};
      final prev = _known == null ? const <Rec>[] : _recs(_known!, col);
      final list = <Rec>[];
      final used = <String>{};
      for (final p in prev) {
        final id = p['id'] as String;
        final d = m[id];
        if (d != null) {
          list.add({...d, 'id': id});
          used.add(id);
        }
      }
      final rest = m.keys.where((id) => !used.contains(id)).toList()..sort();
      for (final id in rest) {
        list.add({...m[id]!, 'id': id});
      }
      out[col] = list;
    }
    try {
      return SonarData.fromJson(out);
    } catch (_) {
      return null;
    }
  }

  bool _sameData(SonarData a, SonarData b) {
    if (stable(_rootOf(a)) != stable(_rootOf(b))) return false;
    for (final col in collections) {
      final x = _byId(_recs(a, col)), y = _byId(_recs(b, col));
      if (x.length != y.length) return false;
      for (final e in x.entries) {
        if (y[e.key] != e.value) return false;
      }
    }
    return true;
  }

  void _applyToCache(List<WriteOp> ops) {
    for (final op in ops) {
      final parts = op.path.split('/');
      if (parts.length != 4) continue; // kök belge önbellekte tutulmaz
      final col = parts[2], id = parts[3];
      final m = _cache.putIfAbsent(col, () => {});
      if (op.isSet) {
        m[id] = op.data!;
      } else {
        m.remove(id);
      }
    }
  }

  @override
  Future<void> save(SonarData data) {
    _pending++;
    _setState(SyncStatus.pending);
    final run = _queue.then((_) => _doSave(data));
    _queue = run.then<void>((_) {}, onError: (Object _) {});
    return run.then<void>(
      (_) {
        _pending--;
        if (_pending == 0) {
          _setState(SyncStatus.idle);
          _maybeEmit();
        }
      },
      onError: (Object _) {
        _pending--;
        _dirty = true;
        _setState(SyncStatus.error);
      },
    );
  }

  Future<void> _doSave(SonarData data) async {
    final ops = diff(_known, data, _companyId);
    if (ops.isEmpty) {
      _dirty = false;
      return;
    }
    _applyToCache(ops);
    for (final part in chunk(ops, maxBatch)) {
      await _backend.commit(part);
    }
    _known = data;
    _dirty = false;
  }

  /// Yazılamayan yerel değişiklik varken (dirty) veya yazma sürerken uzak veri üzerine yazılmaz.
  void _maybeEmit() {
    final cb = _remoteCb;
    if (cb == null || _pending > 0 || _dirty || _seen.length < collections.length) return;
    final known = _known;
    if (known == null) {
      _adoptRoot();
      return;
    }
    final next = _tryBuild(_rootOf(known));
    if (next == null) {
      _setState(SyncStatus.error);
      return;
    }
    if (_sameData(known, next)) return;
    _known = next;
    cb(next);
  }

  /// Açılışta sunucu boştu (load -> null); başka bir cihaz şirketi oluşturunca ilk kez burada benimsenir.
  void _adoptRoot() {
    if (_adopting) {
      _adoptAgain = true; // okuma sürerken olay geldi: sonuç eski olabilir, bitince yeniden dene
      return;
    }
    _adopting = true;
    _backend.getDoc(_base).then<void>(
      (root) {
        _adopting = false;
        final again = _adoptAgain;
        _adoptAgain = false;
        final cb = _remoteCb;
        if (root == null && again && cb != null) {
          _adoptRoot();
          return;
        }
        if (root == null || cb == null || _known != null || _pending > 0 || _dirty) return;
        final built = _tryBuild(root);
        if (built == null) {
          _setState(SyncStatus.error);
          return;
        }
        _known = built;
        cb(built);
      },
      onError: (Object _) {
        _adopting = false;
        _setState(SyncStatus.error);
      },
    );
  }

  @override
  void Function() subscribe(void Function(SonarData data) cb) {
    _remoteCb = cb;
    final offs = [
      for (final col in collections)
        _backend.listenDocs(
          '$_base/$col',
          (ev) {
            _cache[col] = {for (final d in ev.docs) d.id: d.data};
            _seen.add(col);
            _maybeEmit();
          },
          onError: (_) => _setState(SyncStatus.error),
        ),
    ];
    return () {
      for (final off in offs) {
        off();
      }
      _remoteCb = null;
    };
  }
}
