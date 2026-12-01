import { emptyData, type Collection, type SonarData } from './types';
import type { SyncAdapter } from './sync';
import { validateData } from './validate';

type Listener = () => void;
type Item = { id: string; [k: string]: unknown };

export function makeId(prefix: string): string {
  const rand = Math.random().toString(36).slice(2, 8);
  return `${prefix}-${rand}`;
}

export class Store {
  private data: SonarData;
  private listeners = new Set<Listener>();
  constructor(private adapter: SyncAdapter, initial: SonarData = emptyData()) { this.data = initial; }

  getSnapshot = (): SonarData => this.data;
  subscribe = (l: Listener): (() => void) => { this.listeners.add(l); return () => this.listeners.delete(l); };

  async init(): Promise<void> {
    const loaded = await this.adapter.load();
    if (loaded && validateData(loaded).length === 0) this.commit(loaded, false);
  }

  private commit(next: SonarData, persist = true): void {
    this.data = next;
    if (persist) void this.adapter.save(next);
    this.listeners.forEach((l) => l());
  }

  /** Ekler veya günceller. Hata anahtarı döner (l10n), başarıda null. */
  upsert(col: Collection, item: Item): string | null {
    const list = this.data[col] as unknown as Item[];
    const exists = list.some((x) => x.id === item.id);
    const next = exists ? list.map((x) => (x.id === item.id ? item : x)) : [...list, item];
    const candidate = { ...this.data, [col]: next } as SonarData;
    if (validateData(candidate).length) return 'err.import_invalid';
    this.commit(candidate);
    return null;
  }

  /** Silme; bağlı kayıt varsa engellenir (veri kaybı yok). */
  remove(col: Collection, id: string): string | null {
    const d = this.data;
    if (col === 'floors' && (d.departments.some((x) => x.floorId === id) || d.rooms.some((x) => x.floorId === id)))
      return 'err.floor_not_empty';
    if (col === 'departments' && (d.staff.some((x) => x.departmentId === id) || d.appLinks.some((x) => x.departmentId === id)))
      return 'err.dep_not_empty';
    const next = { ...d, [col]: (d[col] as unknown as Item[]).filter((x) => x.id !== id) } as unknown as SonarData;
    if (col === 'rooms') next.staff = d.staff.map((s) => (s.roomId === id ? { ...s, roomId: undefined } : s));
    if (col === 'departments') next.departments = next.departments.map((x) => (x.managerId === id ? { ...x, managerId: undefined } : x));
    if (col === 'staff') next.departments = next.departments.map((x) => (x.managerId === id ? { ...x, managerId: undefined } : x));
    this.commit(next);
    return null;
  }

  replaceAll(data: unknown): string[] {
    const errs = validateData(data);
    if (errs.length) return errs;
    this.commit(data as SonarData);
    return [];
  }
}
