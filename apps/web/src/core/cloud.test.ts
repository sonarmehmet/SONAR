import { describe, expect, it } from 'vitest';
import { readCloudConfig } from './cloud';

const full = {
  VITE_FIREBASE_API_KEY: 'k', VITE_FIREBASE_AUTH_DOMAIN: 'x.firebaseapp.com',
  VITE_FIREBASE_PROJECT_ID: 'p', VITE_FIREBASE_APP_ID: 'a',
};
describe('readCloudConfig', () => {
  it('eksikse null (yerel mod)', () => {
    expect(readCloudConfig({})).toBeNull();
    expect(readCloudConfig({ ...full, VITE_FIREBASE_APP_ID: '' })).toBeNull();
    expect(readCloudConfig({ ...full, VITE_FIREBASE_API_KEY: 5 })).toBeNull();
  });
  it('tam ise yapılandırma, şirket varsayılanı sirket', () => {
    expect(readCloudConfig(full)).toEqual({ firebase: { apiKey: 'k', authDomain: 'x.firebaseapp.com', projectId: 'p', appId: 'a' }, companyId: 'sirket' });
    expect(readCloudConfig({ ...full, VITE_SONAR_COMPANY_ID: ' acme ' })!.companyId).toBe('acme');
  });
});
