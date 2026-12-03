import { describe, expect, it } from 'vitest';
import vec from '@shared/test-vectors/summary.json';
import { financeSummary, formatMinor, mergeLast, toIso } from './summary';
import type { Rec } from './cloud';

describe('summary: ortak vektörler', () => {
  const now = new Date(vec.now);
  for (const c of vec.cases) {
    it(c.ad, () => {
      const s = financeSummary('app-1', c.raw as Rec | null, (c as { currency?: string }).currency, now);
      expect(s.status).toBe(c.status);
      if ('errorKey' in c) expect(s.errorKey).toBe(c.errorKey);
      const got = Object.fromEntries(s.metrics.map((m) => [m.key, m.value]));
      expect(got).toEqual(c.values);
    });
  }
});

describe('summary: yardımcılar', () => {
  it('kuruş biçimleme, float yok', () => {
    expect(formatMinor(123456)).toBe('1.234,56 ₺');
    expect(formatMinor(5)).toBe('0,05 ₺');
    expect(formatMinor(-100000, 'EUR')).toBe('-1.000,00 EUR');
  });
  it('Timestamp biçimleri', () => {
    expect(toIso({ seconds: 0 })).toBe('1970-01-01T00:00:00.000Z');
    expect(toIso({ toDate: () => new Date(0) })).toBe('1970-01-01T00:00:00.000Z');
    expect(toIso('bozuk')).toBeUndefined();
  });
  it('hatada son bilinen değer silinmez', () => {
    const ok = financeSummary('a', { cashMinor: 7, updatedAt: new Date().toISOString() }, 'TRY', new Date());
    const err = financeSummary('a', null, 'TRY', new Date());
    const m = mergeLast(ok, err);
    expect(m.status).toBe('error');
    expect(m.metrics.find((x) => x.key === 'cash')?.value).toBe(7);
  });
});
