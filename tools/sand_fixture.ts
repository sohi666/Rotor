/**
 * Writes tests/data/sand_cases.json: random boards (with or without sand, with clock marbles) and turn sequences with the cells after
 * every turn according to the TS engine. tests/test_sand.gd replays them through rules.gd, so the
 * game and the level factory can never disagree about how sand settles.
 *   npx tsx tools/sand_fixture.ts
 */
import { writeFileSync } from 'node:fs';
import { applyTurn, fromDef, ringsToStrings } from './engine/board';
import { mulberry32 } from './engine/rng';

const rng = mulberry32(20261129);
const pick = <T,>(a: T[]) => a[Math.floor(rng() * a.length)];
const cases = [];
for (let k = 0; k < 400; k++) {
  const R = pick([2, 3, 4, 5]);
  const S = pick([6, 8]);
  const rings: string[] = [];
  for (let r = 0; r < R; r++) {
    let s = '';
    for (let p = 0; p < S; p++) s += pick(['.', '.', 'a', 'b', 'c', 'a', 'b', '#', 'A', '*', '1', '2', '@', 'u', 'v']);
    rings.push(s);
  }
  const sand = rng() < 0.5;
  let state = fromDef({ spokes: S, rings, sand });
  const moves: [number, number][] = [];
  const after: string[][] = [];
  for (let t = 0; t < 8; t++) {
    const mv: [number, number] = [Math.floor(rng() * R), 1 + Math.floor(rng() * (S - 1))];
    const res = applyTurn(state, mv[0], mv[1]);
    if (!res) continue;
    state = res.state;
    moves.push(mv);
    after.push(ringsToStrings(state));
  }
  cases.push({ spokes: S, rings, sand, moves, after });
}
writeFileSync('tests/data/sand_cases.json', JSON.stringify(cases) + '\n');
console.error(`wrote ${cases.length} sand cases`);
