Rotor 2.0 "World Vaults": Godot 4.7 (GDScript, Mobile renderer; Android uses Compatibility).
Branch `godot` of sohi666/Rotor. Branch `main` keeps the React Native 1.0 (and its over-the-air
updates) until 2.0 replaces it in the same store records (com.behtoyi.rotor).
Plan and phases: docs in the claude.ai project, rotor/GODOT_2.0_PROPOSAL.md.

## Commands

```bash
npx tsx tools/gen_levels.ts                          # data/levels.json from the 1.0 TS engine (tools/engine)
npx tsx tools/gen_levels.ts --from=81 --to=100      # fill part of the per-level cache (5-ring levels take minutes)
godot --headless --script tests/test_hints.gd        # hints win from every single stray turn
godot --headless --script tests/test_bonus.gd        # bonus rotation, Ring Rush scoring, Rush refills, Pick timing
godot --headless --script tests/test_migrate.gd      # 1.0 -> 2.0 progress from real SQLite files (tests/data)
godot --headless --script tests/test_sand.gd         # sand settles the same as the TS engine (npx tsx tools/sand_fixture.ts)
npx tsx tools/gen_levels.ts --wing=cairo --finale    # one wing's Grand Vault locks into the cache
git push -f origin HEAD:levels-run                   # factory on many runners (tools/levels-request.json, levels.yml)
godot --headless --script tests/test_rules.gd        # replays every stored solution through rules.gd
xvfb-run godot --path . --resolution 540x1170 -- --fresh --scene=play --level=11 --shot=out.png --shot-at=2.5
xvfb-run godot --path . --resolution 540x1170 -- --fresh --scene=finale --unlock=31 --autoplay=0.35 --shot=f.png --shot-at=19
xvfb-run godot --path . --resolution 540x1170 -- --fresh --vault-open --scene=hall --shot=h.png
xvfb-run godot --path . --resolution 1024x1024 --script tools/render_icon.gd   # assets/icon.png
git push -f origin HEAD:godot-release                # build: TestFlight + Play track from release.json
```
Hooks also: --wing=ID (play that wing), --hall-focus=N, --scene=tester.
On a device: 7 quick taps on the version line in Settings open the tester tools (open every wing
and level; +1000 coins, +10 hints, +10 undos).
Scenes: home, play, map, safe, spin, rush, pick, finale, hall, settings, intro (the Montréal entrance),
card (--card=KIND: a bonus offer). --replay plays a bonus at the replay share. Hooks: --level, --unlock, --autoplay=S,
--misses=N, --lang=fr, --fresh (ignore the save), --vault-open. Renders in a sandbox run at ~2 fps
(llvmpipe), so --shot-at is wall-clock time, not game frames.

## Layout
- Daily Lock (`src/game/daily.gd`, data/daily.json from 1.0, replayed by test_rules): one puzzle per local
  date (reused in order after 2027-12-31), streak, 30 + 10/star coins once a day, share text copied to
  the clipboard (one mark per turn). Home card button on every wing; `--scene=daily`.
- Rotor 1.0 players (`src/migrate_v1.gd`, once per install): 1.0's expo-sqlite kv database sits in the
  same app folder (user://SQLite/ExpoSQLiteStorage, table storage, key rotor.progress.v1);
  `src/sqlite_lite.gd` reads it (pages, overflow, WAL). 1.0 levels 1-100 -> Montréal, 101-200 -> Cairo,
  with stars, coins (+200 gift), boosters, settings and streak; a welcome card says what came.
  Hook: --v1-db=PATH. Nothing in 1.0 needs an update for this.
- Wings (`src/game/wings.gd`): Montréal, Cairo (opens after Montréal 50), Kyoto (after Cairo 50),
  Prague (after Kyoto 50). Each has its
  pictures, room look (Poly Haven slugs, HDRI, trim/slab metals), ring palette and hub enamel
  (Dial.palette/hub_enamel), music, treasure (Treasures.make: egg, scarab) and first-visit intro
  (SaveData "intros"). main.gd's WING is the current wing (SaveData "wing"); the home card's arrows
  switch wings (set_wing). Progress, stars and bonus keys are all prefixed by wing id.
- Prague's clock marbles (cells CLOCK_BASE 15+, digits '1'-'6' in level strings): after every turn,
  and after its clears, each steps one slot clockwise if that slot was empty before the step (no
  chaining); a line it completes clears. tools/engine clockStep = Rules.clock_step (test_sand covers
  both). Play runs follow-up steps after every turn. Hints on clock levels search or rewind (a stray
  turn can't be undone by turning rings back), so test_hints skips them.
- Kyoto's paired rings are 1.0's links (driver -> follower, +1 same way, -1 geared): glowing chevrons
  on both rings (jade same / gold geared, Dial._add_link). Hint repair plans undo strayed rings inner
  first carrying each turn to linked partners (Play._restore). A wing that opens gets a card once
  (SaveData "announced"); the first wing never does.
- Runway pictures can carry made-up lettering (Kyoto's plaque was painted out): check before use.
- Cairo's sand (`sand: true` levels): after a clear, every marble rolls along its ring toward the
  bottom spoke (S/2) until blocked; the top spoke is the crest; new lines cascade. Ring pin counts
  never change (marbles falling *between* rings would make boards unwinnable: every ring must empty
  together). Same code in tools/engine/board.ts settleSand and Rules.settle_sand; the solver keys
  sand boards without rotation symmetry. Dial.roll animates it; Play plays cascades wave by wave.
- `src/engine/rules.gd` mirrors tools/engine/board.ts exactly (1.0's rules). `levels.gd` loads the JSON.
- `src/game/vault.gd` the Montréal room (CC0 Poly Haven textures in assets/textures, HDRIs in
  assets/hdri; fetched on GitHub by .github/workflows/assets.yml from tools/assets/request.json).
  Door on a hinge, a wall with a real round opening, the interior and treasure plinth behind it.
- `dial.gd` the 3D lock (lathe rings, polished metal marbles with 1.0's inlaid symbols via
  `Mats.marble`, bolts, keyed marbles in gold crowns, padlocks). The hub stays below the ring tops
  so inner marbles are never hidden; one marble size for every ring.
- `play.gd` input, turns, budget, undo, hint (rewinds to the stored solution's path).
- Bonus rounds (`bonus.gd`): after the first clear of every 5th level, rotating safe (5, 25, ...),
  spin (10, 30, ...), rush (15, ...), pick (20, ...); none can be lost, the prize is on the offer card.
  Played rounds replay from a badge on their level in the map for 30% of the coins (no hints/undos).
  `spin.gd` Ring Rush (Sohrab's idea: spin and stop the rings), Golden Rush is `Play.start_rush`
  (1.0's refilling board), `pick.gd` Tumbler Pick.
- `safe.gd` Safecracker (1.0 rules). The HUD shows a big TURN RIGHT / TURN LEFT plate (as 1.0's
  heading); arrows around the dial were tried and dropped as distracting (Nov 29). `treasures.gd` the Mount Royal Egg. `hall.gd` Treasure Hall.
- `fx.gd` particles (Cargo Swing's Burst). Effects in the vault use real meshes (gem shards, gold
  coins): textured billboards drew plain squares there on the Compatibility renderer.
  2.1.2 (Dec 24): Burst is a MeshInstance3D whose ArrayMesh the CPU rebuilds every frame (camera-facing
  quads, or copies of the coin/shard mesh via `Transform3D * PackedVector3Array`), with plain vertex
  colours. No MultiMesh: its per-instance data drew solid green and black blobs on a Pixel 11 (Cargo
  Swing, same code; the Compatibility renderer packs instance colours into half floats). It also fixes
  a doubled offset: the old instances were placed at node position + world position, so every burst
  spawned at `pos` drew at about 2 x pos (coins now burst from the lock, not in front of it).
- Music: `assets/music/montreal.ogg` is an ElevenLabs jazz loop (Cargo Swing's audio.yml on the
  dodo-planet repo, ids rotor_mtl_* in its tools/audio/plan.json; candidates on its audio-candidates
  branch). tools/music/montreal.py (FluidR3) is the retired first track.
- The story (2.1, `src/story.gd`, project doc rotor/STORY.md): Lucie Lacroix and Tic, Émile's notebook.
  Chapter cards (`Ui.show_chapter`: painted scene in assets/story/<wing>_open|vault.jpg, lossy WebP
  import) replace the wing intro and follow the Grand Vault reveal (then the treasure card). Lucie and
  Tic sit in the level screen's bottom bar (`medal()` takes a res:// portrait); `Ui.say` = Lucie's
  bubble, `Ui.tic_react` = Tic (listen on Hint, happy on 3 stars or a tap; taps cost nothing). Win/out
  cards carry Lucie's line every few levels (`Main._reaction`). Notebook: a page per 10 levels
  (`Story.page_earned` = level 10·k solved), home medal with a new-page badge (SaveData pages_seen),
  `Ui.NoteDial` sketches the level's dial. Players from before 2.1 get "Previously…" once
  (SaveData story_seen). Hooks: --scene=notebook|chapter (--part=open|vault)|previously|win|say.
  tests/test_story.gd plays all of it with injected touches, a monkey, and layouts on six phones.
- `src/ui/ui.gd` every 2D screen. `deco.gd` the Art Deco kit drawn as SVG (DPITexture, sharp at any
  density): brass medallions, ivory cards in brass frames, green enamel buttons, switches, chips.
  `icons.gd` Lucide icons (ISC) embedded as SVG strings. FontVariation axes need the int tag
  (`name_to_tag("wght")`); a string key is silently ignored.
- `assets/art/` wing pictures made with Runway (Cargo Swing's video.yml on the dodo-planet repo,
  plan tools/art/rotor_wings.json there): the Montréal entrance (home card, first-visit intro) and
  banking hall (level map, Grand Vault card). `strings.gd` English then French. `save_data.gd` user://rotor2.json.

## Rules that must not regress
- Every stored level wins in exactly par turns under rules.gd (CI).
- Marbles are colours only by default (Sohrab's call, Nov 29). Settings > Colour symbols inlays 1.0's
  symbols (circle, triangle, square, diamond, plus, star) for colour-blind players; keep it working.
- Every hint leads to a win within the turns left from any single stray turn (tests/test_hints.gd).
- No lives, no timers, no shop, no ads in 2.0. Rewards are shown before they're given.
- iPad stays supported (1.0 supported it; App Store updates can't drop a device family).
- Signing: EAS credentials from 1.0 (scripts/ci/eas_credentials.mjs), never new keys.
