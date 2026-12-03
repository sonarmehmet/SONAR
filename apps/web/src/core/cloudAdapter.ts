// Bulut SyncAdapter'ı. Veri yerleşimi:
//   sonar_companies/{cid}                      -> { schemaVersion, company }
//   sonar_companies/{cid}/{koleksiyon}/{id}    -> kaydın kendisi
// Kurallar: firebase/sonar.rules.fragment
import type { CloudBackend, Rec, WriteOp } from './cloud';
import type { SyncAdapter, SyncStatus } from './sync';
import type { SonarData } from './types';

export const COLLECTIONS = ['floors', 'departments', 'rooms', 'staff', 'appLinks', 'approvals'] as const;
export type Col = (typeof COLLECTIONS)[number];
export const MAX_BATCH = 500;

/** undefined alanları atar (Firestore undefined kabul etmez). */
export function clean(v: unknown): Rec {
  return JSON.parse(JSON.stringify(v)) as Rec;
}
/** Anahtar sırasından bağımsız karşılaştırma için kararlı metin. */
export function stable(v: unknown): string {
  if (Array.isArray(v)) return `[${v.map(stable).join(',')}]`;
  if (v && typeof v === 'object') {
    const o = v as Rec;
    return `{${Object.keys(o).sort().filter((k) => o[k] !== undefined).map((k) => `${JSON.stringify(k)}:${stable(o[k])}`).join(',')}}`;
  }
  return JSON.stringify(v) ?? 'null';
}

const rootOf = (d: SonarData): Rec => clean({ schemaVersion: d.schemaVersion, company: d.company });
const byId = (arr: { id: string }[]): Map<string, string> => new Map(arr.map((x) => [x.id, stable(clean(x))]));

export function diff(known: SonarData | null, next: SonarData, cid: string): WriteOp[] {
  const base = `sonar_companies/${cid}`;
  const ops: WriteOp[] = [];
  if (!known || stable(rootOf(known)) !== stable(rootOf(next))) ops.push({ op: 'set', path: base, data: rootOf(next) });
  for (const col of COLLECTIONS) {
    const before = byId((known?.[col] ?? []) as { id: string }[]);
    const after = next[col] as { id: string }[];
    const ids = new Set<string>();
    for (const item of after) {
      ids.add(item.id);
      if (before.get(item.id) !== stable(clean(item))) ops.push({ op: 'set', path: `${base}/${col}/${item.id}`, data: clean(item) });
    }
    for (const id of before.keys()) if (!ids.has(id)) ops.push({ op: 'delete', path: `${base}/${col}/${id}` });
  }
  return ops;
}

export function chunk<T>(arr: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < arr.length; i += size) out.push(arr.slice(i, i + size));
  return out;
}

export class CloudAdapter implements SyncAdapter {
  readonly label = 'cloud';
  private known: SonarData | null = null;
  private cache = new Map<Col, Map<string, Rec>>();
  private seen = new Set<Col>();
  private pending = 0;
  private dirty = false;
  private queue: Promise<void> = Promise.resolve();
  private state: SyncStatus = 'idle';
  private statusCbs = new Set<(s: SyncStatus) => void>();
  private remoteCb: ((d: SonarData) => void) | null = null;

  constructor(private backend: CloudBackend, private companyId: string) {}

  private get base(): string { return `sonar_companies/${this.companyId}`; }

  status = (): SyncStatus => this.state;
  onStatus = (cb: (s: SyncStatus) => void): (() => void) => { this.statusCbs.add(cb); return () => this.statusCbs.delete(cb); };
  reportInvalid = (): void => this.setState('error');
  private setState(s: SyncStatus): void {
    if (this.state === s) return;
    this.state = s;
    this.statusCbs.forEach((cb) => cb(s));
  }

  async load(): Promise<SonarData | null> {
    const root = await this.backend.getDoc(this.base);
    if (!root) return null;
    const lists = await Promise.all(COLLECTIONS.map((c) => this.backend.listDocs(`${this.base}/${c}`)));
    COLLECTIONS.forEach((c, i) => this.cache.set(c, new Map(lists[i].map((d) => [d.id, d.data]))));
    this.known = this.build(root);
    return this.known;
  }

  /** Önbellekten SonarData kurar; bilinen sırayı korur, yeni kayıtları id sırasıyla ekler. */
  private build(root: Rec): SonarData {
    const out: Rec = { schemaVersion: root.schemaVersion, company: root.company };
    for (const col of COLLECTIONS) {
      const m = this.cache.get(col) ?? new Map<string, Rec>();
      const prev = ((this.known?.[col] ?? []) as { id: string }[]);
      const list: Rec[] = [];
      const used = new Set<string>();
      for (const p of prev) {
        const d = m.get(p.id);
        if (d) { list.push({ ...d, id: p.id }); used.add(p.id); }
      }
      for (const id of [...m.keys()].sort()) if (!used.has(id)) list.push({ ...(m.get(id) as Rec), id });
      out[col] = list;
    }
    return out as unknown as SonarData;
  }

  private sameData(a: SonarData, b: SonarData): boolean {
    if (stable(rootOf(a)) !== stable(rootOf(b))) return false;
    for (const col of COLLECTIONS) {
      const x = byId(a[col] as { id: string }[]), y = byId(b[col] as { id: string }[]);
      if (x.size !== y.size) return false;
      for (const [id, s] of x) if (y.get(id) !== s) return false;
    }
    return true;
  }

  private applyToCache(ops: WriteOp[]): void {
    for (const op of ops) {
      const parts = op.path.split('/');
      if (parts.length !== 4) continue; // kök belge önbellekte tutulmaz
      const col = parts[2] as Col, id = parts[3];
      const m = this.cache.get(col) ?? new Map<string, Rec>();
      if (op.op === 'set') m.set(id, op.data); else m.delete(id);
      this.cache.set(col, m);
    }
  }

  save(data: SonarData): Promise<void> {
    this.pending++;
    this.setState('pending');
    const run = this.queue.then(() => this.doSave(data));
    this.queue = run.then(() => undefined, () => undefined);
    return run.then(
      () => { this.pending--; if (this.pending === 0) { this.setState('idle'); this.maybeEmit(); } },
      () => { this.pending--; this.dirty = true; this.setState('error'); },
    );
  }

  private async doSave(data: SonarData): Promise<void> {
    const ops = diff(this.known, data, this.companyId);
    if (ops.length === 0) { this.dirty = false; return; }
    this.applyToCache(ops);
    for (const part of chunk(ops, MAX_BATCH)) await this.backend.commit(part);
    this.known = data;
    this.dirty = false;
  }

  /** Yazılamayan yerel değişiklik varken (dirty) veya yazma sürerken uzak veri üzerine yazılmaz. */
  private maybeEmit(): void {
    if (!this.remoteCb || this.pending > 0 || this.dirty || this.seen.size < COLLECTIONS.length) return;
    if (!this.known) { this.adoptRoot(); return; }
    const next = this.build(rootOf(this.known));
    if (this.sameData(this.known, next)) return;
    this.known = next;
    this.remoteCb(next);
  }

  /** Açılışta sunucu boştu (load → null); başka bir cihaz şirketi oluşturunca ilk kez burada benimsenir. */
  private adopting = false;
  private adoptAgain = false;
  private adoptRoot(): void {
    if (this.adopting) { this.adoptAgain = true; return; } // okuma sürerken olay geldi: bitince yeniden dene
    this.adopting = true;
    void this.backend.getDoc(this.base).then(
      (root) => {
        this.adopting = false;
        const again = this.adoptAgain;
        this.adoptAgain = false;
        if (!root && again && this.remoteCb) { this.adoptRoot(); return; }
        if (!root || !this.remoteCb || this.known || this.pending > 0 || this.dirty) return;
        this.known = this.build(root);
        this.remoteCb(this.known);
      },
      () => { this.adopting = false; this.setState('error'); },
    );
  }

  subscribe(cb: (data: SonarData) => void): () => void {
    this.remoteCb = cb;
    const offs = COLLECTIONS.map((col) =>
      this.backend.listenDocs(
        `${this.base}/${col}`,
        (ev) => { this.cache.set(col, new Map(ev.docs.map((d) => [d.id, d.data]))); this.seen.add(col); this.maybeEmit(); },
        () => this.setState('error'),
      ));
    return () => { offs.forEach((o) => o()); this.remoteCb = null; };
  }
}
