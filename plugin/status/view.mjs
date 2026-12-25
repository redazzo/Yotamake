// What the status view says (ADR-0017): the model of collect.mjs put into words. The command
// lays these words out as text and the page draws them, so both say the same. It decides
// nothing about layout, and it only reads the model.

// Characters a terminal acts on, or that reorder text: C0, DEL, C1 and the bidi controls.
export const CONTROL = /[\p{Cc}\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]/gu;
export const clean = (s) => String(s).replace(/\s+/g, ' ').replace(CONTROL, '');
const NO_STATUS = 'no status';
const cleanAll = (v) => {
  if (typeof v === 'string') return clean(v);
  if (Array.isArray(v)) return v.map(cleanAll);
  return v && typeof v === 'object' ? Object.fromEntries(Object.entries(v).map(([k, x]) => [k, cleanAll(x)])) : v;
};

// How a state should look, for a view with colours. The words always say it too.
const TONE = { done: 'good', finished: 'good', 'in progress': 'busy', running: 'busy', 'waiting for review': 'busy', parked: 'bad', lost: 'bad', [NO_STATUS]: 'bad' };

const OLD_RUNS = 5;
const ACTIVITY = 8;

function age(t, now) {
  const min = Math.max(0, Math.round((now - Date.parse(t)) / 60_000));
  if (min < 60) return `${min} min`;
  return min < 48 * 60 ? `${Math.floor(min / 60)} h ${min % 60} min` : `${Math.floor(min / 1440)} days`;
}

const GATE = {
  off: () => 'no gate here (scripts/check writes no stamp)',
  'no-events': () => 'no events logged, so the missing steps are not known',
  unknown: (g) => `the missing steps are not known: ${g.reason}`,
  missing: (g) => `missing before a commit: ${g.missing.join(', ')}`,
  clear: () => 'no step missing before a commit, by the logged events',
};

const files = (n) => `${n} uncommitted file${n === 1 ? '' : 's'}`;

// gateLines(w): what the gate knows, and, where it found nothing to do, what it cannot see.
function gateLines(w) {
  const lines = [GATE[w.gate.state](w.gate)];
  if (w.uncommitted && ['clear', 'no-events'].includes(w.gate.state)) {
    lines.push(`but there ${w.uncommitted === 1 ? 'is' : 'are'} ${files(w.uncommitted)}, and edits made through the shell are not logged`);
  }
  return lines;
}

const WAITING = {
  decision: (w) => ({ what: w.id, where: w.session ? `${w.effort}, ${w.session}` : w.effort }),
  review: (w) => ({ what: `review of ${w.session}`, where: w.effort }),
  parked: (w) => ({ what: `parked ${w.session}`, where: w.effort }),
  stopped: (w) => ({ what: 'autopilot stopped', where: w.effort }),
  session: () => ({ what: 'Claude session', where: null }),
};

// nextOf(e): what comes next in an effort. session-context.sh says it in the same words.
function nextOf(e) {
  if (e.next) return `next is ${e.next}`;
  if (e.blocked.length) return `nothing is ready: ${e.blocked.map((b) => `${b.id} ${b.why}`).join('; ')}`;
  return e.sessions.length ? 'every session is done; close-out is next' : 'no sessions';
}

function viewEffort(e) {
  return {
    folder: e.folder,
    summary: `${nextOf(e)}${e.autopilot !== 'on' ? '' : e.stopped ? '; autopilot stopped' : '; autopilot on'}`,
    sessions: e.sessions.map((s) => ({
      id: s.id, title: s.title, note: s.note, status: s.status ?? NO_STATUS, tone: TONE[s.status ?? NO_STATUS] ?? null,
      mark: s.status === 'in progress' ? 'now' : s.id === e.next ? 'next' : null,
    })),
    notes: [...e.problems.map((p) => `problem: ${p}`), ...e.copies.map((c) => `another copy differs: ${c}`)],
  };
}

function viewRuns(m, now) {
  const running = m.runs.filter((r) => r.state === 'running');
  const old = m.runs.filter((r) => r.state !== 'running');
  const hidden = old.length - OLD_RUNS + m.runLog.omitted;
  const rows = [...running, ...old.slice(0, OLD_RUNS)].map((r) => ({
    state: r.state, tone: TONE[r.state], type: r.type ?? 'agent', agent: r.agent.slice(0, 8), start: r.start,
    when: r.stop ? `ran ${age(r.start, Date.parse(r.stop))}, ended ${age(r.stop, now)} ago` : `started ${age(r.start, now)} ago (${r.start})`,
    notes: [...(r.confirmed ? [] : ['not confirmed']), ...(r.worktree && r.worktree !== m.root ? [`in ${r.worktree}`] : [])],
  }));
  const notes = [];
  if (hidden > 0) notes.push(`and ${hidden} older`);
  if (m.runLog.state === 'unknown') notes.push(`problem: the run log cannot be read (${m.runLog.error})`);
  if (m.runLog.badLines) notes.push(`problem: ${m.runLog.badLines} line(s) of the run log cannot be read`);
  if (!rows.length && !notes.length) notes.push(m.runLog.state === 'none' ? 'no run log yet' : 'none');
  if (!m.sessions.available) notes.push(`note: ${m.sessions.reason}, so a run whose session is gone cannot be told`);
  return { rows, notes };
}

// view(m): the model in words, in the order to show it. Every string is one line without
// control characters, so a value from a file cannot act on a terminal or reorder a page.
export function view(m) {
  const now = Date.parse(m.generatedAt);
  return cleanAll({
    at: m.generatedAt,
    root: m.root,
    waiting: m.waiting.map((w) => ({ ...WAITING[w.kind](w), text: w.text })),
    efforts: m.efforts.map(viewEffort),
    runs: viewRuns(m, now),
    worktrees: m.worktrees.map((w) => ({
      path: w.path, branch: w.branch ?? `detached at ${w.head}`, current: w.current,
      files: w.uncommitted === null ? 'uncommitted files not counted' : files(w.uncommitted),
      gate: gateLines(w),
    })),
    activity: m.activity.slice(0, ACTIVITY).map((a) => ({ t: a.t, when: `${age(a.t, now)} ago`, kind: a.kind, text: a.text })),
  });
}
