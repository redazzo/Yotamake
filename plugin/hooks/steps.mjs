#!/usr/bin/env node
// The step evaluator (ADR-0015). Hooks call it with the hook input on stdin:
//
//   node steps.mjs record edit|review|prompt
//       Append one event to the events log of the worktree it belongs to.
//   node steps.mjs record run
//       Append an agent's start or stop to the repository's run log (ADR-0016).
//   node steps.mjs without-harness edit|commit --tree <dir>
//       Print "yes" when the conversation is making a small change without the harness there,
//       so the main-branch hooks let that action through (ADR-0023), and nothing otherwise.
//   node steps.mjs decide stop|commit [--tree <dir>] [--message <text> | --message-json <json>]
//       Print one line per worktree with a missing step, "<tree>\t<step>,<step>", and
//       nothing when the action may go ahead. stop looks in every worktree of the
//       repository; commit in --tree, else the hook's own tree. --message is the commit
//       message, for the Review-skipped: trailer; --message-json gives it as a JSON string
//       (null: the message could not be read). stop also prints a line when the
//       conversation's autopilot run must go on (ADR-0021), and counts it in the run file:
//       "run\t<folder>\t<session>\t<count>\t<most>".
//
// The steps each action needs are in steps.json beside this file. The events log is
// yotamake-events in the worktree's git directory: one JSON line per event, in the order
// written, each with the HEAD it saw. An edit event goes to the edited file's worktree; a
// review or prompt event, which has no path, to the worktree of the hook's cwd. Only
// repositories whose scripts/check writes the yotamake-check-passed stamp get events, but for a
// call of the without-harness skill and the prompts after it.
//
// The run log is yotamake-runs in the common git directory, which all worktrees share. No
// decision reads it; the status view does. Format and rotation: docs/reference/hooks.md.
// The status view (plugin/status/collect.mjs) imports the exports below, and only reads.
//
// It never blocks by itself and always exits 0. Any error (unreadable input, log or git)
// prints nothing, which lets the action through (for without-harness, it leaves the
// main-branch rule in force): hooks let the action through when they
// cannot decide (CLAUDE.md, Boundaries).

import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { readRun, sendBack } from './run-file.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const LOG = 'yotamake-events';
const RUNS = 'yotamake-runs';
const STAMP = 'yotamake-check-passed';
// Prompts Claude Code sends that are not the user's: a background agent finishing, and a
// subagent handing back its report.
const MACHINE_PROMPTS = ['<task-notification>', '<agent-message '];
// The default Docs-only rule (CLAUDE.md, Branching and releases).
export const DEFAULT_DOCS = ['docs/*', '*.md', '!CLAUDE.md'];
// Past this size the events log keeps only its newer half, and the run log starts a new file.
const TRIM_BYTES = 512 * 1024;
// A rotation lock older than this was left by a process that died.
const STALE_LOCK_MS = 10_000;

// git <dir> <args...>: stdout without its last newline, or null when git fails.
export function git(dir, ...args) {
  try {
    return execFileSync('git', ['-C', dir, ...args], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    }).replace(/\n$/, '');
  } catch {
    return null;
  }
}

export const isDir = (p) => { try { return fs.statSync(p).isDirectory(); } catch { return false; } };
const isFile = (p) => { try { return fs.statSync(p).isFile(); } catch { return false; } };
export const mtime = (p) => { try { return fs.statSync(p).mtimeMs; } catch { return null; } };

// readFact(root, key): each value of key in .claude/yotamake/project.conf, or null when
// the file or the key is missing. Same rules as read_fact in lib.sh (ADR-0008).
export function readFact(root, key) {
  let text;
  try { text = fs.readFileSync(path.join(root, '.claude/yotamake/project.conf'), 'utf8'); } catch { return null; }
  const vals = [];
  for (const line of text.split('\n')) {
    const w = line.replace(/#.*/, '').trim().split(/\s+/);
    if (w.length === 2 && w[0] === key) vals.push(w[1]);
  }
  return vals.length ? vals : null;
}

// globRegex(glob): a shell pattern as a RegExp; * and ? match / too, as in [[ == ]].
function globRegex(g) {
  let re = '';
  for (let i = 0; i < g.length; i++) {
    const c = g[i];
    if (c === '*') re += '.*';
    else if (c === '?') re += '.';
    else if (c === '[' && g.indexOf(']', i + 2) > 0) {
      const j = g.indexOf(']', i + 2);
      let body = g.slice(i + 1, j).replace(/\\/g, '\\\\');
      if (body[0] === '!') body = '^' + body.slice(1);
      re += `[${body}]`;
      i = j;
    } else re += c.replace(/[.+^${}()|[\]\\/]/g, '\\$&');
  }
  return new RegExp(`^${re}$`);
}

// isDoc(rel, globs): true when the path from the repository root is a doc by the docs
// globs. A glob with no / matches only files at the root. A ! glob is an exception and
// wins (ADR-0008).
export function isDoc(rel, globs = DEFAULT_DOCS) {
  let doc = false;
  for (const g of globs) {
    const neg = g.startsWith('!');
    const pat = neg ? g.slice(1) : g;
    const hit = (pat.includes('/') || !rel.includes('/')) && globRegex(pat).test(rel);
    if (hit && neg) return false;
    if (hit) doc = true;
  }
  return doc;
}

export const docGlobs = (root) => readFact(root, 'docs') ?? DEFAULT_DOCS;

// mainBranches(root): the main branch as the hooks read it: project.conf's main-branch,
// else CLAUDE.md's "Main branch" line, else main and master.
export function mainBranches(root) {
  const conf = readFact(root, 'main-branch');
  if (conf) return [conf[0]];
  try {
    const m = fs.readFileSync(path.join(root, 'CLAUDE.md'), 'utf8')
      .match(/^[-*][ \t]*\*\*Main branch:\*\*[ \t]*`([^`]*)`/m);
    if (m) return [m[1]];
  } catch {}
  return ['main', 'master'];
}

// branchFiles(tree): the files the branch changes against the main branch, uncommitted and
// untracked ones included, or null when there is no merge base.
export function branchFiles(tree) {
  for (const b of mainBranches(tree)) {
    for (const ref of [b, `origin/${b}`]) {
      const base = git(tree, 'merge-base', 'HEAD', ref);
      if (!base) continue;
      const diff = git(tree, 'diff', '--name-only', base);
      const untracked = git(tree, 'ls-files', '--others', '--exclude-standard');
      if (diff === null || untracked === null) return null;
      return [...diff.split('\n'), ...untracked.split('\n')].filter(Boolean);
    }
  }
  return null;
}

const usesStamp = (root) => {
  try { return fs.readFileSync(path.join(root, 'scripts/check'), 'utf8').includes(STAMP); } catch { return false; }
};
export const gitDir = (tree) => git(tree, 'rev-parse', '--absolute-git-dir');
export const headOf = (tree) => git(tree, 'rev-parse', '-q', '--verify', 'HEAD');

// hookTree(input): the top level of the first set of the input's cwd, CLAUDE_PROJECT_DIR
// and the current directory (hook_root in lib.sh), or null outside a repository.
function hookTree(input) {
  const d = input.cwd || process.env.CLAUDE_PROJECT_DIR || process.cwd();
  return git(d, 'rev-parse', '--show-toplevel');
}

export function loadTable() {
  return JSON.parse(fs.readFileSync(path.join(here, 'steps.json'), 'utf8'));
}

// reviewSkills(table): every step that is not the check, across all actions.
function reviewSkills(table) {
  const s = new Set();
  for (const a of Object.values(table.actions)) {
    for (const part of [a.afterLastEdit, a.inReviewWindow]) {
      for (const step of part?.steps ?? []) if (step !== 'check') s.add(step);
    }
  }
  return s;
}

function append(gd, event) {
  const f = path.join(gd, LOG);
  fs.appendFileSync(f, JSON.stringify(event) + '\n');
  if (fs.statSync(f).size > TRIM_BYTES) {
    const lines = fs.readFileSync(f, 'utf8').split('\n').filter(Boolean);
    fs.writeFileSync(`${f}.tmp`, lines.slice(Math.floor(lines.length / 2)).join('\n') + '\n');
    fs.renameSync(`${f}.tmp`, f);
  }
}

// runLogFile(tree): the path of the repository's run log, or null when git cannot say.
function runLogFile(tree) {
  const common = git(tree, 'rev-parse', '--git-common-dir');
  return common ? path.resolve(tree, common, RUNS) : null;
}

// readRunLog(tree): the lines of the run log, oldest first, the rotated file before the
// current one, with the number of lines that cannot be read. state is `none` when there is no
// log and `unknown` when a file cannot be read; error says why.
export function readRunLog(tree) {
  const f = runLogFile(tree);
  const log = { state: 'none', error: f ? null : 'git cannot name its git directory', badLines: 0, events: [] };
  for (const file of f ? [`${f}.1`, f] : []) {
    let text;
    try { text = fs.readFileSync(file, 'utf8'); } catch (e) {
      if (e.code !== 'ENOENT') log.error = e.code ?? 'error';
      continue;
    }
    log.state = 'ok';
    for (const line of text.split('\n').filter((l) => l.trim())) {
      let e = null;
      try { e = JSON.parse(line); } catch {}
      if (typeof e?.agent === 'string' && !Number.isNaN(Date.parse(e.t))) log.events.push(e);
      else log.badLines++;
    }
  }
  if (log.error) log.state = 'unknown';
  return log;
}

// appendRun(f, run): append a line to the run log f. Agents start in parallel, so
// this never rewrites the file as append does: a line written during the rewrite would be
// lost. Each line is one O_APPEND write. Past TRIM_BYTES the file is renamed to
// yotamake-runs.1, replacing the older one; a writer that still has it open writes there.
function appendRun(f, run) {
  const full = () => fs.statSync(f, { throwIfNoEntry: false })?.size > TRIM_BYTES;
  fs.appendFileSync(f, JSON.stringify(run) + '\n');
  if (!full()) return;
  const lock = `${f}.lock`;
  try {
    fs.writeFileSync(lock, '', { flag: 'wx' });
  } catch {
    // Another process is rotating, or died doing so: then the next event rotates.
    if (Date.now() - (mtime(lock) ?? Infinity) > STALE_LOCK_MS) fs.rmSync(lock, { force: true });
    return;
  }
  try {
    // Look again: another process may have rotated before this one got the lock.
    if (full()) fs.renameSync(f, `${f}.1`);
  } finally {
    fs.rmSync(lock, { force: true });
  }
}

// recordRun(input): append the agent start or stop the hook input describes, if it is one.
// TaskStop fires no SubagentStop, so its PostToolUse is the stop; there agent_id is the
// agent that made the call, and the stopped one is the response's task_id.
function recordRun(input) {
  const ev = input.hook_event_name;
  const res = input.tool_response;
  let run;
  if (ev === 'SubagentStart' || ev === 'SubagentStop') {
    run = { event: ev === 'SubagentStart' ? 'start' : 'stop', agent: input.agent_id, type: input.agent_type };
  } else if (ev === 'PostToolUse' && input.tool_name === 'TaskStop' && res?.task_type === 'local_agent') {
    run = { event: 'stop', agent: res.task_id };
  } else return;
  if (typeof run.agent !== 'string' || !run.agent) return;
  // An isolated agent's worktree may be gone by now; the project directory shares its log.
  const tree = hookTree(isDir(input.cwd) ? input : {});
  if (!tree || !usesStamp(tree)) return;
  const f = runLogFile(tree);
  if (!f) return;
  const { event, ...who } = run;
  appendRun(f,
    { event, t: new Date().toISOString(), session: input.session_id ?? null, ...who, worktree: tree });
}

// record(kind, input): append the event the hook input describes, if it is one.
export function record(kind, input) {
  if (kind === 'run') return recordRun(input);
  const base = {
    event: kind,
    t: new Date().toISOString(),
    session: input.session_id ?? null,
    ...(input.agent_id ? { agent: input.agent_id } : {}),
  };
  if (kind === 'edit') {
    const fp0 = input.tool_input?.file_path || input.tool_input?.notebook_path;
    if (typeof fp0 !== 'string' || !fp0) return;
    const fp = path.resolve(input.cwd || process.cwd(), fp0);
    if (!isFile(fp)) return;
    const out = git(path.dirname(fp), 'rev-parse', '--show-toplevel', '--absolute-git-dir', '--show-prefix');
    if (out === null) return;
    const [root, gd, prefix = ''] = out.split('\n');
    const rel = prefix + path.basename(fp);
    if (!gd || !usesStamp(root)) return;
    if (git(root, 'check-ignore', '-q', '--', rel) !== null) return;
    const doc = isDoc(rel, docGlobs(root));
    append(gd, { ...base, path: rel, ...(doc ? { doc: true } : {}), head: headOf(root), stamp: mtime(path.join(gd, STAMP)) });
    return;
  }
  let extra;
  if (kind === 'review') {
    // A Skill call made by Claude, or a command the user typed. Exact names only: a
    // plugin's x:simplify is another skill.
    const skill = input.tool_input?.skill ?? input.command_name;
    const table = loadTable();
    if (table.withoutHarness.skills.includes(skill)) {
      if (input.agent_id) return;
      extra = { event: 'without-harness' };
    } else if (typeof skill !== 'string' || !reviewSkills(table).has(skill)) return;
    else extra = { skill };
  } else if (kind === 'prompt') {
    // A background agent finishing, or handing back its report, sends a prompt too; it is
    // not the user's. record-event.sh mirrors these prefixes.
    const p = typeof input.prompt === 'string' ? input.prompt.trimStart() : '';
    if (MACHINE_PROMPTS.some((m) => p.startsWith(m))) return;
    extra = {};
  } else return;
  const tree = hookTree(input);
  const gd = tree && gitDir(tree);
  if (!gd) return;
  // The main-branch rule holds without the stamp too, so a call of without-harness counts
  // there, and so does the prompt that ends it.
  const small = extra.event === 'without-harness';
  if (!usesStamp(tree) && !small && !(kind === 'prompt' && isFile(path.join(gd, LOG)))) return;
  if (small) {
    // Not while an autopilot run is under way here (ADR-0023, item 4).
    const run = readRun(gd);
    if (run && !run.stopped) return;
  }
  append(gd, { ...base, ...extra, head: headOf(tree) });
}

// withoutHarness(name, tree, session): true when this conversation's last call of the skill
// still covers the action (edit or commit). steps.json says how many of the user's prompts end
// it: the first for an edit, the second for a commit, since the first may be the yes to it.
// Past a prompt, a commit is covered only while HEAD has not moved since the call.
export function withoutHarness(name, tree, session) {
  const gd = gitDir(tree);
  const events = (gd && session && readEvents(gd)) || [];
  const start = findLast(events, 0, events.length, (e) => e.event === 'without-harness' && e.session === session);
  if (start < 0) return false;
  const later = events.slice(start + 1);
  const prompts = later.filter((e) => e.event === 'prompt' && e.session === session).length;
  if (!(prompts < loadTable().withoutHarness.endsAtPrompt[name])) return false;
  const head = events[start].head;
  return prompts === 0 || (headOf(tree) === head && later.every((e) => e.head === head));
}

// readEvents(gd): the events in log order, or null when there is no log. Throws on a line
// it cannot read.
function readEvents(gd) {
  let text;
  try { text = fs.readFileSync(path.join(gd, LOG), 'utf8'); } catch { return null; }
  return text.split('\n').filter((l) => l.trim()).map((l) => {
    const e = JSON.parse(l);
    if (!e || typeof e.event !== 'string') throw new Error('bad event');
    e.head ??= null;
    return e;
  });
}

const findLast = (arr, from, to, f) => { for (let i = to - 1; i >= from; i--) if (f(arr[i])) return i; return -1; };

// judge(action, tree, ctx): what is known of the action's steps in this tree. It never
// throws. ctx: { session, message }. state is one of:
//   missing    `missing` names the steps
//   clear      events were read, and no step is missing
//   no-events  nothing is logged
//   unknown    it cannot decide; `reason` says why
//   off        scripts/check writes no stamp, so there is no gate
// `asked` names the steps the rules ask for here, done or missing; it is empty when unknown.
// The gates act on `missing` alone, so every other state lets the action through.
export function judge(action, tree, ctx) {
  const found = { state: 'unknown', asked: [], missing: [], reason: null, checkPassed: null, events: [] };
  if (!usesStamp(tree)) return { ...found, state: 'off' };
  const gd = gitDir(tree);
  if (!gd) return { ...found, reason: 'git cannot name its git directory' };
  try {
    const events = readEvents(gd);
    if (!events && fs.existsSync(path.join(gd, LOG))) return { ...found, reason: `${LOG} cannot be read` };
    if (!events?.length) return { ...found, state: 'no-events' };
    found.events = events;
  } catch {
    return { ...found, reason: `${LOG} has a line that cannot be read` };
  }
  found.checkPassed = mtime(path.join(gd, STAMP));
  try {
    const { asked, missing } = askedSteps(action, tree, ctx, found.events, found.checkPassed);
    return { ...found, state: missing.length ? 'missing' : 'clear', asked, missing };
  } catch (e) {
    return { ...found, reason: e.message };
  }
}

// stepsOf(action): every step steps.json has for the action, in the order to do them: the
// reviews may change a file, and the check must follow the last edit.
export const stepsOf = (action) => [...(action.inReviewWindow?.steps ?? []), ...(action.afterLastEdit?.steps ?? [])];

// askedSteps(action, tree, ctx, events, stampNow): the steps of the action asked for in this
// tree, and those of them that are missing, by the rules in ADR-0015 (items 5 and 6).
function askedSteps(action, tree, ctx, events, stampNow) {
  // done(step, i): the step came after event i.
  const done = (step, i) => step === 'check'
    ? stampNow !== null && stampNow > (events[i].stamp ?? -Infinity)
    : findLast(events, i + 1, events.length, (e) => e.event === 'review' && e.skill === step) >= 0;
  const edit = (e) => e.event === 'edit';
  const code = (e) => edit(e) && !e.doc;
  const asked = [];
  const missing = [];
  const ask = (steps, i) => {
    asked.push(...steps);
    missing.push(...steps.filter((s) => !done(s, i)));
  };

  const ale = action.afterLastEdit;
  if (ale) {
    const counts = ale.edits === 'any' ? edit : code;
    const last = findLast(events, 0, events.length, (e) => counts(e) &&
      (!ale.sameSession || e.session === ctx.session) && (!ale.mainOnly || !e.agent));
    if (last >= 0) ask(ale.steps, last);
  }

  // The review window starts at the later of the last commit (windowStart) and the last
  // prompt before the last code edit. Its steps must come after its first code edit.
  const rw = action.inReviewWindow;
  const lastCode = findLast(events, 0, events.length, code);
  const waived = rw?.skipWhen?.includes('trailer') && skipReasons(ctx.message ?? '').length > 0;
  if (rw?.steps?.length && lastCode >= 0 && !waived) {
    const prompt = findLast(events, 0, lastCode, (e) => e.event === 'prompt');
    const start = windowStart(events, prompt + 1, tree, rw.sameWindow);
    const first = events.findIndex((e, k) => k >= start && code(e));
    if (first >= 0 && !(rw.skipWhen?.includes('docs-only') && docsOnly(tree))) ask(rw.steps, first);
  }
  return { asked, missing };
}

// windowStart(events, from, tree, reason): the index of the event the last commit's window
// starts at, or from when that is later. That is the first event whose HEAD moved from the
// one before, or past the end when HEAD moved since. It looks from the newest move back and
// stops at the first that counts, so git runs once, and once more per move that does not.
function windowStart(events, from, tree, reason) {
  const starts = (a, b) => a !== b && !sameWindow(tree, a, b, reason);
  if (starts(events.at(-1).head, headOf(tree))) return events.length;
  for (let k = events.length - 1; k > from; k--) if (starts(events[k - 1].head, events[k].head)) return k;
  return from;
}

// sameWindow(tree, a, b, reason): true when HEAD's move from a to b starts no new window
// (ADR-0021, item 14): every commit b has and a lacks gives this reason. A move back to an
// ancestor adds no commit. False when git cannot say, as for a commit it no longer has. The
// answer for two commits never changes, so the status page, which asks again and again, keeps it.
const windows = new Map();
function sameWindow(tree, a, b, reason) {
  if (!a || !b || !reason) return false;
  const key = `${a}..${b} ${reason}`;
  if (!windows.has(key)) {
    const added = git(tree, 'log', '--no-show-signature', '--format=%B%x00', `${a}..${b}`, '--');
    if (added === null) return false;
    windows.set(key, added.split('\0').slice(0, -1).every((m) => skipReasons(m).some((r) => r.startsWith(reason))));
  }
  return windows.get(key);
}

// skipReasons(message): the reasons in its Review-skipped: lines. The gate and the window rule
// both read a message with this. If they differed, a commit could pass unreviewed as a
// checkpoint and then start a new window, and the squash would need no review.
const skipReasons = (message) => [...message.matchAll(/^Review-skipped:[ \t]*(\S.*)/gm)].map((m) => m[1].toLowerCase());

// docsOnly(tree, files): every file the branch changes is docs. Throws without a merge base.
export function docsOnly(tree, files = branchFiles(tree)) {
  if (files === null) throw new Error('no merge base');
  const globs = docGlobs(tree);
  return files.every((f) => isDoc(f, globs));
}

// decide(name, input, opts): [[tree, missing steps]] for each tree that blocks the action.
export function decide(name, input, opts = {}) {
  const action = loadTable().actions[name];
  if (!action) return [];
  // Claude Code is already continuing from a stop hook: block once only.
  if (input.stop_hook_active === true) return [];
  const ctx = { session: input.session_id, message: opts.message };
  if (action.afterLastEdit?.sameSession && !ctx.session) return [];
  let trees;
  if (action.scope === 'all-worktrees') {
    const root = hookTree(input);
    if (!root) return [];
    // Every worktree, this one included: an edit by absolute path into a linked worktree
    // is logged there (ADR-0005). One whose folder is gone is skipped.
    trees = (git(root, 'worktree', 'list', '--porcelain') ?? '').split('\n')
      .filter((l) => l.startsWith('worktree ')).map((l) => l.slice(9))
      .filter(isDir);
  } else {
    const t = opts.tree ? git(opts.tree, 'rev-parse', '--show-toplevel') : hookTree(input);
    trees = t ? [t] : [];
  }
  const out = [];
  for (const t of trees) {
    const { missing } = judge(action, t, ctx);
    if (missing.length) out.push([t, missing]);
  }
  return out;
}

// runLine(name, input): the line for an autopilot run that must go on, or ''. Its errors stay
// here, so that they do not take the check rule's answer with them.
function runLine(name, input) {
  try {
    const max = loadTable().actions[name]?.autopilotRun?.sendBacks;
    // Free tests first. A task still running means Claude waits for it; no list means nobody
    // can tell. An agent's own stop is not the conversation's.
    if (!max || input.agent_id || !input.session_id) return '';
    if (!Array.isArray(input.background_tasks) || input.background_tasks.length) return '';
    const gd = gitDir(input.cwd || process.env.CLAUDE_PROJECT_DIR || process.cwd());
    const back = gd ? sendBack(gd, input, max) : null;
    return back ? `run\t${back.folder}\t${back.session}\t${back.count}\t${max}\n` : '';
  } catch {
    return '';
  }
}

function main(argv) {
  const [cmd, name, ...rest] = argv;
  const opts = {};
  for (let i = 0; i < rest.length; i += 2) {
    if (rest[i] === '--tree') opts.tree = rest[i + 1];
    else if (rest[i] === '--message') opts.message = rest[i + 1];
    else if (rest[i] === '--message-json') opts.message = JSON.parse(rest[i + 1]) ?? undefined;
  }
  const input = JSON.parse(fs.readFileSync(0, 'utf8')) || {};
  if (typeof input !== 'object') return;
  if (cmd === 'record') record(name, input);
  else if (cmd === 'without-harness') {
    if (withoutHarness(name, opts.tree, input.session_id)) process.stdout.write('yes\n');
  }
  else if (cmd === 'decide') {
    let missing = [];
    try { missing = decide(name, input, opts); } catch {}
    for (const [t, m] of missing) process.stdout.write(`${t}\t${m.join(',')}\n`);
    process.stdout.write(runLine(name, input));
  }
}

// isMain(): this file was run, not imported. The importer's first argument may be no path.
function isMain() {
  try { return import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href; } catch { return false; }
}

if (isMain()) {
  try { main(process.argv.slice(2)); } catch {}
  process.exitCode = 0;
}
