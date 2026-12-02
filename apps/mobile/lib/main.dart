import 'package:flutter/material.dart';

import 'app.dart';
import 'core/l10n.dart';
import 'core/store.dart';
import 'core/sync.dart';
import 'core/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Tokens.load();
  await L10n.load();
  final store = Store(LocalAdapter());
  await store.init();
  runApp(SonarApp(store: store));
}
