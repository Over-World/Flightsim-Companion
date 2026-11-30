import { Hono } from 'hono';
import type { Context, MiddlewareHandler } from 'hono';

/** Settings from the environment (Docker env file or Worker secrets). */
export interface Env {
  /** Public OAuth client (PKCE) for ChartFox; not a secret. */
  CHARTFOX_CLIENT_ID?: string;
  /** App-owned OpenAIP key; never leaves the server (used from M6 on). */
  OPENAIP_API_KEY?: string;
  /** Requests per client IP and minute; default 60. */
  RATE_LIMIT_PER_MINUTE?: string;
  /** "true" behind a reverse proxy that sets X-Forwarded-For. */
  TRUST_PROXY?: string;
}

/** Which address a request comes from, for rate limiting. */
export type ClientAddress = (c: Context) => string;

/** Fixed one-minute windows per client address. */
function rateLimit(limit: number, address: ClientAddress, now: () => number): MiddlewareHandler {
  const windows = new Map<string, { start: number; count: number }>();
  return async (c, next) => {
    const t = now();
    const key = address(c);
    let w = windows.get(key);
    if (!w || t - w.start >= 60_000) {
      w = { start: t, count: 0 };
      windows.set(key, w);
      // Forget old windows now and then.
      if (windows.size > 10_000) {
        for (const [k, v] of windows) if (t - v.start >= 60_000) windows.delete(k);
      }
    }
    if (++w.count > limit) {
      c.header('Retry-After', String(Math.ceil((w.start + 60_000 - t) / 1000)));
      return c.json({ error: 'rate_limited' }, 429);
    }
    await next();
  };
}

export function createApp(
  env: Env,
  options: { address?: ClientAddress; now?: () => number } = {},
): Hono {
  const trustProxy = env.TRUST_PROXY === 'true';
  const address: ClientAddress =
    options.address ??
    ((c) =>
      c.req.header('cf-connecting-ip') ??
      (trustProxy ? c.req.header('x-forwarded-for')?.split(',')[0]?.trim() : undefined) ??
      'unknown');
  const limit = Number(env.RATE_LIMIT_PER_MINUTE ?? '60') || 60;

  const app = new Hono();
  app.get('/healthz', (c) => c.text('ok'));
  app.use('/v1/*', rateLimit(limit, address, options.now ?? Date.now));

  /**
   * What the app needs to know about services, without secrets: public
   * OAuth client ids and which proxied services are available.
   */
  app.get('/v1/config', (c) => {
    c.header('Cache-Control', 'public, max-age=3600');
    return c.json({
      version: 1,
      chartfox: env.CHARTFOX_CLIENT_ID
        ? {
            clientId: env.CHARTFOX_CLIENT_ID,
            authorizeUrl: 'https://api.chartfox.org/oauth/authorize',
            tokenUrl: 'https://api.chartfox.org/oauth/token',
            apiUrl: 'https://api.chartfox.org',
          }
        : null,
      openaip: { available: Boolean(env.OPENAIP_API_KEY) },
    });
  });

  app.notFound((c) => c.json({ error: 'not_found' }, 404));
  app.onError((_err, c) => c.json({ error: 'internal' }, 500));
  return app;
}
