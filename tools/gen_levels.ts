/**
 * Rotor 2.0 level factory. Uses the 1.0 engine (tools/engine, solver-verified) to write
 * data/levels.json: one entry per wing, each with its levels (stored optimal solution + par),
 * the Vault Finale's three locks, and Safecracker combinations.
 *   npx tsx tools/gen_levels.ts           (all wings)
 * 1.0 players cleared 200 levels in a day, so 2.0 climbs faster: planning gaps from level 6,
 * turn budgets from level 11, a "lock master" every 10th level.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { generate, twistsOf, type GenSpec } from './engine/generator';
import { hashString } from './engine/rng';

type Spec = GenSpec & { budgetSlack?: number; master?: boolean };

/** Wing 1, Montréal: core rules, bolts (blocked slots) from 11, keys and padlocks from 41,
 * the wild pearl from 61, five rings from 81. */
function montreal(n: number): Spec {
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 2, par: [1, 1] };
  if (n === 2) return { rings: 2, spokes: 6, colors: 2, pins: 3, par: [2, 2] };
  if (n === 3) return { rings: 3, spokes: 6, colors: 2, pins: 2, par: [2, 3] };
  const master = n % 10 === 0;
  if (n <= 10) return { rings: 3, spokes: 6, colors: 3, pins: 3, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master };
  if (n <= 20)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: n < 15 ? 3 : 4,
      bolts: 1 + (n >= 16 ? 1 : 0),
      par: master ? [6, 7] : n < 15 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
    };
  if (n <= 30)
    return {
      rings: 4,
      spokes: 8,
      colors: 3,
      pins: n < 25 ? 3 : 4,
      bolts: 2,
      par: master ? [7, 8] : n < 25 ? [5, 6] : [6, 7],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 600_000,
    };
  // 31-100: four colours, then keys and padlocks (from 41), the pearl that matches any colour
  // (from 61) and a fifth ring (from 81). Every level stays solver-proven with a stored path.
  const lock = n > 40 && n % 3 === 1;
  const wilds = n > 60 && n % 4 === 2 ? 1 : 0;
  const rings = n > 80 ? 5 : 4;
  const hard = n > 60;
  return {
    rings,
    spokes: 8,
    colors: n <= 35 ? 3 : 4,
    pins: 4,
    bolts: 2,
    lock,
    wilds,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: rings === 5 ? 1_500_000 : 900_000,
  };
}

/**
 * Wing 2, Cairo: sand on every level (after a clear, marbles roll down their ring toward the
 * bottom; new lines cascade). Bolts from 11, four rings from 31, four colours from 41, keys and
 * padlocks from 61, the pearl from 81.
 */
function cairo(n: number): Spec {
  const master = n % 10 === 0;
  const sand = true;
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 2, par: [2, 2], sand };
  if (n === 2) return { rings: 2, spokes: 6, colors: 2, pins: 3, par: [2, 3], sand };
  if (n <= 10) return { rings: 3, spokes: 6, colors: 3, pins: 3, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master, sand };
  if (n <= 30)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: n <= 20 ? 3 : 4,
      bolts: 1,
      par: master ? [6, 7] : n <= 20 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
      sand,
    };
  const lock = n > 60 && n % 3 === 1;
  const wilds = n > 80 && n % 4 === 2 ? 1 : 0;
  const hard = n > 60;
  return {
    rings: 4,
    spokes: 8,
    colors: n <= 40 ? 3 : 4,
    pins: 4,
    bolts: n <= 45 ? 1 : 2,
    lock,
    wilds,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: 900_000,
    sand,
  };
}

const CAIRO_FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000, sand: true },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000, sand: true },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, wilds: 1, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 900_000, sand: true },
];

/**
 * Wing 3, Kyoto: paired rings on every level (1.0's links): a jade pair turns the same way, a
 * geared pair the opposite way (from 21). Bolts from 11, four rings from 31, four colours from
 * 41, keys and padlocks from 61, the pearl from 81.
 */
function kyoto(n: number): Spec {
  const master = n % 10 === 0;
  const link: 'same' | 'counter' = n > 20 && (n > 40 ? n % 2 === 0 : n % 3 === 0) ? 'counter' : 'same';
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 2, par: [2, 2], link: 'same' };
  if (n === 2) return { rings: 3, spokes: 6, colors: 2, pins: 2, par: [2, 3], link: 'same' };
  if (n <= 10) return { rings: 3, spokes: 6, colors: 3, pins: 3, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master, link };
  if (n <= 30)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: n <= 20 ? 3 : 4,
      bolts: 1,
      par: master ? [6, 7] : n <= 20 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
      link,
    };
  const lock = n > 60 && n % 3 === 1;
  const wilds = n > 80 && n % 4 === 2 ? 1 : 0;
  const hard = n > 60;
  return {
    rings: 4,
    spokes: 8,
    colors: n <= 40 ? 3 : 4,
    pins: 4,
    bolts: n <= 45 ? 1 : 2,
    lock,
    wilds,
    link,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: 900_000,
  };
}

const KYOTO_FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, link: 'same', par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, link: 'counter', lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, link: 'counter', wilds: 1, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 900_000 },
];

/**
 * Wing 4, Prague: clock marbles on every level (after every turn they step one slot clockwise).
 * One clock marble, two from 21, bolts from 11, four rings from 31, four colours from 41, keys and
 * padlocks from 61, the pearl from 81, three clock marbles from 71.
 */
function prague(n: number): Spec {
  const master = n % 10 === 0;
  const clock = n > 70 ? 3 : n > 20 ? 2 : 1;
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 2, par: [2, 2], clock: 1 };
  if (n === 2) return { rings: 3, spokes: 6, colors: 2, pins: 2, par: [2, 3], clock: 1 };
  if (n <= 10) return { rings: 3, spokes: 6, colors: 3, pins: 3, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master, clock };
  if (n <= 30)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: n <= 20 ? 3 : 4,
      bolts: 1,
      par: master ? [6, 7] : n <= 20 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
      clock,
    };
  const lock = n > 60 && n % 3 === 1;
  const wilds = n > 80 && n % 4 === 2 ? 1 : 0;
  const hard = n > 60;
  return {
    rings: 4,
    spokes: 8,
    colors: n <= 40 ? 3 : 4,
    pins: 4,
    bolts: n <= 45 ? 1 : 2,
    lock,
    wilds,
    clock,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: 900_000,
  };
}

const PRAGUE_FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, clock: 2, par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, clock: 3, lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, clock: 3, wilds: 1, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 900_000 },
];

/**
 * Wing 5, Venice: mirror marbles on every level. A mirror shows the colour of the marble across its
 * ring (any colour if that is the pearl) and matches as that colour; once that marble is gone the
 * mirror is dead glass, so it has to be cleared first. Each mirror starts across from a twin of
 * the same colour (generator), so a ring needs more marbles than colours.
 * One mirror, bolts from 11, two mirrors from 21, four rings from 31, four colours from 41, keys and
 * padlocks from 61, three mirrors from 71, the pearl from 81.
 */
function venice(n: number): Spec {
  const master = n % 10 === 0;
  const mirrors = n > 70 ? 3 : n > 20 ? 2 : 1;
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 3, par: [2, 3], mirrors: 1 };
  if (n === 2) return { rings: 3, spokes: 6, colors: 2, pins: 3, par: [2, 3], mirrors: 1 };
  if (n <= 10)
    return { rings: 3, spokes: 6, colors: n <= 5 ? 2 : 3, pins: n <= 5 ? 3 : 4, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master, mirrors };
  if (n <= 30)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: 4,
      bolts: 1,
      par: master ? [6, 7] : n <= 20 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
      mirrors,
    };
  const lock = n > 60 && n % 3 === 1;
  const wilds = n > 80 && n % 4 === 2 ? 1 : 0;
  const hard = n > 60;
  const colors = n <= 40 ? 3 : 4;
  return {
    rings: 4,
    spokes: 8,
    colors,
    pins: colors + 1,
    bolts: 1,
    lock,
    wilds,
    mirrors,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: 900_000,
  };
}

const VENICE_FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 5, bolts: 1, mirrors: 2, par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 5, bolts: 1, mirrors: 3, lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 5, bolts: 1, mirrors: 3, wilds: 1, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 900_000 },
];

/**
 * Wing 6, Cusco: sun stones on every level. A sun stone matches only at the top spoke, facing the
 * sun; anywhere else it blocks its line, so every line with a sun stone has to be built at the top.
 * One sun stone, bolts from 11, two from 21, four rings from 31, four colours from 41, keys and
 * padlocks from 61, three sun stones from 71, the pearl from 81.
 */
function cusco(n: number): Spec {
  const master = n % 10 === 0;
  const sun = n > 70 ? 3 : n > 20 ? 2 : 1;
  if (n === 1) return { rings: 2, spokes: 6, colors: 2, pins: 2, par: [2, 3], sun: 1 };
  if (n === 2) return { rings: 3, spokes: 6, colors: 2, pins: 2, par: [2, 3], sun: 1 };
  if (n <= 10) return { rings: 3, spokes: 6, colors: 3, pins: 3, par: master ? [5, 6] : [3, 4], minGap: n >= 6 ? 1 : undefined, master, sun };
  if (n <= 30)
    return {
      rings: 3,
      spokes: 8,
      colors: 3,
      pins: n <= 20 ? 3 : 4,
      bolts: 1,
      par: master ? [6, 7] : n <= 20 ? [4, 5] : [5, 6],
      minGap: 2,
      budgetSlack: master ? 2 : 3,
      master,
      maxStates: 400_000,
      sun,
    };
  const lock = n > 60 && n % 3 === 1;
  const wilds = n > 80 && n % 4 === 2 ? 1 : 0;
  const hard = n > 60;
  return {
    rings: 4,
    spokes: 8,
    colors: n <= 40 ? 3 : 4,
    pins: 4,
    bolts: n <= 45 ? 1 : 2,
    lock,
    wilds,
    sun,
    par: master ? (hard ? [8, 9] : [7, 8]) : hard ? [7, 8] : [6, 7],
    minGap: 2,
    budgetSlack: master ? 2 : 3,
    master,
    maxStates: 900_000,
  };
}

const CUSCO_FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, sun: 2, par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, sun: 3, lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, sun: 4, wilds: 1, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 900_000 },
];

/** The finale door: three nested locks, each harder than the wing's last level. */
const FINALE: Spec[] = [
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, par: [7, 8], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, lock: true, par: [8, 9], minGap: 2, budgetSlack: 3, maxStates: 900_000 },
  { rings: 5, spokes: 8, colors: 4, pins: 4, bolts: 2, par: [8, 9], minGap: 2, budgetSlack: 2, maxStates: 1_500_000 },
];

// Each level is cached by id + spec (tools/.levels-cache, not committed) so a long run can be
// resumed or split: `npx tsx tools/gen_levels.ts --from=51 --to=100` fills part of the cache,
// a plain run then assembles data/levels.json from it. --wing=cairo limits a part run to one wing
// (.github/workflows/levels.yml splits a wing across runners this way).
const CACHE = 'tools/.levels-cache';
const arg = (k: string) => process.argv.find((a) => a.startsWith(`--${k}=`))?.split('=')[1];
const FROM = Number(arg('from') ?? 1);
const TO = Number(arg('to') ?? 1e9);
const PART = arg('from') !== undefined || arg('to') !== undefined || process.argv.includes('--finale');
const ONLY_WING = arg('wing');
const FINALE_ONLY = process.argv.includes('--finale');

function build(spec: Spec, seedKey: string, id: string, n: number) {
  mkdirSync(CACHE, { recursive: true });
  const file = `${CACHE}/${id}.json`;
  const sig = JSON.stringify(spec) + seedKey;
  if (existsSync(file)) {
    const c = JSON.parse(readFileSync(file, 'utf8'));
    if (c.sig === sig) return c.level;
  }
  const wrongWing = ONLY_WING !== undefined && !id.startsWith(ONLY_WING + '-');
  if (FINALE_ONLY && (wrongWing || !id.includes('finale'))) return null;
  if (PART && !FINALE_ONLY && (n < FROM || n > TO || id.includes('finale') || wrongWing)) return null;
  const level = make(spec, seedKey, id, n);
  writeFileSync(file, JSON.stringify({ sig, level }));
  return level;
}

function make(spec: Spec, seedKey: string, id: string, n: number) {
  const t0 = Date.now();
  const c = generate(spec, hashString(seedKey));
  const budget = spec.budgetSlack ? c.def.par + spec.budgetSlack : 0;
  const tw = twistsOf(spec);
  process.stderr.write(`${id}: par ${c.def.par} greedy ${c.greedy} diff ${c.def.difficulty} budget ${budget} (${Date.now() - t0} ms)\n`);
  return { id, n, ...c.def, budget, ...(spec.master ? { master: true } : {}), ...(tw.length ? { twists: tw } : {}) };
}

const WINGS = [
  { id: 'montreal', levels: 100, spec: montreal, finale: FINALE },
  { id: 'cairo', levels: 100, spec: cairo, finale: CAIRO_FINALE },
  { id: 'kyoto', levels: 100, spec: kyoto, finale: KYOTO_FINALE },
  { id: 'prague', levels: 100, spec: prague, finale: PRAGUE_FINALE },
  { id: 'venice', levels: 100, spec: venice, finale: VENICE_FINALE },
  { id: 'cusco', levels: 100, spec: cusco, finale: CUSCO_FINALE },
];

const out = {
  version: 1,
  generated: 'tools/gen_levels.ts',
  wings: WINGS.map((w) => ({
    id: w.id,
    levels: Array.from({ length: w.levels }, (_, i) => build(w.spec(i + 1), `${w.id}-${i + 1}`, `${w.id}-${String(i + 1).padStart(3, '0')}`, i + 1)),
    finale: w.finale.map((s, i) => build(s, `${w.id}-finale-${i + 1}`, `${w.id}-finale-${i + 1}`, i + 1)),
  })),
};
if (PART) {
  process.stderr.write(`cached levels ${FROM}-${TO}\n`);
} else {
  writeFileSync('data/levels.json', JSON.stringify(out, null, 1) + '\n');
  process.stderr.write('wrote data/levels.json\n');
}
