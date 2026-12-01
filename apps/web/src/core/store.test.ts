import { describe, expect, it } from 'vitest';
import fixture from '@shared/test-vectors/minimal-fixture.json';
import { Store } from './store';
import { LocalAdapter } from './sync';
import type { SonarData } from './types';

const mk = () => new Store(new LocalAdapter(), structuredClone(fixture) as SonarData);

describe('depo', () => {
  it('kat ekler', () => {
    const s = mk();
    expect(s.upsert('floors', { id: 'k2', name: '2. Kat', order: 2, plateCols: 10, plateRows: 6 })).toBeNull();
    expect(s.getSnapshot().floors).toHaveLength(3);
  });
  it('olmayan kata departman eklemeyi reddeder', () => {
    const s = mk();
    const err = s.upsert('departments', { id: 'x', name: 'X', floorId: 'yok', order: 1, cols: 2, rows: 2 });
    expect(err).toBe('err.import_invalid');
    expect(s.getSnapshot().departments).toHaveLength(2);
  });
  it('dolu katı silmeyi engeller', () => {
    expect(mk().remove('floors', 'kat1')).toBe('err.floor_not_empty');
  });
  it('personelli departmanı silmeyi engeller', () => {
    expect(mk().remove('departments', 'dep-a')).toBe('err.dep_not_empty');
  });
  it('boş departmanı siler', () => {
    const s = mk();
    expect(s.remove('departments', 'dep-b')).toBeNull();
    expect(s.getSnapshot().departments.map((d) => d.id)).toEqual(['dep-a']);
  });
  it('odayı silince personelin roomId temizlenir', () => {
    const s = mk();
    s.upsert('staff', { ...s.getSnapshot().staff[0], roomId: 'oda-1' });
    s.remove('rooms', 'oda-1');
    expect(s.getSnapshot().staff[0].roomId).toBeUndefined();
  });
  it('geçersiz içe aktarmayı reddeder', () => {
    const s = mk();
    expect(s.replaceAll({ foo: 1 }).length).toBeGreaterThan(0);
    expect(s.getSnapshot().floors).toHaveLength(2);
  });
});
