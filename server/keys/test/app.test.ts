import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';

describe('key service', () => {
  it('answers the health check', async () => {
    const res = await createApp({}).request('/healthz');
    expect(res.status).toBe(200);
    expect(await res.text()).toBe('ok');
  });

  it('serves the public config without secrets', async () => {
    const app = createApp({ CHARTFOX_CLIENT_ID: 'client-1', OPENAIP_API_KEY: 'secret-key' });
    const res = await app.request('/v1/config');
    expect(res.status).toBe(200);
    expect(res.headers.get('cache-control')).toContain('max-age=3600');
    const text = await res.text();
    expect(text).not.toContain('secret-key');
    const body = JSON.parse(text);
    expect(body.chartfox.clientId).toBe('client-1');
    expect(body.chartfox.tokenUrl).toBe('https://api.chartfox.org/oauth/token');
    expect(body.openaip.available).toBe(true);
  });

  it('reports services that are not configured', async () => {
    const body = await (await createApp({}).request('/v1/config')).json();
    expect(body.chartfox).toBeNull();
    expect(body.openaip.available).toBe(false);
  });

  it('limits requests per address and minute', async () => {
    let now = 0;
    let ip = 'a';
    const app = createApp({ RATE_LIMIT_PER_MINUTE: '3' }, { address: () => ip, now: () => now });
    for (let i = 0; i < 3; i++) expect((await app.request('/v1/config')).status).toBe(200);
    const limited = await app.request('/v1/config');
    expect(limited.status).toBe(429);
    expect(limited.headers.get('retry-after')).toBe('60');
    ip = 'b';
    expect((await app.request('/v1/config')).status).toBe(200);
    ip = 'a';
    now = 60_000;
    expect((await app.request('/v1/config')).status).toBe(200);
    // The health check is never limited.
    expect((await app.request('/healthz')).status).toBe(200);
  });

  it('uses X-Forwarded-For only behind a trusted proxy', async () => {
    const trusted = createApp({ RATE_LIMIT_PER_MINUTE: '1', TRUST_PROXY: 'true' });
    const h = (ip: string) => ({ headers: { 'x-forwarded-for': `${ip}, 10.0.0.1` } });
    expect((await trusted.request('/v1/config', h('1.1.1.1'))).status).toBe(200);
    expect((await trusted.request('/v1/config', h('1.1.1.1'))).status).toBe(429);
    expect((await trusted.request('/v1/config', h('2.2.2.2'))).status).toBe(200);
    // Untrusted: the header can't be used to dodge the limit.
    const plain = createApp({ RATE_LIMIT_PER_MINUTE: '1' });
    expect((await plain.request('/v1/config', h('1.1.1.1'))).status).toBe(200);
    expect((await plain.request('/v1/config', h('2.2.2.2'))).status).toBe(429);
  });

  it('answers unknown paths with JSON', async () => {
    const res = await createApp({}).request('/v1/nope');
    expect(res.status).toBe(404);
    expect(await res.json()).toEqual({ error: 'not_found' });
  });
});
