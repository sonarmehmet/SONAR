import tr from '@shared/l10n/tr.json';

const table = tr as Record<string, string>;

export function t(key: string, vars?: Record<string, string>): string {
  let s = table[key];
  if (s === undefined) return key;
  if (vars) for (const [k, v] of Object.entries(vars)) s = s.replaceAll(`{${k}}`, v);
  return s;
}
