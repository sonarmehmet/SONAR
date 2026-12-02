import 'package:flutter/material.dart';

import 'app.dart';
import 'core/cloud.dart';
import 'core/l10n.dart';
import 'core/store.dart';
import 'core/sync.dart';
import 'core/tokens.dart';
import 'screens/cloud_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Tokens.load();
  await L10n.load();

  // Bulut yapılandırması (--dart-define) varsa giriş + Firestore; yoksa yerel mod.
  final cloud = CloudConfig.fromEnvironment();
  if (cloud != null) {
    runApp(SonarApp(home: CloudGate(config: cloud)));
    return;
  }
  final store = Store(LocalAdapter());
  await store.init();
  runApp(SonarApp(home: HomeShell(store: store)));
}
