import { useState } from 'react';
import type { Approval, SonarData } from '../core/types';
import type { Store } from '../core/store';
import { t } from '../core/l10n';

const KINDS: Approval['kind'][] = ['financial', 'delete', 'criticalSetting', 'externalSend', 'productionChange', 'other'];

const when = (iso?: string) => (iso ? new Date(iso).toLocaleString('tr-TR') : '');

export function Approvals({ data, store }: { data: SonarData; store: Store }) {
  const [kind, setKind] = useState<Approval['kind']>('financial');
  const [summary, setSummary] = useState('');
  const [requestedBy, setRequestedBy] = useState('');
  const [error, setError] = useState<string | null>(null);

  const staffName = (id: string) => data.staff.find((s) => s.id === id)?.name ?? id;
  const pending = data.approvals.filter((a) => a.status === 'pending')
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  const decided = data.approvals.filter((a) => a.status !== 'pending')
    .sort((a, b) => (b.decidedAt ?? '').localeCompare(a.decidedAt ?? ''));

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    const by = requestedBy || data.staff[0]?.id || '';
    const err = store.requestApproval({ kind, summary, requestedBy: by });
    setError(err);
    if (!err) setSummary('');
  };
  const decide = (id: string, status: 'approved' | 'rejected') => setError(store.decideApproval(id, status));

  const row = (a: Approval, actions: boolean) => (
    <li key={a.id} className="approval">
      <div>
        <strong>{t(`approval.kind.${a.kind}`)}</strong>
        <span className={`badge ${a.status}`}>{t(`approval.status.${a.status}`)}</span>
        <p>{a.summary}</p>
        <small className="muted">
          {t('approval.requested_by')}: {staffName(a.requestedBy)} · {when(a.createdAt)}
          {a.decidedAt ? ` · ${t('approval.decided_at')}: ${when(a.decidedAt)}` : ''}
        </small>
      </div>
      {actions && (
        <span className="row">
          <button className="primary" onClick={() => decide(a.id, 'approved')}>{t('approval.approve')}</button>
          <button className="danger" onClick={() => decide(a.id, 'rejected')}>{t('approval.reject')}</button>
        </span>
      )}
    </li>
  );

  return (
    <div className="approvals">
      <h3>{t('approval.title')}</h3>

      <form onSubmit={submit} className="form">
        <h4>{t('approval.new')}</h4>
        <label><span>{t('approval.kind')}</span>
          <select value={kind} onChange={(e) => setKind(e.target.value as Approval['kind'])}>
            {KINDS.map((k) => <option key={k} value={k}>{t(`approval.kind.${k}`)}</option>)}
          </select>
        </label>
        <label><span>{t('approval.summary')}</span>
          <input value={summary} onChange={(e) => setSummary(e.target.value)} />
        </label>
        <label><span>{t('approval.requested_by')}</span>
          <select value={requestedBy || data.staff[0]?.id || ''} onChange={(e) => setRequestedBy(e.target.value)}>
            {data.staff.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </label>
        {error && <p className="error" role="alert">{t(error)}</p>}
        <div className="row"><button type="submit" className="primary">{t('btn.add')}</button></div>
      </form>

      <h4>{t('approval.pending')} ({pending.length})</h4>
      {pending.length === 0 ? <p className="muted">{t('approval.empty')}</p> : <ul className="list">{pending.map((a) => row(a, true))}</ul>}

      {decided.length > 0 && (<>
        <h4>{t('approval.decided')}</h4>
        <ul className="list">{decided.map((a) => row(a, false))}</ul>
      </>)}
    </div>
  );
}
