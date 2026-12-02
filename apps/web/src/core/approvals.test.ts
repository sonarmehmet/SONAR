import { describe, expect, it } from 'vitest';
import fixture from '@shared/test-vectors/minimal-fixture.json';
import { Store } from './store';
import { LocalAdapter } from './sync';
import type { SonarData } from './types';

const mk = () => new Store(new LocalAdapter(), structuredClone(fixture) as SonarData);
const base = { kind: 'financial' as const, summary: 'Ödeme onayı', requestedBy: 'kisi-1' };

describe('onaylar', () => {
  it('talep bekliyor olarak doğar', () => {
    const s = mk();
    expect(s.requestApproval(base)).toBeNull();
    const a = s.getSnapshot().approvals[0];
    expect(a.status).toBe('pending');
    expect(a.decidedAt).toBeUndefined();
    expect(a.summary).toBe('Ödeme onayı');
  });
  it('boş özeti reddeder', () => {
    const s = mk();
    expect(s.requestApproval({ ...base, summary: '   ' })).toBe('err.summary_required');
    expect(s.getSnapshot().approvals).toHaveLength(0);
  });
  it('personel yoksa talebi reddeder', () => {
    const s = new Store(new LocalAdapter());
    expect(s.requestApproval(base)).toBe('err.need_staff');
  });
  it('bilinmeyen talep edeni reddeder', () => {
    const s = mk();
    expect(s.requestApproval({ ...base, requestedBy: 'yok' })).toBe('err.import_invalid');
    expect(s.getSnapshot().approvals).toHaveLength(0);
  });
  it('onaylar ve zaman yazar', () => {
    const s = mk(); s.requestApproval(base);
    const id = s.getSnapshot().approvals[0].id;
    expect(s.decideApproval(id, 'approved', new Date('2026-12-01T10:00:00Z'))).toBeNull();
    const a = s.getSnapshot().approvals[0];
    expect(a.status).toBe('approved');
    expect(a.decidedAt).toBe('2026-12-01T10:00:00.000Z');
  });
  it('karar sonrası değiştirilemez', () => {
    const s = mk(); s.requestApproval(base);
    const id = s.getSnapshot().approvals[0].id;
    s.decideApproval(id, 'rejected');
    expect(s.decideApproval(id, 'approved')).toBe('err.approval_decided');
    expect(s.getSnapshot().approvals[0].status).toBe('rejected');
  });
  it('karar sonrası silinemez, bekleyen silinebilir', () => {
    const s = mk(); s.requestApproval(base); s.requestApproval({ ...base, summary: 'İkinci' });
    const [a, b] = s.getSnapshot().approvals;
    s.decideApproval(a.id, 'approved');
    expect(s.remove('approvals', a.id)).toBe('err.approval_decided');
    expect(s.remove('approvals', b.id)).toBeNull();
    expect(s.getSnapshot().approvals.map((x) => x.id)).toEqual([a.id]);
  });
  it('doğrudan upsert ile karar atlanamaz: özeti kurcalamak reddedilir', () => {
    const s = mk(); s.requestApproval(base);
    const a = s.getSnapshot().approvals[0];
    expect(s.upsert('approvals', { ...a, status: 'approved', decidedAt: new Date().toISOString(), summary: 'Başka' })).toBe('err.import_invalid');
    expect(s.upsert('approvals', { ...a, status: 'approved' })).toBe('err.import_invalid'); // decidedAt yok
    expect(s.getSnapshot().approvals[0].status).toBe('pending');
  });
  it('doğrudan upsert ile hazır onaylı kayıt oluşturulamaz', () => {
    const s = mk();
    expect(s.upsert('approvals', { id: 'x1', kind: 'other', status: 'approved', requestedBy: 'kisi-1', createdAt: new Date().toISOString(), decidedAt: new Date().toISOString() })).toBe('err.import_invalid');
  });
  it('onayı olan personel silinemez (denetim)', () => {
    const s = mk(); s.requestApproval(base);
    expect(s.remove('staff', 'kisi-1')).toBe('err.staff_has_approvals');
    expect(s.getSnapshot().staff).toHaveLength(1);
  });
});
