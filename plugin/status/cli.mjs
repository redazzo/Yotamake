#!/usr/bin/env node
// The status command (ADR-0017): where a repository's efforts, agent runs and gate steps
// stand. It only reads.
//
//   node cli.mjs [dir] [--json]                dir: any folder of the repository (default: this one)
//   node cli.mjs [dir] --serve [--port <n>]    the same as a live page, on this machine only
//
// Exit 0 when it printed a status or the page's server ended by itself, 1 outside a git
// repository or when the server cannot start, 2 on a wrong argument.

import { collect } from './collect.mjs';
import { IDLE_MS, serve } from './serve.mjs';
import { CONTROL, clean, view } from './view.mjs';

const cut = (s, n) => ([...s].length > n ? `${[...s].slice(0, n - 1).join('')}…` : s);

const USAGE = 'usage: cli.mjs [dir] [--json | --serve [--port <n>]]';

// render(v): the view as lines of text.
function render(v) {
  const lines = [];
  const section = (title, items) => lines.push(...(lines.length ? [''] : []), title, ...items.map((i) => `  ${i}`));

  section('Waiting on you', v.waiting.length
    ? v.waiting.map((w) => cut(`${w.what}${w.where ? ` (${w.where}):` : ''} ${w.text}`, 160)) : ['nothing']);
  if (!v.efforts.length) section('Efforts', ['none']);
  for (const e of v.efforts) {
    section(`Effort ${e.folder}: ${e.summary}`, [
      ...e.sessions.map((s) => `${s.id.padEnd(4)} ${s.status.padEnd(12)} ${s.title}${s.note ? ` [${s.note}]` : ''}`),
      ...e.notes,
    ]);
  }
  section('Agent runs', [
    ...v.runs.rows.map((r) => [r.state.padEnd(8), r.type, r.agent, r.when, ...r.notes].join('  ')),
    ...v.runs.notes,
  ]);
  section('Worktrees', v.worktrees.flatMap((w) => [
    `${w.path}  ${w.branch}${w.current ? '  (here)' : ''}  ${w.files}`,
    ...w.gate.map((l) => `  ${l}`),
  ]));
  if (v.activity.length) {
    section('Recent activity', v.activity.map((a) => `${a.when.padEnd(16)} ${a.kind}${a.text ? ` ${a.text}` : ''}`));
  }
  return lines.map((l) => l.trimEnd());
}

// parse(args): { dir, json, serve, port }, or null when they are wrong.
function parse(args) {
  const o = { dir: null, json: false, serve: false, port: null };
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === '--json') o.json = true;
    else if (a === '--serve') o.serve = true;
    else if (a === '--port' && /^\d{1,5}$/.test(args[i + 1] ?? '') && Number(args[i + 1]) < 65536) o.port = Number(args[++i]);
    else if (a.startsWith('-') || o.dir !== null) return null;
    else o.dir = a;
  }
  return (o.serve && o.json) || (o.port !== null && !o.serve) ? null : o;
}

const fail = (code, message) => { console.error(message); process.exitCode = code; };

const opts = parse(process.argv.slice(2));
const dir = opts?.dir ?? process.cwd();
process.stdout.on('error', () => {}); // a closed pipe, as with | head
const model = opts && await collect(dir);
if (!opts) fail(2, USAGE);
else if (!model) fail(1, `${clean(dir)} is not in a git repository`);
else if (opts.serve) {
  try {
    const { server, url } = await serve(dir, { port: opts.port ?? 0 });
    console.log(`Status page: ${url}\nCtrl-C stops it. It stops by itself after ${IDLE_MS / 60_000} minutes with no page asking.`);
    server.on('close', () => console.log('Stopped: no page asked for a while.'));
  } catch (e) {
    fail(1, `the page cannot be served: ${e.code === 'EADDRINUSE' ? `port ${opts.port} is in use` : e.message}`);
  }
} else if (opts.json) {
  // JSON escapes only C0; escape the rest, which can stand only inside strings. The newlines
  // left are JSON's own layout.
  const json = JSON.stringify(model, null, 2).replace(CONTROL,
    (c) => (c === '\n' ? c : `\\u${c.codePointAt(0).toString(16).padStart(4, '0')}`));
  process.stdout.write(`${json}\n`);
} else {
  process.stdout.write(`${render(view(model)).join('\n')}\n`);
}
