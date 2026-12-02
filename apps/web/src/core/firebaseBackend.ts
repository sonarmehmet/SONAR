// CloudBackend + AuthApi için gerçek Firebase uygulaması.
// DENENMEDİ: gerçek Firestore/Auth'a karşı çalıştırılmadı (bu ortamda erişim yok). Mantık cloudAdapter.ts'te
// ve sahte arka uçla testli; burası yalnız ince bir köprüdür. Yalnız yapılandırma varken dinamik yüklenir.
import type { AuthApi, CloudBackend, CloudConfig } from './cloud';

type Client = { backend: CloudBackend; auth: AuthApi };
const clients = new Map<string, Promise<Client>>();

/** Aynı yapılandırma için tek örnek (StrictMode çift çalıştırmada Firestore iki kez başlatılamaz). */
export function createFirebase(cfg: CloudConfig): Promise<Client> {
  const key = `${cfg.firebase.projectId}/${cfg.firebase.appId}`;
  let c = clients.get(key);
  if (!c) { c = build(cfg); clients.set(key, c); c.catch(() => clients.delete(key)); }
  return c;
}

async function build(cfg: CloudConfig): Promise<Client> {
  const [{ initializeApp }, fs, au] = await Promise.all([
    import('firebase/app'), import('firebase/firestore'), import('firebase/auth'),
  ]);
  const app = initializeApp(cfg.firebase);
  // Kalıcı yerel önbellek (sonar-finance ile aynı karar): çevrimdışı okuma/yazma kuyruğu.
  const db = fs.initializeFirestore(app, {
    localCache: fs.persistentLocalCache({ tabManager: fs.persistentSingleTabManager(undefined) }),
  });
  const fa = au.getAuth(app);

  const backend: CloudBackend = {
    async getDoc(path) {
      const snap = await fs.getDoc(fs.doc(db, path));
      return snap.exists() ? (snap.data() as Record<string, unknown>) : null;
    },
    async listDocs(path) {
      const snap = await fs.getDocs(fs.collection(db, path));
      return snap.docs.map((d) => ({ id: d.id, data: d.data() as Record<string, unknown> }));
    },
    async commit(ops) {
      const batch = fs.writeBatch(db);
      for (const op of ops) {
        const ref = fs.doc(db, op.path);
        if (op.op === 'set') batch.set(ref, op.data); else batch.delete(ref);
      }
      await batch.commit();
    },
    listenDocs(path, cb, onError) {
      return fs.onSnapshot(
        fs.collection(db, path), { includeMetadataChanges: true },
        (snap) => cb({
          docs: snap.docs.map((d) => ({ id: d.id, data: d.data() as Record<string, unknown> })),
          fromCache: snap.metadata.fromCache, hasPendingWrites: snap.metadata.hasPendingWrites,
        }),
        (e) => onError?.(e),
      );
    },
  };

  const auth: AuthApi = {
    onUser: (cb) => au.onAuthStateChanged(fa, (u) => cb(u ? { uid: u.uid, email: u.email } : null)),
    signIn: async (email, password) => { await au.signInWithEmailAndPassword(fa, email, password); },
    signOut: () => au.signOut(fa),
  };
  return { backend, auth };
}
