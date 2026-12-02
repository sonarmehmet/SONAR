// Senkron adaptörü sınırı. Yerel (localStorage) ve bulut (cloudAdapter.ts) uygular.
// Mobil de aynı sözleşmeyi uygular (docs/01-mimari.md, K1).
import type { SonarData } from './types';

export type SyncStatus = 'idle' | 'pending' | 'error';

export interface SyncAdapter {
  readonly label: string;
  /** Kayıt yoksa null. */
  load(): Promise<SonarData | null>;
  save(data: SonarData): Promise<void>;
  /** Uzak değişiklikleri bildirir; kendi yazmalarının yankısını BİLDİRMEZ. */
  subscribe?(cb: (data: SonarData) => void): () => void;
  status?(): SyncStatus;
  onStatus?(cb: (s: SyncStatus) => void): () => void;
  /** Depo, uzak veriyi geçersiz bulduğunda çağırır. */
  reportInvalid?(): void;
}

const KEY = 'sonar.data.v1';

export class LocalAdapter implements SyncAdapter {
  readonly label = 'local';
  async load(): Promise<SonarData | null> {
    try {
      const raw = localStorage.getItem(KEY);
      return raw ? (JSON.parse(raw) as SonarData) : null;
    } catch { return null; }
  }
  async save(data: SonarData): Promise<void> {
    try { localStorage.setItem(KEY, JSON.stringify(data)); } catch { /* depolama kapalı olabilir */ }
  }
}
