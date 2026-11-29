/**
 * Rotor 2.0 level factory. Uses the 1.0 engine (tools/engine, solver-verified) to write
 * data/levels.json: one entry per wing, each with its levels (stored optimal solution + par),
 * the Vault Finale's three locks, and Safecracker combinations.
 *   npx tsx tools/gen_levels.ts           (all wings)
 * 1.0 players cleared 200 levels in a day, so 2.0 climbs faster: planning gaps from level 6,
 * turn budgets from level 11, a "lock master" every 10th level.
 */
import { writeFileSync } from 'node:fs';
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

/** The finale door: three nested locks, each harder than the wing's last level. */
const FINALE: Spec[] = [
  { rings: 3, spokes: 8, colors: 3, pins: 4, bolts: 1, par: [5, 6], minGap: 2, budgetSlack: 3 },
  { rings: 4, spokes: 8, colors: 3, pins: 3, bolts: 2, par: [6, 7], minGap: 2, budgetSlack: 3, maxStates: 600_000 },
  { rings: 4, spokes: 8, colors: 4, pins: 4, bolts: 2, par: [7, 8], minGap: 2, budgetSlack: 2, maxStates: 800_000 },
];

function build(spec: Spec, seedKey: string, id: string, n: number) {
  const t0 = Date.now();
  const c = generate(spec, hashString(seedKey));
  const budget = spec.budgetSlack ? c.def.par + spec.budgetSlack : 0;
  const tw = twistsOf(spec);
  process.stderr.write(`${id}: par ${c.def.par} greedy ${c.greedy} diff ${c.def.difficulty} budget ${budget} (${Date.now() - t0} ms)\n`);
  return { id, n, ...c.def, budget, ...(spec.master ? { master: true } : {}), ...(tw.length ? { twists: tw } : {}) };
}

const WINGS = [{ id: 'montreal', levels: 100, spec: montreal }];

const out = {
  version: 1,
  generated: 'tools/gen_levels.ts',
  wings: WINGS.map((w) => ({
    id: w.id,
    levels: Array.from({ length: w.levels }, (_, i) => build(w.spec(i + 1), `${w.id}-${i + 1}`, `${w.id}-${String(i + 1).padStart(3, '0')}`, i + 1)),
    finale: FINALE.map((s, i) => build(s, `${w.id}-finale-${i + 1}`, `${w.id}-finale-${i + 1}`, i + 1)),
  })),
};
writeFileSync('data/levels.json', JSON.stringify(out, null, 1) + '\n');
process.stderr.write('wrote data/levels.json\n');
