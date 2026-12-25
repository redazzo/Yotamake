// The run file of an autopilot run (ADR-0021, items 8 to 11): yotamake-autopilot in the
// worktree's git directory. autopilot.mjs writes it for Claude; steps.mjs asks sendBack
// when a turn ends. It holds ids, counts and paths, and the short reason a run was stopped
// for, never conversation text (R15). docs/reference/hooks.md lists the fields.
//
// Functions take the git directory as gd, so nothing here runs git.

import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { autopilotState, blockedSessions, parsePlan, readySessions } from './plan.mjs';

export const RUN = 'yotamake-autopilot';

// readRun(gd): the run, or null when there is no run file. Throws when it cannot be read.
export function readRun(gd) {
  let text;
  try { text = fs.readFileSync(path.join(gd, RUN), 'utf8'); } catch (e) {
    if (e.code === 'ENOENT') return null;
    throw e;
  }
  const run = JSON.parse(text);
  if (typeof run?.folder !== 'string' || typeof run.owner !== 'string') throw new Error('no folder or owner');
  return run;
}

export function writeRun(gd, run) {
  const f = path.join(gd, RUN);
  fs.writeFileSync(`${f}.tmp`, JSON.stringify(run, null, 2) + '\n');
  fs.renameSync(`${f}.tmp`, f);
}

// readEffort(folder): the effort's sessions, the first that is ready (or null), those that
// are blocked, a hash of its plan, and whether its README.md says autopilot is on. Throws when a file is missing.
export function readEffort(folder) {
  const plan = fs.readFileSync(path.join(folder, 'plan.md'), 'utf8');
  const readme = fs.readFileSync(path.join(folder, 'README.md'), 'utf8');
  const sessions = parsePlan(plan);
  return {
    sessions, next: readySessions(sessions)[0] ?? null, blocked: blockedSessions(sessions),
    planHash: createHash('sha256').update(plan).digest('hex'),
    on: autopilotState(readme) === 'on',
  };
}

// sendBack(gd, input, max): the run rule, for input that steps.mjs (runLine) let through. When the conversation whose turn ends (input, the
// Stop hook's) must go on with its run, count that in the run file and return
// { folder, session, count }; else null. It ignores stop_hook_active: max, the most times
// in a row with an unchanged plan, is what ends a run that gets nowhere. Throws when
// something cannot be read, or the count cannot be saved; then the turn ends.
export function sendBack(gd, input, max) {
  const run = readRun(gd);
  if (!run || run.stopped || run.owner !== input.session_id) return null;
  const { on, next, planHash } = readEffort(run.folder);
  if (!on || !next) return null;
  const count = run.sentBack?.plan === planHash ? run.sentBack.count + 1 : 1;
  if (!(count <= max)) return null;
  writeRun(gd, { ...run, sentBack: { plan: planHash, count } });
  return { folder: run.folder, session: next.id, count };
}
