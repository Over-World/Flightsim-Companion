import { createApp, type Env } from './app.js';

/** Cloudflare Workers: settings are Worker vars and secrets. */
export default {
  fetch(request: Request, env: Env): Response | Promise<Response> {
    return createApp(env).fetch(request);
  },
};
