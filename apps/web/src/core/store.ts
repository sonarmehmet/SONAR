import { emptyData, type Approval, type Collection, type SonarData } from './types';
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
  private unsubRemote: (() => void) | null = null;
  /** Uzak veri okunamadıysa true: yazmalar, verinin üzerine yazılmasın diye engellenir (replaceAll hariç). */
  private blocked = false;
  constructor(readonly adapter: SyncAdapter, initial: SonarData = emptyData()) { this.data = initial; }

  getSnapshot = (): SonarData => this.data;
  subscribe = (l: Listener): (() => void) => { this.listeners.add(l); return () => this.listeners.delete(l); };

  /**
   * Yükler ve uzak değişikliklere abone olur. `fallback`: kaynakta hiç kayıt yoksa (null) oradaki
   * geçerli veri (ör. yerel kayıt) ilk kez yüklenir ve kaynağa yazılır.
   */
  async init(fallback?: SyncAdapter): Promise<void> {
    const loaded = await this.adapter.load();
    if (loaded) {
      if (validateData(loaded).length === 0) this.commit(loaded, false);
      else { this.blocked = true; this.adapter.reportInvalid?.(); }
    } else if (fallback) {
      const local = await fallback.load();
      if (local && validateData(local).length === 0 && local.floors.length > 0) this.commit(local, true);
    }
    this.unsubRemote = this.adapter.subscribe?.((remote) => {
      if (validateData(remote).length) { this.adapter.reportInvalid?.(); return; }
      this.commit(remote, false);
    }) ?? null;
  }

  dispose(): void { this.unsubRemote?.(); this.unsubRemote = null; }

  private commit(next: SonarData, persist = true): void {
    this.data = next;
    if (persist) void this.adapter.save(next);
    this.listeners.forEach((l) => l());
  }

  /** Ekler veya günceller. Hata anahtarı döner (l10n), başarıda null. */
  upsert(col: Collection, item: Item): string | null {
    if (this.blocked) return 'err.sync_blocked';
    const list = this.data[col] as unknown as Item[];
    const exists = list.some((x) => x.id === item.id);
    if (col === 'approvals') {
      const err = this.checkApproval(item, this.data.approvals.find((x) => x.id === item.id));
      if (err) return err;
    }
    const next = exists ? list.map((x) => (x.id === item.id ? item : x)) : [...list, item];
    const candidate = { ...this.data, [col]: next } as SonarData;
    if (validateData(candidate).length) return 'err.import_invalid';
    this.commit(candidate);
    return null;
  }

  /** Silme; bağlı kayıt varsa engellenir (veri kaybı yok). */
  remove(col: Collection, id: string): string | null {
    if (this.blocked) return 'err.sync_blocked';
    const d = this.data;
    if (col === 'approvals' && d.approvals.some((x) => x.id === id && x.status !== 'pending')) return 'err.approval_decided';
    if (col === 'staff' && d.approvals.some((x) => x.requestedBy === id)) return 'err.staff_has_approvals';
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

  /** Onay kuralı: yeni onay 'pending' doğar; mevcut onay yalnız bekliyorken ve yalnız status/decidedAt değişerek karara bağlanır. */
  private checkApproval(item: Item, existing: Approval | undefined): string | null {
    const status = item.status;
    if (!existing) return status === 'pending' && item.decidedAt === undefined ? null : 'err.import_invalid';
    if (existing.status !== 'pending') return 'err.approval_decided';
    if (status !== 'approved' && status !== 'rejected') return 'err.import_invalid';
    if (typeof item.decidedAt !== 'string') return 'err.import_invalid';
    const before = existing as unknown as Item;
    const keys = new Set([...Object.keys(before), ...Object.keys(item)]);
    for (const k of keys) {
      if (k === 'status' || k === 'decidedAt') continue;
      if (before[k] !== item[k]) return 'err.import_invalid';
    }
    return null;
  }

  /** Yeni onay talebi (bekliyor). */
  requestApproval(input: { kind: Approval['kind']; summary: string; requestedBy: string }): string | null {
    const summary = input.summary.trim();
    if (!summary) return 'err.summary_required';
    if (this.data.staff.length === 0) return 'err.need_staff';
    const item: Approval = {
      id: makeId('onay'), kind: input.kind, status: 'pending', requestedBy: input.requestedBy,
      summary, createdAt: new Date().toISOString(),
    };
    return this.upsert('approvals', item as unknown as Item);
  }

  /** Bekleyen onayı karara bağlar; karar sonrası değişmez. */
  decideApproval(id: string, status: 'approved' | 'rejected', now: Date = new Date()): string | null {
    const cur = this.data.approvals.find((x) => x.id === id);
    if (!cur) return 'err.import_invalid';
    if (cur.status !== 'pending') return 'err.approval_decided';
    return this.upsert('approvals', { ...cur, status, decidedAt: now.toISOString() } as unknown as Item);
  }

  replaceAll(data: unknown): string[] {
    const errs = validateData(data);
    if (errs.length) return errs;
    this.blocked = false;
    this.commit(data as SonarData);
    return [];
  }
}
