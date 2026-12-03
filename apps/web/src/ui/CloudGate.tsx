import { useEffect, useRef, useState } from 'react';
import type { AuthApi, CloudConfig } from '../core/cloud';
import { CloudAdapter } from '../core/cloudAdapter';
import { LocalAdapter } from '../core/sync';
import { Store } from '../core/store';
import { t } from '../core/l10n';
import App from '../App';
import type { ReadDoc } from './SummaryView';

type Phase =
  | { kind: 'loading' }
  | { kind: 'login' }
  | { kind: 'ready'; store: Store; readDoc: ReadDoc };

/** Bulut yapılandırılmışsa: giriş → bulut deposu → uygulama. Çıkışta depo bırakılır. */
export function CloudGate({ cfg }: { cfg: CloudConfig }) {
  const [phase, setPhase] = useState<Phase>({ kind: 'loading' });
  const [authError, setAuthError] = useState(false);
  const [busy, setBusy] = useState(false);
  const authRef = useRef<AuthApi | null>(null);
  const storeRef = useRef<Store | null>(null);

  useEffect(() => {
    let off: (() => void) | null = null;
    let cancelled = false;
    void import('../core/firebaseBackend').then(async ({ createFirebase }) => {
      const { backend, auth } = await createFirebase(cfg);
      if (cancelled) return;
      authRef.current = auth;
      off = auth.onUser(async (user) => {
        storeRef.current?.dispose(); storeRef.current = null;
        if (!user) { setPhase({ kind: 'login' }); return; }
        setPhase({ kind: 'loading' });
        const store = new Store(new CloudAdapter(backend, cfg.companyId));
        await store.init(new LocalAdapter());
        if (cancelled) { store.dispose(); return; }
        storeRef.current = store;
        setPhase({ kind: 'ready', store, readDoc: (p) => backend.getDoc(p) });
      });
    }).catch(() => { if (!cancelled) setPhase({ kind: 'login' }); setAuthError(true); });
    return () => { cancelled = true; off?.(); storeRef.current?.dispose(); };
  }, [cfg]);

  if (phase.kind === 'ready') return <App store={phase.store} readDoc={phase.readDoc} onSignOut={() => void authRef.current?.signOut()} />;
  if (phase.kind === 'loading') return <div className="gate"><p className="muted">{t('auth.loading')}</p></div>;

  const submit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    setBusy(true); setAuthError(false);
    try { await authRef.current?.signIn(String(f.get('email') ?? ''), String(f.get('password') ?? '')); }
    catch { setAuthError(true); }
    setBusy(false);
  };
  return (
    <div className="gate">
      <form className="form gate-card" onSubmit={(e) => void submit(e)}>
        <div className="brand"><strong>{t('app.title')}</strong><span>{t('app.subtitle')}</span></div>
        <h3>{t('auth.title')}</h3>
        <label><span>{t('auth.email')}</span><input name="email" type="email" autoComplete="username" required /></label>
        <label><span>{t('auth.password')}</span><input name="password" type="password" autoComplete="current-password" required /></label>
        {authError && <p className="error" role="alert">{t('auth.error')}</p>}
        <button type="submit" className="primary" disabled={busy}>{t('auth.sign_in')}</button>
      </form>
    </div>
  );
}
