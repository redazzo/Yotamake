// The plan of a multi-session effort: the sessions in its plan.md, and which can start
// (ADR-0021, item 3), and whether its README.md says autopilot is on. It is pure: text in,
// data out, with no file, git or process. The status view and the Stop hook's run rule
// (run-file.mjs) read efforts with it.
//
// .claude/yotamake/session-context.sh reads the same format in awk, since it must work
// without the plugin. Change both together: scripts/test-status.sh compares their answers.

const STATUS = /^(todo|in progress|waiting for review|parked|done|skipped)\b[\s:]*(.*)$/;

// parsePlan(text): the sessions, from headings such as
//   ## S3 — Title (F1) — `done` (split: S3a done, S3b below)
//   Needs: S1, S2
// The status is the last `…` after a dash that starts with a known status, else the last
// one. Text after it, or after the status inside it, is the note. The first `parked: …` wins
// over both: its reason, which may hold backticks of its own, runs to the end of the line.
// `needs` has the names in the section's Needs: lines, whether or not the plan has them.
// `branch` and `estimate` are the text of those lines, or null, and `tasks` the section's
// numbered items, each on one line. Only the status view uses these three.
export function parsePlan(text) {
  const sessions = [];
  let current = null;
  let inTask = false;
  let fenced = false;
  let inComment = false;
  // Drops the comments from a line; one left open goes on in the next line.
  const strip = (line) => {
    let out = '';
    for (let rest = line; rest;) {
      const mark = inComment ? '-->' : '<!--';
      const i = rest.indexOf(mark);
      if (!inComment) out += i < 0 ? rest : rest.slice(0, i);
      if (i < 0) break;
      rest = rest.slice(i + mark.length);
      inComment = !inComment;
    }
    return out;
  };
  for (const raw of text.split(/\r?\n/)) {
    if (!inComment && /^\s*(```|~~~)/.test(raw)) fenced = !fenced;
    if (fenced) continue;
    // A session's heading always counts, so a comment nobody closed cannot hide a session.
    const isSession = /^##\s+S\d+[a-z]*\b/.test(raw);
    if (isSession) inComment = false;
    let line = strip(raw);
    if (isSession && inComment) { line = raw; inComment = false; }
    if (isSession) {
      sessions.push(current = { ...parseHeading(line), branch: null, estimate: null, tasks: [] });
      inTask = false;
    } else if (/^##?\s/.test(line)) current = null;
    else if (current) {
      current.needs.push(...parseNeeds(line));
      inTask = parseDetail(current, line, inTask);
    }
  }
  return sessions;
}

// parseDetail(s, line, inTask): adds what the line says to the session's branch, estimate or
// tasks, and returns whether an indented line after it goes on with a task.
function parseDetail(s, line, inTask) {
  if (!line.trim()) return inTask;
  const [, key, value] = line.match(/^(?:[*-] )?\**(Branch|Estimate):(.*)$/) ?? [];
  const text = value?.replace(/\*\*|`/g, '').trim();
  // A template's <placeholder> says nothing yet.
  if (text && !/<[a-z][^<>]*>/i.test(text)) s[key.toLowerCase()] ??= text;
  const task = line.match(/^\d+[.)]\s+(.*)$/)?.[1];
  if (task) s.tasks.push(task.trim());
  else if (inTask && /^\s/.test(line)) s.tasks.push(`${s.tasks.pop()} ${line.trim()}`);
  else return false;
  return true;
}

function parseHeading(line) {
  const [, id, rest] = line.match(/^##\s+(S\d+[a-z]*)\b\s*(?:[—–:-]\s*)?(.*)$/s);
  const marks = [...rest.matchAll(/(?:^|\s*[—–-]\s*)`([^`]*)`/g)];
  const parked = marks.find((x) => x[1].startsWith('parked:'));
  const mark = parked ?? marks.findLast((x) => STATUS.test(x[1])) ?? marks.at(-1);
  const title = (mark ? rest.slice(0, mark.index) : rest).trim();
  if (parked) {
    const reason = rest.slice(rest.indexOf('parked:', mark.index) + 'parked:'.length);
    return { id, title, status: 'parked', note: reason.replaceAll('`', '').replace(/\s+/g, ' ').trim() || null, needs: [] };
  }
  const [, status, inner] = mark?.[1].match(STATUS) ?? [null, mark?.[1] || null, ''];
  const after = mark ? rest.slice(mark.index + mark[0].length).trim() : '';
  const note = [inner, after].filter(Boolean).map((t) => t.replace(/^\((.*)\)$/, '$1')).join(' ') || null;
  return { id, title, status, note, needs: [] };
}

// parseNeeds(line): the names in a line such as "Needs: S1 (the parser), S2 and S3". Text that
// is not a session's name stays as it is, so it blocks the session and shows as the reason.
function parseNeeds(line) {
  const list = line.match(/^[\s*-]*Needs:(.*)$/)?.[1] ?? '';
  return list.replace(/[*`]/g, '').replace(/\([^)]*\)/g, '').replace(/ and |&|;/g, ',').split(',')
    .map((name) => name.replace(/^\s+|[\s.]+$/g, '')).filter((name) => name && !/^(none\b|[—–-]$)/i.test(name));
}

// autopilotState(readme): 'on' or 'off' from the README.md's Autopilot: line, or null.
export const autopilotState = (readme) => readme.match(/Autopilot: (on|off) \(\d/)?.[1] ?? null;

export const isOver = (s) => s.status === 'done' || s.status === 'skipped';

// unmet(s, sessions): the names s needs that are not over, or not in the plan.
const unmet = (s, sessions) => s.needs.filter((name) => {
  const found = sessions.filter((x) => x.id === name);
  return !found.length || !found.every(isOver);
});

const elsewhere = (s) => s.status === 'in progress' && /worktree/.test(s.note ?? '');

// readySessions(sessions): those that can start or go on now, in plan order.
export function readySessions(sessions) {
  return sessions.filter((s) => ['todo', 'in progress'].includes(s.status) && !elsewhere(s) && !unmet(s, sessions).length);
}

// blockedSessions(sessions): those neither over nor ready, as { id, why, needs }: `needs` has the names it waits for. The session-start
// script says why in the same words.
export function blockedSessions(sessions) {
  const ready = readySessions(sessions);
  return sessions.filter((s) => !isOver(s) && !ready.includes(s)).map((s) => ({ id: s.id, why: whyNot(s, sessions), needs: unmet(s, sessions) }));
}

function whyNot(s, sessions) {
  if (s.status === 'parked') return s.note ? `is parked: ${s.note}` : 'is parked, with no reason given';
  if (s.status === 'waiting for review') return 'waits for its review';
  if (elsewhere(s)) return 'is in progress in another worktree';
  if (!s.status) return 'has no status';
  if (!['todo', 'in progress'].includes(s.status)) return `has an unknown status (${s.status})`;
  const names = unmet(s, sessions).map((n) => (sessions.some((x) => x.id === n) ? n : `${n} (not in the plan)`));
  return `needs ${names.join(', ')}`;
}
