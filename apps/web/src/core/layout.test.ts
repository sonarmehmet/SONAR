import { describe, expect, it } from 'vitest';
import vectors from '@shared/test-vectors/layout.json';
import fixture from '@shared/test-vectors/minimal-fixture.json';
import empty from '@shared/examples/bos-sirket.json';
import { layoutBuilding, layoutFloor } from './layout';
import type { SonarData } from './types';

describe('yerleşim: resmi vektörler', () => {
  for (const c of vectors.cases) {
    it(c.name, () => expect(layoutFloor(c.floor, c.blocks, vectors.gap)).toEqual(c.expected));
  }
  it('bina: kat sırası', () => {
    const out = layoutBuilding(fixture as SonarData);
    expect(out.map((f) => f.floorId)).toEqual(['kat0', 'kat1']);
    expect(out[1].placements.map((p) => p.id)).toEqual(['dep-a', 'dep-b']);
  });
  it('boş şirket', () => expect(layoutBuilding(empty as SonarData)).toEqual([]));
});
