// Senkron adaptörü sınırı. Şimdi yalnız yerel (localStorage). Mobil ile gerçek senkron için
// aynı arayüzü uygulayan bir bulut adaptörü eklenecek (karar: docs/01-mimari.md).
import type { SonarData } from './types';

export interface SyncAdapter {
  readonly label: string;
  load(): Promise<SonarData | null>;
  save(data: SonarData): Promise<void>;
  subscribe?(cb: (data: SonarData) => void): () => void;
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
