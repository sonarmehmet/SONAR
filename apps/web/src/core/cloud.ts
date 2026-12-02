// Bulut arka ucu sınırı: Firestore'a bağımlılığı tek yerde tutar, sahte uygulamayla test edilir.
export type Rec = Record<string, unknown>;
export interface DocSnapshot { id: string; data: Rec }
export interface ListenEvent { docs: DocSnapshot[]; fromCache: boolean; hasPendingWrites: boolean }
export type WriteOp =
  | { op: 'set'; path: string; data: Rec }
  | { op: 'delete'; path: string };

export interface CloudBackend {
  getDoc(path: string): Promise<Rec | null>;
  listDocs(path: string): Promise<DocSnapshot[]>;
  /** Tek toplu yazma (en fazla 500 işlem). Çevrimdışıyken bağlantı gelene kadar bekleyebilir. */
  commit(ops: WriteOp[]): Promise<void>;
  listenDocs(path: string, cb: (ev: ListenEvent) => void, onError?: (e: unknown) => void): () => void;
}

export interface AuthUser { uid: string; email: string | null }
export interface AuthApi {
  onUser(cb: (user: AuthUser | null) => void): () => void;
  signIn(email: string, password: string): Promise<void>;
  signOut(): Promise<void>;
}

export interface CloudConfig {
  firebase: { apiKey: string; authDomain: string; projectId: string; appId: string };
  companyId: string;
}

/** Yapılandırma yoksa null → uygulama yerel çalışır. Gizli değer depoya yazılmaz (.env). */
export function readCloudConfig(env: Record<string, unknown>): CloudConfig | null {
  const g = (k: string) => (typeof env[k] === 'string' ? (env[k] as string).trim() : '');
  const apiKey = g('VITE_FIREBASE_API_KEY'), authDomain = g('VITE_FIREBASE_AUTH_DOMAIN');
  const projectId = g('VITE_FIREBASE_PROJECT_ID'), appId = g('VITE_FIREBASE_APP_ID');
  if (!apiKey || !authDomain || !projectId || !appId) return null;
  return { firebase: { apiKey, authDomain, projectId, appId }, companyId: g('VITE_SONAR_COMPANY_ID') || 'sirket' };
}
