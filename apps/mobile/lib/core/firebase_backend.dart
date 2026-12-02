// CloudBackend + AuthApi için gerçek Firebase uygulaması.
// DENENMEDİ: gerçek Firestore/Auth'a karşı çalıştırılmadı, derlenmedi (bu ortamda Flutter ve ağ yok).
// Mantık cloud_adapter.dart'ta ve sahte arka uçla testli; burası yalnız ince bir köprüdür.
// Firestore'un yerel önbelleği Android/iOS'ta varsayılan olarak açıktır (çevrimdışı okuma/yazma kuyruğu).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fa;
import 'package:firebase_core/firebase_core.dart';

import 'cloud.dart';

class FirebaseClient {
  const FirebaseClient({required this.backend, required this.auth});

  final CloudBackend backend;
  final AuthApi auth;
}

FirebaseClient? _client;

/// Aynı süreçte tek örnek (Firebase iki kez başlatılamaz).
Future<FirebaseClient> createFirebase(CloudConfig cfg) async {
  final existing = _client;
  if (existing != null) return existing;
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: cfg.apiKey,
        appId: cfg.appId,
        messagingSenderId: cfg.messagingSenderId,
        projectId: cfg.projectId,
      ),
    );
  }
  final client = FirebaseClient(
    backend: _FirestoreBackend(FirebaseFirestore.instance),
    auth: _FirebaseAuthApi(fa.FirebaseAuth.instance),
  );
  _client = client;
  return client;
}

class _FirestoreBackend implements CloudBackend {
  _FirestoreBackend(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Rec?> getDoc(String path) async {
    final snap = await _db.doc(path).get();
    return snap.exists ? snap.data() : null;
  }

  @override
  Future<List<DocSnapshot>> listDocs(String path) async {
    final snap = await _db.collection(path).get();
    return [for (final d in snap.docs) DocSnapshot(d.id, d.data())];
  }

  @override
  Future<void> commit(List<WriteOp> ops) async {
    final batch = _db.batch();
    for (final op in ops) {
      final ref = _db.doc(op.path);
      if (op.isSet) {
        batch.set(ref, op.data!);
      } else {
        batch.delete(ref);
      }
    }
    await batch.commit();
  }

  @override
  void Function() listenDocs(
    String path,
    void Function(ListenEvent ev) cb, {
    void Function(Object error)? onError,
  }) {
    final sub = _db.collection(path).snapshots(includeMetadataChanges: true).listen(
      (snap) => cb(ListenEvent(
        docs: [for (final d in snap.docs) DocSnapshot(d.id, d.data())],
        fromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      )),
      onError: (Object e) => onError?.call(e),
    );
    return () {
      sub.cancel();
    };
  }
}

class _FirebaseAuthApi implements AuthApi {
  _FirebaseAuthApi(this._auth);

  final fa.FirebaseAuth _auth;

  @override
  void Function() onUser(void Function(AuthUser? user) cb) {
    final sub = _auth.authStateChanges().listen(
          (u) => cb(u == null ? null : AuthUser(uid: u.uid, email: u.email)),
        );
    return () {
      sub.cancel();
    };
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
