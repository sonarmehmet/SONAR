import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/l10n.dart';
import 'core/models.dart';
import 'core/store.dart';
import 'core/tokens.dart';
import 'screens/approvals_screen.dart';
import 'screens/building_screen.dart';
import 'screens/editor_screen.dart';

class SonarApp extends StatelessWidget {
  const SonarApp({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: t('app.title'),
        debugShowCheckedModeBanner: false,
        theme: Tokens.instance.theme(),
        home: HomeShell(store: store),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final Store store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  Future<void> _export(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: widget.store.exportJson()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('data.exported'))));
    }
  }

  void _import(BuildContext context) {
    final text = TextEditingController();
    var errors = <String>[];
    showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(t('data.import_title')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('data.import_hint')),
                const SizedBox(height: 8),
                TextField(controller: text, maxLines: 6),
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(t('data.import_errors'), style: TextStyle(color: Tokens.instance.color('danger'))),
                  for (final e in errors.take(5))
                    Text(e.startsWith('err.') ? t(e) : e, style: TextStyle(color: Tokens.instance.color('danger'))),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t('btn.cancel'))),
            FilledButton(
              onPressed: () {
                final errs = widget.store.importJson(text.text);
                if (errs.isEmpty) {
                  Navigator.pop(dialog);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('data.import_done'))));
                } else {
                  setState(() => errors = errs);
                }
              },
              child: Text(t('btn.import')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final pending =
            widget.store.data.approvals.where((a) => a.status == ApprovalStatus.pending).length;
        final pages = <Widget>[
          BuildingScreen(store: widget.store),
          EditorScreen(store: widget.store),
          ApprovalsScreen(store: widget.store),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text('${t('app.title')} · ${t('app.subtitle')}'),
            actions: [
              PopupMenuButton<String>(
                tooltip: t('data.menu'),
                onSelected: (v) => v == 'export' ? _export(context) : _import(context),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'export', child: Text(t('btn.export'))),
                  PopupMenuItem(value: 'import', child: Text(t('btn.import'))),
                ],
              ),
            ],
          ),
          body: SafeArea(child: pages[_tab]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.apartment), label: t('nav.floors')),
              NavigationDestination(icon: const Icon(Icons.edit_outlined), label: t('nav.editor')),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: pending > 0,
                  label: Text('$pending'),
                  child: const Icon(Icons.verified_outlined),
                ),
                label: t('nav.approvals'),
              ),
            ],
          ),
        );
      },
    );
  }
}
