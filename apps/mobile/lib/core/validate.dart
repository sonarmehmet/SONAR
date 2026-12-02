// shared/schemas/sonar.schema.json (v0.2.0) + referans bütünlüğü kontrolü.
// Web'deki `validateData` ve shared/tools/validate.mjs ile aynı mantık.

final RegExp _idRe = RegExp(r'^[A-Za-z0-9_-]+$');

class _F {
  const _F(this.kind, {this.required = false, this.min, this.max, this.values});

  /// id | name | text | int | bool | time | enum | strList
  final String kind;
  final bool required;
  final int? min;
  final int? max;
  final List<String>? values;
}

const _id = _F('id', required: true);

const Map<String, _F> _company = {
  'id': _id,
  'name': _F('name', required: true),
  'createdAt': _F('time'),
};

const Map<String, _F> _floor = {
  'id': _id,
  'name': _F('name', required: true),
  'order': _F('int', required: true),
  'plateCols': _F('int', required: true, min: 1, max: 64),
  'plateRows': _F('int', required: true, min: 1, max: 64),
};

const Map<String, _F> _department = {
  'id': _id,
  'name': _F('name', required: true),
  'floorId': _id,
  'order': _F('int', required: true),
  'cols': _F('int', required: true, min: 1),
  'rows': _F('int', required: true, min: 1),
  'managerId': _F('id'),
  'description': _F('text'),
};

const Map<String, _F> _room = {
  'id': _id,
  'name': _F('name', required: true),
  'type': _F('enum', required: true, values: [
    'reception',
    'openOffice',
    'executive',
    'meeting',
    'lounge',
    'training',
    'rnd',
    'controlCenter',
    'server',
    'other',
  ]),
  'floorId': _id,
  'order': _F('int', required: true),
  'cols': _F('int', required: true, min: 1),
  'rows': _F('int', required: true, min: 1),
};

const Map<String, _F> _staff = {
  'id': _id,
  'name': _F('name', required: true),
  'kind': _F('enum', required: true, values: ['human', 'ai']),
  'title': _F('text'),
  'departmentId': _id,
  'roomId': _F('id'),
  'status': _F('enum', required: true, values: ['idle', 'working', 'waiting', 'error']),
  'provider': _F('text'),
  'model': _F('text'),
  'tools': _F('strList'),
  'permissions': _F('strList'),
};

const Map<String, _F> _appLink = {
  'id': _id,
  'name': _F('name', required: true),
  'departmentId': _id,
  'level': _F('enum', required: true, values: ['launch', 'summary', 'action']),
  'launchUrl': _F('text'),
  'summaryEndpoint': _F('text'),
  'requiresApproval': _F('bool'),
};

const Map<String, _F> _approval = {
  'id': _id,
  'kind': _F('enum', required: true, values: [
    'financial',
    'delete',
    'criticalSetting',
    'externalSend',
    'productionChange',
    'other',
  ]),
  'status': _F('enum', required: true, values: ['pending', 'approved', 'rejected']),
  'requestedBy': _id,
  'summary': _F('text'),
  'createdAt': _F('time', required: true),
  'decidedAt': _F('time'),
};

const Map<String, Map<String, _F>> _collections = {
  'floors': _floor,
  'departments': _department,
  'rooms': _room,
  'staff': _staff,
  'appLinks': _appLink,
  'approvals': _approval,
};

bool _isInt(Object? v) => v is num && v == v.truncate();

String? _checkField(_F f, Object? v) {
  switch (f.kind) {
    case 'id':
      if (v is! String || v.isEmpty || v.length > 64 || !_idRe.hasMatch(v)) return 'geçersiz id';
      return null;
    case 'name':
      if (v is! String || v.isEmpty) return 'boş olamaz';
      return null;
    case 'text':
      return v is String ? null : 'metin olmalı';
    case 'bool':
      return v is bool ? null : 'bool olmalı';
    case 'time':
      if (v is! String || DateTime.tryParse(v) == null || !v.contains('T')) return 'geçersiz tarih';
      return null;
    case 'int':
      if (!_isInt(v)) return 'tamsayı olmalı';
      final n = (v as num).toInt();
      if (f.min != null && n < f.min!) return '${f.min} veya büyük olmalı';
      if (f.max != null && n > f.max!) return '${f.max} veya küçük olmalı';
      return null;
    case 'enum':
      return v is String && f.values!.contains(v) ? null : 'geçersiz değer';
    case 'strList':
      return v is List && v.every((e) => e is String) ? null : 'metin listesi olmalı';
  }
  return 'bilinmeyen alan türü';
}

void _checkObject(String path, Object? obj, Map<String, _F> spec, List<String> errors) {
  if (obj is! Map) {
    errors.add('$path nesne olmalı');
    return;
  }
  for (final key in obj.keys) {
    if (!spec.containsKey(key)) errors.add('$path/$key beklenmeyen alan');
  }
  spec.forEach((key, f) {
    if (!obj.containsKey(key)) {
      if (f.required) errors.add('$path/$key zorunlu');
      return;
    }
    final err = _checkField(f, obj[key]);
    if (err != null) errors.add('$path/$key $err');
  });
}

/// Hata listesi döner; boşsa veri geçerlidir.
List<String> validateData(Object? data) {
  final errors = <String>[];
  if (data is! Map) return ['/ nesne olmalı'];

  const top = {'schemaVersion', 'company', ..._collectionKeys};
  for (final key in data.keys) {
    if (!top.contains(key)) errors.add('/$key beklenmeyen alan');
  }
  if (data['schemaVersion'] != '0.2.0') errors.add('/schemaVersion 0.2.0 olmalı');
  if (!data.containsKey('company')) {
    errors.add('/company zorunlu');
  } else {
    _checkObject('/company', data['company'], _company, errors);
  }
  for (final entry in _collections.entries) {
    final v = data[entry.key];
    if (v == null) {
      errors.add('/${entry.key} zorunlu');
    } else if (v is! List) {
      errors.add('/${entry.key} liste olmalı');
    } else {
      for (var i = 0; i < v.length; i++) {
        _checkObject('/${entry.key}/$i', v[i], entry.value, errors);
      }
    }
  }
  if (errors.isNotEmpty) return errors;

  // Yapı geçerli; referans bütünlüğü.
  List<Map> items(String k) => (data[k] as List).cast<Map>();
  Set<Object?> ids(String k) => items(k).map((e) => e['id']).toSet();
  final floors = ids('floors');
  final deps = ids('departments');
  final rooms = ids('rooms');
  final staff = ids('staff');

  for (final name in _collections.keys) {
    final seen = <Object?>{};
    for (final x in items(name)) {
      if (!seen.add(x['id'])) errors.add('$name: tekrar eden id "${x['id']}"');
    }
  }
  for (final x in items('departments')) {
    if (!floors.contains(x['floorId'])) errors.add('departman ${x['id']}: bilinmeyen floorId');
    if (x['managerId'] != null && !staff.contains(x['managerId'])) {
      errors.add('departman ${x['id']}: bilinmeyen managerId');
    }
  }
  for (final x in items('rooms')) {
    if (!floors.contains(x['floorId'])) errors.add('oda ${x['id']}: bilinmeyen floorId');
  }
  for (final x in items('staff')) {
    if (!deps.contains(x['departmentId'])) errors.add('personel ${x['id']}: bilinmeyen departmentId');
    if (x['roomId'] != null && !rooms.contains(x['roomId'])) {
      errors.add('personel ${x['id']}: bilinmeyen roomId');
    }
  }
  for (final x in items('appLinks')) {
    if (!deps.contains(x['departmentId'])) errors.add('uygulama ${x['id']}: bilinmeyen departmentId');
  }
  for (final x in items('approvals')) {
    if (!staff.contains(x['requestedBy'])) errors.add('onay ${x['id']}: bilinmeyen requestedBy');
  }
  return errors;
}

const List<String> _collectionKeys = [
  'floors',
  'departments',
  'rooms',
  'staff',
  'appLinks',
  'approvals',
];
