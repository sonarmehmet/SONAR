import { describe, expect, it } from 'vitest';
import fixture from '@shared/test-vectors/minimal-fixture.json';
import type { CloudBackend, DocSnapshot, ListenEvent, Rec, WriteOp } from './cloud';
import { CloudAdapter, chunk, diff } from './cloudAdapter';
import { Store } from './store';
import type { SonarData } from './types';

const clone = <T,>(v: T): T => JSON.parse(JSON.stringify(v));
const flush = () => new Promise((r) => setTimeout(r, 0));
const data = (): SonarData => clone(fixture) as SonarData;

class FakeServer {
  docs = new Map<string, Rec>();
  commits: WriteOp[][] = [];
  clients: FakeClient[] = [];
  failNext = false;
  client(): FakeClient { const c = new FakeClient(this); this.clients.push(c); return c; }
  list(col: string): DocSnapshot[] {
    return [...this.docs.entries()]
      .filter(([k]) => k.startsWith(col + '/') && k.split('/').length === 4)
      .map(([k, v]) => ({ id: k.split('/')[3], data: clone(v) }))
      .sort((a, b) => (a.id < b.id ? -1 : 1));
  }
}
class FakeClient implements CloudBackend {
  listeners = new Map<string, Set<(e: ListenEvent) => void>>();
  constructor(private s: FakeServer) {}
  async getDoc(path: string) { const d = this.s.docs.get(path); return d ? clone(d) : null; }
  async listDocs(path: string) { return this.s.list(path); }
  async commit(ops: WriteOp[]) {
    if (this.s.failNext) { this.s.failNext = false; throw new Error('ağ hatası'); }
    this.s.commits.push(ops);
    const cols = new Set<string>();
    for (const op of ops) {
      if (op.op === 'set') this.s.docs.set(op.path, clone(op.data)); else this.s.docs.delete(op.path);
      const parts = op.path.split('/'); if (parts.length === 4) cols.add(parts.slice(0, 3).join('/'));
    }
    // Yankı, commit çözülmeden ÖNCE gelir (Firestore'un yerel gecikme telafisi gibi): zor durum.
    for (const col of cols) for (const c of this.s.clients) c.emit(col, c === this);
  }
  emit(col: string, own: boolean) {
    for (const cb of this.listeners.get(col) ?? []) cb({ docs: this.s.list(col), fromCache: false, hasPendingWrites: own });
  }
  listenDocs(path: string, cb: (e: ListenEvent) => void) {
    const set = this.listeners.get(path) ?? new Set(); set.add(cb); this.listeners.set(path, set);
    queueMicrotask(() => cb({ docs: this.s.list(path), fromCache: false, hasPendingWrites: false }));
    return () => { set.delete(cb); };
  }
}

const CID = 'sirket';
const mkPair = () => {
  const server = new FakeServer();
  return { server, a: new CloudAdapter(server.client(), CID), b: new CloudAdapter(server.client(), CID) };
};

describe('diff', () => {
  it('boş sunucuya her şeyi yazar (kök + kayıtlar)', () => {
    const d = data();
    const ops = diff(null, d, CID);
    const n = d.floors.length + d.departments.length + d.rooms.length + d.staff.length + d.appLinks.length;
    expect(ops).toHaveLength(1 + n);
    expect(ops[0]).toMatchObject({ op: 'set', path: 'sonar_companies/sirket' });
  });
  it('değişmeyen veride işlem üretmez', () => expect(diff(data(), data(), CID)).toEqual([]));
  it('yalnız değişen/eklenen/silinen kaydı yazar', () => {
    const before = data(); const after = data();
    after.departments[0].name = 'Yeni Ad';
    after.floors.push({ id: 'kat2', name: '2. Kat', order: 2, plateCols: 8, plateRows: 8 });
    after.departments.splice(1, 1);
    const ops = diff(before, after, CID).map((o) => `${o.op}:${o.path.split('/').slice(2).join('/')}`).sort();
    expect(ops).toEqual(['delete:departments/dep-b', 'set:departments/dep-a', 'set:floors/kat2']);
  });
  it('undefined alanları belgeye yazmaz', () => {
    const d = data(); d.departments[0].managerId = undefined;
    const set = diff(null, d, CID).find((o) => o.path.endsWith('departments/dep-a'));
    expect(set && 'data' in set && 'managerId' in set.data).toBe(false);
  });
  it('500’lük parçalara böler', () => {
    expect(chunk(Array.from({ length: 1200 }, (_, i) => i), 500).map((c) => c.length)).toEqual([500, 500, 200]);
  });
});

describe('CloudAdapter', () => {
  it('kayıt yoksa load null döner', async () => {
    const { a } = mkPair();
    expect(await a.load()).toBeNull();
  });
  it('yaz → başka istemci aynı veriyi yükler', async () => {
    const { a, b } = mkPair();
    await a.save(data());
    const got = await b.load();
    expect(got).not.toBeNull();
    expect(got!.floors.map((f) => f.id).sort()).toEqual(['kat0', 'kat1']);
    expect(got!.staff[0].name).toBe('Test Personel');
    expect(got!.schemaVersion).toBe('0.2.0');
  });
  it('ikinci kayıtta yalnız farkı gönderir', async () => {
    const { a, server } = mkPair();
    const d = data(); await a.save(d);
    server.commits.length = 0;
    const d2 = clone(d); d2.rooms[0].name = 'Yeni Resepsiyon';
    await a.save(d2);
    expect(server.commits).toHaveLength(1);
    expect(server.commits[0]).toHaveLength(1);
  });
  it('çok sayıda kaydı 500’lük toplu yazmalarla gönderir', async () => {
    const { a, server } = mkPair();
    const d = data();
    for (let i = 0; i < 1100; i++) d.floors.push({ id: `k${i}`, name: `K${i}`, order: 10 + i, plateCols: 4, plateRows: 4 });
    await a.save(d);
    expect(server.commits.length).toBeGreaterThanOrEqual(3);
    expect(Math.max(...server.commits.map((c) => c.length))).toBeLessThanOrEqual(500);
    expect(server.docs.size).toBeGreaterThan(1100);
  });
  it('A yazar → B abonesi görür, A kendi yankısını almaz', async () => {
    const { a, b } = mkPair();
    const d = data(); await a.save(d);
    await a.load(); await b.load();
    const gotA: SonarData[] = [], gotB: SonarData[] = [];
    a.subscribe((x) => gotA.push(x)); b.subscribe((x) => gotB.push(x));
    await flush();
    expect(gotA).toHaveLength(0); expect(gotB).toHaveLength(0); // ilk anlık görüntü fark yaratmaz
    const d2 = clone(d); d2.floors.push({ id: 'kat9', name: '9. Kat', order: 9, plateCols: 8, plateRows: 8 });
    await a.save(d2); await flush();
    expect(gotA).toHaveLength(0);
    expect(gotB).toHaveLength(1);
    expect(gotB[0].floors.map((f) => f.id)).toContain('kat9');
  });
  it('silme de B’ye ulaşır; bilinen kayıt sırası korunur', async () => {
    const { a, b } = mkPair();
    const d = data(); await a.save(d); await b.load();
    const gotB: SonarData[] = []; b.subscribe((x) => gotB.push(x)); await flush();
    const d2 = clone(d); d2.departments = d2.departments.filter((x) => x.id !== 'dep-a');
    await a.save(d2); await flush();
    expect(gotB.at(-1)!.departments.map((x) => x.id)).toEqual(['dep-b']);
  });
  it('yazma hatasında durum error olur, sonraki kayıt başarısız değişikliği yeniden dener', async () => {
    const { a, server } = mkPair();
    const d = data(); await a.save(d);
    const states: string[] = []; a.onStatus((s) => states.push(s));
    const d2 = clone(d); d2.floors[0].name = 'Değişti';
    server.failNext = true;
    await a.save(d2);
    expect(a.status()).toBe('error');
    await a.save(d2); // aynı veri; fark hâlâ bilinen (kaydedilmiş) duruma göre hesaplanır
    expect(a.status()).toBe('idle');
    expect(server.docs.get('sonar_companies/sirket/floors/kat0')!.name).toBe('Değişti');
    expect(states).toContain('error');
  });
  it('yazılamayan yerel değişiklik uzak veriyle ezilmez', async () => {
    const { a, b, server } = mkPair();
    const d = data(); await a.save(d); await a.load();
    const gotA: SonarData[] = []; a.subscribe((x) => gotA.push(x)); await flush();
    const d2 = clone(d); d2.floors[0].name = 'Yerel Değişiklik';
    server.failNext = true; await a.save(d2); // başarısız → dirty
    const e = clone(d); e.floors.push({ id: 'kat7', name: '7', order: 7, plateCols: 4, plateRows: 4 });
    await b.load(); await b.save(e); await flush();
    expect(gotA).toHaveLength(0); // dirty iken uzak veri uygulanmaz
  });
});

describe('Store + CloudAdapter', () => {
  it('iki depo aynı sunucuda senkron kalır', async () => {
    const server = new FakeServer();
    const sA = new Store(new CloudAdapter(server.client(), CID));
    const sB = new Store(new CloudAdapter(server.client(), CID));
    await sA.init(); await sB.init();
    expect(sA.upsert('floors', { id: 'k0', name: 'Zemin', order: 0, plateCols: 12, plateRows: 8 })).toBeNull();
    await flush(); await flush();
    expect(sB.getSnapshot().floors.map((f) => f.id)).toEqual(['k0']);
    expect(sB.upsert('departments', { id: 'd1', name: 'Muhasebe', floorId: 'k0', order: 1, cols: 4, rows: 3 })).toBeNull();
    await flush(); await flush();
    expect(sA.getSnapshot().departments.map((d) => d.name)).toEqual(['Muhasebe']);
    sA.dispose(); sB.dispose();
  });
  it('sunucu boşsa yerel veriyi ilk kez yükler (fallback)', async () => {
    const server = new FakeServer();
    const local = { label: 'local', load: async () => data(), save: async () => {} };
    const s = new Store(new CloudAdapter(server.client(), CID));
    await s.init(local); await flush();
    expect(s.getSnapshot().floors).toHaveLength(2);
    expect(server.docs.has('sonar_companies/sirket')).toBe(true);
    s.dispose();
  });
  it('geçersiz bulut verisinde yazmaları engeller (veri kaybı yok)', async () => {
    const server = new FakeServer();
    const seed = new CloudAdapter(server.client(), CID); await seed.save(data());
    // Bozuk kayıt: departman olmayan kata işaret ediyor.
    server.docs.set('sonar_companies/sirket/departments/dep-a', { id: 'dep-a', name: 'X', floorId: 'yok', order: 1, cols: 1, rows: 1 });
    const s = new Store(new CloudAdapter(server.client(), CID));
    await s.init();
    expect(s.adapter.status!()).toBe('error');
    expect(s.upsert('floors', { id: 'z', name: 'Z', order: 5, plateCols: 4, plateRows: 4 })).toBe('err.sync_blocked');
    expect(s.remove('floors', 'kat0')).toBe('err.sync_blocked');
    expect(server.docs.has('sonar_companies/sirket/floors/kat0')).toBe(true);
    s.dispose();
  });
  it('geçersiz uzak değişiklik yok sayılır', async () => {
    const server = new FakeServer();
    const sA = new Store(new CloudAdapter(server.client(), CID));
    await sA.init();
    sA.upsert('floors', { id: 'k0', name: 'Zemin', order: 0, plateCols: 12, plateRows: 8 });
    await flush(); await flush();
    const writer = new CloudAdapter(server.client(), CID);
    await writer.load();
    await server.client().commit([{ op: 'set', path: 'sonar_companies/sirket/departments/bozuk', data: { id: 'bozuk', name: 'B', floorId: 'yok', order: 1, cols: 1, rows: 1 } }]);
    await flush();
    expect(sA.getSnapshot().departments).toEqual([]);
    expect(sA.adapter.status!()).toBe('error');
    sA.dispose();
  });
});

describe('adoptRoot yarışı', () => {
  it('ilk okuma sürerken gelen yazma kaybolmaz', async () => {
    const root = { schemaVersion: '0.2.0', company: { id: 'c', name: 'Ş' } };
    let docs: Record<string, unknown> | null = null;
    const cbs: Record<string, (ev: { docs: { id: string; data: Record<string, unknown> }[] }) => void> = {};
    const backend = {
      getDoc: async () => (docs ? (docs as Record<string, unknown>) : null),
      listDocs: async () => [],
      commit: async () => undefined,
      listenDocs: (path: string, cb: (ev: { docs: { id: string; data: Record<string, unknown> }[] }) => void) => { cbs[path] = cb; cb({ docs: [] }); return () => undefined; },
    } as never;
    const a = new CloudAdapter(backend, 'c');
    const got: unknown[] = [];
    expect(await a.load()).toBeNull();
    a.subscribe((d) => got.push(d));
    await Promise.resolve();
    docs = root; // okuma (null döndü) sürerken sunucuya yazıldı
    cbs['sonar_companies/c/floors']({ docs: [{ id: 'k0', data: { id: 'k0', name: 'Zemin', order: 0, plateCols: 12, plateRows: 8 } }] });
    await new Promise((r) => setTimeout(r, 0));
    expect(got).toHaveLength(1);
  });
});
