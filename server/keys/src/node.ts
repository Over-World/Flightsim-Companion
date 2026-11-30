import { serve } from '@hono/node-server';
import type { Context } from 'hono';
import { createApp, type Env } from './app.js';

/** Self-hosted (Docker): settings from the environment. */
const env = process.env as Env;
const trustProxy = env.TRUST_PROXY === 'true';
const app = createApp(env, {
  address: (c: Context) => {
    if (trustProxy) {
      const forwarded = c.req.header('x-forwarded-for')?.split(',')[0]?.trim();
      if (forwarded) return forwarded;
    }
    const incoming = (c.env as { incoming?: { socket?: { remoteAddress?: string } } }).incoming;
    return incoming?.socket?.remoteAddress ?? 'unknown';
  },
});
const port = Number(process.env.PORT ?? '8080');
serve({ fetch: app.fetch, port }, () => {
  console.log(`fsc-keys listening on :${port}`);
});
