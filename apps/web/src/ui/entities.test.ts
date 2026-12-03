import { describe, expect, it } from 'vitest';
import fixture from '@shared/test-vectors/minimal-fixture.json';
import { buildItem, tabDef } from './entities';
import type { SonarData } from '../core/types';

const t = (k: string) => k;
const mk = (): SonarData => {
  const d = structuredClone(fixture) as SonarData;
  d.rooms.push({ id: 'oda-2', name: 'Toplantı', type: 'meeting', floorId: 'kat0', order: 2, cols: 3, rows: 3 });
  d.staff[0] = { ...d.staff[0], roomId: 'oda-2', tools: ['arama'], permissions: ['oku'], title: 'Yönetici' };
  d.departments[0] = { ...d.departments[0], managerId: 'kisi-1', description: 'Açıklama' };
  return d;
};
const valuesOf = (def: ReturnType<typeof tabDef>, it: Record<string, unknown>) =>
  Object.fromEntries(def.fields.map((f) => [f.key, it[f.key] === undefined ? '' : String(it[f.key])]));

describe('buildItem: düzenlemede veri kaybı yok', () => {
  it('personel düzenlenince roomId, tools, permissions korunur', () => {
    const d = mk(); const def = tabDef('staff', d, t);
    const cur = d.staff[0] as unknown as Record<string, unknown>;
    const r = buildItem(def, { ...valuesOf(def, cur), status: 'working' }, 'kisi-1', cur);
    expect('item' in r && r.item).toMatchObject({ id: 'kisi-1', status: 'working', roomId: 'oda-2', tools: ['arama'], permissions: ['oku'] });
  });
  it('departman düzenlenince managerId korunur', () => {
    const d = mk(); const def = tabDef('department', d, t);
    const cur = d.departments[0] as unknown as Record<string, unknown>;
    const r = buildItem(def, { ...valuesOf(def, cur), name: 'Yeni Ad' }, 'dep-a', cur);
    expect('item' in r && r.item).toMatchObject({ name: 'Yeni Ad', managerId: 'kisi-1' });
  });
  it('boşaltılan isteğe bağlı form alanı kaldırılır', () => {
    const d = mk(); const def = tabDef('staff', d, t);
    const cur = d.staff[0] as unknown as Record<string, unknown>;
    const r = buildItem(def, { ...valuesOf(def, cur), title: '' }, 'kisi-1', cur);
    expect('item' in r && 'title' in r.item).toBe(false);
  });
  it('uygulama düzenlenince summaryEndpoint korunur; başlatma dışında launchUrl düşer', () => {
    const d = mk();
    d.appLinks[0] = { ...d.appLinks[0], summaryEndpoint: 'companies/sirket/stats/summary' };
    const def = tabDef('app', d, t);
    const cur = d.appLinks[0] as unknown as Record<string, unknown>;
    const r = buildItem(def, { ...valuesOf(def, cur), level: 'summary' }, 'app-1', cur);
    expect('item' in r && r.item).toMatchObject({ level: 'summary', summaryEndpoint: 'companies/sirket/stats/summary' });
    expect('item' in r && 'launchUrl' in r.item).toBe(false);
  });
  it('yeni kayıtta mevcut yok: yalnız form alanları + id', () => {
    const d = mk(); const def = tabDef('room', d, t);
    const r = buildItem(def, { ...def.defaults(), name: 'Yeni Oda' }, null);
    expect('item' in r && Object.keys(r.item).sort()).toEqual(['cols', 'floorId', 'id', 'name', 'order', 'rows', 'type']);
  });
});

describe('buildItem: doğrulama', () => {
  it('boş sayı alanı 0 sayılmaz', () => {
    const d = mk(); const def = tabDef('floor', d, t);
    expect(buildItem(def, { ...def.defaults(), order: '' }, null)).toEqual({ error: 'err.import_invalid' });
  });
  it('aralık dışı ve ondalık sayı reddedilir', () => {
    const d = mk(); const def = tabDef('floor', d, t);
    expect(buildItem(def, { ...def.defaults(), plateCols: '0' }, null)).toEqual({ error: 'err.import_invalid' });
    expect(buildItem(def, { ...def.defaults(), plateRows: '2.5' }, null)).toEqual({ error: 'err.import_invalid' });
  });
  it('ad boşsa err.name_required; başlatma adresi http(s) olmalı', () => {
    const d = mk();
    expect(buildItem(tabDef('room', d, t), { ...tabDef('room', d, t).defaults(), name: ' ' }, null)).toEqual({ error: 'err.name_required' });
    const app = tabDef('app', d, t);
    expect(buildItem(app, { ...app.defaults(), name: 'X', launchUrl: 'ftp://x' }, null)).toEqual({ error: 'err.launch_url' });
  });
});
