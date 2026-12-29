#!/usr/bin/env node
/**
 * Checks that the rules in CLAUDE.md about keeping this repository in step hold.
 *
 *   node scripts/consistency.mjs            every rule below
 *   node scripts/consistency.mjs upgrades   reads changed paths on stdin; fails when a
 *                                           project-owned template file changed and
 *                                           plugin/reference/upgrades.md did not
 *   node scripts/consistency.mjs sync-graders
 *                                           copies each plugin/evals/_graders/ file over
 *                                           the case graders of the same name
 *   node scripts/consistency.mjs long-skills
 *                                           reads changed paths on stdin; prints each
 *                                           changed SKILL.md past the 250-line target
 *                                           (a note: always exit 0)
 *   node scripts/consistency.mjs project-conf <CLAUDE.md> <project.conf>
 *                                           the "project conf" rule, for these two files
 *   node scripts/consistency.mjs decisions  the two "decision" rules alone
 *   node scripts/consistency.mjs evals-for  reads changed paths on stdin; prints the eval
 *                                           cases that cover them (a note: always exit 0)
 *   node scripts/consistency.mjs pages-for  reads changed paths on stdin; prints the site
 *                                           pages that mention them (a note: always exit 0)
 *
 * Rules:
 *   - version: plugin.json, marketplace.json and .claude/yotamake/version name the same
 *     version, and CHANGELOG.md has a `## X.Y.Z` entry for it.
 *   - sections: every CLAUDE.md section a skill names ("the **X** section",
 *     "CLAUDE.md, **X**") or the template's top comment lists is a heading in the template.
 *   - labels: the template's Architecture labels are all in the eval fixture's CLAUDE.md
 *     and in this repository's own.
 *   - evals: README.md's eval table has one row per folder in plugin/evals/, and no other,
 *     and each row's Skills cell names one or more skills that exist.
 *   - site skills: site/skills.html has a card for every folder in plugin/skills/, and no
 *     card for a skill that does not exist.
 *   - skill length: no SKILL.md passes 300 lines (the hard cap). Past 250 (the target),
 *     `long-skills` prints a note instead. Move a path few sessions take into a
 *     plugin/reference/ file the skill reads on demand, behind a stub heading.
 *   - step refs: a pointer to another skill's step names its heading, as
 *     `simple-session`, "Design and reuse", and that heading exists. No pointer uses a
 *     step number, which would break silently when the skill is renumbered.
 *   - eval graders: a case grader named like one in plugin/evals/_graders/ is an exact
 *     copy of it (the eval runner reads each case's graders/ folder, so cases cannot
 *     share one file), and every shared grader is used by some case.
 *   - portable sed: no script uses GNU-only `sed -i` without a backup suffix (CLAUDE.md,
 *     Constraints: the harness runs on macOS too).
 *   - harness copies: this repository's own harness-owned files (it installs its own
 *     harness) match plugin/template/. Re-run ./plugin/install.sh . to refresh them.
 *   - project conf: every key in .claude/yotamake/project.conf says what its CLAUDE.md line
 *     does, here and in the template (ADR-0007: CLAUDE.md is the source; fix the conf). The
 *     doctor skill compares them by the table in its step "Project facts": keep that in step.
 *   - decision index: docs/decisions/README.md lists every decision file once. ADRs are in adr/
 *     and DDRs in ddr/, each numbered from 0001. A record's heading starts "# ADR-NNNN: " or
 *     "# DDR-NNNN: ", with the kind of its folder and the number of its file name, and its row
 *     has that number and is in that kind's index. No two files of a kind share a number. A
 *     row's status (its first word) is the one on the file's `**Status:**` line, and the
 *     front-matter agrees (Accepted, Proposed: current; Superseded: superseded; Withdrawn:
 *     historical). Accepted and Proposed rows sit under "In force", the others under
 *     "Superseded and withdrawn". A Superseded record links the one that replaces it, in its
 *     row and on its Status line, and that record exists.
 *   - decision citations: a decision that a file cites (ADR-NNNN, DDR-NNNN) exists, and a link
 *     with such a name goes to that record (DDR-0006). A number alone could be either kind, so
 *     a link's text never is one.
 *
 * "--root <dir>", last, reads another repository than this one (the tests use it).
 * Exit 0 when every rule holds, 1 otherwise.
 */

import { readFileSync, writeFileSync, readdirSync, existsSync, statSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { readFrontMatter } from './docs/generate-records-index.mjs';
import { DEFAULT_DOCS } from '../plugin/hooks/steps.mjs';

// This repository, or the one "--root <dir>" names.
const rootAt = process.argv.indexOf('--root');
const ROOT = rootAt > 0
  ? path.resolve(process.argv.splice(rootAt, 2)[1])
  : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (p) => readFileSync(path.join(ROOT, p), 'utf8');
const problems = [];
const fail = (rule, message) => problems.push(`${rule}: ${message}`);

/** The `managed` list in install.sh: the harness-owned template files. */
function managedFiles() {
  const m = read('plugin/install.sh').match(/^managed=\(([^)]*)\)/m);
  if (!m) throw new Error('no managed=(...) line in plugin/install.sh');
  return m[1].split(/\s+/).filter(Boolean);
}

/**
 * Tracked and untracked (not ignored) files matching the git pathspecs. Leaves out deleted ones, and
 * folders: git lists a repository inside this one, such as a linked worktree, as a folder.
 */
function listedFiles(...pathspecs) {
  return execFileSync('git', ['ls-files', '-co', '--exclude-standard', ...pathspecs], { cwd: ROOT, encoding: 'utf8' })
    .split('\n')
    .filter((f) => f && statSync(path.join(ROOT, f), { throwIfNoEntry: false })?.isFile());
}

/** The eval case folders in plugin/evals/, e.g. "02-small-change". */
function evalCases() {
  return readdirSync(path.join(ROOT, 'plugin/evals')).filter((d) => /^\d\d-/.test(d));
}

/** Each skill as [name, path of its SKILL.md]. */
function skillFiles() {
  return readdirSync(path.join(ROOT, 'plugin/skills'))
    .map((name) => [name, `plugin/skills/${name}/SKILL.md`])
    .filter(([, file]) => existsSync(path.join(ROOT, file)));
}

/** Paths in .claude/yotamake/skip, read the way plugin/install.sh reads them. */
function skipped() {
  const file = path.join(ROOT, '.claude/yotamake/skip');
  if (!existsSync(file)) return new Set();
  return new Set(
    readFileSync(file, 'utf8')
      .split('\n')
      .map((l) => l.replace(/#.*/, '').trim().replace(/^\.\//, ''))
      .filter(Boolean)
  );
}

/** `- **Label:**` lines in a CLAUDE.md's Architecture section, docs-system lines left out. */
function architectureLabels(source) {
  const section = (source.split(/^## Architecture$/m)[1]?.split(/^## /m)[0] ?? '')
    .replace(/<!-- yotamake:docs begin -->[\s\S]*?<!-- yotamake:docs end -->/g, '');
  return [...section.matchAll(/^- \*\*([^*]+):\*\*/gm)].map((m) => m[1]);
}

function checkVersion() {
  const plugin = JSON.parse(read('plugin/.claude-plugin/plugin.json')).version;
  const listed = JSON.parse(read('.claude-plugin/marketplace.json')).plugins.find(
    (p) => p.name === 'yotamake'
  )?.version;
  if (plugin !== listed) {
    fail('version', `plugin.json says ${plugin}, marketplace.json says ${listed}; bump both`);
  }
  const installed = read('.claude/yotamake/version').trim();
  if (installed !== plugin) {
    fail('version', `.claude/yotamake/version says ${installed}, plugin.json says ${plugin}; run ./plugin/install.sh .`);
  }
  const escaped = plugin.replace(/\./g, '\\.');
  if (!new RegExp(`^## ${escaped}(?![\\w.])`, 'm').test(read('CHANGELOG.md'))) {
    fail('version', `CHANGELOG.md has no "## ${plugin}" entry; the bump commit adds it (or renames "## Unreleased")`);
  }
}

/** Section names a skill reads: "the **X** section", "CLAUDE.md, **X**", "(CLAUDE.md, X)". */
const SECTION_REFS = [
  /\*\*([A-Z][A-Za-z ]+?)\*\* section/g,
  /CLAUDE\.md(?:,|'s) \*\*([A-Z][A-Za-z ]+?)(?:\*\*| →)/g,
  /\(CLAUDE\.md, ([A-Z][A-Za-z ]+)\)/g,
];

function checkSections() {
  const template = read('plugin/template/CLAUDE.md');
  const named = new Map(); // section name -> where it is named
  const listed = template.match(/read the sections below BY NAME:\s*\n\s*([^\n]+)\./)?.[1];
  for (const name of listed?.split(/,\s*/) ?? []) named.set(name, "the template's top comment");
  for (const [, file] of skillFiles()) {
    for (const re of SECTION_REFS) {
      for (const m of read(file).matchAll(re)) named.set(m[1], file);
    }
  }
  for (const [name, where] of named) {
    if (!new RegExp(`^## ${name}$`, 'm').test(template)) {
      fail('sections', `${where} names "${name}", but plugin/template/CLAUDE.md has no "## ${name}"`);
    }
  }
}

function checkLabels() {
  const want = architectureLabels(read('plugin/template/CLAUDE.md'));
  for (const file of ['plugin/evals/_fixture/files/CLAUDE.md', 'CLAUDE.md']) {
    const have = new Set(architectureLabels(read(file)));
    const missing = want.filter((l) => !have.has(l));
    if (missing.length) fail('labels', `${file} Architecture lacks: ${missing.join(', ')}`);
  }
}

/** README.md's eval table as a Map: case -> the skills its Skills cell names. */
function evalRows() {
  return new Map(
    [...read('README.md').matchAll(/^\| (\d\d-[\w-]+) \| ([^|]*) \|/gm)].map((m) => [
      m[1],
      [...m[2].matchAll(/`([a-z][a-z-]*)`/g)].map((s) => s[1]),
    ])
  );
}

function checkEvals() {
  const cases = new Set(evalCases());
  const rows = evalRows();
  const skills = new Set(skillFiles().map(([name]) => name));
  for (const c of cases) if (!rows.has(c)) fail('evals', `README.md's eval table has no row for ${c}`);
  for (const [r, named] of rows) {
    if (!cases.has(r)) fail('evals', `README.md's eval table lists ${r}, not in plugin/evals/`);
    if (!named.length) fail('evals', `README.md's eval table row ${r} names no skill`);
    for (const s of named) {
      if (!skills.has(s)) fail('evals', `README.md's eval table row ${r} names ${s}, not in plugin/skills/`);
    }
  }
}

/** The skills that have a card (class="card skill" id="<name>") in site/skills.html. */
const siteCards = () =>
  new Set([...read('site/skills.html').matchAll(/class="card skill" id="([^"]+)"/g)].map((m) => m[1]));

/** site/skills.html has one card per skill, and no other. */
function checkSiteSkills() {
  const skills = new Set(skillFiles().map(([name]) => name));
  const cards = siteCards();
  for (const s of skills) if (!cards.has(s)) fail('site skills', `site/skills.html has no card for plugin/skills/${s}`);
  for (const c of cards) if (!skills.has(c)) fail('site skills', `site/skills.html has a card for "${c}", not in plugin/skills/`);
}

/**
 * Every skill is read whole into context, so it stays short. SKILL_TARGET_LINES is a target:
 * passing it prints a note (long-skills). MAX_SKILL_LINES is the hard cap: passing it fails.
 */
const SKILL_TARGET_LINES = 250;
const MAX_SKILL_LINES = 300;
const skillLines = (file) => read(file).split('\n').length - 1;
function checkSkillLength() {
  for (const [, file] of skillFiles()) {
    const lines = skillLines(file);
    if (lines > MAX_SKILL_LINES) {
      fail('skill length', `${file} has ${lines} lines, over the cap of ${MAX_SKILL_LINES}; move a rare path into plugin/reference/`);
    }
  }
}
function noteLongSkills(changed) {
  for (const [, file] of skillFiles()) {
    if (!changed.includes(file)) continue;
    const lines = skillLines(file);
    if (lines > SKILL_TARGET_LINES) {
      console.error(`note: ${file} has ${lines} lines, past the ${SKILL_TARGET_LINES}-line target (cap ${MAX_SKILL_LINES}); keep new text short, or move a rare path into plugin/reference/`);
    }
  }
}

/**
 * The eval cases that cover the changed paths, worked out from the eval table's Skills
 * column. Prints a note to stderr; prints nothing when no case is affected.
 */
function evalsFor(changed) {
  const casesOf = new Map(); // skill -> the cases that list it
  for (const [c, named] of evalRows()) for (const s of named) casesOf.set(s, [...(casesOf.get(s) ?? []), c]);
  const skillText = skillFiles().map(([name, file]) => [name, read(file)]);
  const cases = new Set();
  const uncovered = new Set();
  const forSkill = (skill) => {
    if (!casesOf.has(skill)) uncovered.add(skill);
    for (const c of casesOf.get(skill) ?? []) cases.add(c);
  };
  for (const p of changed) {
    let m;
    if ((m = p.match(/^plugin\/skills\/([^/]+)\//))) {
      forSkill(m[1]);
    } else if (p.startsWith('plugin/reference/')) {
      // A reference file reaches a case through the skills that read it.
      const ref = p.slice('plugin/'.length);
      const readers = skillText.filter(([, text]) => text.includes(ref));
      if (!readers.length) uncovered.add(p);
      readers.forEach(([name]) => forSkill(name));
    } else if ((m = p.match(/^plugin\/evals\/(\d\d-[^/]+)\//))) {
      cases.add(m[1]);
    } else if (p.startsWith('plugin/evals/_graders/')) {
      for (const c of evalCases()) if (existsSync(path.join(ROOT, `plugin/evals/${c}/graders/${path.basename(p)}`))) cases.add(c);
    } else if (/^plugin\/(hooks\/|install\.sh|template\/|evals\/_fixture\/)/.test(p)) {
      // Every case installs the harness from these.
      evalCases().forEach((c) => cases.add(c));
    } else if (p.startsWith('plugin/') && !p.startsWith('plugin/evals/')) {
      // e.g. the output style, plugin.json, plugin/README.md: no case reads them.
      uncovered.add(p);
    }
  }
  if (cases.size) {
    console.error(`note: eval cases that cover this change (they cost money; ask before running): ` +
      [...cases].sort().join(', '));
  }
  if (uncovered.size) console.error(`note: no eval case covers ${[...uncovered].sort().join(', ')}`);
}

/**
 * Prints, as a note, the site pages that mention a changed skill, hook or the installer
 * (CLAUDE.md, "Site pages"). Prints nothing when no page does.
 */
function pagesFor(changed) {
  const wanted = new Map(); // what to report -> the strings that show a page mentions it
  for (const p of changed) {
    let m;
    if ((m = p.match(/^plugin\/skills\/([^/]+)\//))) {
      const s = m[1];
      wanted.set(s, [`skills.html#${s}"`, `/yotamake:${s}`, `<code>${s}</code>`]);
    } else if (p.startsWith('plugin/hooks/')) {
      wanted.set('hooks', [...(wanted.get('hooks') ?? ['id="hooks"']), path.basename(p)]);
    } else if (p === 'plugin/install.sh' || p.startsWith('plugin/template/')) {
      wanted.set('install', ['install.sh']);
    }
  }
  const cards = siteCards();
  const mentions = [];
  for (const page of readdirSync(path.join(ROOT, 'site')).filter((f) => f.endsWith('.html')).sort()) {
    const source = read(`site/${page}`);
    const what = [...wanted]
      .filter(([name, signs]) => signs.some((x) => source.includes(x)) || (page === 'skills.html' && cards.has(name)))
      .map(([name]) => name);
    if (what.length) mentions.push(`site/${page} (${what.sort().join(', ')})`);
  }
  if (mentions.length) console.error(`note: site pages that mention this change; check they still match: ${mentions.join(', ')}`);
}

/** "## 3. Design and reuse — before any edit" -> "Design and reuse". */
const stepName = (heading) => heading.replace(/^\d+\.\s*/, '').replace(/\s+—.*$/, '').trim();

function checkStepRefs() {
  const steps = new Map(skillFiles().map(([name, file]) => [
    name,
    new Set([...read(file).matchAll(/^## (.+)$/gm)].map((m) => stepName(m[1]))),
  ]));
  // Every doc and script under plugin/ (bar the evals), plus the root docs.
  const files = listedFiles('plugin/*.md', 'plugin/*.sh', 'README.md', 'CLAUDE.md')
    .filter((f) => !f.startsWith('plugin/evals/'));
  for (const file of files) {
    const text = read(file).replace(/\s+/g, ' '); // a pointer may wrap across lines
    for (const m of text.matchAll(/`([a-z][a-z-]*)`, "([^"]+)"/g)) {
      if (steps.has(m[1]) && !steps.get(m[1]).has(m[2])) {
        fail('step refs', `${file} points at ${m[1]}, "${m[2]}", but that skill has no such step`);
      }
    }
    // A skill may number its own steps. Anything else names a step by its heading.
    const numbered = file.endsWith('/SKILL.md')
      ? [/`([a-z][a-z-]*)`(?:'s| skill)?,? step \d+/g, /step \d+ of `([a-z][a-z-]*)`/g]
      : [/\bsteps? \d+/g];
    for (const re of numbered) {
      for (const m of text.matchAll(re)) {
        if (m[1] === undefined || steps.has(m[1])) {
          fail('step refs', `${file} points at a step by number ("${m[0]}"); name its heading`);
        }
      }
    }
  }
}

/** Each shared grader as [source path, [paths of the case graders with its name]]. */
function sharedGraders() {
  return readdirSync(path.join(ROOT, 'plugin/evals/_graders')).map((name) => [
    `plugin/evals/_graders/${name}`,
    evalCases()
      .map((c) => `plugin/evals/${c}/graders/${name}`)
      .filter((f) => existsSync(path.join(ROOT, f))),
  ]);
}

function checkSharedGraders() {
  for (const [source, copies] of sharedGraders()) {
    if (!copies.length) fail('eval graders', `${source} is used by no case`);
    for (const copy of copies) {
      if (read(copy) !== read(source)) {
        fail('eval graders', `${copy} differs from ${source}; run node scripts/consistency.mjs ` +
          'sync-graders, or give a deliberate variant another name');
      }
    }
  }
}

function syncGraders() {
  for (const [source, copies] of sharedGraders()) {
    for (const copy of copies) {
      if (read(copy) !== read(source)) {
        writeFileSync(path.join(ROOT, copy), read(source));
        console.log(`updated ${copy}`);
      }
    }
  }
}

function checkPortableSed() {
  const files = listedFiles('*.sh', 'scripts/check', 'plugin/template/scripts/check', '*/pre-commit');
  for (const file of files) {
    read(file).split('\n').forEach((line, i) => {
      if (line.trimStart().startsWith('#')) return;
      // Each command in the line; in a sed command, an -i (alone or in a flag group) or
      // --in-place with no suffix is GNU-only.
      const bare = line.split(/\|\||&&|[|;]/).some((cmd) => {
        const words = cmd.trim().split(/\s+/);
        return words[0] === 'sed' && words.some((w) => /^-[a-zA-Z]*i$/.test(w) || w === '--in-place');
      });
      if (bare) {
        fail('portable sed', `${file}:${i + 1} uses sed -i without a suffix; use sed -i.bak and remove the .bak`);
      }
    });
  }
}

function checkHarnessCopies() {
  const skip = skipped();
  for (const f of managedFiles()) {
    if (skip.has(f)) continue;
    const ours = path.join(ROOT, f);
    if (!existsSync(ours) || readFileSync(ours, 'utf8') !== read(`plugin/template/${f}`)) {
      fail('harness copies', `${f} differs from plugin/template/${f}; run ./plugin/install.sh .`);
    }
  }
}

/** The cap a run of a paid script has when project.conf names none: its `model_pin` line. */
const defaultCap = (script, prefix) => {
  const cap = read(`plugin/template/.claude/yotamake/${script}`).match(new RegExp(`model_pin ${prefix} ([\\d.]+)`))?.[1];
  if (!cap) throw new Error(`no "model_pin ${prefix} <cap>" in ${script}`);
  return cap;
};

/**
 * Fails for each project.conf key that does not say what its CLAUDE.md line does. A missing key
 * and a line that states the default agree. Doctor's table, plugin/skills/doctor/SKILL.md,
 * "Project facts", has the same keys, lines and defaults: change both together.
 */
function checkConfPair(claude, claudeName, conf, confName) {
  const drift = (message) => fail('project conf', `${confName}: ${message}`);
  const keys = new Map(); // key -> its values, one for each line
  for (const line of conf.split('\n')) {
    const [key, ...value] = line.replace(/#.*/, '').trim().split(/\s+/);
    if (key) keys.set(key, [...(keys.get(key) ?? []), value.join(' ')]);
  }
  const section = claude.replace(/<!--[\s\S]*?-->/g, '').split(/^## /m)
    .find((part) => part.startsWith('Branching and releases')) ?? '';
  /** The text of a "- **Label:** ..." line and its continuation lines, or null. */
  const prose = (label) => section.split(/^[-*] /m).find((l) => l.startsWith(`**${label}:**`))?.replace(/\s+/g, ' ') ?? null;
  const first = (label) => prose(label)?.match(/`([^`]*)`/)?.[1];

  const known = new Set(['docs']);
  /** Compare one key with what its line says; both may be undefined, which means the default. */
  const same = (key, label, said, fallback, equal = (x, y) => x === y) => {
    known.add(key);
    const values = keys.get(key) ?? [];
    if (values.length > 1) drift(`${key} is there ${values.length} times`);
    const [confSays, lineSays] = [values[0] ?? fallback, said ?? fallback];
    if (!equal(confSays, lineSays)) {
      drift(`${key} is ${confSays ?? 'missing'}, but the ${label} line in ${claudeName} says ${lineSays ?? 'nothing'}; change the conf to match`);
    }
    return lineSays;
  };

  if (!same('main-branch', 'Main branch', first('Main branch'))) drift('no main-branch, here or in ' + claudeName);
  const autonomy = same('autonomy', 'Autonomy', first('Autonomy'), 'ask');
  if (!['ask', 'pr'].includes(autonomy)) drift(`the Autonomy line in ${claudeName} says ${autonomy}; it is ask or pr`);
  for (const [label, prefix, script] of [['Pull request review', 'pr-review', 'pr-review.sh'], ['Evaluator', 'evaluator', 'evaluate.sh']]) {
    const [model, effort] = (first(label) ?? 'none').split(/,\s*/);
    same(`${prefix}-model`, label, model, 'none');
    same(`${prefix}-effort`, label, effort);
    same(`${prefix}-budget`, label, prose(label)?.match(/at most `\$([^`]+)` a run/)?.[1], defaultCap(script, prefix), (x, y) => Number(x) === Number(y));
  }

  const docs = prose('Docs-only');
  for (const glob of docs === null && !keys.has('docs') ? [] : keys.get('docs') ?? DEFAULT_DOCS) {
    const file = glob.replace(/^!/, '');
    const folder = file.slice(0, file.lastIndexOf('/') + 1);
    const names = file.endsWith('*') ? [folder] : file.endsWith('*.md') ? [folder].filter(Boolean) : [file];
    const missing = names.filter((n) => !docs?.includes(`\`${n}\``));
    if (file.endsWith('*.md') && !docs?.includes('Markdown')) missing.push('Markdown');
    if (missing.length) drift(`docs ${glob}: the Docs-only line in ${claudeName} does not name ${missing.join(' or ')}`);
  }
  for (const key of keys.keys()) if (!known.has(key)) drift(`${key} is not a key anything reads`);
}

function checkProjectConf() {
  const conf = '.claude/yotamake/project.conf';
  for (const dir of ['', 'plugin/template/']) {
    if (!existsSync(path.join(ROOT, dir + conf))) fail('project conf', `${dir}${conf} is missing`);
    else checkConfPair(read(`${dir}CLAUDE.md`), `${dir}CLAUDE.md`, read(dir + conf), dir + conf);
  }
}

/** A decision's status (first word of the Status line) -> the front-matter status it goes with. */
const DECISION_STATUSES = { Accepted: 'current', Proposed: 'current', Superseded: 'superseded', Withdrawn: 'historical' };
/** A decision is in force while its front-matter is current; the index has a table for each case. */
const decisionTable = (status) => (DECISION_STATUSES[status] === 'current' ? 'In force' : 'Superseded and withdrawn');
const DECISIONS = 'docs/decisions';
const DECISION_KINDS = { adr: 'ADR', ddr: 'DDR' }; // folder -> kind
/** The decision files that a text in docs/decisions/<from> links, each as "adr/0012-x.md". */
const decisionLinks = (text, from = '') => [...text.matchAll(/\]\(([^)#\s]+\.md)/g)]
  .map((m) => path.posix.join(from, m[1]))
  .filter((f) => /^(adr|ddr)\/\d{4}-/.test(f));
/** An index row: number, file, status cell. */
const DECISION_ROW = /^\| \[([^\]]+)\]\(\.\/((?:adr|ddr)\/\d{4}-[\w-]+\.md)\) \|[^|\n]*\| ([^|\n]*?) \|$/gm;

/** Each decision file ("adr/0012-x.md"): its name ("ADR-0012") by folder and
 * file name, the kind and number in its heading, and its Status line. */
function decisionFiles() {
  return Object.keys(DECISION_KINDS).flatMap((folder) => {
    const dir = path.join(ROOT, DECISIONS, folder);
    if (!existsSync(dir)) return [];
    return readdirSync(dir).filter((f) => /^\d{4}-.*\.md$/.test(f)).map((name) => {
      const file = `${folder}/${name}`;
      const source = read(`${DECISIONS}/${file}`);
      const [, kind, number] = source.match(/^# (ADR|DDR)-(\d{4}): /m) ?? [];
      const line = source.match(/^- \*\*Status:\*\*(.*)$/m)?.[1] ?? '';
      const id = name.slice(0, 4);
      return { file, folder, id, want: DECISION_KINDS[folder], name: `${DECISION_KINDS[folder]}-${id}`, source, kind, number, line, status: line.match(/[A-Za-z]+/)?.[0] };
    });
  });
}

function checkDecisionIndex() {
  const rule = 'decision index';
  const list = `${DECISIONS}/README.md`;
  if (!existsSync(path.join(ROOT, list))) return;
  const files = new Map(decisionFiles().map((d) => [d.file, d]));
  for (const f of readdirSync(path.join(ROOT, DECISIONS))) {
    if (/^\d{4}-.*\.md$/.test(f)) fail(rule, `${DECISIONS}/${f} is in neither adr/ nor ddr/`);
  }
  const numbers = new Map(); // "ADR-0012" -> file
  for (const { file, name } of files.values()) {
    if (numbers.has(name)) fail(rule, `${numbers.get(name)} and ${file} are both ${name}`);
    numbers.set(name, file);
  }
  const rows = new Map(); // file -> { kind, table, number, status cell }
  for (const section of read(list).split(/^## /m).slice(1)) {
    const kind = section.split('\n')[0].match(/\((ADR|DDR)\)/)?.[1];
    for (const part of section.split(/^### /m).slice(1)) {
      const table = part.split('\n')[0].trim();
      for (const [, number, f, cell] of part.matchAll(DECISION_ROW)) {
        if (rows.has(f)) fail(rule, `${list} lists ${f} twice`);
        rows.set(f, { kind, table, number, cell });
      }
    }
  }
  for (const f of files.keys()) if (!rows.has(f)) fail(rule, `${list} has no row for ${f}`);
  for (const [f, row] of rows) {
    if (!files.has(f)) { fail(rule, `${list} lists ${f}, not in ${DECISIONS}/`); continue; }
    const { table, cell } = row;
    const { folder, id, want, source, kind, number, line, status } = files.get(f);
    const where = `${DECISIONS}/${f}`;
    if (kind !== want) fail(rule, `${where} has no heading starting "# ${want}-${id}: "`);
    else if (number !== id) fail(rule, `${where} has the number ${number} in its heading, not ${id}`);
    if (row.kind !== want) fail(rule, `${list} lists ${f} in the index of ${row.kind ?? 'no kind'}, not ${want}`);
    if (row.number !== id) fail(rule, `${list} gives ${f} the number ${row.number}`);
    const listed = cell.match(/[A-Za-z]+/)?.[0];
    if (!(status in DECISION_STATUSES)) {
      fail(rule, `${where} has no Status line starting ${Object.keys(DECISION_STATUSES).join(', ')}`);
      continue;
    }
    if (listed !== status) fail(rule, `${list} says ${f} is ${listed}, its Status line says ${status}`);
    if (table !== decisionTable(status)) fail(rule, `${f} is ${status}; list it under "${decisionTable(status)}", not "${table}"`);
    const front = readFrontMatter(source).data.status;
    if (front !== DECISION_STATUSES[status]) {
      fail(rule, `${where} is ${status} but its front-matter says status: ${front}; make it ${DECISION_STATUSES[status]}`);
    }
    if (status === 'Superseded') {
      for (const [what, text, from] of [['its Status line', line, folder], ['its index row', cell, '']]) {
        const by = decisionLinks(text, from).filter((l) => l !== f);
        if (!by.length) fail(rule, `${where} is Superseded, but ${what} links no decision that replaces it`);
        for (const l of by) if (!files.has(l)) fail(rule, `${where} is superseded by ${l}, not in ${DECISIONS}/`);
      }
    }
  }
}

function checkDecisionCitations() {
  const rule = 'decision citations';
  const decisions = decisionFiles();
  const names = new Set(decisions.map((d) => d.name));
  const byPath = new Map(decisions.map((d) => [`${DECISIONS}/${d.file}`, d]));
  if (!names.size) return;
  const lineOf = (text, index) => text.slice(0, index).split('\n').length;
  for (const file of listedFiles()) {
    const text = read(file);
    for (const m of text.matchAll(/\b(?:ADR|DDR)-\d{4}\b/g)) {
      if (!names.has(m[0])) fail(rule, `${file}:${lineOf(text, m.index)} cites ${m[0]}, which does not exist`);
    }
    if (!file.endsWith('.md')) continue;
    for (const m of text.matchAll(/\[([^\][]*)\]\(([^)#\s]+\.md)/g)) {
      const target = byPath.get(path.posix.join(path.posix.dirname(file), m[2]));
      // The register's rows name a record by its number alone, under the heading of its kind.
      if (!target || (file === `${DECISIONS}/README.md` && m[1] === target.id)) continue;
      const other = m[1].match(/\b(?:(?:ADR|DDR)-)?\d{4}\b(?!-)/g)?.find((label) => label !== target.name);
      if (other) fail(rule, `${file}:${lineOf(text, m.index)} has a link named ${other} that goes to ${target.name}`);
    }
  }
}

function checkUpgrades(changed) {
  if (changed.includes('plugin/reference/upgrades.md')) return;
  // Template files that reach older installs on their own. The last two mirror special
  // cases in plugin/install.sh: settings.json is merged, the records index regenerated.
  const exempt = new Set([...managedFiles(), '.claude/settings.json', 'docs/records/README.md']);
  const owned = changed
    .filter((p) => p.startsWith('plugin/template/'))
    .map((p) => p.slice('plugin/template/'.length))
    .filter((p) => !exempt.has(p));
  for (const p of owned) {
    fail('upgrades', `plugin/template/${p} is project-owned; add an entry to plugin/reference/upgrades.md`);
  }
}

if (process.argv[2] === 'upgrades') {
  checkUpgrades(readFileSync(0, 'utf8').split('\n').filter(Boolean));
} else if (process.argv[2] === 'sync-graders') {
  syncGraders();
} else if (process.argv[2] === 'long-skills') {
  noteLongSkills(readFileSync(0, 'utf8').split('\n').filter(Boolean));
} else if (process.argv[2] === 'project-conf') {
  const [claude, conf] = process.argv.slice(3);
  checkConfPair(readFileSync(claude, 'utf8'), 'CLAUDE.md', readFileSync(conf, 'utf8'), 'project.conf');
} else if (process.argv[2] === 'decisions') {
  checkDecisionIndex();
  checkDecisionCitations();
} else if (process.argv[2] === 'evals-for') {
  evalsFor(readFileSync(0, 'utf8').split('\n').filter(Boolean));
} else if (process.argv[2] === 'pages-for') {
  pagesFor(readFileSync(0, 'utf8').split('\n').filter(Boolean));
} else {
  checkVersion();
  checkSections();
  checkLabels();
  checkEvals();
  checkSiteSkills();
  checkSkillLength();
  checkStepRefs();
  checkSharedGraders();
  checkPortableSed();
  checkHarnessCopies();
  checkProjectConf();
  checkDecisionIndex();
  checkDecisionCitations();
}

for (const p of problems) console.error(p);
process.exit(problems.length ? 1 : 0);
