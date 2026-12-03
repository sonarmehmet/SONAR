// sonar-finance `stats/summary` belgesini AppSummary'ye çevirir (docs/03). Salt okunur; para tam sayı kuruş.
import type { Rec } from './cloud';

export type MetricKind = 'money' | 'count' | 'text';
export interface Metric { key: string; labelKey: string; kind: MetricKind; value: number | string; unit?: string }
export interface AppSummary {
  appId: string; fetchedAt: string; sourceUpdatedAt?: string;
  status: 'ok' | 'stale' | 'error'; errorKey?: string; currency?: string; metrics: Metric[];
}

export const STALE_MS = 24 * 3600 * 1000;
const isInt = (v: unknown): v is number => typeof v === 'number' && Number.isInteger(v);
const int = (v: unknown): number => (isInt(v) ? v : 0);

/** `updatedAt`: ISO metin, epoch ms (sayı) veya Firestore Timestamp ({seconds}/toDate) olabilir. */
export function toIso(v: unknown): string | undefined {
  let ms: number | undefined;
  if (typeof v === 'string') ms = Date.parse(v);
  else if (typeof v === 'number') ms = v;
  else if (v && typeof v === 'object') {
    const o = v as { toDate?: () => Date; seconds?: number };
    if (typeof o.toDate === 'function') ms = o.toDate().getTime();
    else if (typeof o.seconds === 'number') ms = o.seconds * 1000;
  }
  return ms === undefined || Number.isNaN(ms) ? undefined : new Date(ms).toISOString();
}

export function summaryError(appId: string, errorKey: string, now: Date): AppSummary {
  return { appId, fetchedAt: now.toISOString(), status: 'error', errorKey, metrics: [] };
}

/** raw: stats/summary belgesi (yoksa null). Ay anahtarı yerel değil UTC değil: 'YYYY-MM' içinde bulunulan ay (now'ın yerel ayı). */
export function financeSummary(appId: string, raw: Rec | null, currency: string | undefined, now: Date): AppSummary {
  if (!raw) return summaryError(appId, 'summary.err.missing', now);
  const ym = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`;
  const months = (raw.months && typeof raw.months === 'object' ? raw.months : {}) as Record<string, Rec | undefined>;
  const cur = months[ym] ?? {};
  const upd = toIso(raw.updatedAt);
  const stale = upd === undefined || now.getTime() - Date.parse(upd) > STALE_MS;
  const m = (key: string, v: unknown): Metric => ({ key, labelKey: `metric.${key}`, kind: 'money', value: int(v) });
  return {
    appId, fetchedAt: now.toISOString(), ...(upd ? { sourceUpdatedAt: upd } : {}),
    status: stale ? 'stale' : 'ok', currency: currency || 'TRY',
    metrics: [
      m('receivable', raw.receivableMinor), m('payable', raw.payableMinor), m('cash', raw.cashMinor), m('bank', raw.bankMinor),
      m('monthIncome', cur.incomeMinor), m('monthExpense', cur.expenseMinor),
    ],
  };
}

/** Kuruş → "1.234,56 ₺" tarzı; float aritmetiği yok (tam sayı bölme). */
export function formatMinor(minor: number, currency = 'TRY'): string {
  const neg = minor < 0, abs = Math.abs(minor);
  const whole = Math.trunc(abs / 100), frac = String(abs % 100).padStart(2, '0');
  const grouped = String(whole).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  const sym = currency === 'TRY' ? '₺' : currency;
  return `${neg ? '-' : ''}${grouped},${frac} ${sym}`;
}

/** Hata/eski durumda son bilinen metrikleri silmez (docs/03). */
export function mergeLast(prev: AppSummary | undefined, next: AppSummary): AppSummary {
  if (next.status === 'error' && prev && prev.metrics.length) return { ...next, status: 'error', metrics: prev.metrics, currency: prev.currency, sourceUpdatedAt: prev.sourceUpdatedAt };
  return next;
}
