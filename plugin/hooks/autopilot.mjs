#!/usr/bin/env node
// The command Claude runs to keep the run file of an autopilot run (ADR-0021, item 8). Run it
// in the worktree the run works in:
//
//   node autopilot.mjs start <folder> [<commit>]
//                                        a new run of the effort in <folder>, owned by this
//                                        conversation, on the branch checked out. It began at
//                                        the commit checked out, or at <commit> when the run
//                                        file was lost
//   node autopilot.mjs resume <folder>   take the run over, for example after /clear, and
//                                        unmark a stopped one; keeps the first commit and
//                                        the attempts
//   node autopilot.mjs attempt <S<N>>    count an attempt at a session, before its agent starts;
//                                        refused when the session has had its two. close-out
//                                        counts as a session
//   node autopilot.mjs reset <S<N>>      forget a session's attempts, once the user answered
//   node autopilot.mjs stop <reason>     mark the run stopped, so the Stop hook lets turns end;
//                                        the reason is a word or short phrase, not a quote.
//                                        "landed" says its work is committed, so that a new
//                                        run can start on the same branch
//   node autopilot.mjs show              print the run, and the session that is next
//
// The owner is CLAUDE_CODE_SESSION_ID, which Claude Code sets for a Bash command. Exit 0
// when done; exit 1, with the reason on stderr and nothing changed, when not.

import path from 'node:path';
import { git, gitDir, headOf, isDir } from './steps.mjs';
import { RUN, readEffort, readRun, writeRun } from './run-file.mjs';

const MAX_ATTEMPTS = 2;
const MAX_REASON = 80;
const LANDED = 'landed';
const CLOSE_OUT = 'close-out';

class Refusal extends Error {}
const refuse = (why) => { throw new Refusal(why); };

const [command, arg, from, ...extra] = process.argv.slice(2);
const cwd = process.cwd();

function owner() {
  return process.env.CLAUDE_CODE_SESSION_ID ||
    refuse('CLAUDE_CODE_SESSION_ID is not set, so this conversation cannot own the run, and the Stop hook cannot keep it going. Claude Code sets it for commands Claude runs; do not make one up.');
}

const branch = () => git(cwd, 'symbolic-ref', '--short', '-q', 'HEAD') ?? refuse('no branch is checked out here');

// effortIn(folder): the folder as an absolute path, and its effort, which must be one
// autopilot can run.
function effortIn(folder) {
  if (!folder) refuse('name the effort\'s working folder');
  if (/[\x00-\x1f]/.test(folder)) refuse('the folder\'s path has a control character in it');
  const dir = path.resolve(folder);
  let effort;
  try { effort = readEffort(dir); } catch (e) { refuse(`plan.md and README.md in ${dir} cannot both be read (${e.code ?? e.message})`); }
  if (!effort.sessions.length) refuse(`plan.md in ${dir} has no sessions`);
  if (!effort.on) refuse(`README.md in ${dir} does not say "Autopilot: on (<yyyy-mm-dd>)"; write that line first`);
  return { dir, effort };
}

function existing(gd) {
  let run;
  try { run = readRun(gd); } catch (e) { refuse(`${path.join(gd, RUN)} cannot be read (${e.message}); "start <folder>" replaces it`); }
  return run ?? refuse('there is no autopilot run in this worktree; use "start <folder>"');
}

// owned(gd): the run, when it goes on and this conversation owns it.
function owned(gd) {
  const me = owner();
  const run = existing(gd);
  if (run.stopped) refuse(`the run is stopped (${run.stopped}); use "resume ${run.folder}" first`);
  if (run.owner !== me) refuse(`this conversation does not own the run; use "resume ${run.folder}" to take it over`);
  return run;
}

function sessionOf(run, id) {
  const { effort } = effortIn(run.folder);
  if (id !== CLOSE_OUT && !effort.sessions.some((s) => s.id === id)) refuse(`${id ? `${id} is not a session` : 'name a session'} in ${run.folder}/plan.md`);
  return id;
}

const nextLine = ({ next, blocked }) => (next ? `Next: ${next.id}.`
  : `No session is ready${blocked.length ? `: ${blocked.map((b) => `${b.id} ${b.why}`).join('; ')}` : ''}.`);

const commands = {
  start(gd) {
    const me = owner();
    const { dir, effort } = effortIn(arg);
    const here = branch();
    let old = null;
    try { old = readRun(gd); } catch { console.log('Replacing a run file that could not be read.'); }
    // Starting again would lose the commit the run began at, and its attempts. Once its work
    // has landed, keeping that commit would undo the landed work instead.
    if (old && old.folder === dir && old.branch === here && old.stopped !== LANDED) refuse(`this effort already has a run on ${here}; use "resume ${dir}"`);
    if (old && !old.stopped && isDir(old.folder)) refuse(`the run of ${old.folder} is not stopped; use "resume ${old.folder}" to go on with it, or "stop <reason>" to end it`);
    let base = headOf(cwd) ?? refuse('there is no commit yet');
    if (from) {
      base = git(cwd, 'rev-parse', '-q', '--verify', '--end-of-options', `${from}^{commit}`);
      if (!base || git(cwd, 'merge-base', '--is-ancestor', base, 'HEAD') === null) refuse(`${from} is not a commit ${here} is built on`);
    }
    writeRun(gd, { folder: dir, owner: me, branch: here, base, attempts: {}, sentBack: null, stopped: null });
    return `Run started: ${dir}, on ${here} from ${base}. ${nextLine(effort)}`;
  },
  resume(gd) {
    const me = owner();
    const { dir, effort } = effortIn(arg);
    const run = existing(gd);
    if (run.folder !== dir) refuse(`the run in this worktree is of ${run.folder}, not ${dir}`);
    const here = branch();
    if (run.stopped === LANDED) refuse(`the run's work has landed; use "start ${dir}" for the sessions that are left`);
    if (run.branch !== here) refuse(`the run is on branch ${run.branch}, and ${here} is checked out`);
    writeRun(gd, { ...run, owner: me, sentBack: null, stopped: null });
    return `Run resumed: ${dir}, on ${here} from ${run.base}. ${run.stopped ? `It was stopped: ${run.stopped}. ` : ''}${nextLine(effort)}`;
  },
  attempt(gd) {
    const run = owned(gd);
    const id = sessionOf(run, arg);
    const n = (run.attempts?.[id] ?? 0) + 1;
    if (n > MAX_ATTEMPTS) refuse(`${id} has had its ${MAX_ATTEMPTS} attempts: park it, and go on with the next ready session`);
    writeRun(gd, { ...run, attempts: { ...run.attempts, [id]: n } });
    return `${id}: attempt ${n} of ${MAX_ATTEMPTS}.`;
  },
  reset(gd) {
    const run = owned(gd);
    const id = sessionOf(run, arg);
    const { [id]: _, ...attempts } = run.attempts ?? {};
    writeRun(gd, { ...run, attempts });
    return `${id}: no attempts counted.`;
  },
  // Any conversation may stop a run: the user can turn autopilot off from a new one.
  stop(gd) {
    const reason = (arg ?? '').trim();
    if (!reason) refuse('give the reason in a word or a short phrase');
    if (reason.length > MAX_REASON || /[\x00-\x1f]/.test(reason)) refuse(`the reason must be one line of at most ${MAX_REASON} characters`);
    const run = existing(gd);
    writeRun(gd, { ...run, stopped: reason });
    return `Run stopped: ${run.folder} (${reason}).`;
  },
  show(gd) {
    const run = existing(gd);
    const attempts = Object.entries(run.attempts ?? {}).map(([id, n]) => `${id} ${n}`).join(', ');
    let next;
    try { next = nextLine(readEffort(run.folder)); } catch (e) { next = `The plan cannot be read (${e.message}).`; }
    return [`folder: ${run.folder}`, `branch: ${run.branch}`, `started from: ${run.base}`,
      `owner: ${run.owner}${run.owner === process.env.CLAUDE_CODE_SESSION_ID ? ' (this conversation)' : ''}`,
      `attempts: ${attempts || 'none'}`, `stopped: ${run.stopped ?? 'no'}`, next].join('\n');
  },
};

try {
  if (!Object.hasOwn(commands, command ?? '') || extra.length || (from && command !== 'start')) {
    refuse('usage: autopilot.mjs start <folder> [<commit>] | resume <folder> | attempt <S<N>|close-out> | reset <S<N>|close-out> | stop "<reason>" | show');
  }
  const gd = gitDir(cwd) ?? refuse('this is not a git repository');
  console.log(commands[command](gd));
} catch (e) {
  console.error(`autopilot: ${e instanceof Refusal ? '' : 'nothing changed: '}${e.message}`);
  process.exitCode = 1;
}
