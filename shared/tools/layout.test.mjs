import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { layoutFloor, layoutBuilding } from '../reference/layout.mjs';

const vectors = JSON.parse(
  readFileSync(new URL('../test-vectors/layout.json', import.meta.url), 'utf8'),
);

for (const c of vectors.cases) {
  test(`layout: ${c.name}`, () => {
    const got = layoutFloor(c.floor, c.blocks, vectors.gap);
    assert.deepEqual(got, c.expected);
  });
}

test('layoutBuilding: kat sirasi ve blok kaynaklari', () => {
  const fx = JSON.parse(
    readFileSync(new URL('../test-vectors/minimal-fixture.json', import.meta.url), 'utf8'),
  );
  const out = layoutBuilding(fx);
  assert.deepEqual(out.map((f) => f.floorId), ['kat0', 'kat1']);
  assert.equal(out[0].placements[0].id, 'oda-1');
  assert.deepEqual(out[1].placements.map((p) => p.id), ['dep-a', 'dep-b']);
});

test('layoutBuilding: bos sirket', () => {
  const empty = JSON.parse(
    readFileSync(new URL('../examples/bos-sirket.json', import.meta.url), 'utf8'),
  );
  assert.deepEqual(layoutBuilding(empty), []);
});
