// Düzenleyici: kat / departman / oda / personel / uygulama ekle-düzenle-sil.
// Silme kuralları Store'da (bağlı kayıt varken engellenir); hata anahtarı l10n'dan gösterilir.
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/tokens.dart';

class EditorScreen extends StatelessWidget {
  const EditorScreen({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: t('tab.floor')),
              Tab(text: t('tab.department')),
              Tab(text: t('tab.room')),
              Tab(text: t('tab.staff')),
              Tab(text: t('tab.app')),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _FloorsTab(store: store),
                _DepartmentsTab(store: store),
                _RoomsTab(store: store),
                _StaffTab(store: store),
                _AppsTab(store: store),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- ortak yardımcılar ----------

void _toast(BuildContext c, String key) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t(key))));

Future<bool> _confirmRemove(BuildContext c) async {
  final ok = await showDialog<bool>(
    context: c,
    builder: (_) => AlertDialog(
      content: Text(t('confirm.remove')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('btn.cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('btn.remove'))),
      ],
    ),
  );
  return ok ?? false;
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.subtitle, required this.onEdit, required this.onRemove});

  final String title;
  final String? subtitle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        onTap: onEdit,
        trailing: IconButton(
          tooltip: t('btn.remove'),
          icon: Icon(Icons.delete_outline, color: Tokens.instance.color('danger')),
          onPressed: onRemove,
        ),
      );
}

class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.children, required this.onAdd, this.hint});

  final List<Widget> children;
  final VoidCallback onAdd;
  final String? hint;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: Text(t('btn.add')),
        ),
        body: hint != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(hint!, textAlign: TextAlign.center)))
            : ListView(padding: const EdgeInsets.only(bottom: 88), children: children),
      );
}

typedef _FieldBuilder = List<Widget> Function(StateSetter setState);

/// Alt sayfada form açar; [onSave] hata anahtarı (veya null) döner.
Future<void> _form(
  BuildContext context, {
  required String title,
  required _FieldBuilder fields,
  required String? Function() onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(sheet).viewInsets.bottom),
      child: StatefulBuilder(
        builder: (ctx, setState) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...fields(setState).expand((w) => [w, const SizedBox(height: 10)]),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(sheet), child: Text(t('btn.cancel'))),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final err = onSave();
                      if (err != null) {
                        _toast(ctx, err);
                      } else {
                        Navigator.pop(sheet);
                      }
                    },
                    child: Text(t('btn.save')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _text(TextEditingController c, String labelKey, {bool number = false, int maxLines = 1}) => TextField(
      controller: c,
      maxLines: maxLines,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: t(labelKey)),
    );

Widget _dropdown<T>({
  required String labelKey,
  required T? value,
  required List<(T, String)> items,
  required ValueChanged<T?> onChanged,
}) =>
    DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: t(labelKey)),
      items: [for (final i in items) DropdownMenuItem<T>(value: i.$1, child: Text(i.$2))],
      onChanged: onChanged,
    );

int _int(TextEditingController c, int fallback) => int.tryParse(c.text.trim()) ?? fallback;

String? _blankToNull(String s) => s.trim().isEmpty ? null : s.trim();

// ---------- katlar ----------

class _FloorsTab extends StatelessWidget {
  const _FloorsTab({required this.store});

  final Store store;

  void _edit(BuildContext context, Floor? f) {
    final name = TextEditingController(text: f?.name ?? '');
    final order = TextEditingController(text: '${f?.order ?? store.data.floors.length}');
    final cols = TextEditingController(text: '${f?.plateCols ?? 12}');
    final rows = TextEditingController(text: '${f?.plateRows ?? 8}');
    _form(
      context,
      title: t('tab.floor'),
      fields: (_) => [
        _text(name, 'field.name'),
        _text(order, 'field.order', number: true),
        _text(cols, 'field.plate_cols', number: true),
        _text(rows, 'field.plate_rows', number: true),
      ],
      onSave: () {
        if (name.text.trim().isEmpty) return 'err.name_required';
        return store.upsertFloor(Floor(
          id: f?.id ?? makeId('kat'),
          name: name.text.trim(),
          order: _int(order, 0),
          plateCols: _int(cols, 12),
          plateRows: _int(rows, 8),
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final floors = [...store.data.floors]..sort((a, b) => b.order.compareTo(a.order));
    return _TabScaffold(
      onAdd: () => _edit(context, null),
      children: [
        for (final f in floors)
          _Row(
            title: f.name,
            subtitle: '${f.order} · ${t('plan.size', {'cols': '${f.plateCols}', 'rows': '${f.plateRows}'})}',
            onEdit: () => _edit(context, f),
            onRemove: () async {
              if (!await _confirmRemove(context)) return;
              final err = store.remove(Collection.floors, f.id);
              if (err != null && context.mounted) _toast(context, err);
            },
          ),
      ],
    );
  }
}

// ---------- departmanlar ----------

class _DepartmentsTab extends StatelessWidget {
  const _DepartmentsTab({required this.store});

  final Store store;

  void _edit(BuildContext context, Department? d) {
    final floors = store.data.floors;
    if (floors.isEmpty) return _toast(context, 'err.need_floor');
    final name = TextEditingController(text: d?.name ?? '');
    final desc = TextEditingController(text: d?.description ?? '');
    final order = TextEditingController(text: '${d?.order ?? store.data.departments.length + 1}');
    final cols = TextEditingController(text: '${d?.cols ?? 4}');
    final rows = TextEditingController(text: '${d?.rows ?? 3}');
    var floorId = d?.floorId ?? floors.first.id;
    var managerId = d?.managerId;
    final staff = store.data.staff.where((s) => d != null && s.departmentId == d.id).toList();
    _form(
      context,
      title: t('tab.department'),
      fields: (setState) => [
        _text(name, 'field.name'),
        _dropdown<String>(
          labelKey: 'field.floor',
          value: floorId,
          items: [for (final f in floors) (f.id, f.name)],
          onChanged: (v) => setState(() => floorId = v ?? floorId),
        ),
        _text(order, 'field.order', number: true),
        _text(cols, 'field.cols', number: true),
        _text(rows, 'field.rows', number: true),
        if (staff.isNotEmpty)
          _dropdown<String?>(
            labelKey: 'field.manager',
            value: managerId,
            items: [(null, t('detail.none')), for (final s in staff) (s.id, s.name)],
            onChanged: (v) => setState(() => managerId = v),
          ),
        _text(desc, 'field.description', maxLines: 2),
      ],
      onSave: () {
        if (name.text.trim().isEmpty) return 'err.name_required';
        return store.upsertDepartment(Department(
          id: d?.id ?? makeId('dep'),
          name: name.text.trim(),
          floorId: floorId,
          order: _int(order, 0),
          cols: _int(cols, 4).clamp(1, 1 << 20),
          rows: _int(rows, 3).clamp(1, 1 << 20),
          managerId: managerId,
          description: _blankToNull(desc.text),
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final floorName = {for (final f in store.data.floors) f.id: f.name};
    return _TabScaffold(
      onAdd: () => _edit(context, null),
      children: [
        for (final d in store.data.departments)
          _Row(
            title: d.name,
            subtitle: '${floorName[d.floorId] ?? d.floorId} · ${t('plan.size', {'cols': '${d.cols}', 'rows': '${d.rows}'})}',
            onEdit: () => _edit(context, d),
            onRemove: () async {
              if (!await _confirmRemove(context)) return;
              final err = store.remove(Collection.departments, d.id);
              if (err != null && context.mounted) _toast(context, err);
            },
          ),
      ],
    );
  }
}

// ---------- odalar ----------

class _RoomsTab extends StatelessWidget {
  const _RoomsTab({required this.store});

  final Store store;

  void _edit(BuildContext context, Room? r) {
    final floors = store.data.floors;
    if (floors.isEmpty) return _toast(context, 'err.need_floor');
    final name = TextEditingController(text: r?.name ?? '');
    final order = TextEditingController(text: '${r?.order ?? store.data.rooms.length + 1}');
    final cols = TextEditingController(text: '${r?.cols ?? 3}');
    final rows = TextEditingController(text: '${r?.rows ?? 2}');
    var floorId = r?.floorId ?? floors.first.id;
    var type = r?.type ?? RoomType.other;
    _form(
      context,
      title: t('tab.room'),
      fields: (setState) => [
        _text(name, 'field.name'),
        _dropdown<RoomType>(
          labelKey: 'field.type',
          value: type,
          items: [for (final rt in RoomType.values) (rt, t('room.type.${rt.name}'))],
          onChanged: (v) => setState(() => type = v ?? type),
        ),
        _dropdown<String>(
          labelKey: 'field.floor',
          value: floorId,
          items: [for (final f in floors) (f.id, f.name)],
          onChanged: (v) => setState(() => floorId = v ?? floorId),
        ),
        _text(order, 'field.order', number: true),
        _text(cols, 'field.cols', number: true),
        _text(rows, 'field.rows', number: true),
      ],
      onSave: () {
        if (name.text.trim().isEmpty) return 'err.name_required';
        return store.upsertRoom(Room(
          id: r?.id ?? makeId('oda'),
          name: name.text.trim(),
          type: type,
          floorId: floorId,
          order: _int(order, 0),
          cols: _int(cols, 3).clamp(1, 1 << 20),
          rows: _int(rows, 2).clamp(1, 1 << 20),
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final floorName = {for (final f in store.data.floors) f.id: f.name};
    return _TabScaffold(
      onAdd: () => _edit(context, null),
      children: [
        for (final r in store.data.rooms)
          _Row(
            title: r.name,
            subtitle: '${t('room.type.${r.type.name}')} · ${floorName[r.floorId] ?? r.floorId}',
            onEdit: () => _edit(context, r),
            onRemove: () async {
              if (!await _confirmRemove(context)) return;
              final err = store.remove(Collection.rooms, r.id);
              if (err != null && context.mounted) _toast(context, err);
            },
          ),
      ],
    );
  }
}

// ---------- personel ----------

class _StaffTab extends StatelessWidget {
  const _StaffTab({required this.store});

  final Store store;

  void _edit(BuildContext context, Staff? s) {
    final deps = store.data.departments;
    if (deps.isEmpty) return _toast(context, 'err.need_department');
    final name = TextEditingController(text: s?.name ?? '');
    final title = TextEditingController(text: s?.title ?? '');
    final provider = TextEditingController(text: s?.provider ?? '');
    final model = TextEditingController(text: s?.model ?? '');
    var depId = s?.departmentId ?? deps.first.id;
    var roomId = s?.roomId;
    var kind = s?.kind ?? StaffKind.human;
    var status = s?.status ?? StaffStatus.idle;
    _form(
      context,
      title: t('tab.staff'),
      fields: (setState) => [
        _text(name, 'field.name'),
        _text(title, 'field.title'),
        _dropdown<StaffKind>(
          labelKey: 'field.kind',
          value: kind,
          items: [for (final k in StaffKind.values) (k, t('kind.${k.name}'))],
          onChanged: (v) => setState(() => kind = v ?? kind),
        ),
        _dropdown<String>(
          labelKey: 'field.department',
          value: depId,
          items: [for (final d in deps) (d.id, d.name)],
          onChanged: (v) => setState(() => depId = v ?? depId),
        ),
        if (store.data.rooms.isNotEmpty)
          _dropdown<String?>(
            labelKey: 'field.room',
            value: roomId,
            items: [(null, t('detail.none')), for (final r in store.data.rooms) (r.id, r.name)],
            onChanged: (v) => setState(() => roomId = v),
          ),
        _dropdown<StaffStatus>(
          labelKey: 'field.status',
          value: status,
          items: [for (final st in StaffStatus.values) (st, t('status.${st.name}'))],
          onChanged: (v) => setState(() => status = v ?? status),
        ),
        if (kind == StaffKind.ai) ...[
          _text(provider, 'field.provider'),
          _text(model, 'field.model'),
        ],
      ],
      onSave: () {
        if (name.text.trim().isEmpty) return 'err.name_required';
        return store.upsertStaff(Staff(
          id: s?.id ?? makeId('kisi'),
          name: name.text.trim(),
          kind: kind,
          title: _blankToNull(title.text),
          departmentId: depId,
          roomId: roomId,
          status: status,
          provider: kind == StaffKind.ai ? _blankToNull(provider.text) : null,
          model: kind == StaffKind.ai ? _blankToNull(model.text) : null,
          tools: s?.tools,
          permissions: s?.permissions,
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final depName = {for (final d in store.data.departments) d.id: d.name};
    return _TabScaffold(
      onAdd: () => _edit(context, null),
      children: [
        for (final s in store.data.staff)
          _Row(
            title: s.name,
            subtitle: '${t('kind.${s.kind.name}')} · ${depName[s.departmentId] ?? s.departmentId} · ${t('status.${s.status.name}')}',
            onEdit: () => _edit(context, s),
            onRemove: () async {
              if (!await _confirmRemove(context)) return;
              final err = store.remove(Collection.staff, s.id);
              if (err != null && context.mounted) _toast(context, err);
            },
          ),
      ],
    );
  }
}

// ---------- uygulama bağlantıları ----------

class _AppsTab extends StatelessWidget {
  const _AppsTab({required this.store});

  final Store store;

  static bool _isHttp(String s) {
    final u = Uri.tryParse(s);
    return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
  }

  void _edit(BuildContext context, AppLink? a) {
    final deps = store.data.departments;
    if (deps.isEmpty) return _toast(context, 'err.need_department');
    final name = TextEditingController(text: a?.name ?? '');
    final url = TextEditingController(text: a?.launchUrl ?? '');
    var depId = a?.departmentId ?? deps.first.id;
    var level = a?.level ?? AppLevel.launch;
    _form(
      context,
      title: t('tab.app'),
      fields: (setState) => [
        _text(name, 'field.name'),
        _dropdown<String>(
          labelKey: 'field.department',
          value: depId,
          items: [for (final d in deps) (d.id, d.name)],
          onChanged: (v) => setState(() => depId = v ?? depId),
        ),
        _dropdown<AppLevel>(
          labelKey: 'field.level',
          value: level,
          items: [for (final l in AppLevel.values) (l, t('level.${l.name}'))],
          onChanged: (v) => setState(() => level = v ?? level),
        ),
        _text(url, 'field.url'),
      ],
      onSave: () {
        if (name.text.trim().isEmpty) return 'err.name_required';
        final u = url.text.trim();
        if (level == AppLevel.launch && !_isHttp(u)) return 'err.launch_url';
        return store.upsertAppLink(AppLink(
          id: a?.id ?? makeId('app'),
          name: name.text.trim(),
          departmentId: depId,
          level: level,
          launchUrl: u.isEmpty ? null : u,
          summaryEndpoint: a?.summaryEndpoint,
          requiresApproval: a?.requiresApproval,
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final depName = {for (final d in store.data.departments) d.id: d.name};
    return _TabScaffold(
      onAdd: () => _edit(context, null),
      children: [
        for (final a in store.data.appLinks)
          _Row(
            title: a.name,
            subtitle: '${depName[a.departmentId] ?? a.departmentId} · ${t('level.${a.level.name}')}',
            onEdit: () => _edit(context, a),
            onRemove: () async {
              if (!await _confirmRemove(context)) return;
              final err = store.remove(Collection.appLinks, a.id);
              if (err != null && context.mounted) _toast(context, err);
            },
          ),
      ],
    );
  }
}
