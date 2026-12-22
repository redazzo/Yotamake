// The status model of a repository (ADR-0017): the efforts and their sessions, agent runs,
// each worktree's gate steps, and what waits on the user. The command and the web page both
// show this model. It is described in docs/reference/status-view.md.
//
// It only reads: it writes nothing, prints nothing and never exits. A file it cannot read or
// parse becomes a line in `problems`, and the rest of the model still stands.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFile } from 'node:child_process';
import { git, gitDir, isDir, judge, loadTable, mtime, readRunLog } from '../hooks/steps.mjs';

const LIST_TIMEOUT_MS = 2000;
// How long a session listing is reused: a good one, and a failed one.
const LIST_TTL_MS = 4000;
const LIST_RETRY_MS = 30_000;
// Runs that are over, and activity items, kept in the model: the newest ones.
const MAX_OLD_RUNS = 50;
const MAX_ACTIVITY = 15;

// readText(file): { text }, or { missing: true } or { error } when it cannot be read.
function readText(file) {
  try { return { text: fs.readFileSync(file, 'utf8') }; } catch (e) {
    return e.code === 'ENOENT' ? { missing: true } : { error: e.code ?? 'error' };
  }
}

// parsePlan(text): the sessions, from headings such as
//   ## S3 — Title (F1) — `done` (split: S3a done, S3b below)
// The status is the last `…` after a dash that starts with a known status, else the last
// one. Text after it, or after the status inside it, is the note.
function parsePlan(text) {
  const sessions = [];
  let fenced = false;
  for (const line of text.split(/\r?\n/)) {
    if (/^\s*(```|~~~)/.test(line)) fenced = !fenced;
    const m = !fenced && line.match(/^##\s+(S\d+[a-z]*)\b\s*(?:[—–:-]\s*)?(.*)$/s);
    if (!m) continue;
    const marks = [...m[2].matchAll(/(?:^|\s*[—–-]\s*)`([^`]*)`/g)];
    const known = /^(todo|in progress|waiting for review|done|skipped)\b[\s:]*(.*)$/;
    const mark = marks.findLast((x) => known.test(x[1])) ?? marks.at(-1);
    const [, status, inner] = mark?.[1].match(known) ?? [null, mark?.[1] || null, ''];
    const after = mark ? m[2].slice(mark.index + mark[0].length).trim() : '';
    sessions.push({
      id: m[1],
      title: (mark ? m[2].slice(0, mark.index) : m[2]).trim(),
      status,
      note: [inner, after].filter(Boolean).map((t) => t.replace(/^\((.*)\)$/, '$1')).join(' ') || null,
    });
  }
  return sessions;
}

// parseDecisions(text): the rows of every table with an ID and an Answer column, whatever
// the other columns are, or null when there is no such table.
function parseDecisions(text) {
  const cells = (l) => l.trim().replace(/^\||\|$/g, '').split(/(?<!\\)\|/).map((c) => c.trim().replaceAll('\\|', '|'));
  const rows = [];
  let head = null;
  let found = false;
  for (const line of text.split(/\r?\n/)) {
    if (!line.trim().startsWith('|')) { head = null; continue; }
    const row = cells(line);
    if (!head) {
      head = row.map((c) => c.toLowerCase().split(' ')[0]);
      found ||= head.includes('id') && head.includes('answer');
      continue;
    }
    const get = (name) => row[head.indexOf(name)] ?? '';
    if (!head.includes('id') || !head.includes('answer') || /^:?-+:?$/.test(row[0])) continue;
    const answer = get('answer');
    const state = /^[—–-]?$/.test(answer) ? 'open' : /^assumed\b/i.test(answer) ? 'assumed' : 'answered';
    rows.push({ id: get('id'), sessions: get('session').match(/S\d+[a-z]*/g) ?? [], question: get('question') || get('decision'), state, answer });
  }
  return found ? rows : null;
}

const isOver = (s) => s.status === 'done' || s.status === 'skipped';

function readEffort(folder, dir, copies) {
  const problems = [];
  const read = (name) => {
    const r = readText(path.join(dir, name));
    if (r.error) problems.push(`${name} cannot be read (${r.error})`);
    return r.text ?? null;
  };
  const plan = read('plan.md');
  const sessions = parsePlan(plan ?? '');
  if (plan !== null && !sessions.length) problems.push('plan.md has no session headings (## S1 — Title — `todo`)');
  for (const s of sessions) if (!s.status) problems.push(`${s.id} has no status in plan.md`);
  const table = read('decisions.md');
  const decisions = table === null ? [] : parseDecisions(table);
  if (!decisions) problems.push('decisions.md has no table with ID and Answer columns');
  const log = [...(read('log.md') ?? '').matchAll(/^## (.*)$/gm)].map((m) => m[1].trim());
  return {
    folder, path: dir, copies, sessions,
    autopilot: read('README.md')?.match(/Autopilot: (on|off) \(\d/)?.[1] ?? null,
    next: sessions.find((s) => !isOver(s))?.id ?? null,
    decisions: decisions ?? [], log: log.slice(-3), problems,
  };
}

// planChanged(dir): when the plan in dir last changed, in ms: its commit, or its file when it
// has an edit that is not committed. git dates a file at checkout, so the file alone would put
// an old plan in a new worktree first. Runs no git command that writes an index.
function planChanged(dir) {
  const id = git(dir, 'hash-object', 'plan.md');
  const committed = id !== null && id === git(dir, 'rev-parse', '-q', '--verify', 'HEAD:./plan.md');
  const t = committed && git(dir, 'log', '-1', '--format=%ct', '--', 'plan.md');
  return t ? Number(t) * 1000 : mtime(path.join(dir, 'plan.md')) ?? 0;
}

// readEfforts(trees): every folder with a plan.md under .scratchpad/ or .sessions/ in any
// worktree. A folder found in several (.sessions/ is committed) is one effort: the copy
// whose plan changed last, with the places where the plan differs in `copies`.
function readEfforts(trees) {
  const found = new Map();
  for (const tree of trees) {
    for (const base of ['.scratchpad', '.sessions']) {
      let names = [];
      try { names = fs.readdirSync(path.join(tree, base)); } catch {}
      for (const name of names) {
        const dir = path.join(tree, base, name);
        const key = `${base}/${name}`;
        if (mtime(path.join(dir, 'plan.md')) !== null) found.set(key, [...(found.get(key) ?? []), dir]);
      }
    }
  }
  return [...found].sort(([a], [b]) => (a < b ? -1 : 1)).map(([folder, dirs]) => {
    if (dirs.length === 1) return readEffort(folder, dirs[0], []);
    const [dir, ...rest] = dirs.map((d) => ({ d, t: planChanged(d) })).sort((a, b) => b.t - a.t).map((x) => x.d);
    const plan = (d) => readText(path.join(d, 'plan.md')).text;
    return readEffort(folder, dir, rest.filter((d) => plan(d) !== plan(dir)));
  });
}

// withIndexCopy(tree, f): f(), with git writing no index of the repository. It works on a copy
// of the tree's own, since `git diff` rewrites a stale one even with GIT_OPTIONAL_LOCKS=0; and
// that variable keeps it from a submodule's, which the copy does not cover. Throws, and does
// not call f, when the index cannot be copied.
function withIndexCopy(tree, f) {
  const before = { GIT_INDEX_FILE: process.env.GIT_INDEX_FILE, GIT_OPTIONAL_LOCKS: process.env.GIT_OPTIONAL_LOCKS };
  let tmp = null;
  try {
    tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'yotamake-status-'));
    const index = path.join(gitDir(tree) ?? '', 'index');
    const copy = path.join(tmp, 'index');
    if (fs.existsSync(index)) fs.copyFileSync(index, copy);
    Object.assign(process.env, { GIT_INDEX_FILE: copy, GIT_OPTIONAL_LOCKS: '0' });
    return f();
  } finally {
    for (const [k, v] of Object.entries(before)) {
      if (v === undefined) delete process.env[k];
      else process.env[k] = v;
    }
    if (tmp) fs.rmSync(tmp, { recursive: true, force: true });
  }
}

// countUncommitted(tree): how many files differ from HEAD, untracked ones included, or null
// when git cannot say. The events miss an edit made through the shell; this does not.
function countUncommitted(tree) {
  return git(tree, 'status', '--porcelain', '--untracked-files=all')?.split('\n').filter(Boolean).length ?? null;
}

// readGate(tree): the commit gate's own judgement of the tree, and the events it read.
function readGate(tree) {
  const { events, checkPassed, ...gate } = judge(loadTable().actions.commit, tree, {});
  return { gate: { ...gate, checkPassed: checkPassed && new Date(checkPassed).toISOString() }, events };
}

// readTree(tree): the uncommitted files and the gate. Without an index copy neither is known:
// git is not run on the real index, which it could rewrite.
function readTree(tree) {
  try {
    return withIndexCopy(tree, () => ({ uncommitted: countUncommitted(tree), ...readGate(tree) }));
  } catch (e) {
    const reason = `the index cannot be copied (${e.code ?? e.message})`;
    return { uncommitted: null, gate: { state: 'unknown', missing: [], reason, checkPassed: null }, events: [] };
  }
}

const real = (p) => { try { return fs.realpathSync(p); } catch { return p; } };

// readWorktrees(root): every worktree whose folder is there, the main one first.
function readWorktrees(root) {
  const trees = (git(root, 'worktree', 'list', '--porcelain') ?? '').split('\n\n').map((block, i) => {
    const get = (key) => block.match(new RegExp(`^${key} (.*)$`, 'm'))?.[1] ?? null;
    const dir = get('worktree');
    return {
      // Null for a bare repository; for a submodule git lists its git directory instead.
      path: dir && isDir(dir) ? git(dir, 'rev-parse', '--show-toplevel') : null,
      branch: get('branch')?.replace('refs/heads/', '') ?? null,
      head: get('HEAD')?.slice(0, 7) ?? null,
      main: i === 0,
    };
  }).filter((w) => w.path);
  return trees.map((w) => ({
    ...w,
    current: real(w.path) === real(root),
    ...readTree(w.path),
  }));
}

// pairRuns(events): the runs, oldest first. A run goes from a start to the next stop of that
// agent; a start after a stop is a new run. A stop with no open run changes nothing.
function pairRuns(events) {
  const runs = [];
  const open = new Map();
  for (const e of events) {
    if (e.event === 'start' && !open.has(e.agent)) {
      const run = { agent: e.agent, type: e.type ?? null, session: e.session ?? null, worktree: e.worktree ?? null, start: e.t, stop: null };
      open.set(e.agent, run);
      runs.push(run);
    } else if (e.event === 'stop' && open.has(e.agent)) {
      open.get(e.agent).stop = e.t;
      open.delete(e.agent);
    }
  }
  return runs;
}

// readRuns(root, listing): the runs with their state, and the state of the log itself.
function readRuns(root, listing) {
  const { events, ...log } = readRunLog(root);
  // Lost needs a full listing taken after the run started, without the run's session.
  const gone = (r) => listing.available && listing.complete && r.session &&
    Date.parse(r.start) < listing.at && !listing.ids.has(r.session);
  const runs = pairRuns(events).map((r) => ({
    ...r,
    state: r.stop ? 'finished' : gone(r) ? 'lost' : 'running',
    confirmed: Boolean(r.stop) || gone(r) || listing.ids.has(r.session),
  })).reverse();
  const old = runs.filter((r) => r.state !== 'running');
  return {
    runs: [...runs.filter((r) => r.state === 'running'), ...old.slice(0, MAX_OLD_RUNS)],
    runLog: { ...log, omitted: Math.max(0, old.length - MAX_OLD_RUNS) },
  };
}

let cached = null;

// listSessions(): the Claude sessions on this machine, from `claude agents --json`, which is
// optional. Never throws. A listing is reused for a while, so that a page that asks every
// two seconds does not start a program each time.
function listSessions() {
  if (cached && Date.now() < cached.until) return cached.listing;
  const at = Date.now();
  const mine = { until: Infinity, listing: null };
  mine.listing = new Promise((resolve) => {
    // Not in the repository, so that it reads no project settings there.
    const opts = { cwd: os.tmpdir(), timeout: LIST_TIMEOUT_MS, killSignal: 'SIGKILL', maxBuffer: 8 << 20 };
    const child = execFile('claude', ['agents', '--json'], opts, (err, stdout) => {
      let list = null;
      let reason = null;
      if (err) reason = err.code === 'ENOENT' ? 'claude is not on the PATH' : err.killed ? 'claude agents --json took too long' : 'claude agents --json failed';
      else {
        try { list = JSON.parse(stdout); } catch {}
        if (!Array.isArray(list) || !list.every((s) => s && typeof s === 'object')) {
          list = null;
          reason = 'claude agents --json printed something unexpected';
        }
      }
      mine.until = Date.now() + (list ? LIST_TTL_MS : LIST_RETRY_MS);
      const ids = new Set((list ?? []).map((s) => s.sessionId).filter((id) => typeof id === 'string'));
      resolve({ available: Boolean(list), reason, at, list: list ?? [], ids, complete: ids.size === list?.length });
    });
    child.stdin?.end();
  });
  cached = mine;
  return mine.listing;
}

// sessionsHere(list, trees): the sessions whose folder is in one of the worktrees.
function sessionsHere(list, trees) {
  const text = (v) => (typeof v === 'string' ? v : null);
  const inside = (cwd) => trees.filter((t) => `${cwd}/`.startsWith(`${real(t)}/`)).sort((a, b) => b.length - a.length)[0];
  return list.filter((s) => text(s.cwd)).map((s) => {
    const status = text(s.status) ?? text(s.state);
    const waiting = s.status === 'waiting' || s.state === 'blocked';
    return { id: text(s.sessionId), name: text(s.name), kind: text(s.kind), status, waiting, waitingFor: text(s.waitingFor), worktree: inside(real(s.cwd)) ?? null };
  }).filter((s) => s.worktree);
}

// waitingOn(efforts, sessions): what needs the user. An effort's open decisions count for its
// next session and for any in progress. With no session left, all of them count, and `session` is
// null for one that names no session, such as "Close-out".
function waitingOn(efforts, sessions) {
  const out = [];
  for (const e of efforts) {
    const now = e.sessions.filter((s) => s.id === e.next || s.status === 'in progress').map((s) => s.id);
    for (const d of e.decisions) {
      const session = d.sessions.find((s) => !e.next || now.includes(s)) ?? null;
      if (d.state === 'open' && (session || !e.next)) out.push({ kind: 'decision', effort: e.folder, session, id: d.id, text: d.question });
    }
    for (const s of e.sessions) {
      if (s.status === 'waiting for review') out.push({ kind: 'review', effort: e.folder, session: s.id, id: null, text: s.note ?? s.title });
    }
  }
  for (const s of sessions) {
    if (s.waiting) out.push({ kind: 'session', effort: null, session: s.id, id: null, text: `${s.name ?? s.id}: ${s.waitingFor ?? 'waiting'}` });
  }
  return out;
}

// recent(worktrees, runs): the newest events, edits to one file in a row as one item.
function recent(worktrees, runs) {
  const items = [];
  for (const w of worktrees) {
    let last = null;
    for (const e of w.events) {
      const text = e.path ?? e.skill ?? null;
      if (last?.kind === e.event && last.text === text) last.t = e.t;
      else items.push(last = { t: e.t, kind: e.event, text, worktree: w.path });
    }
    if (w.gate.checkPassed) items.push({ t: w.gate.checkPassed, kind: 'check passed', text: null, worktree: w.path });
  }
  for (const r of runs) {
    items.push({ t: r.start, kind: 'agent started', text: r.type, worktree: r.worktree });
    if (r.stop) items.push({ t: r.stop, kind: 'agent stopped', text: r.type, worktree: r.worktree });
  }
  return items.filter((i) => typeof i.t === 'string').sort((a, b) => (a.t < b.t ? 1 : -1)).slice(0, MAX_ACTIVITY);
}

// collect(dir): the status model of the repository dir is in, or null outside a git working
// tree.
export async function collect(dir) {
  const root = git(dir, 'rev-parse', '--show-toplevel');
  if (!root) return null;
  const listing = await listSessions();
  const found = readWorktrees(root);
  const trees = found.map((w) => w.path);
  const efforts = readEfforts(trees);
  const sessions = sessionsHere(listing.list, trees);
  const { runs, runLog } = readRuns(root, listing);
  return {
    generatedAt: new Date().toISOString(),
    root,
    waiting: waitingOn(efforts, sessions),
    efforts,
    runs,
    runLog,
    worktrees: found.map(({ events, ...w }) => w),
    sessions: { available: listing.available, reason: listing.reason, list: sessions },
    activity: recent(found, runs),
  };
}
