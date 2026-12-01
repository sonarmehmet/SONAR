import { describe, expect, it } from 'vitest';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import tr from '@shared/l10n/tr.json';

function walk(dir: string): string[] {
  return readdirSync(dir).flatMap((n) => {
    const p = join(dir, n);
    return statSync(p).isDirectory() ? walk(p) : /\.(ts|tsx)$/.test(n) && !n.includes('.test.') ? [p] : [];
  });
}

describe('l10n', () => {
  it("kodda t('...') ile kullanılan her sabit anahtar tr.json'da var", () => {
    const keys = new Set<string>();
    for (const f of walk(join(__dirname, '..'))) {
      for (const m of readFileSync(f, 'utf8').matchAll(/\bt\(\s*['"]([\w.]+)['"]/g)) keys.add(m[1]);
    }
    const missing = [...keys].filter((k) => !(k in tr));
    expect(missing).toEqual([]);
    expect(keys.size).toBeGreaterThan(20);
  });
  it('dinamik anahtar aileleri tam', () => {
    for (const v of ['reception','openOffice','executive','meeting','lounge','training','rnd','controlCenter','server','other']) expect(tr).toHaveProperty([`room.type.${v}`]);
    for (const v of ['idle','working','waiting','error']) expect(tr).toHaveProperty([`status.${v}`]);
    for (const v of ['launch','summary','action']) expect(tr).toHaveProperty([`level.${v}`]);
    for (const v of ['human','ai']) expect(tr).toHaveProperty([`kind.${v}`]);
  });
});
