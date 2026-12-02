// Bulut arka ucu sınırı (apps/web/src/core/cloud.ts ile aynı): Firestore'a bağımlılık tek yerde
// (firebase_backend.dart) tutulur, mantık sahte arka uçla test edilir.
typedef Rec = Map<String, dynamic>;

class DocSnapshot {
  const DocSnapshot(this.id, this.data);

  final String id;
  final Rec data;
}

class ListenEvent {
  const ListenEvent({required this.docs, this.fromCache = false, this.hasPendingWrites = false});

  final List<DocSnapshot> docs;
  final bool fromCache;
  final bool hasPendingWrites;
}

class WriteOp {
  const WriteOp.set(this.path, this.data) : isSet = true;
  const WriteOp.delete(this.path)
      : isSet = false,
        data = null;

  final bool isSet;
  final String path;
  final Rec? data;
}

abstract class CloudBackend {
  Future<Rec?> getDoc(String path);
  Future<List<DocSnapshot>> listDocs(String path);

  /// Tek toplu yazma (en fazla 500 işlem). Çevrimdışıyken bağlantı gelene kadar bekleyebilir.
  Future<void> commit(List<WriteOp> ops);

  /// Dinlemeyi bırakan işlevi döner.
  void Function() listenDocs(
    String path,
    void Function(ListenEvent ev) cb, {
    void Function(Object error)? onError,
  });
}

class AuthUser {
  const AuthUser({required this.uid, this.email});

  final String uid;
  final String? email;
}

abstract class AuthApi {
  /// Oturum değişimlerini bildirir; dinlemeyi bırakan işlevi döner.
  void Function() onUser(void Function(AuthUser? user) cb);
  Future<void> signIn(String email, String password);
  Future<void> signOut();
}

/// Firebase yapılandırması. Gizli değerler depoya yazılmaz; derleme sırasında verilir:
///   flutter run --dart-define=SONAR_FIREBASE_API_KEY=... (README'ye bak)
class CloudConfig {
  const CloudConfig({
    required this.apiKey,
    required this.appId,
    required this.projectId,
    required this.messagingSenderId,
    this.companyId = 'sirket',
  });

  final String apiKey;
  final String appId;
  final String projectId;
  final String messagingSenderId;

  /// sonar-finance'teki companies/{cid} ile AYNI olmalı (users/{uid}.companyId eşleşmesi için).
  final String companyId;

  /// Yapılandırma yoksa null → uygulama yerel çalışır.
  static CloudConfig? fromEnvironment() {
    const apiKey = String.fromEnvironment('SONAR_FIREBASE_API_KEY');
    const appId = String.fromEnvironment('SONAR_FIREBASE_APP_ID');
    const projectId = String.fromEnvironment('SONAR_FIREBASE_PROJECT_ID');
    const sender = String.fromEnvironment('SONAR_FIREBASE_SENDER_ID');
    const company = String.fromEnvironment('SONAR_COMPANY_ID');
    return fromValues(
      apiKey: apiKey,
      appId: appId,
      projectId: projectId,
      messagingSenderId: sender,
      companyId: company,
    );
  }

  static CloudConfig? fromValues({
    required String apiKey,
    required String appId,
    required String projectId,
    required String messagingSenderId,
    String companyId = '',
  }) {
    final k = apiKey.trim(), a = appId.trim(), p = projectId.trim(), s = messagingSenderId.trim();
    if (k.isEmpty || a.isEmpty || p.isEmpty || s.isEmpty) return null;
    final c = companyId.trim();
    return CloudConfig(
      apiKey: k,
      appId: a,
      projectId: p,
      messagingSenderId: s,
      companyId: c.isEmpty ? 'sirket' : c,
    );
  }
}
