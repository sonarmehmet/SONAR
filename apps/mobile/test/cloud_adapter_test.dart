// apps/web/src/core/cloudAdapter.test.ts'in Dart portu: sahte Firestore sunucusuyla.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonar_mobile/core/cloud.dart';
import 'package:sonar_mobile/core/cloud_adapter.dart';
import 'package:sonar_mobile/core/models.dart';
import 'package:sonar_mobile/core/store.dart';
import 'package:sonar_mobile/core/sync.dart';

Rec _clone(Object v) => jsonDecode(jsonEncode(v)) as Rec;

SonarData data() => SonarData.fromJson(
      jsonDecode(File('../../shared/test-vectors/minimal-fixture.json').readAsStringSync()) as Map<String, dynamic>,
    );

Future<void> flush() => Future<void>.delayed(Duration.zero);

SonarData renameFloor(SonarData d, String id, String name) => d.copyWith(floors: [
      for (final f in d.floors)
        f.id == id ? Floor(id: f.id, name: name, order: f.order, plateCols: f.plateCols, plateRows: f.plateRows) : f,
    ]);

SonarData addFloor(SonarData d, String id) => d.copyWith(
      floors: [...d.floors, Floor(id: id, name: id, order: 50, plateCols: 8, plateRows: 8)],
    );

class FakeServer {
  final Map<String, Rec> docs = {};
  final List<List<WriteOp>> commits = [];
  final List<FakeClient> clients = [];
  bool failNext = false;

  FakeClient client() {
    final c = FakeClient(this);
    clients.add(c);
    return c;
  }

  List<DocSnapshot> list(String col) {
    final out = <DocSnapshot>[];
    for (final e in docs.entries) {
      final parts = e.key.split('/');
      if (parts.length == 4 && e.key.startsWith('$col/')) out.add(DocSnapshot(parts[3], _clone(e.value)));
    }
    out.sort((a, b) => a.id.compareTo(b.id));
    return out;
  }
}

class FakeClient implements CloudBackend {
  FakeClient(this.s);

  final FakeServer s;
  final Map<String, Set<void Function(ListenEvent)>> listeners = {};

  @override
  Future<Rec?> getDoc(String path) async {
    final d = s.docs[path];
    return d == null ? null : _clone(d);
  }

  @override
  Future<List<DocSnapshot>> listDocs(String path) async => s.list(path);

  @override
  Future<void> commit(List<WriteOp> ops) async {
    if (s.failNext) {
      s.failNext = false;
      throw Exception('ağ hatası');
    }
    s.commits.add(ops);
    final cols = <String>{};
    for (final op in ops) {
      if (op.isSet) {
        s.docs[op.path] = _clone(op.data!);
      } else {
        s.docs.remove(op.path);
      }
      final parts = op.path.split('/');
      if (parts.length == 4) cols.add(parts.take(3).join('/'));
    }
    // Yankı, commit çözülmeden ÖNCE gelir (Firestore'un yerel gecikme telafisi gibi): zor durum.
    for (final col in cols) {
      for (final c in s.clients) {
        c.emit(col, identical(c, this));
      }
    }
  }

  void emit(String col, bool own) {
    for (final cb in [...?listeners[col]]) {
      cb(ListenEvent(docs: s.list(col), hasPendingWrites: own));
    }
  }

  @override
  void Function() listenDocs(String path, void Function(ListenEvent ev) cb, {void Function(Object error)? onError}) {
    final set = listeners.putIfAbsent(path, () => {});
    set.add(cb);
    scheduleMicrotask(() => cb(ListenEvent(docs: s.list(path))));
    return () => set.remove(cb);
  }
}

const cid = 'sirket';

({FakeServer server, CloudAdapter a, CloudAdapter b}) mkPair() {
  final server = FakeServer();
  return (server: server, a: CloudAdapter(server.client(), cid), b: CloudAdapter(server.client(), cid));
}

void main() {
  group('yardımcılar', () {
    test('stable anahtar sırasından bağımsızdır, null alanları yok sayar', () {
      expect(stable({'b': 1, 'a': [1, 2]}), stable({'a': [1, 2], 'b': 1}));
      expect(stable({'a': 1, 'x': null}), stable({'a': 1}));
      expect(stable({'a': 1}), isNot(stable({'a': 2})));
    });
    test('500’lük parçalara böler', () {
      expect(chunk(List.generate(1200, (i) => i), 500).map((c) => c.length), [500, 500, 200]);
      expect(chunk(<int>[], 500), isEmpty);
    });
    test('CloudConfig: eksik değerde null, şirket kimliği varsayılanı sirket', () {
      expect(CloudConfig.fromValues(apiKey: '', appId: 'a', projectId: 'p', messagingSenderId: 's'), isNull);
      final c = CloudConfig.fromValues(apiKey: ' k ', appId: 'a', projectId: 'p', messagingSenderId: 's')!;
      expect(c.apiKey, 'k');
      expect(c.companyId, 'sirket');
      expect(
        CloudConfig.fromValues(apiKey: 'k', appId: 'a', projectId: 'p', messagingSenderId: 's', companyId: 'acme')!
            .companyId,
        'acme',
      );
    });
  });

  group('diff', () {
    test('boş sunucuya her şeyi yazar (kök + kayıtlar)', () {
      final d = data();
      final ops = diff(null, d, cid);
      final n = d.floors.length + d.departments.length + d.rooms.length + d.staff.length + d.appLinks.length;
      expect(ops, hasLength(1 + n));
      expect(ops.first.path, 'sonar_companies/sirket');
      expect(ops.first.isSet, isTrue);
    });
    test('değişmeyen veride işlem üretmez', () => expect(diff(data(), data(), cid), isEmpty));
    test('yalnız değişen/eklenen/silinen kaydı yazar', () {
      final before = data();
      var after = before.copyWith(
        departments: [
          Department(
            id: 'dep-a',
            name: 'Yeni Ad',
            floorId: 'kat1',
            order: 1,
            cols: 4,
            rows: 3,
          ),
        ],
      );
      after = addFloor(after, 'kat2');
      final ops = diff(before, after, cid).map((o) => '${o.isSet ? 'set' : 'delete'}:${o.path.split('/').skip(2).join('/')}').toList()
        ..sort();
      expect(ops, ['delete:departments/dep-b', 'set:departments/dep-a', 'set:floors/kat2']);
    });
  });

  group('CloudAdapter', () {
    test('kayıt yoksa load null döner', () async {
      expect(await mkPair().a.load(), isNull);
    });
    test('yaz -> başka istemci aynı veriyi yükler', () async {
      final p = mkPair();
      await p.a.save(data());
      final got = await p.b.load();
      expect(got, isNotNull);
      expect(got!.floors.map((f) => f.id).toList()..sort(), ['kat0', 'kat1']);
      expect(got.staff.first.name, 'Test Personel');
    });
    test('ikinci kayıtta yalnız farkı gönderir', () async {
      final p = mkPair();
      final d = data();
      await p.a.save(d);
      p.server.commits.clear();
      await p.a.save(renameFloor(d, 'kat0', 'Yeni Zemin'));
      expect(p.server.commits, hasLength(1));
      expect(p.server.commits.first, hasLength(1));
    });
    test('çok sayıda kaydı 500’lük toplu yazmalarla gönderir', () async {
      final p = mkPair();
      final d = data();
      final many = d.copyWith(floors: [
        ...d.floors,
        for (var i = 0; i < 1100; i++) Floor(id: 'k$i', name: 'K$i', order: 10 + i, plateCols: 4, plateRows: 4),
      ]);
      await p.a.save(many);
      expect(p.server.commits.length, greaterThanOrEqualTo(3));
      expect(p.server.commits.map((c) => c.length).reduce((a, b) => a > b ? a : b), lessThanOrEqualTo(500));
      expect(p.server.docs.length, greaterThan(1100));
    });
    test('A yazar -> B abonesi görür, A kendi yankısını almaz', () async {
      final p = mkPair();
      final d = data();
      await p.a.save(d);
      await p.a.load();
      await p.b.load();
      final gotA = <SonarData>[], gotB = <SonarData>[];
      p.a.subscribe(gotA.add);
      p.b.subscribe(gotB.add);
      await flush();
      expect(gotA, isEmpty);
      expect(gotB, isEmpty); // ilk anlık görüntü fark yaratmaz
      await p.a.save(addFloor(d, 'kat9'));
      await flush();
      expect(gotA, isEmpty);
      expect(gotB, hasLength(1));
      expect(gotB.first.floors.map((f) => f.id), contains('kat9'));
    });
    test('silme de B’ye ulaşır; bilinen kayıt sırası korunur', () async {
      final p = mkPair();
      final d = data();
      await p.a.save(d);
      await p.b.load();
      final gotB = <SonarData>[];
      p.b.subscribe(gotB.add);
      await flush();
      // dep-a'da personel var ama adaptör katmanı kuralı bilmez; yalnız veri akışını denetliyoruz.
      await p.a.save(d.copyWith(departments: d.departments.where((x) => x.id != 'dep-a').toList()));
      await flush();
      expect(gotB.last.departments.map((x) => x.id), ['dep-b']);
    });
    test('yazma hatasında durum error olur, sonraki kayıt yeniden dener', () async {
      final p = mkPair();
      final d = data();
      await p.a.save(d);
      final states = <SyncStatus>[];
      p.a.onStatus(states.add);
      final d2 = renameFloor(d, 'kat0', 'Değişti');
      p.server.failNext = true;
      await p.a.save(d2);
      expect(p.a.status, SyncStatus.error);
      await p.a.save(d2); // fark hâlâ bilinen (kaydedilmiş) duruma göre hesaplanır
      expect(p.a.status, SyncStatus.idle);
      expect(p.server.docs['sonar_companies/sirket/floors/kat0']!['name'], 'Değişti');
      expect(states, contains(SyncStatus.error));
    });
    test('yazılamayan yerel değişiklik uzak veriyle ezilmez', () async {
      final p = mkPair();
      final d = data();
      await p.a.save(d);
      await p.a.load();
      final gotA = <SonarData>[];
      p.a.subscribe(gotA.add);
      await flush();
      p.server.failNext = true;
      await p.a.save(renameFloor(d, 'kat0', 'Yerel Değişiklik')); // başarısız -> dirty
      await p.b.load();
      await p.b.save(addFloor(d, 'kat7'));
      await flush();
      expect(gotA, isEmpty); // dirty iken uzak veri uygulanmaz
    });
    test('uzak kök belge farklı şema sürümündeyse load InvalidRemoteData fırlatır', () async {
      final p = mkPair();
      await p.a.save(data());
      p.server.docs['sonar_companies/sirket']!['schemaVersion'] = '0.1.0';
      expect(p.b.load(), throwsA(isA<InvalidRemoteData>()));
    });
  });

  group('Store + CloudAdapter', () {
    test('iki depo aynı sunucuda senkron kalır', () async {
      final server = FakeServer();
      final sA = Store(CloudAdapter(server.client(), cid));
      final sB = Store(CloudAdapter(server.client(), cid));
      await sA.init();
      await sB.init();
      expect(sA.upsertFloor(const Floor(id: 'k0', name: 'Zemin', order: 0, plateCols: 12, plateRows: 8)), isNull);
      await flush();
      await flush();
      expect(sB.data.floors.map((f) => f.id), ['k0']);
      expect(
        sB.upsertDepartment(const Department(id: 'd1', name: 'Muhasebe', floorId: 'k0', order: 1, cols: 4, rows: 3)),
        isNull,
      );
      await flush();
      await flush();
      expect(sA.data.departments.map((d) => d.name), ['Muhasebe']);
      sA.dispose();
      sB.dispose();
    });
    test('sunucu boşsa yerel veriyi ilk kez yükler (fallback)', () async {
      final server = FakeServer();
      final s = Store(CloudAdapter(server.client(), cid));
      await s.init(fallback: MemoryAdapter(data()));
      await flush();
      expect(s.data.floors, hasLength(2));
      expect(server.docs.containsKey('sonar_companies/sirket'), isTrue);
      s.dispose();
    });
    test('referansı bozuk bulut verisinde yazmaları engeller (veri kaybı yok)', () async {
      final server = FakeServer();
      await CloudAdapter(server.client(), cid).save(data());
      // Bozuk kayıt: departman olmayan kata işaret ediyor.
      server.docs['sonar_companies/sirket/departments/dep-a'] = {
        'id': 'dep-a', 'name': 'X', 'floorId': 'yok', 'order': 1, 'cols': 1, 'rows': 1, //
      };
      final s = Store(CloudAdapter(server.client(), cid));
      await s.init();
      expect(s.adapter.status, SyncStatus.error);
      expect(s.blocked, isTrue);
      expect(
        s.upsertFloor(const Floor(id: 'z', name: 'Z', order: 5, plateCols: 4, plateRows: 4)),
        'err.sync_blocked',
      );
      expect(s.remove(Collection.floors, 'kat0'), 'err.sync_blocked');
      expect(server.docs.containsKey('sonar_companies/sirket/floors/kat0'), isTrue);
      s.dispose();
    });
    test('türü bozuk bulut verisi (okunamaz) da yazmaları engeller', () async {
      final server = FakeServer();
      await CloudAdapter(server.client(), cid).save(data());
      server.docs['sonar_companies/sirket/rooms/oda-1']!['type'] = 'bozuk-tur';
      final s = Store(CloudAdapter(server.client(), cid));
      await s.init(fallback: MemoryAdapter(data()));
      expect(s.blocked, isTrue);
      expect(s.adapter.status, SyncStatus.error);
      expect(s.remove(Collection.rooms, 'oda-1'), 'err.sync_blocked');
      expect(server.docs.containsKey('sonar_companies/sirket/rooms/oda-1'), isTrue);
      s.dispose();
    });
    test('içe aktarma engeli kaldırır (bilinçli kurtarma)', () async {
      final server = FakeServer();
      await CloudAdapter(server.client(), cid).save(data());
      server.docs['sonar_companies/sirket/rooms/oda-1']!['type'] = 'bozuk-tur';
      final s = Store(CloudAdapter(server.client(), cid));
      await s.init();
      expect(s.blocked, isTrue);
      expect(s.replaceAll(data().toJson()), isEmpty);
      expect(s.blocked, isFalse);
      s.dispose();
    });
    test('geçersiz uzak değişiklik yok sayılır', () async {
      final server = FakeServer();
      final sA = Store(CloudAdapter(server.client(), cid));
      await sA.init();
      sA.upsertFloor(const Floor(id: 'k0', name: 'Zemin', order: 0, plateCols: 12, plateRows: 8));
      await flush();
      await flush();
      await server.client().commit([
        WriteOp.set('sonar_companies/sirket/departments/bozuk', {
          'id': 'bozuk', 'name': 'B', 'floorId': 'yok', 'order': 1, 'cols': 1, 'rows': 1, //
        }),
      ]);
      await flush();
      expect(sA.data.departments, isEmpty);
      expect(sA.adapter.status, SyncStatus.error);
      sA.dispose();
    });
  });
}
