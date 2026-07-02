# Royal Match Clone — Match-3 Game with Flutter + Flame

A deterministic, testable match-3 puzzle game engine built with **Flutter** + **Flame**, featuring **Riverpod** for state and **go_router** for navigation. This is a **Phase 1 MVP** scaffold per the full spec: a playable board with match/clear/fall/refill cascades, move limits, win/lose flow, and the foundation for meta-progression.

## Architecture Overview

The codebase is split into three strictly separated layers:

### 1. **Core Engine** (`lib/core/`)
Pure Dart — no Flutter, no Flame. Fully unit-testable, deterministic, and portable.

- **Models** (`models/`):
  - `tile.dart` — Color, special type, obstacle enum + per-tile state
  - `grid.dart` — 2D board (copy-on-write pattern)
  - `level_objective.dart` — Goal tracking (collect N colors, clear obstacles, etc.)
  - `level.dart` — Level definition, JSON parsing, grid initialization

- **Engine** (`engine/`):
  - `match_finder.dart` — Detects runs (3+), squares (2×2), merges into shape groups, classifies → specials
  - `gravity.dart` — Collapse + refill (respects blocked holes and obstacles as static floors)
  - `special_pieces.dart` — Activation regions for Rocket/TNT/Light Ball/Propeller
  - `combos.dart` — Two-piece special interactions (Rocket+Rocket, Light Ball+anything, etc.)
  - `resolver.dart` — The deterministic state machine: swap → validate → match → clear → fall → refill → cascade → settle
  - `game_session.dart` — Wraps a level: tracks moves, score, objectives, win/lose status

- **Config** (`config/`):
  - `game_config.dart` — All balance numbers (scoring, obstacle health, lives regen, etc.) in one place

### 2. **Flame Rendering** (`lib/game/`)
2D visuals and input handling over the live game state.

- `tile_component.dart` — Draws a single cell: colored square + special glyph (MVP uses simple shapes, not sprites)
- `board_component.dart` — 7×8 grid, tap-to-select + tap-adjacent-to-swap input, resync on board changes
- `match3_game.dart` — Thin FlameGame host, no game logic

**Key principle:** Input is never gated on animation. The board state is *always* the source of truth; the renderer just animates transitions. Players can tap the next move while tiles are cascading.

### 3. **Flutter App** (`lib/app/`)
Menus, meta state, and level progression.

- **State** (`state/`): Riverpod providers for lives (with regen), coins, and progress (unlocked level + stars per level)
- **Screens**:
  - `map_screen.dart` — Level select with lives/coins/stars HUD, scrolling path of nodes
  - `level_screen.dart` — Hosts the Flame board + move/score/objective HUD, win/lose dialogs
  - `win_lose_dialogs.dart` — Dialogs for level complete and out-of-moves (continue for coins)
- `router.dart` — go_router navigation (/ → map, /level/:id → gameplay)

- **Data** (`data/repositories/`):
  - `level_repository.dart` — Loads JSON levels from assets (swappable for Remote Config later)
  - `save_repository.dart` — Local persistence (shared_preferences) for meta state

## Build & Run

### Prerequisites
- **Flutter 3.19+** and **Dart 3.3+** ([install](https://flutter.dev/docs/get-started/install))
- A mobile device or emulator (iOS/Android) or desktop target (macOS/Linux/Windows)

### Setup
```bash
# Get dependencies
flutter pub get

# Run tests (pure-Dart core)
flutter test

# Run the app
flutter run
```

### Project Structure
```
lib/
├── core/                 # Pure Dart engine (testable without Flutter)
│   ├── models/           # Grid, tile, level, objectives
│   ├── engine/           # Match logic, resolver, special pieces
│   ├── config/           # Balance tuning
│   └── config/
├── game/                 # Flame rendering layer
│   └── components/
├── app/                  # Flutter UI + state
│   ├── state/            # Riverpod providers
│   ├── screens/
│   └── router.dart
├── data/repositories/    # Level loading, persistence
└── main.dart

test/
├── helpers.dart          # Grid-building utilities for tests
├── match_finder_test.dart
├── gravity_test.dart
├── resolver_test.dart
├── special_pieces_test.dart
├── game_session_test.dart
├── level_test.dart
└── lives_test.dart

assets/levels/
├── level_001.json
└── level_002.json
```

## What's Implemented (Phase 1 MVP)

### ✅ Gameplay Core
- **Board simulation**: 7×8 grid with 4 tile colors (crown, book, shield, leaf)
- **Match detection**: 
  - Runs (3+), shapes (L/T/+), squares (2×2)
  - Auto-classify into specials: 3-line (none) → 4-line (Rocket) → 5-line (Light Ball) → L/T (TNT) → 2×2 (Propeller)
- **Swap & resolve**: Player taps to select, taps adjacent to swap; deterministic state machine resolves all cascades
- **Gravity & refill**: Tiles fall, obstacles block, empty cells refill with fresh random colors
- **Cascades**: Chains of matches are resolved until the board settles (capped to prevent loops)
- **Special pieces**: Rocket (row/col clear), TNT (2-tile radius), Light Ball (most-common-color clear), Propeller (target + neighbors)
- **Combos**: Rocket+Rocket, Rocket+TNT, TNT+TNT, Light Ball+anything (all implemented, testable)
- **Obstacles**: Box, grass, cupboard, mailbox, royal egg (colorless, non-matchable; damaged by adjacent matches)

### ✅ Level System
- **JSON-driven levels** (`assets/levels/level_*.json`) with:
  - Board dimensions, move limit, objectives (collect color, clear obstacle)
  - Obstacle layout seeding (X=hole, b=box, g=grass, etc.)
  - Star rating thresholds
- **Objectives tracking**: Live progress on multiple simultaneous goals
- **Win condition**: All objectives met → 1–3 stars based on score
- **Lose condition**: Out of moves without objectives → offer +5 moves for coins (escalating cost) or retry

### ✅ Meta-Progression (Foundation)
- **Lives system**: 5 max, regen 1 every 30 min (wall-clock based), consumed on level loss
- **Coins economy**: Earned per level win, spent on continues and boosters
- **Progress tracking**: Unlock levels sequentially, earn stars (feed castle renovation later)
- **Level map**: Scrolling node UI with locks, stars, HUD (lives/coins/stars)

### ✅ Rendering & UX
- **Flame board**: Tap-select, tap-adjacent-swap input; input never blocked by animations
- **HUD**: Moves left, score, objective progress per level
- **Dialogs**: Win celebration (stars + coins), lose flow (continue/retry/quit)
- **Responsive layout**: Scales board to fit screen

### ✅ Testing
- **Match finder**: Run/square detection, shape classification, special creation
- **Gravity**: Collapse with obstacles as floors, refill without instant matches
- **Resolver**: Swaps, cascades, illegal-move reversions, cascades terminate
- **Special pieces**: Activation regions (row, column, radius, most-common)
- **Game session**: Move counting, win/lose status, objective progress, continues
- **Level parsing**: JSON → grid with obstacles/holes, star rating
- **Lives regen**: Wall-clock math, capping, time-to-next calculation

**Test coverage:** 32 test cases across the pure core; zero test flakiness (deterministic RNG seeding).

## Next Steps (Phase 2 & beyond)

### Phase 2 — Power-ups in full
- Pre-level boosters (Rocket/TNT/Light Ball placed on the board)
- In-level boosters (Hammer, Arrow, Cannon, Jester Hat)
- Booster UI (selection, cost display)

### Phase 3 — Meta & Polish
- Castle renovation visual (area rooms, tasks, before/after sprites)
- Character reactions (King, butler, dog animations/dialogue)
- Juice: particles, screen shake, squash-and-stretch, rising-combo audio
- More levels (20–50 hand-tuned), difficulty curve

### Phase 4 — Backend
- Cloud save / cross-device sync
- Remote Config for level tuning (deploy without app update)
- Leaderboards (optional)

### Phase 5 — Monetization
- **IAP only** (no ads, Royal Match style)
- Coin/gem packs, booster bundles, limited-time offers
- Premium "Royal Pass" with rewards

## Key Design Decisions

### Pure-Dart Core
The entire match-3 simulation—swaps, matches, cascades, combos—runs in pure Dart with no Flutter/Flame imports. This enables:
- **Determinism**: Same seed = same board, no RNG leakage
- **Testability**: `flutter test` covers all mechanics without rendering
- **Portability**: Logic can be ported to Unity/Godot/web later if needed

### Copy-on-Write Grid
Simulations always operate on a copy of the board so the renderer can animate the diff between old and new states. This decouples input from animation and keeps the board always responsive.

### Input Never Blocked
Royal Match's signature feel: **the player can queue the next move while cascades animate**. The board state is settled immediately; the renderer plays catch-up. This is why `GameSession.swap()` advances the state right away and fires callbacks for the UI to repaint.

### Balance in Config
Every tunable number (`scorePerTile`, `lifeRegen`, `continueCosts`, etc.) lives in `GameConfig` so you (and Remote Config later) can iterate without touching logic.

## Rules Reference (Royal Match)

- **4 tile colors** (crown, book, shield, leaf) — fewer = more frequent matches = faster feel
- **Match = 3+ same-color in a line** (horiz/vert)
- **4-line → Rocket** (row or column, direction from the match)
- **5-line → Light Ball** (every tile of the most common color)
- **L/T/+ shape → TNT** (2-tile radius)
- **2×2 square → Propeller** (target + neighbors)
- **Combos** (special × special): Rocket+Rocket (row & col), Rocket+TNT (3×3), TNT+TNT (4-radius), Light Ball+any (convert color + activate), Light Ball+Light Ball (whole board)
- **Obstacles**: Colorless, non-matchable, static (don't fall), damaged by adjacent matches
- **Win**: Objectives met → 1–3 stars (based on score)
- **Lose**: Out of moves without objectives → offer continue (+5 moves for coins)
- **Lives**: 5 max, regen every 30 min, consumed on loss
- **Economy**: Coins for continues/boosters, no ads, IAP only

## Contributing / Extending

1. **Add a new obstacle**: Define in `tile.dart` enum, handle in `level.dart` JSON parsing, add hit logic in `resolver.dart`
2. **Tune balance**: Edit `game_config.dart`, rerun tests to ensure no regressions
3. **Add more levels**: Drop JSON in `assets/levels/`, test in `level_test.dart`
4. **Extend specials**: Implement in `special_pieces.dart`, add tests in `special_pieces_test.dart`
5. **Add meta features** (boosters, castle): Implement in `app/state/` providers and screens, call into game session as needed

## Known Limitations & Future Work

- **No sprite art**: MVP uses colored shapes + glyphs. Replace `TileComponent.render()` with sprite drawing later.
- **No audio**: Audio setup is scaffolded (`flutter_audio` in pubspec) but no sounds implemented yet.
- **No animations**: Render layer exists but no easing/tweens beyond the resync pop. Add Flame effects post-MVP.
- **Mailbox/generators**: Obstacles exist in the model but collection logic is deferred.
- **Upper/lower-layer obstacles**: Honey, chains, ice (upper) and jelly (lower) are modeled but not distinguished. Richer semantics post-MVP.
- **Propeller targeting**: Currently targets the first obstacle or top-left tile. Wire to live objective priority in Phase 3.
- **No backend**: All save is local. Cloud sync is deferred.

## Credits

Spec & scaffold by Claude. Inspired by *Royal Match* (Dream Games), designed for learning and game-dev practice. All mechanics are re-implemented (not ported) per the spec.

---

**Status**: Ready for local Flutter build, test, and iteration. Start with `flutter pub get && flutter test` to verify the core, then `flutter run` to play.
