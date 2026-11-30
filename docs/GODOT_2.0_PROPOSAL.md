# Rotor 2.0 in Godot: proposal and status

## Status (Nov 28, 2026)
- **Approved:** World Vaults direction, Phase A slice first, cutscene clips later.
- **Phase A built**, on branch `godot` of `sohi666/Rotor`. Rotor 1.0 stays on `main`.
  - **Montréal wing:** 30 levels plus the 3-lock Grand Vault. Every level is solver-proven, and CI replays every solution through the GDScript rules.
  - **The vault:** Art Deco room with CC0 Poly Haven textures and a ballroom HDRI.
  - **The dial:** lathe-turned brass and bronze rings, with polished metal marbles (each colour has its own inlaid symbol), steel bolts, gold-crowned key marbles and padlocks.
  - **Feel:** notch haptics, gem-shard bursts and tumbling gold coins.
  - **Hints:** a hint rewinds to the best path and lights up the next turn.
  - **Bonus and finale:** Safecracker 3D after levels 5, 15 and 25. After level 30, the Grand Vault opens on its hinge and reveals the Mount Royal Egg.
  - **Treasure Hall:** a gallery with the egg on display and the five future wings under velvet.
  - **Also:** level map, settings, English and French, and a Montréal swing loop (FluidR3).
- **Builds:** iOS 2.0.0 (2001) on TestFlight; Android 2.0.0 (2002) on Play internal testing.
  - Both are signed with 1.0's credentials, fetched from EAS by `scripts/ci/eas_credentials.mjs`.
  - Building costs nothing: the repo is public, so GitHub's macOS runners are free.
  - To release: `git push -f origin HEAD:godot-release`, with settings in `release.json`.
- **Known gaps for Phase B:**
  - Progress migration from 1.0 is not built yet, so the 2.0 test builds start fresh.
  - Daily Lock, star chests, Lockbox and the other wings are not built yet.
  - The store icon is still a test render.
- **First test (builds 2001/2002):** "a step above 1.0", with five problems, all fixed in the next build:
  - Safecracker didn't show which way to turn. Now green arrows circle the dial in that direction, and a large TURN RIGHT / TURN LEFT plate sits above it.
  - The cut gems looked cartoony. Pins are now polished metal marbles that keep 1.0's inlaid symbols (circle, triangle, square, diamond, plus, star) and are the same size on every ring.
  - Inner-ring pins slid under the hub. The hub is now a low knurled collar with a green enamel face showing the turns left, and it never rises above the rings.
  - Buttons and Settings were dark and unclear. There is a new Art Deco kit: brass medallions with icons and captions (Home, Undo, Restart, Hint) and count badges, ivory cards in brass frames, green enamel buttons, real switches and a language selector. All text had been rendering at the thinnest font weight because of a bug, which is now fixed.
  - Montréal had no entrance picture. Two Runway pictures were added: the bank's bronze doors in the snow (on the home card, and as a first-visit intro with "Enter the vault") and the banking hall with the vault door (behind the level map and on the Grand Vault card).
- **Phase A approved (Nov 29):** "good so far, go with next phase". Since then:
  - **Builds 2003–2008:** colour-only metal marbles (Settings > Colour symbols for colour-blind players), hints that work from any position, Montréal grown to 100 levels, ElevenLabs jazz, level-map scrolling, the Safecracker dial no longer left behind, and the padlock moved off the marble slots.
  - **Bonus rounds:** offered every 5 levels in rotation:
    - Safecracker
    - Ring Rush (Sohrab's idea: spin and stop the rings)
    - Golden Rush
    - Tumbler Pick

    Each can be replayed from the map for 30% of the coins.
- **Phase B, wing 2, Cairo (build 2009):**
  - **Opens:** after Montréal level 50.
  - **Levels:** 100, plus a three-lock Grand Vault.
  - **Room and look:** a sandstone tomb room with cave lighting, gold rings and a lapis hub.
  - **Art and music:** Runway entrance and chamber pictures, and an ElevenLabs desert track.
  - **Treasure:** the Scarab of Thebes.
  - **Mechanic, "sand":** after a clear, marbles roll down their own ring toward the bottom, and new lines cascade.
    - This replaces the proposal's "pins fall one ring inward". That version would make boards unwinnable, because every ring must empty together.
- **Build 2010:** coins burst from the vault after every bonus round, and a "new wing is open" card replaces a message that was easy to miss.
- **Phase B, wing 3, Kyoto (build 2011):**
  - **Opens:** after Cairo level 50.
  - **Levels:** 100, plus a three-lock Grand Vault, all with paired rings. 1.0's links are shown as glowing chevrons: jade for the same direction, gold for gears.
  - **Look:** cedar and tatami room, a black-lacquer door, gold and lacquer rings, and a jade hub.
  - **Art and music:** Runway pictures (a storehouse door and a lacquered puzzle-box gate), with the made-up plaque lettering painted out, and a 60 s koto loop.
  - **Treasure:** the Crane Fan of Kyoto.
- **ElevenLabs credits:** nearly used up (Nov 29). Only one Kyoto take fitted, so later wings need a top-up or another music source.
- **Build 2012:** hidden tester tools (7 taps on the Settings version line).
- **Build 2013: 1.0 players keep their progress, and the Daily Lock is back.**
  - **Carry-over:** on first launch, 2.0 reads 1.0's own save (an expo-sqlite file in the same app folder), so 1.0 doesn't need an update. 1.0 levels 1–100 become Montréal and 101–200 become Cairo, with their stars. Coins (plus a 200-coin thank-you), hints, undos, settings, the streak and Daily Lock days already won also carry over. A welcome card says what came along.
  - **Daily Lock:** 1.0's daily puzzles and rules, with a streak, coins once a day and a spoiler-free share text.
- **ElevenLabs:** the account has credits (Creator plan, about 71k left). The API key's own cap of 60,000 blocked the Kyoto takes. Sohrab can raise that cap for the remaining wings' music.
- **Build 2015: Prague, wing 4.**
  - **Opens:** after Kyoto level 50.
  - **Levels:** 100, plus a three-lock Grand Vault, all with clock marbles. After every turn, each clock marble steps one slot clockwise if that slot is free, and a line it completes clears.
  - **Look:** a gothic stone room with bronze and blue-enamel rings.
  - **Art:** Runway pictures of a snowy lane under the clock tower and the astronomical-dial gate.
  - **Treasure:** the Astrolabe of Prague.
  - **Also in this build:** Android backups of saved progress are on.
  - **Hints:** on clock levels, Hint searches after a wrong turn and finds a move about 60% of the time within its time limit. Otherwise it rewinds to where the best path was left, and says so.
- **Build 2017: Venice, wing 5.**
  - **Opens:** after Prague level 50.
  - **Levels:** 100, plus a three-lock Grand Vault, all with mirror marbles. A mirror takes the colour of the marble across its ring (any colour if that is the pearl). Once that marble is gone it is plain glass and matches nothing, so a mirror has to be cleared before its twin, and greedy play gets stuck.
  - **Look:** rose Venetian plaster, a marble mosaic floor and a hall-of-mirrors light. Mirror marbles are silver-rimmed glass with a sparkle, tinted with the colour they copy.
  - **Art:** Runway pictures of a canal water gate and the hall of mirrors.
  - **Treasure:** the Murano Chandelier.
- **Crash fixed (found in build 2017):** on iPhone, the second Safecracker in one session crashed (Sohrab hit it after Prague 25). The Safecracker updated its progress lamps before its new HUD existed, so it touched the previous Safecracker's deleted lamps. The HUD now opens first, every screen change forgets the old screen's UI, and `tests/test_ui_flow.gd` (in CI) replays repeated screen flows and fails on any freed-node error. Crash reports shared from TestFlight can be read by pushing to the `crash-run` branch (crash type and stack only).
- **Build 2018: Cusco, wing 6.**
  - **Opens:** after Venice level 50.
  - **Levels:** 100, plus a three-lock Grand Vault, all with sun stones. A sun stone counts as its colour only at the top spoke, under the sun mark; anywhere else it blocks its line, so every line with a sun stone has to be built at the top.
  - **Look:** fitted-stone walls, stone pavers, gold and obsidian rings, a turquoise hub. Sun stones have a gold ray crown and light up at the top.
  - **Art:** Runway pictures of an Inca doorway in a Cusco lane and the sun-disc gate.
  - **Treasure:** the Sun Disc of Cusco.
  - **All six wings are now built:** 600 levels plus six Grand Vaults.
- **Build 2019: the rest of Phase B.**
  - **Two new bonus rounds**, so six rotate every 5 levels (Safecracker, Ring Rush, Golden Rush, Tumbler Pick, Puzzle Box, Orrery):
    - **Puzzle Box** (Kyoto's himitsu-bako): the box lights its panels in a secret order and the player slides them in that order, over three layers of 4, 5 and 6 moves. A wrong panel rattles the box and the order is shown again.
    - **Orrery** (Prague): one crank, dragged left or right, turns four planet rings through gears at different speeds. Line every planet up with the constellation; fewer crank turns earn a better tier.
  - **1.0's rewards are back:** star chests (every 15 stars, a fixed cycle shown before opening, a golden key every fifth), the 7-day key (day 7 is a golden key, a missed day never resets it), and the Lockbox, now real 3D styles for the rings, marbles and hub (1.0's ids and prices). All of it carries over from 1.0. Older 2.0 saves start with exactly one chest ready, as 1.0 did.
  - **Opt-in statistics** (GameAnalytics, Cargo Swing's module): a Law 25 consent card and a Settings switch. They stay hidden and off until GameAnalytics keys are added. Before that: publish the privacy-page update (drafted on the `privacy-2.0` branch of rotor-info) and update the App Store and Play privacy forms in Phase C.
- **Music:** the API key's credit cap was raised to 120,000 (Nov 30). New takes for every wing: Montréal in the style of Cargo Swing's Montréal port track (piano, Rhodes, acoustic guitar, brushed beat), and Prague, Venice and Cusco in the style of the Cairo and Kyoto tracks Sohrab liked (a regional lead instrument over a soft groove). Sohrab picks one take per wing.
- **Music:** Sohrab didn't like any of the Montréal jazz takes. A calm cinematic piano is queued for Montréal, and an astronomical-clock track for Prague. Both are waiting for the ElevenLabs key cap (60,000) to be raised; Prague uses Montréal's track until then.
- **Next:** music for all wings once the ElevenLabs key cap is raised, then Phase C (store listing and release).

---

Sohrab finished all 200 levels of Rotor 1.0 in one day and wants the game taken to the next level. He wants it moved from React Native to Godot, with Cargo Swing–grade graphics and real 3D. He also wants more levels, more bonus puzzles and attractions, and a plan for monetizing later. 2.0 ships with **no shop and no ads**, as 1.0 does, until advertising brings players.

## What stays from 1.0
- **The rule people liked:** turn concentric rings so a spoke lines up in one colour, and that spoke bursts.
- **The other rules:** no lives, no timers, rewards shown before they are given, and bonus rounds you can't lose.
- **Puzzle quality:** every level is proven solvable and has a par.
- **What is reused:** the bell and ta-da sounds, the Daily Lock, star chests, the 7-day key, and the Lockbox.
- **Store identity:** same app (`com.behtoyi.rotor`) and same store records. 2.0 is an update, not a new app.

## The big idea: Rotor, World Vaults
The player is a travelling locksmith who opens the world's legendary vaults. Each region (a "wing") has its own vault, materials, music and one new mechanic, and ends in a 3D finale where the vault door opens. This matches the world-regions approach that worked in Cargo Swing.

| Wing | Vault | Materials | New mechanic (all solver-checked) |
|---|---|---|---|
| 1. Montréal | Art Deco bank vault | brushed brass, steel, walnut | core rules and bolts (from 1.0) |
| 2. Cairo | Tomb gate | sandstone, gold leaf, lapis | **Sand**: after a clear, marbles roll down their ring toward the bottom; new lines cascade (built Nov 29) |
| 3. Kyoto | Puzzle-box cabinet | black lacquer, jade, cedar | **Paired rings**: turning one ring turns its partner, the same way or geared the other way (built Nov 29) |
| 4. Prague | Astronomical clock | bronze, blue enamel, star map | **Clock marbles**: step one slot clockwise after every turn, if free (built Nov 29) |
| 5. Venice | Hall of mirrors | rose plaster, marble mosaic, Murano glass | **Mirror marbles**: copy the colour of the marble across their ring; dead once it is gone (built Nov 29) |
| 6. Cusco | Inca sun gate | gold, obsidian, fitted stone | **Sun stones**: count only at the top spoke, facing the sun; block their line elsewhere (built Nov 30) |

The star-chart dial idea from 1.0 fits wing 4.

## Content: from 200 levels to more than 600 (beatable in a day → weeks)
- **Levels:** 6 wings × 100 levels. The first 10 of each wing are gentle, and every 10th is a hard "lock master" level.
- **Generation:** the 1.0 generator and solver are ported to Python, like Cargo Swing's `tools/levels.py`. Every level keeps a stored winning solution and par, and CI replays them all.
- **Depth beyond completion:**
  - 3-star par goals per level.
  - A **Master's Ring** endless mode (seeded, so it is always solvable).
  - The **Daily Lock**, plus a weekly **Grand Vault**: a 3-stage nested lock with its own leaderboard-free score, so no account is needed.

## Bonus puzzles and attractions (one after every 5 levels, rotating, as in Cargo Swing)
1. **Safecracker 3D** (from 1.0, rebuilt): a heavy steel dial in a lit vault. The player feels each notch through haptics, and the door swings open on real hinges with the bolts retracting.
2. **Golden Rush** (from 1.0): spinning a ring cascades coins. It is the jackpot round.
3. **Tumbler Pick** (new): lift spring pins to the shear line in the right order. It is tactile and haptic, and plays like a mini lock-picking game.
4. **Puzzle Box** (new, Kyoto): slide the lacquered panels in the right sequence to open a Japanese himitsu-bako.
5. **Orrery** (new, Prague): turn the planet rings so the planets line up with a constellation.
6. **Vault Finale** (each wing's boss): three nested locks on the wing's great door. It ends in a short cinematic of the door opening and the treasure revealed.

**Meta progression, the Treasure Hall:** a 3D museum room where every opened vault's treasure goes on display (a Fabergé-style egg, a pharaoh's mask, a katana, an astrolabe, a Murano chandelier, the Inca sun disc). Players walk the camera through it with a swipe. Lockbox dial styles become real PBR materials that players earn. This is the "attraction" that keeps players coming back, and it later becomes the natural place to sell cosmetics.

## Graphics plan (Godot 4.7 Mobile renderer, Cargo Swing's toolbox)
- **Real 3D dial:**
  - Bevelled ring geometry with physically based materials: brushed brass, oxidised bronze, marble, lacquer, jade and gold, from CC0 texture libraries (Poly Haven and ambientCG, $0).
  - Engraved numerals and glyphs as normal maps.
  - Pins as faceted gems, with a fresnel and cubemap shader that makes them sparkle.
- **Lighting:** a per-wing HDRI sky reflected in the metal, baked lightmaps and reflection probes for each vault room, bloom, AgX tonemapping, and a soft vignette.
- **Juice:**
  - Cargo Swing's `Fx.Burst` particles for spoke bursts and coin showers.
  - The camera pushes in on a nearly solved spoke.
  - Gyro parallax on the home screen.
  - The vault door's bolts, gears and light spill are animated in 3D (not video).
- **Cutscenes:** a short intro per wing (5–6 s, skippable), made with Runway/Kling as for Cargo Swing's intro and crew scenes. They are optional and can be left out of the first test.
- **Phones:**
  - Quality tiers: the Galaxy A07 gets baked light and fewer particles; recent iPhones get full effects.
  - Target 60 fps in play, 30 fps allowed in cutscenes.
- **Music:** one track per wing (Art Deco jazz, Egyptian oud, koto, Czech strings, Venetian baroque, Andean pan flute), made with Cargo Swing's FluidSynth pipeline.

## Existing players' progress
2.0 replaces the React Native app inside the same store record. Plan:
- A last over-the-air update to 1.0 writes the player's progress (levels, stars, coins, keys, styles) to a small file in the app's documents folder.
- Godot reads that file on first launch.
- 1.0 levels map onto wings 1–2, so nobody starts from zero.

This is checked on both phones before submitting.

## Monetization later (designed now, switched off in 2.0)
The approach follows Cargo Swing's GROWTH.md: measure first, then sell only fair things.
- **Phase 0, with 2.0:** opt-in statistics using GameAnalytics and Law 25 consent, reused from Cargo Swing, and a rating prompt after 3-star wins. No ads, no shop.
- **Phase 1, after about 300–500 opted-in installs:**
  - Opt-in rewarded ads for a hint or an extra Grand Vault attempt.
  - Cosmetic material packs: a dial plus pins plus a Treasure Hall theme, $1.99–4.99.
  - A $9.99 Founder's Bundle that removes pop-up ads for good.
  - Pop-up ads from level 30, every 3 wins, never after a hard moment.
  - Ads stay non-personalized, so there is no ATT prompt (lesson learned in 1.0 review).
- **Never:** lives, energy, paid random boxes, paying to continue a puzzle, or nonsense rewards.

## Phases and gates (validate cheaply first)

| Phase | What you get | Gate to continue |
|---|---|---|
| **A. Vertical slice** | Godot app on TestFlight and Play internal: the Montréal wing (30 levels), the 3D dial, Safecracker 3D, one Vault Finale, and the Treasure Hall with one exhibit | You play it on your iPhone and the A07 and say it's clearly a step up from 1.0. If not, we stop and adjust before building more. |
| **B. World build** | All 6 wings, 600+ levels, all 6 bonus types, the Treasure Hall, Daily Lock and Grand Vault, wing music, progress migration, analytics | Full playthrough on both phones; automated test plan (every level, event and save path) green |
| **C. Release 2.0** | Store screenshots and video, listing refresh, review submission (with the ATT and compliance lessons from 1.0 applied) | Approved on both stores |
| **D. Grow, then monetize** | Ads and Reel (game-trailer skill), then Phase 1 monetization when the numbers justify it | Opted-in installs and retention numbers |

## Prerequisites and costs to evaluate
- **Engine and pipeline:** Godot 4.7.2 and the Cargo Swing release pipeline (fastlane, signing, ntfy). No new accounts are needed.
- **Code location:** a new branch or repo for the Godot code. The current `sohi666/Rotor` repo keeps 1.0 and its over-the-air updates until 2.0 ships.
- **Art:** CC0 textures, HDRIs and Kenney models ($0). Optional paid 3D treasure models if the free ones look weak (about $20–60 each, perpetual licence).
- **Cutscenes:** Runway credits, optional (about 6 clips).
- **GitHub Actions minutes:** iOS Godot builds run on macOS runners, which bill at 10× the Linux rate, and the account keeps a $0 budget. Before Phase A I'll check this month's remaining minutes. Options: keep TestFlight builds few and batched, or make the Godot repo public as was done for remit-north.
