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

// How a run's state should look, for a view with colours. The words always say it too.
const TONE = { finished: 'good', running: 'busy', lost: 'bad' };

const OLD_RUNS = 5;
const ACTIVITY = 8;
// The timeline of agents: how far back it goes, and the most finished runs on it.
const MIN_SPAN_MS = 20 * 60_000;
const MAX_SPAN_MS = 4 * 60 * 60_000;
const TIMELINE_OLD = 6;

const count = (n, one, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
const capital = (s) => s.charAt(0).toUpperCase() + s.slice(1);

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

const files = (n) => count(n, 'uncommitted file');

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

// viewWaiting(w, efforts): `from` says where it comes from, with the effort's title.
function viewWaiting(w, efforts) {
  const { what, where } = WAITING[w.kind](w);
  const effort = efforts.find((e) => e.folder === w.effort);
  const from = [w.kind === 'decision' ? `Decision ${w.id}` : capital(what), effort?.title ?? w.effort, w.kind === 'decision' && w.session];
  return { what, where, text: w.text, from: from.filter(Boolean).join(' · ') };
}

// nextOf(e): what comes next in an effort. session-context.sh says it in the same words.
function nextOf(e) {
  if (e.next) return `next is ${e.next}`;
  if (e.blocked.length) return `nothing is ready: ${e.blocked.map((b) => `${b.id} ${b.why}`).join('; ')}`;
  return e.sessions.length ? 'every session is done; close-out is next' : 'no sessions';
}

// splitTitle(title): the title without the finding and criterion IDs in brackets at its end,
// and those IDs.
function splitTitle(title) {
  const [, name, refs] = title.match(/^(.+?)\s*\(([A-Z]\d+[a-z]*(?:[\s,;–-]+[A-Z]\d+[a-z]*)*)\)$/) ?? [null, title, null];
  return { name, refs };
}

const KIND = { done: 'done', skipped: 'skipped', 'in progress': 'progress', 'waiting for review': 'review', parked: 'parked' };

// kindOf(s, e): the one kind a session is of, which the counts and the drawing go by.
const kindOf = (s, e) => KIND[s.status] ?? (s.status !== 'todo' ? 'unknown' : e.blocked.some((b) => b.id === s.id) ? 'blocked' : 'ready');

const STATE = {
  done: () => 'Done',
  skipped: () => 'Skipped',
  progress: (s, blocked) => (blocked?.needs.length ? `In progress, but it ${blocked.why}` : 'In progress'),
  review: () => 'Waits for review',
  parked: () => 'Parked',
  ready: () => 'Ready to start',
  blocked: (s, blocked) => `Blocked: ${blocked.why}`,
  unknown: (s) => (s.status ? `Unknown status: ${s.status}` : 'No status in the plan'),
};

const COUNTED = { progress: 'in progress', review: 'waiting for review', parked: 'parked', ready: 'ready', blocked: 'blocked', skipped: 'skipped', unknown: 'with no known status' };

// viewDecision(d, waits): `waits` is whether it waits on the user now. `cost` is what it costs
// if an assumed answer is wrong.
function viewDecision(d, waits) {
  const [, taken, cost] = d.answer.match(/^(.*?)\s*(\bIf wrong\b.*)?$/s);
  const answer = {
    open: { text: waits ? 'Waits for your answer' : 'Open, not asked yet', cost: null },
    assumed: { text: taken.replace(/^assumed/i, 'Claude assumed'), cost: cost ?? null },
    answered: { text: `Answered: ${d.answer}`, cost: null },
  }[d.state];
  return { id: d.id, sessions: d.sessions, question: d.question, state: d.state, waits, ...answer };
}

function viewSession(s, e, decisions) {
  const kind = kindOf(s, e);
  const { name, refs } = splitTitle(s.title);
  const state = STATE[kind](s, e.blocked.find((b) => b.id === s.id));
  const needs = [...new Set(s.needs)].map((id) => {
    const found = e.sessions.find((x) => x.id === id);
    return `${id} (${found ? found.status ?? NO_STATUS : 'not in the plan'})`;
  });
  return {
    id: s.id, name, kind,
    state: s.note ? `${state}${['parked', 'review'].includes(kind) ? `: ${s.note}` : ` (${s.note})`}` : state,
    // What the plan says of it: `name` says it in words, `key` is for the layout.
    facts: [
      { key: 'branch', name: 'Branch', text: s.branch }, { key: 'needs', name: 'Needs', text: needs.join(', ') },
      { key: 'estimate', name: 'Estimate', text: s.estimate }, { key: 'refs', name: 'IDs', text: refs },
    ].filter((f) => f.text),
    tasks: s.tasks, log: s.log,
    decisions: decisions.filter((d) => d.sessions.includes(s.id)),
  };
}

function viewEffort(e, waiting) {
  const mine = waiting.filter((w) => w.effort === e.folder);
  const decisions = e.decisions.map((d) => viewDecision(d, mine.some((w) => w.kind === 'decision' && w.id === d.id)));
  const sessions = e.sessions.map((s) => viewSession(s, e, decisions));
  const counts = Object.fromEntries(['done', ...Object.keys(COUNTED)].map((k) => [k, sessions.filter((s) => s.kind === k).length]));
  const asked = ['open', 'assumed', 'answered'].map((k) => [decisions.filter((d) => d.state === k).length, k]).filter(([n]) => n);
  const next = sessions.find((s) => s.id === e.next);
  // The session whose details show first.
  const current = sessions.find((s) => ['progress', 'parked'].includes(s.kind)) ?? next ?? sessions.at(-1);
  // The kinds other than done that have sessions: how many, in words, and which.
  const others = Object.entries(COUNTED).filter(([k]) => counts[k])
    .map(([k, words]) => ({ text: `${counts[k]} ${words}`, ids: sessions.filter((s) => s.kind === k).map((s) => s.id) }));
  const done = `${counts.done} of ${count(sessions.length, 'session')} done`;
  const autopilot = e.autopilot !== 'on' || e.landed ? null : e.stopped ? 'stopped' : 'on';
  return {
    folder: e.folder, title: e.title ?? e.folder, goal: e.goal,
    summary: `${nextOf(e)}${autopilot ? `; autopilot ${autopilot}` : ''}`,
    // Whether something goes on in it or waits in it, by its files.
    active: Boolean(mine.length || counts.progress || autopilot),
    autopilot: autopilot && `Autopilot ${autopilot}`,
    next: e.next, current: current?.id ?? null,
    line: next ? `${next.kind === 'progress' ? 'In progress' : 'Next'}: ${next.id}, ${next.name}` : capital(nextOf(e)),
    counts: { ...counts, total: sessions.length },
    progress: [done, ...others.map((o) => o.text)],
    // The same with the IDs, for an effort whose sessions are not listed.
    brief: [done, ...others.map((o) => `${o.text}: ${o.ids.join(', ')}`)],
    sessions, decisions,
    decided: asked.length ? `All decisions: ${asked.map(([n, k]) => `${n} ${k}`).join(', ')}` : null,
    log: [...e.log].reverse(), criteria: e.criteria,
    notes: [...e.problems.map((p) => `problem: ${p}`), ...e.copies.map((c) => `another copy differs: ${c}`)],
  };
}

// viewTimeline(m, now): the runs of the last while as bars, each `from` and `to` a percentage
// of it: every running one, then the newest finished ones.
function viewTimeline(m, now) {
  const running = m.runs.filter((r) => r.state === 'running');
  const oldest = Math.min(now, ...running.map((r) => Date.parse(r.start)));
  const span = Math.min(MAX_SPAN_MS, Math.max(MIN_SPAN_MS, now - oldest));
  const at = (t) => Math.round(Math.min(1, Math.max(0, (Date.parse(t) - now) / span + 1)) * 1000) / 10;
  const old = m.runs.filter((r) => r.state === 'finished' && now - Date.parse(r.stop) < span).slice(0, TIMELINE_OLD);
  return {
    since: `${age(new Date(now - span).toISOString(), now)} ago${now - oldest > span ? ', or earlier' : ''}`,
    rows: [...running, ...old].map((r) => ({
      key: `${r.agent} ${r.start}`, type: r.type ?? 'agent', state: r.state, from: at(r.start), to: r.stop ? at(r.stop) : 100,
      text: r.stop ? `ran ${age(r.start, Date.parse(r.stop))}` : `${age(r.start, now)} so far${r.confirmed ? '' : ', not confirmed'}`,
    })),
  };
}

const noRuns = (m) => (m.runLog.state === 'none' ? 'no run log yet' : 'none');

// shortRuns(m, row): the runs without the history: a row for each one that has not ended or
// is lost, and one line for the finished ones.
function shortRuns(m, row) {
  const [running, lost, finished] = ['running', 'lost', 'finished'].map((state) => m.runs.filter((r) => r.state === state));
  const newest = finished.length && row(finished[0]);
  const lines = [
    ...(lost.length > OLD_RUNS ? [`and ${lost.length - OLD_RUNS} more lost`] : []),
    ...(newest ? [`${finished.length} finished; the newest, ${newest.type}, ${newest.when}`] : []),
    ...(m.runLog.omitted ? [`and ${m.runLog.omitted} older`] : []),
  ];
  if (!m.runs.length && m.runLog.state !== 'unknown') lines.push(noRuns(m));
  return { rows: [...running, ...lost.slice(0, OLD_RUNS)].map(row), lines };
}

function viewRuns(m, now) {
  const running = m.runs.filter((r) => r.state === 'running');
  const old = m.runs.filter((r) => r.state !== 'running');
  const hidden = old.length - OLD_RUNS + m.runLog.omitted;
  const row = (r) => ({
    state: r.state, tone: TONE[r.state], type: r.type ?? 'agent', agent: r.agent.slice(0, 8), start: r.start,
    when: r.stop ? `ran ${age(r.start, Date.parse(r.stop))}, ended ${age(r.stop, now)} ago` : `started ${age(r.start, now)} ago (${r.start})`,
    notes: [...(r.confirmed ? [] : ['not confirmed']), ...(r.worktree && r.worktree !== m.root ? [`in ${r.worktree}`] : [])],
  });
  const rows = [...running, ...old.slice(0, OLD_RUNS)].map(row);
  const problems = [];
  if (m.runLog.state === 'unknown') problems.push(`problem: the run log cannot be read (${m.runLog.error})`);
  if (m.runLog.badLines) problems.push(`problem: ${m.runLog.badLines} line(s) of the run log cannot be read`);
  const notes = [...(hidden > 0 ? [`and ${hidden} older`] : []), ...problems];
  if (!rows.length && !notes.length) notes.push(noRuns(m));
  const noList = m.sessions.available ? null : `note: ${m.sessions.reason}, so a run whose session is gone cannot be told`;
  if (noList) notes.push(noList);
  return { rows, notes, problems, noList, short: shortRuns(m, row), timeline: viewTimeline(m, now) };
}

const BUSY = ['busy', 'working', 'running'];

// `asker` is the session that runs the command: it is busy with that, which says nothing.
function viewClaude(s, asker) {
  const kind = s.waiting ? 'waits' : BUSY.includes(s.status) ? 'busy' : 'idle';
  const state = { waits: `Waits for you${s.waitingFor ? `: ${s.waitingFor}` : ''}`, busy: 'Working', idle: capital(s.status ?? 'state not known') }[kind];
  const own = kind === 'busy' && s.id !== null && s.id === asker;
  return { key: s.id ?? s.name, name: s.name ?? s.id ?? 'no name', kind: own ? 'idle' : kind, state: own ? 'Asked for this status' : state, where: s.worktree };
}

const STEP = { simplify: 'Simplify', 'code-review': 'Code review', check: 'Check' };

// viewSteps(w): the way to a commit: the edit, each step of the gate, the commit. The events log
// has only the start of a review, so one never says "done".
function viewSteps(w) {
  const { state, steps } = w.gate;
  if (!steps.length) return [];
  const judged = ['clear', 'missing'].includes(state);
  const first = steps.find((s) => s.state === 'missing');
  const gate = steps.map((s) => ({
    name: STEP[s.step] ?? capital(s.step),
    ...(s.state === 'missing' ? { kind: s === first ? 'now' : 'todo', state: s === first ? 'next' : 'to do' }
      : s.state === 'unknown' ? { kind: 'off', state: judged ? `not required${s.why ? ` (${s.why})` : ''}` : 'not known' }
        : s.step === 'check' ? { kind: 'done', state: 'passed' } : { kind: 'started', state: 'started' }),
  }));
  return [
    { name: 'Edit', ...(w.uncommitted ? { kind: 'done', state: count(w.uncommitted, 'file') } : { kind: 'off', state: 'not known' }) },
    ...gate,
    { name: 'Commit', ...(state === 'clear' ? { kind: 'now', state: 'next' } : { kind: 'todo', state: 'to do' }) },
  ];
}

function viewWorktree(w, now) {
  const last = w.lastCommit;
  const changed = w.uncommitted === null || w.uncommitted > 0;
  const more = (w.uncommitted ?? 0) - w.files.length;
  const counted = w.uncommitted === null ? 'uncommitted files not counted' : files(w.uncommitted);
  return {
    path: w.path, branch: w.branch ?? `detached at ${w.head}`, current: w.current,
    files: counted,
    gate: gateLines(w),
    // Whether it has work that is not on the main branch.
    active: Boolean(changed || w.ahead),
    size: [w.uncommitted === null ? counted : changed ? `${count(w.uncommitted, 'file')} changed` : 'nothing to commit',
      ...(w.ahead ? [`${count(w.ahead, 'commit')} ahead of the main branch`] : [])].join(' · '),
    last: last && `Last commit ${last.hash}, ${age(last.t, now)} ago: ${last.subject}`,
    steps: changed ? viewSteps(w) : [],
    names: [...w.files, ...(more > 0 ? [`and ${more} more`] : [])],
  };
}

// workOf(m, claude): whether Claude works here, as far as the run log and the session list can tell:
// 'yes', 'maybe', 'no' or 'unknown', and what is known. A plan that says "in progress" is no proof.
function workOf(m, claude) {
  const running = m.runs.filter((r) => r.state === 'running');
  const sure = running.filter((r) => r.confirmed).length;
  const busy = claude.filter((s) => s.kind === 'busy').length;
  const known = [...(sure ? [count(sure, 'agent is', 'agents are') + ' running'] : []), ...(busy ? [count(busy, 'Claude session is', 'Claude sessions are') + ' busy'] : [])];
  if (known.length) return { works: 'yes', text: `${known.join(', and ')}.` };
  const why = m.sessions.available ? 'the list of Claude sessions does not show it yet' : m.sessions.reason;
  if (running.length) return { works: 'maybe', text: `${count(running.length, 'agent has', 'agents have')} no end in the log, but it is not confirmed: ${why}.` };
  if (m.runLog.state === 'unknown') return { works: 'unknown', text: 'Whether an agent is running is not known: the run log cannot be read.' };
  if (!m.sessions.available) return { works: 'unknown', text: `No agent is running. Whether a Claude session is busy is not known: ${why}.` };
  return { works: 'no', text: 'No agent is running.' };
}

// planOf(efforts, waiting): what the plans say is under way, or could start without an answer.
function planOf(efforts, waiting) {
  const all = efforts.flatMap((e) => e.sessions.map((s) => ({ ...s, effort: e.folder, next: s.id === e.next })));
  const now = all.filter((s) => s.kind === 'progress');
  if (now.length > 1) return `In progress in the plans: ${count(now.length, 'session')}.`;
  if (now.length) return `In progress in the plan: ${now[0].id}, ${now[0].name}.`;
  const next = all.find((s) => s.next && !waiting.some((w) => w.effort === s.effort && w.session === s.id));
  return next ? `${next.id}, ${next.name}, could start now.` : '';
}

// headlineOf(m, efforts, claude): the one thing to know first. `kind` is waiting, working, quiet,
// or unsure: nothing waits, and whether Claude works cannot be told.
function headlineOf(m, efforts, claude) {
  const n = m.waiting.length;
  const { works, text } = workOf(m, claude);
  const more = [text, planOf(efforts, m.waiting)].filter(Boolean).join(' ');
  if (n) {
    const questions = m.waiting.every((w) => w.kind === 'decision');
    const title = questions ? `${n === 1 ? 'One question' : `${n} questions`} for you` : n === 1 ? 'One thing waits on you' : `${n} things wait on you`;
    return { kind: 'waiting', title, text: more };
  }
  if (works === 'no') return { kind: 'quiet', title: 'All quiet', text: `Nothing needs you. ${more}` };
  if (works === 'unknown') return { kind: 'unsure', title: 'Nothing waits on you', text: more };
  return { kind: 'working', title: works === 'yes' ? 'Claude is working' : 'Claude may be working', text: `${more} Nothing needs you.` };
}

// view(m, { asker }): the model in words, in the order to show it. `asker` is the id of the Claude
// session that asks once, if one does. Every string is one line without
// control characters, so a value from a file cannot act on a terminal or reorder a page.
export function view(m, { asker = null } = {}) {
  const claude = m.sessions.list.map((s) => viewClaude(s, asker));
  const now = Date.parse(m.generatedAt);
  const efforts = m.efforts.map((e) => viewEffort(e, m.waiting)).sort((a, b) => b.active - a.active);
  return cleanAll({
    at: m.generatedAt,
    root: m.root,
    headline: headlineOf(m, efforts, claude),
    waiting: m.waiting.map((w) => viewWaiting(w, m.efforts)),
    efforts,
    runs: viewRuns(m, now),
    worktrees: m.worktrees.map((w) => viewWorktree(w, now)),
    claude,
    activity: m.activity.slice(0, ACTIVITY).map((a) => ({ t: a.t, when: `${age(a.t, now)} ago`, kind: a.kind, text: a.text })),
  });
}
