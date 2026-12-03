import { useCallback, useEffect, useRef, useState } from 'react';
import type { Rec } from '../core/cloud';
import { t } from '../core/l10n';
import { financeSummary, formatMinor, mergeLast, summaryError, type AppSummary } from '../core/summary';

export type ReadDoc = (path: string) => Promise<Rec | null>;

/** `summary` seviyesindeki uygulamanın salt okunur özeti. Yazma yok. */
export function SummaryView({ appId, path, readDoc }: { appId: string; path: string | undefined; readDoc: ReadDoc | undefined }) {
  const [sum, setSum] = useState<AppSummary | null>(null);
  const [busy, setBusy] = useState(false);
  const last = useRef<AppSummary | undefined>(undefined);

  const load = useCallback(async () => {
    if (!path || !readDoc) return;
    setBusy(true);
    const now = new Date();
    let next: AppSummary;
    try {
      const raw = await readDoc(path);
      let currency: string | undefined;
      const parts = path.split('/');
      if (parts.length >= 2) {
        try { const c = await readDoc(parts.slice(0, 2).join('/')); if (c && typeof c.currency === 'string') currency = c.currency; } catch { /* para birimi varsayılan */ }
      }
      next = financeSummary(appId, raw, currency, now);
    } catch { next = summaryError(appId, 'summary.err.read', now); }
    const merged = mergeLast(last.current, next);
    last.current = merged;
    setSum(merged); setBusy(false);
  }, [appId, path, readDoc]);

  useEffect(() => { last.current = undefined; setSum(null); void load(); }, [load]);

  if (!path) return <p className="muted small">{t('summary.no_endpoint')}</p>;
  if (!readDoc) return <p className="muted small">{t('summary.err.local')}</p>;
  if (!sum) return <p className="muted small">{t('summary.loading')}</p>;
  const old = sum.status !== 'ok';
  return (
    <div className="summary">
      {sum.status === 'error' && <p className="error small" role="alert">{t(sum.errorKey ?? 'summary.err.read')}</p>}
      {sum.metrics.length > 0 && (
        <dl className={old ? 'metrics old' : 'metrics'}>
          {sum.metrics.map((m) => (
            <div key={m.key}>
              <dt>{t(m.labelKey)}</dt>
              <dd>{m.kind === 'money' && typeof m.value === 'number' ? formatMinor(m.value, sum.currency) : String(m.value)}</dd>
            </div>
          ))}
        </dl>
      )}
      <p className="muted small">
        {old && sum.metrics.length > 0 && <strong>{t('summary.stale')} · </strong>}
        {sum.sourceUpdatedAt && t('summary.updated', { when: new Date(sum.sourceUpdatedAt).toLocaleString('tr-TR') })}
        {' '}<button disabled={busy} onClick={() => void load()}>{t('summary.refresh')}</button>
      </p>
    </div>
  );
}
