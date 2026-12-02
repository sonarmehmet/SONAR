import 'package:flutter/material.dart';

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
