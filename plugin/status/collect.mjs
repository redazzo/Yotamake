// The status model of a repository (ADR-0015): the efforts and their sessions, agent runs,
// each worktree's gate steps, and what waits on the user. The command and the web page both
// show this model. It is described in docs/reference/status-view.md.
//
// It only reads: it writes nothing, prints nothing and never exits. A file it cannot read or
// parse becomes a line in `problems`, and the rest of the model still stands.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFile } from 'node:child_process';
import { autopilotState, blockedSessions, isOver, parsePlan, readySessions } from '../hooks/plan.mjs';
import { readRun } from '../hooks/run-file.mjs';
import { branchFiles, docsOnly, git, gitDir, isDir, judge, loadTable, mainBranches, mtime, readRunLog, stepsOf } from '../hooks/steps.mjs';

const LIST_TIMEOUT_MS = 2000;
// How long a session listing is reused: a good one, and a failed one.
const LIST_TTL_MS = 4000;
const LIST_RETRY_MS = 30_000;
// Runs that are over, and activity items, kept in the model: the newest ones.
const MAX_OLD_RUNS = 50;
const MAX_ACTIVITY = 15;
// Uncommitted files named for each worktree; the count is always the full one.
const MAX_FILES = 20;

// readText(file): { text }, or { missing: true } or { error } when it cannot be read.
function readText(file) {
  try { return { text: fs.readFileSync(file, 'utf8') }; } catch (e) {
    return e.code === 'ENOENT' ? { missing: true } : { error: e.code ?? 'error' };
  }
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

// prose(text): the text without its code blocks and closed comments. A comment mark in
// backticks is text.
const prose = (text) => text.replace(/^[ \t]*(```|~~~).*\n[\s\S]*?^[ \t]*\1.*$/gm, '').replace(/(?<!`)<!--[\s\S]*?-->/g, '');

// blocks(text): its paragraphs and list items, each on one line, without headings.
function blocks(text) {
  const out = [];
  let open = false;
  for (const line of text.split(/\r?\n/)) {
    const item = line.match(/^\s*(?:[-*+]|\d+[.)])\s+(.*)$/)?.[1];
    if (!line.trim() || /^#+\s/.test(line)) open = false;
    else if (open && item === undefined) out.push(`${out.pop()} ${line.trim()}`);
    else open = Boolean(out.push((item ?? line).trim()));
  }
  return out;
}

// filled(text): the text, or null when it is empty or a template's <placeholder>.
const filled = (text) => (text && !/^<[^<>]*>$/.test(text) ? text : null);

// parseReadme(text): the effort's title and goal, each null when the file does not say it as
// the template does: "# Title — working memory" and "Started 2026-01-01. The goal."
function parseReadme(text) {
  const title = text.match(/^# (.*)$/m)?.[1].replace(/\s+[—–-]\s+working memory\s*$/i, '').trim();
  const started = blocks(text).find((b) => /^Started\s/.test(b));
  return { title: filled(title), goal: filled(started?.match(/^Started\s+(?:[\d-]+|<[^<>]*>)[.:,;]\s*(.*)$/)?.[1]) };
}

// parseCriteria(text): the acceptance criteria of a spec.md, without how each is checked.
function parseCriteria(text) {
  return blocks(text).flatMap((b) => {
    const [, id, rest] = b.match(/^\*\*(A\d+[a-z]*)\*\*[\s—–:-]*(.*)$/) ?? [];
    return id ? [{ id, text: rest.split(/\s*_Check:_/)[0] }] : [];
  });
}

// parseLog(text): the entries of a log.md, oldest first, with the sessions each is about: those
// its heading names before the colon, since a title may name others.
function parseLog(text) {
  return text.split(/^## /m).slice(1).map((entry) => {
    const [heading] = entry.split(/\r?\n/, 1);
    const names = (s) => s.match(/\bS\d+[a-z]*\b/g);
    return {
      heading: heading.trim(),
      sessions: names(heading.split(/:\s/)[0]) ?? names(heading) ?? [],
      items: blocks(entry.slice(heading.length)),
    };
  });
}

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
  const log = parseLog(prose(read('log.md') ?? ''));
  const readme = read('README.md') ?? '';
  return {
    folder, path: dir, copies, ...parseReadme(prose(readme)), criteria: parseCriteria(prose(read('spec.md') ?? '')),
    sessions: sessions.map((s) => ({
      ...s, log: log.filter((e) => e.sessions.includes(s.id)).map(({ heading, items }) => ({ heading, items })),
    })),
    autopilot: autopilotState(readme), stopped: null, landed: false,
    next: readySessions(sessions)[0]?.id ?? null, blocked: blockedSessions(sessions),
    decisions: decisions ?? [], log: log.slice(-3).map((e) => e.heading), problems,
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

// readUncommitted(tree): how many files differ from HEAD, untracked ones included, and the
// names of the first; the count is null when git cannot say. The events miss an edit made
// through the shell; this does not.
function readUncommitted(tree) {
  const out = git(tree, 'status', '--porcelain', '-z', '--untracked-files=all');
  if (out === null) return { uncommitted: null, files: [] };
  const names = [];
  const fields = out.split('\0').filter(Boolean);
  for (let i = 0; i < fields.length; i++) {
    names.push(fields[i].slice(3));
    // A renamed or copied file has its old name in a field of its own.
    if (/[RC]/.test(fields[i].slice(0, 2))) i++;
  }
  return { uncommitted: names.length, files: names.slice(0, MAX_FILES) };
}

// onlyDocs(tree): the branch changes files, and all are docs. False when that cannot be told.
function onlyDocs(tree) {
  try {
    const files = branchFiles(tree);
    return files?.length > 0 && docsOnly(tree, files);
  } catch { return false; }
}

// gateSteps(action, gate, tree): each step before a commit, by the gate's own judgement. One it
// does not ask for is `unknown`: the log cannot say that it was done. When the gate judged, and
// waives the reviews of a branch with only docs, such a review has `why`.
function gateSteps(action, { state, asked, missing }, tree) {
  if (state === 'off') return [];
  const window = action.inReviewWindow;
  const waived = ['clear', 'missing'].includes(state) && window?.skipWhen?.includes('docs-only') &&
    window.steps.some((step) => !asked.includes(step)) && onlyDocs(tree);
  return stepsOf(action).map((step) => {
    if (asked.includes(step)) return { step, state: missing.includes(step) ? 'missing' : 'done' };
    return { step, state: 'unknown', ...(waived && window.steps.includes(step) ? { why: 'docs only' } : {}) };
  });
}

// viewGate(action, judgement, tree): what the model holds of a judgement of the commit gate, and its events.
function viewGate(action, { events, checkPassed, asked, ...gate }, tree) {
  const steps = gateSteps(action, { ...gate, asked }, tree);
  return { gate: { ...gate, steps, checkPassed: checkPassed && new Date(checkPassed).toISOString() }, events };
}

// What git said of commits, by their hashes. A hash never changes what it names, so a page that
// asks every two seconds starts git for this only after a commit.
const known = new Map();
function remember(key, ask) {
  if (!known.has(key)) {
    const answer = ask();
    if (answer === null) return null;
    known.set(key, answer);
  }
  return known.get(key);
}

// readRefs(root): the hash of each branch, here and of origin, by its full name.
function readRefs(root) {
  const out = git(root, 'for-each-ref', '--format=%(refname) %(objectname)', 'refs/heads', 'refs/remotes/origin');
  return new Map((out ?? '').split('\n').filter(Boolean).map((l) => l.split(' ')));
}

// readCommits(tree, head, refs): how many commits head has that the main branch lacks, or null
// when there is no main branch to compare with, and the last commit. It reads no index.
function readCommits(tree, head, refs) {
  const main = mainBranches(tree).flatMap((b) => [`refs/heads/${b}`, `refs/remotes/origin/${b}`]).map((r) => refs.get(r)).find(Boolean);
  const ahead = main && head ? remember(`${main}..${head}`, () => git(tree, 'rev-list', '--count', `${main}..${head}`, '--')) : null;
  const last = head && remember(head, () => git(tree, 'log', '-1', '--no-show-signature', '--format=%h%x00%cI%x00%s', head, '--'))?.split('\0');
  return { ahead: ahead === null ? null : Number(ahead), lastCommit: last ? { hash: last[0], t: last[1], subject: last[2] } : null };
}

// readTree(tree): the uncommitted files and the gate. Without an index copy neither is known:
// git is not run on the real index, which it could rewrite.
function readTree(tree) {
  const action = loadTable().actions.commit;
  try {
    return withIndexCopy(tree, () => ({ ...readUncommitted(tree), ...viewGate(action, judge(action, tree, {}), tree) }));
  } catch (e) {
    const reason = `the index cannot be copied (${e.code ?? e.message})`;
    return { uncommitted: null, files: [], ...viewGate(action, { state: 'unknown', asked: [], missing: [], reason, checkPassed: null, events: [] }, tree) };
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
      head: get('HEAD'),
      main: i === 0,
    };
  }).filter((w) => w.path);
  const refs = readRefs(root);
  return trees.map((w) => ({
    ...w,
    head: w.head?.slice(0, 7) ?? null,
    current: real(w.path) === real(root),
    ...readCommits(w.path, w.head, refs),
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
// next session and for any in progress or parked. With no session left, all of them count, and
// `session` is null for one that names no session, such as "Close-out".
function waitingOn(efforts, sessions) {
  const out = [];
  for (const e of efforts) {
    const now = e.sessions.filter((s) => s.id === e.next || ['in progress', 'parked'].includes(s.status)).map((s) => s.id);
    const over = e.sessions.every(isOver);
    for (const d of e.decisions) {
      const session = d.sessions.find((s) => over || now.includes(s)) ?? null;
      if (d.state === 'open' && (session || over)) out.push({ kind: 'decision', effort: e.folder, session, id: d.id, text: d.question });
    }
    if (e.stopped) out.push({ kind: 'stopped', effort: e.folder, session: null, id: null, text: e.stopped });
    for (const s of e.sessions) {
      const kind = { 'waiting for review': 'review', parked: 'parked' }[s.status];
      if (kind) out.push({ kind, effort: e.folder, session: s.id, id: null, text: s.note ?? s.title });
    }
  }
  for (const s of sessions) {
    if (s.waiting) out.push({ kind: 'session', effort: null, session: s.id, id: null, text: `${s.name ?? s.id}: ${s.waitingFor ?? 'waiting'}` });
  }
  return out;
}

// markStopped(efforts, trees): README.md goes on saying that autopilot is on after a run ended. So
// from the run file, an effort whose work has landed gets `landed`, and one whose run was
// stopped otherwise gets `stopped`, the reason.
function markStopped(efforts, trees) {
  for (const tree of trees) {
    let run = null;
    try { run = readRun(gitDir(tree)); } catch { continue; }
    const e = run?.stopped && efforts.find((x) => run.folder.endsWith(`/${x.folder}`));
    if (!e || e.autopilot !== 'on') continue;
    if (run.stopped === 'landed') e.landed = true;
    else e.stopped = String(run.stopped);
  }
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
  markStopped(efforts, trees);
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
