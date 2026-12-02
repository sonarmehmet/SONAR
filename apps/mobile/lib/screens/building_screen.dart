// Bina/kat seçici + 2D kat planı + departman/oda ayrıntısı.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/l10n.dart';
import '../core/layout.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/tokens.dart';
import '../widgets/floor_plan.dart';

class BuildingScreen extends StatefulWidget {
  const BuildingScreen({super.key, required this.store});

  final Store store;

  @override
  State<BuildingScreen> createState() => _BuildingScreenState();
}

class _BuildingScreenState extends State<BuildingScreen> {
  String? _floorId;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final data = widget.store.data;
    if (data.floors.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t('building.empty.title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                t('building.empty.hint'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Tokens.instance.color('textMuted')),
              ),
            ],
          ),
        ),
      );
    }

    final floors = [...data.floors]..sort((a, b) => b.order.compareTo(a.order)); // üst kat başta
    final floor = floors.firstWhere((f) => f.id == _floorId, orElse: () => floors.first);
    final layout = layoutBuilding(data).firstWhere((l) => l.floorId == floor.id);
    String names(List<String> ids) => ids
        .map((id) => [...data.departments.map((d) => (d.id, d.name)), ...data.rooms.map((r) => (r.id, r.name))]
            .firstWhere((e) => e.$1 == id, orElse: () => (id, id))
            .$2)
        .join(', ');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: floors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(floors[i].name),
              selected: floors[i].id == floor.id,
              onSelected: (_) => setState(() {
                _floorId = floors[i].id;
                _selectedId = null;
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FloorPlan(
          floor: floor,
          layout: layout,
          data: data,
          selectedId: _selectedId,
          onSelect: (id) => setState(() => _selectedId = id),
        ),
        if (layout.overflow.isNotEmpty)
          _Warn(t('warn.overflow', {'names': names(layout.overflow)})),
        if (layout.oversize.isNotEmpty)
          _Warn(t('warn.oversize', {'names': names(layout.oversize)})),
        const SizedBox(height: 12),
        _Detail(data: data, selectedId: _selectedId),
      ],
    );
  }
}

class _Warn extends StatelessWidget {
  const _Warn(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Icon(Icons.warning_amber, size: 18, color: Tokens.instance.color('warn')),
            const SizedBox(width: 6),
            Expanded(child: Text(text, style: TextStyle(color: Tokens.instance.color('warn')))),
          ],
        ),
      );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.data, required this.selectedId});

  final SonarData data;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final tk = Tokens.instance;
    if (selectedId == null) {
      return Text(t('detail.select'), style: TextStyle(color: tk.color('textMuted')));
    }
    final dep = data.departments.where((d) => d.id == selectedId).firstOrNull;
    final room = data.rooms.where((r) => r.id == selectedId).firstOrNull;
    if (dep == null && room == null) {
      return Text(t('detail.select'), style: TextStyle(color: tk.color('textMuted')));
    }
    final name = dep?.name ?? room!.name;
    final cols = dep?.cols ?? room!.cols;
    final rows = dep?.rows ?? room!.rows;
    final staff = dep == null
        ? data.staff.where((s) => s.roomId == room!.id).toList()
        : data.staff.where((s) => s.departmentId == dep.id).toList();
    final apps = dep == null ? <AppLink>[] : data.appLinks.where((a) => a.departmentId == dep.id).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            if (room != null) Text(t('room.type.${room.type.name}'), style: TextStyle(color: tk.color('textMuted'))),
            if (dep?.description != null) Text(dep!.description!),
            Text(
              t('plan.size', {'cols': '$cols', 'rows': '$rows'}),
              style: TextStyle(color: tk.color('textMuted')),
            ),
            const Divider(height: 24),
            Text(t('detail.staff'), style: Theme.of(context).textTheme.labelLarge),
            if (staff.isEmpty) Text(t('detail.none'), style: TextStyle(color: tk.color('textMuted'))),
            for (final s in staff)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.name),
                subtitle: Text([t('kind.${s.kind.name}'), if (s.title != null) s.title!].join(' · ')),
                trailing: Text(t('status.${s.status.name}')),
              ),
            if (dep != null) ...[
              const Divider(height: 24),
              Text(t('detail.apps'), style: Theme.of(context).textTheme.labelLarge),
              if (apps.isEmpty) Text(t('detail.none'), style: TextStyle(color: tk.color('textMuted'))),
              for (final a in apps)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                  subtitle: Text(t('level.${a.level.name}')),
                  trailing: a.level == AppLevel.launch && _isHttp(a.launchUrl)
                      ? TextButton(
                          onPressed: () => launchUrl(Uri.parse(a.launchUrl!), mode: LaunchMode.externalApplication),
                          child: Text(t('btn.open')),
                        )
                      : null,
                ),
            ],
          ],
        ),
      ),
    );
  }

  static bool _isHttp(String? url) {
    final u = url == null ? null : Uri.tryParse(url);
    return u != null && (u.scheme == 'http' || u.scheme == 'https');
  }
}
