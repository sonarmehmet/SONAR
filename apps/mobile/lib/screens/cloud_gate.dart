// Bulut yapılandırılmışsa: giriş -> bulut deposu -> uygulama (web'deki CloudGate ile aynı akış).
// Çıkışta/oturum değişince depo bırakılır.
import 'package:flutter/material.dart';

import '../app.dart';
import '../core/cloud.dart';
import '../core/cloud_adapter.dart';
import '../core/firebase_backend.dart';
import '../core/l10n.dart';
import '../core/store.dart';
import '../core/sync.dart';

enum _Phase { loading, login, ready }

class CloudGate extends StatefulWidget {
  const CloudGate({super.key, required this.config});

  final CloudConfig config;

  @override
  State<CloudGate> createState() => _CloudGateState();
}

class _CloudGateState extends State<CloudGate> {
  _Phase _phase = _Phase.loading;
  bool _authError = false;
  bool _busy = false;
  AuthApi? _auth;
  CloudBackend? _backend;
  Store? _store;
  void Function()? _off;
  int _gen = 0; // eski oturum işleri yeni oturumu ezmesin

  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final client = await createFirebase(widget.config);
      if (!mounted) return;
      _auth = client.auth;
      _backend = client.backend;
      _off = client.auth.onUser(_onUser);
    } catch (_) {
      if (mounted) {
        setState(() {
          _phase = _Phase.login;
          _authError = true;
        });
      }
    }
  }

  Future<void> _onUser(AuthUser? user) async {
    final gen = ++_gen;
    _store?.dispose();
    _store = null;
    if (user == null) {
      if (mounted) setState(() => _phase = _Phase.login);
      return;
    }
    if (mounted) setState(() => _phase = _Phase.loading);
    final store = Store(CloudAdapter(_backend!, widget.config.companyId));
    await store.init(fallback: LocalAdapter());
    if (!mounted || gen != _gen) {
      store.dispose();
      return;
    }
    setState(() {
      _store = store;
      _phase = _Phase.ready;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _authError = false;
    });
    try {
      await _auth?.signIn(_email.text.trim(), _password.text);
    } catch (_) {
      if (mounted) setState(() => _authError = true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  void dispose() {
    _gen++;
    _off?.call();
    _store?.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _Phase.ready:
        return HomeShell(store: _store!, onSignOut: () => _auth?.signOut());
      case _Phase.loading:
        return Scaffold(body: Center(child: Text(t('auth.loading'))));
      case _Phase.login:
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('${t('app.title')} · ${t('app.subtitle')}', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 16),
                      Text(t('auth.title'), style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: InputDecoration(labelText: t('auth.email')),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(labelText: t('auth.password')),
                        onSubmitted: (_) => _busy ? null : _submit(),
                      ),
                      if (_authError) ...[
                        const SizedBox(height: 10),
                        Text(t('auth.error'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: Text(t('auth.sign_in')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }
}
