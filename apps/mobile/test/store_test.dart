// Depo kuralları: apps/web/src/core/store.test.ts ile aynı senaryolar + onay kararı.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonar_mobile/core/models.dart';
import 'package:sonar_mobile/core/store.dart';
import 'package:sonar_mobile/core/sync.dart';
import 'package:sonar_mobile/core/validate.dart';

Map<String, dynamic> _fixtureJson() =>
    jsonDecode(File('../../shared/test-vectors/minimal-fixture.json').readAsStringSync())
        as Map<String, dynamic>;

Store _mk({MemoryAdapter? adapter}) => Store(
      adapter ?? MemoryAdapter(),
      initial: SonarData.fromJson(_fixtureJson()),
      clock: () => DateTime.utc(2026, 12, 2, 10),
    );

void main() {
  group('doğrulama', () {
    test('ortak örnek dosyalar geçerli', () {
      expect(validateData(_fixtureJson()), isEmpty);
      final empty = jsonDecode(File('../../shared/examples/bos-sirket.json').readAsStringSync());
      expect(validateData(empty), isEmpty);
    });
    test('boş bina geçerli ve JSON gidiş-dönüşü aynı', () {
      final json = SonarData.empty().toJson();
      expect(validateData(json), isEmpty);
      expect(SonarData.fromJson(json).toJson(), json);
    });
    test('fixture gidiş-dönüşü aynı', () {
      final j = _fixtureJson();
      expect(SonarData.fromJson(j).toJson(), j);
    });
    test('bilinmeyen alan, yanlış sürüm ve eksik zorunlu alan reddedilir', () {
      final j = _fixtureJson();
      expect(validateData({...j, 'foo': 1}), isNotEmpty);
      expect(validateData({...j, 'schemaVersion': '0.1.0'}), isNotEmpty);
      expect(validateData({'foo': 1}), isNotEmpty);
    });
    test('bilinmeyen referans reddedilir', () {
      final j = _fixtureJson();
      final deps = (j['departments'] as List).cast<Map<String, dynamic>>();
      deps[0] = {...deps[0], 'floorId': 'yok'};
      expect(validateData({...j, 'departments': deps}), isNotEmpty);
    });
  });

  group('depo', () {
    test('kat ekler', () {
      final s = _mk();
      expect(s.upsertFloor(const Floor(id: 'k2', name: '2. Kat', order: 2, plateCols: 10, plateRows: 6)), isNull);
      expect(s.data.floors, hasLength(3));
    });
    test('olmayan kata departman eklemeyi reddeder', () {
      final s = _mk();
      final err = s.upsertDepartment(
        const Department(id: 'x', name: 'X', floorId: 'yok', order: 1, cols: 2, rows: 2),
      );
      expect(err, 'err.import_invalid');
      expect(s.data.departments, hasLength(2));
    });
    test('dolu katı silmeyi engeller', () {
      expect(_mk().remove(Collection.floors, 'kat1'), 'err.floor_not_empty');
    });
    test('personelli departmanı silmeyi engeller', () {
      expect(_mk().remove(Collection.departments, 'dep-a'), 'err.dep_not_empty');
    });
    test('boş departmanı siler', () {
      final s = _mk();
      expect(s.remove(Collection.departments, 'dep-b'), isNull);
      expect(s.data.departments.map((d) => d.id), ['dep-a']);
    });
    test('odayı silince personelin roomId temizlenir', () {
      final s = _mk();
      final p = s.data.staff.first;
      s.upsertStaff(Staff(
        id: p.id,
        name: p.name,
        kind: p.kind,
        departmentId: p.departmentId,
        roomId: 'oda-1',
        status: p.status,
      ));
      expect(s.data.staff.first.roomId, 'oda-1');
      s.remove(Collection.rooms, 'oda-1');
      expect(s.data.staff.first.roomId, isNull);
    });
    test('yöneticiyi silince departmanın managerId temizlenir', () {
      final s = _mk();
      final d = s.data.departments.first;
      s.upsertDepartment(Department(
        id: d.id,
        name: d.name,
        floorId: d.floorId,
        order: d.order,
        cols: d.cols,
        rows: d.rows,
        managerId: 'kisi-1',
      ));
      expect(s.remove(Collection.staff, 'kisi-1'), isNull);
      expect(s.data.departments.first.managerId, isNull);
    });
    test('geçersiz içe aktarmayı reddeder', () {
      final s = _mk();
      expect(s.replaceAll({'foo': 1}), isNotEmpty);
      expect(s.data.floors, hasLength(2));
    });
    test('geçerli içe aktarma uygulanır', () {
      final s = _mk();
      expect(s.replaceAll(SonarData.empty().toJson()), isEmpty);
      expect(s.data.floors, isEmpty);
    });
    test('değişiklik adaptöre kaydedilir', () {
      final a = MemoryAdapter();
      final s = _mk(adapter: a);
      s.upsertFloor(const Floor(id: 'k3', name: '3. Kat', order: 3, plateCols: 8, plateRows: 8));
      expect(a.saveCount, 1);
      expect(a.stored!.floors.map((f) => f.id), contains('k3'));
    });
    test('init: adaptördeki geçerli veriyi yükler', () async {
      final a = MemoryAdapter(SonarData.fromJson(_fixtureJson()));
      final s = Store(a);
      await s.init();
      expect(s.data.floors, hasLength(2));
      expect(a.saveCount, 0);
    });
  });

  group('dışa/içe aktarma', () {
    test('dışa aktarılan metin geçerli ve geri alınınca aynı veri çıkar', () {
      final a = _mk();
      final text = a.exportJson();
      expect(validateData(jsonDecode(text)), isEmpty);
      final b = Store(MemoryAdapter());
      expect(b.importJson(text), isEmpty);
      expect(b.data.toJson(), a.data.toJson());
    });
    test('bozuk JSON ve geçersiz veri reddedilir, mevcut veri korunur', () {
      final s = _mk();
      expect(s.importJson('{bozuk'), ['err.import_invalid']);
      expect(s.importJson('{"foo": 1}'), isNotEmpty);
      expect(s.data.floors, hasLength(2));
    });
  });

  group('onay', () {
    SonarData withApproval() => SonarData.fromJson({
          ..._fixtureJson(),
          'approvals': [
            {
              'id': 'onay-1',
              'kind': 'financial',
              'status': 'pending',
              'requestedBy': 'kisi-1',
              'summary': 'Test',
              'createdAt': '2026-12-01T09:00:00.000Z',
            },
          ],
        });

    test('bekleyen onay karara bağlanır ve tarih yazılır', () {
      final s = Store(MemoryAdapter(), initial: withApproval(), clock: () => DateTime.utc(2026, 12, 2, 10));
      expect(s.decideApproval('onay-1', ApprovalStatus.approved), isNull);
      final a = s.data.approvals.single;
      expect(a.status, ApprovalStatus.approved);
      expect(a.decidedAt, '2026-12-02T10:00:00.000Z');
    });
    test('karara bağlanmış onay tekrar değiştirilemez', () {
      final s = Store(MemoryAdapter(), initial: withApproval());
      s.decideApproval('onay-1', ApprovalStatus.rejected);
      expect(s.decideApproval('onay-1', ApprovalStatus.approved), 'err.approval_decided');
      expect(s.data.approvals.single.status, ApprovalStatus.rejected);
    });
    test('onay talebi bekliyor doğar, özet ve personel gerekir', () {
      final s = Store(MemoryAdapter(), initial: withApproval(), clock: () => DateTime.utc(2026, 12, 2, 11));
      expect(s.requestApproval(kind: ApprovalKind.delete, summary: '  ', requestedBy: 'kisi-1'), 'err.summary_required');
      expect(s.requestApproval(kind: ApprovalKind.delete, summary: ' Kat sil ', requestedBy: 'kisi-1'), isNull);
      final added = s.data.approvals.last;
      expect(added.status, ApprovalStatus.pending);
      expect(added.summary, 'Kat sil');
      expect(added.decidedAt, isNull);
      expect(added.createdAt, '2026-12-02T11:00:00.000Z');
      final noStaff = Store(MemoryAdapter());
      expect(noStaff.requestApproval(kind: ApprovalKind.other, summary: 'x', requestedBy: 'yok'), 'err.need_staff');
    });
    test('bilinmeyen kişi adına onay talebi reddedilir', () {
      final s = Store(MemoryAdapter(), initial: withApproval());
      expect(s.requestApproval(kind: ApprovalKind.other, summary: 'x', requestedBy: 'yok'), 'err.import_invalid');
      expect(s.data.approvals, hasLength(1));
    });
    test('onay kaydı olan personel silinemez', () {
      final s = Store(MemoryAdapter(), initial: withApproval());
      expect(s.remove(Collection.staff, 'kisi-1'), 'err.staff_has_approvals');
    });
  });
}
