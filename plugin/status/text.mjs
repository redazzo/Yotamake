// The status view as text (ADR-0015): lays out the words of view.mjs in the order of the page.
// Each state has a symbol, and always the word too. It prints nothing.

const LONG = 200; // the most characters of a text from a file; a state or a problem is never cut
const NAME = 44; // the widest column of session names
const BAR = 20;
const HISTORY = 5;

// A mark and a colour for each kind of view.mjs.
const LOOK = {
  done: ['✓', 'green'], finished: ['✓', 'green'], quiet: ['✓', 'green'],
  progress: ['●', 'cyan'], running: ['●', 'cyan'], working: ['●', 'cyan'], busy: ['●', 'cyan'], started: ['●', 'cyan'], now: ['▸', 'cyan'],
  unsure: ['?', null], waiting: ['!', 'yellow'], waits: ['!', 'yellow'], review: ['!', 'yellow'], parked: ['!', 'yellow'], open: ['!', 'yellow'], assumed: ['~', 'yellow'],
  lost: ['!', 'red'], unknown: ['!', 'red'],
  ready: ['○', null], idle: ['○', null], todo: ['○', null],
  blocked: ['·', 'dim'], skipped: ['–', 'dim'], off: ['–', 'dim'],
};
const CODE = { bold: 1, dim: 2, red: 31, green: 32, yellow: 33, cyan: 36 };
const HOLD = '\u00a0'; // a space where a line may not break; no text from a file has one
const PAINTED = /\x1b\[\d+m/g;

const chars = (s) => [...s].length;
const cut = (s, n = LONG) => (chars(s) > n ? `${[...s].slice(0, n - 1).join('')}…` : s);

// wrap(line, width): the line broken at spaces, the later parts indented two more than it.
function wrap(line, width) {
  const indent = ' '.repeat(line.search(/\S|$/) + 2);
  const lines = [];
  let now = null;
  for (const word of line.split(' ')) {
    const longer = now === null ? word : `${now} ${word}`;
    if (now?.trim() && chars(longer.replace(PAINTED, '')) > width) {
      lines.push(now.trimEnd());
      now = indent + word;
    } else now = longer;
  }
  return [...lines, now.trimEnd()];
}

// bar(counts): done and skipped sessions, then those in progress, then the rest.
function bar({ done, skipped, progress, total }) {
  const over = Math.floor(((done + skipped) / total) * BAR);
  const now = Math.min(BAR - over, Math.ceil((progress / total) * BAR));
  return ['█'.repeat(over), '▓'.repeat(now), '░'.repeat(BAR - over - now)];
}

// render(v, { colour, width }): the view as lines of text, broken at `width` when it is given.
export function render(v, { colour = false, width = 0 } = {}) {
  const paint = (style, s) => (colour && style && s ? `\x1b[${CODE[style]}m${s}\x1b[0m` : s);
  const mark = (kind) => paint(LOOK[kind][1], LOOK[kind][0]);
  const state = (kind, s) => paint(LOOK[kind][1], s);
  const note = (l) => paint(l.startsWith('problem:') ? 'red' : 'dim', l);
  const lines = [];
  // section(title, items): nothing when there are no items.
  const section = (title, items) => { if (items.length) lines.push('', paint('bold', title), ...items.map((i) => `  ${i}`)); };

  function progress(e, words) {
    if (!e.sessions.length) return [];
    const [over, now, rest] = bar(e.counts);
    return [`${paint('green', over)}${paint('cyan', now)}${paint('dim', rest)} ${words.join(' · ')}`];
  }

  function sessions(e) {
    const names = Math.min(NAME, Math.max(...e.sessions.map((s) => chars(cut(s.name)))));
    const ids = Math.max(...e.sessions.map((s) => chars(s.id)));
    return e.sessions.map((s) => {
      const name = cut(s.name);
      return `${mark(s.kind)} ${s.id.padEnd(ids)} ${name}${' '.repeat(Math.max(0, names - chars(name)))}  ${state(s.kind, s.state)}`;
    });
  }

  function details(s) {
    if (!s.facts.length && !s.tasks.length) return [];
    return ['', paint('bold', `Details of ${s.id}`),
      ...s.facts.map(({ key, name, text }) => `  ${name}: ${key === 'needs' ? text : cut(text)}`),
      ...(s.tasks.length ? ['  Tasks in the plan:', ...s.tasks.map((t, i) => `    ${i + 1}. ${cut(t)}`)] : [])];
  }

  function effort(e) {
    const title = e.title === e.folder ? [] : [cut(e.title)];
    if (!e.active) return [...progress(e, [...e.brief, ...title]), ...e.notes.map(note)];
    const asked = e.decisions.filter((d) => d.waits || d.state === 'assumed');
    return [
      ...title.map((t) => paint('bold', t)), ...(e.goal ? [cut(e.goal)] : []), ...progress(e, e.progress),
      ...(e.sessions.length ? ['', ...sessions(e), ...details(e.sessions.find((s) => s.id === e.current))] : []),
      ...(e.decided ? ['', paint('bold', e.decided)] : []),
      ...asked.flatMap((d) => [`  ${mark(d.state)} ${d.id} ${cut(d.question)}`,
        `    ${state(d.state, cut(d.text))}${d.cost ? ` ${cut(d.cost)}` : ''}`]),
      ...(e.log.length ? ['', paint('bold', 'Latest from the log'), ...e.log.map((l) => `  ${cut(l)}`)] : []),
      ...(e.notes.length ? ['', ...e.notes.map(note)] : []),
    ];
  }

  const { kind, title, text } = v.headline;
  lines.push(`${mark(kind)} ${paint('bold', title)}`, `  ${text}`);
  section('Waiting on you', v.waiting.map((w) => `${mark('waiting')} ${w.what}${w.where ? ` (${w.where}):` : ''} ${w.text}`));
  if (!v.efforts.length) section('Efforts', ['none']);
  for (const e of v.efforts) section(`Effort ${e.folder}: ${e.summary}`, effort(e));
  section('On the way to a commit', v.worktrees.filter((w) => w.active).flatMap((w) => [
    `${paint('bold', w.branch)}${w.current ? ' (here)' : ''}  ${w.size}`,
    ...(w.last ? [`  ${cut(w.last)}`] : []),
    ...(w.steps.length ? [`  ${w.steps.map((s) => `${mark(s.kind)} ${s.name}: ${s.state}`.replace(/ /g, HOLD)).join('  ')}`, ...w.gate.map((l) => `  ${note(l)}`)] : []),
    ...(w.names.length ? [`  Files: ${cut(w.names.join(', '))}`] : []),
  ]));
  section('Agents', [
    ...v.runs.short.rows.map((r) => `${mark(r.state)} ${[state(r.state, r.state.padEnd(7)), r.type, r.agent, r.when, ...r.notes].join('  ')}`),
    ...v.runs.short.lines, ...v.runs.problems.map(note),
  ]);
  section('Claude sessions', [
    ...v.claude.map((s) => `${mark(s.kind)} ${s.name}  ${state(s.kind, s.state)}  ${s.where ?? ''}`),
    ...(v.runs.noList ? [note(v.runs.noList)] : []),
  ]);
  // The gate's lines stand above for a worktree whose steps are drawn.
  section('Worktrees', v.worktrees.flatMap((w) => [
    `${w.path}  ${w.branch}${w.current ? '  (here)' : ''}  ${w.files}`,
    ...(w.steps.length ? [] : w.gate.map((l) => `  ${note(l)}`)),
  ]));
  section('Recent activity', v.activity.slice(0, HISTORY).map((a) => `${a.when.padEnd(16)} ${a.kind}${a.text ? ` ${a.text}` : ''}`));
  return lines.flatMap((l) => (width ? wrap(l, width) : [l.trimEnd()])).map((l) => l.replaceAll(HOLD, ' '));
}
