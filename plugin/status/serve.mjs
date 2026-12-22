// The server of the status page (ADR-0017): page.html, and the view it asks for, on
// 127.0.0.1 only. Every request needs the token made at the start. It only reads.

import fs from 'node:fs';
import http from 'node:http';
import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import { collect } from './collect.mjs';
import { view } from './view.mjs';

// How long the server stays up with no page asking.
export const IDLE_MS = 30 * 60_000;

const sha256 = (s) => createHash('sha256').update(s).digest();

// policy(page): a Content-Security-Policy that allows the page's own inline script and style,
// by their hashes, and requests to this server; nothing else.
function policy(page) {
  const hash = (tag) => `'sha256-${sha256(page.match(new RegExp(`<${tag}>(.*?)</${tag}>`, 's'))[1]).toString('base64')}'`;
  return `default-src 'none'; script-src ${hash('script')}; style-src ${hash('style')}; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'`;
}

// serve(dir, options): resolves to the listening server and the page's full address, token
// included. Port 0 is any free port. Rejects when it cannot listen.
export async function serve(dir, { port = 0, idleMs = IDLE_MS } = {}) {
  const token = randomBytes(24).toString('base64url');
  const expected = sha256(token);
  const page = fs.readFileSync(new URL('./page.html', import.meta.url), 'utf8');
  const headers = {
    'Content-Security-Policy': policy(page),
    'Referrer-Policy': 'no-referrer',
    'X-Content-Type-Options': 'nosniff',
    'Cache-Control': 'no-store',
  };

  // Pages that ask at the same moment share one read of the repository.
  let reading = null;
  const read = () => (reading ??= collect(dir).finally(() => { reading = null; }));

  const server = http.createServer(async (req, res) => {
    const send = (status, type, body, more = {}) => {
      res.writeHead(status, { ...headers, ...more, 'Content-Type': `${type}; charset=utf-8` });
      res.end(body);
    };
    const [path, query] = req.url.split('?');
    // Compared as hashes, which have one length, in constant time.
    if (!timingSafeEqual(sha256(new URLSearchParams(query).get('token') ?? ''), expected)) return send(403, 'text/plain', 'Forbidden\n');
    if (req.method !== 'GET') return send(405, 'text/plain', 'Only GET\n', { Allow: 'GET' });
    idle.refresh();
    if (path === '/') return send(200, 'text/html', page);
    if (path !== '/data') return send(404, 'text/plain', 'Not found\n');
    try {
      const model = await read();
      if (model) return send(200, 'application/json', JSON.stringify(view(model)));
    } catch {}
    return send(500, 'text/plain', 'The repository cannot be read\n');
  });
  const idle = setTimeout(() => {
    server.close();
    server.closeAllConnections?.(); // Node 18.2; before it, open connections end by themselves
  }, idleMs);

  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, '127.0.0.1', resolve);
    });
  } catch (e) {
    clearTimeout(idle);
    throw e;
  }
  return { server, url: `http://127.0.0.1:${server.address().port}/?token=${token}` };
}
