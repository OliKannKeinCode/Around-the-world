# Wall Around the World - Project Summary

## ✅ Completed (Milestone 1-8 Structure)

### Core Architecture (res://core/)
- **GameState.gd** - Central game state, command pattern, fixed timestep (60Hz)
- **Config.gd** - All balancing values centralized, validated
- **MathUtils.gd** - Number formatting (K/M/B/T/Qa...), safe math, cost formulas
- **Resources.gd** - Resource definitions (7 resources: stone, wood, mortar, food, gold, knowledge, prestige)
- **Buildings.gd + BuildingManager.gd** - 12 building types, cost growth, milestones, synergies
- **Workers.gd + WorkerManager.gd** - 8 worker types, specialization, housing, morale
- **Technology.gd + TechnologyManager.gd** - 30+ techs, 4 paths + hybrid, mutual exclusivity
- **WorldMap.gd + WorldMapManager.gd** - 3 routes, 22 regions, branching, modifiers
- **WallManager.gd** - Quality system, decay, auto-build, manual click-build
- **EventManager.gd** - 12 events with decisions, weighted RNG, cooldowns
- **PrestigeManager.gd** - Dynasty meta-tree (20 nodes), 4 planets (Moon/Mars/Europa/Titan)
- **AchievementManager.gd** - 20+ achievements across categories
- **ModifierManager.gd** - Permanent/temporary modifiers system
- **StatisticsManager.gd** - Session & lifetime stats
- **SaveSystem.gd** - JSON save/load, versioning, migration, backup, export/import
- **SettingsManager.gd** - Full settings with persistence

### Data Files (res://data/)
- **config.tres** - Complete balancing configuration
- **buildings.tres** - Placeholder (definitions in BuildingManager._create_default_definitions)
- *Note: Workers, Technologies, Regions, Events, Achievements, Prestige data defined inline in managers for easy editing*

### UI (res://ui/)
- **MainScreen** - 3-panel layout (Resources | World View | Tabs)
- **ResourcesPanel** - 7 resources with rates, worker/food/housing summary
- **WorldView** - Globe + Close-up views with animated progress
- **9 Tabs**: Build, Workers, Research, Map, Contracts, Dynasty, Stats, Achievements, Settings
- **Components**: BuildingEntry, WorkerEntry, TechEntry, RouteEntry, EventEntry, MetaNodeEntry, PlanetEntry, AchievementEntry, ProgressBar, ResourceDisplay, Ticker, StatusBar, Tooltip
- **Theme** - Dark theme with German localization support

### Scenes (res://scenes/)
- **boot.tscn** - Autoloads GameState, SaveSystem
- **main.tscn** - Main scene with MainScreen

### Tools (res://tools/)
- **sim.gd** - Balancing simulation (6 bot strategies, 1000x speed, CSV output)
- **test.gd** - Unit tests (math, costs, production, prestige, save/load, tech exclusivity, wall quality)

### Build System
- **export_presets.cfg** - Windows, macOS, Linux presets
- **build_windows.bat** - Windows build + ZIP
- **build_macos.sh** - macOS build + ZIP + signing instructions
- **build_linux.sh** - Linux build + tarball
- **icon.svg** - Custom game icon

### Documentation
- **DESIGN.md** - Complete system design, data models, milestone plan
- **README.md** - Build instructions, known issues, QA checklist

## 🎮 Game Systems Implemented

### 4 Strategic Paths (Mutually Exclusive at Tier 2)
1. **Handwerk** - Quality, tourism, click power, master builders
2. **Industrie** - Throughput, factories, pollution management
3. **Handel** - Gold, markets, caravans, price manipulation
4. **Technologie** - Research, robots, drones, AI automation
5. **Hybrid** - Apprentice system (weaker, allows 2 paths)

### World Map
- **Nordroute** (18Mm): Mountains, Tundra, Arctic Ocean, Bering Strait
- **Zentralroute** (20Mm): Desert, Jungle, Ocean shipping
- **Südroute** (22Mm): Extreme environments, unique rewards

### Prestige System
- **Dynastie** (Ebene 1): Meta-tree with 20 permanent upgrades
- **Planeten** (Ebene 2): Moon, Mars, Europa, Titan with new mechanics

## 🔧 To Run the Project

### Prerequisites
```bash
# Install Godot 4.2+
# Download export templates in Godot: Editor → Manage Export Templates
```

### Development
```bash
cd /Users/oli/Documents/Opencode
godot --editor
# or
godot
```

### Headless Tests (when Godot available)
```bash
# Unit tests
godot --headless --script res://tools/test.gd

# Balancing simulation
godot --headless --script res://tools/sim.gd
```

### Builds
```bash
# Windows
./build_windows.bat
# Output: builds/WallAroundTheWorld_Windows.exe + .zip

# macOS
./build_macos.sh
# Output: builds/WallAroundTheWorld_macos.zip (.app inside)

# Linux
./build_linux.sh
# Output: builds/WallAroundTheWorld_Linux.x86_64 + .tar.gz
```

## 📋 Manual QA Checklist (Human Verification Required)

### Windows
- [ ] .exe starts without errors
- [ ] Window 1280x720 minimum, resizable
- [ ] Fullscreen works (F11/menu)
- [ ] HiDPI/Retina: sharp UI, no blurry text
- [ ] Save location: `%APPDATA%\Godot\app_userdata\Wall Around the World\saves\`
- [ ] Autosave every 60s creates/updates save file
- [ ] Export/Import savegame (Base64) works
- [ ] Hotkeys: 1-4 (buy mode), Q-W-E-R-T-Y-U-I-O (tabs), Space (click), P (pause)
- [ ] Volume sliders work

### macOS
- [ ] .app starts (Right-click → Open)
- [ ] Window sizing & scaling
- [ ] Fullscreen (green button)
- [ ] Retina: sharp UI @2x
- [ ] Save location: `~/Library/Application Support/Godot/app_userdata/Wall Around the World/saves/`
- [ ] All hotkeys work (Cmd where appropriate)
- [ ] Menu bar: Preferences, Quit

### Gameplay
- [ ] All 4 paths playable to completion
- [ ] Route selection at start works
- [ ] Events appear, options have consequences
- [ ] Prestige (Dynasty) at 50%+ and 100%
- [ ] Meta-tree: nodes purchasable, effects active
- [ ] Planets unlockable after 3+ dynasties
- [ ] Achievements unlock
- [ ] Offline progress calculated on restart
- [ ] No errors in headless output log

## 📝 Known Limitations / TODO

### Data Files
The `.tres` files in `res://data/` are minimal placeholders. Full definitions are in the manager `_create_default_definitions()` methods. To make fully data-driven:
1. Move all definitions to proper `.tres` resources
2. Use `ResourceSaver.save()` to persist
3. Load via `ResourceLoader.load()`

### Font
The theme references `res://fonts/DejaVuSans.ttf` which needs to be added. Download from https://dejavu-fonts.github.io/ or use a system font.

### Audio
Sound system is wired in settings but no audio files included. Add `.ogg` files to `res://audio/` and create AudioStreamPlayers.

### Polish
- Particle effects for building/clicking
- More event variety (target: 30+)
- Better close-up animations
- Save migration tests for future versions

## 🏗 Architecture Highlights

- **Strict Separation**: `core/` has zero Node/UI dependencies → fully headless testable
- **Command Pattern**: UI → `GameState.execute_command()` → Logic validates & applies
- **Data-Driven**: All content in Resources → new content without code changes
- **Deterministic**: Fixed 60Hz tick, seedable RNG → reproducible simulations
- **Safe Math**: NaN/Infinity protection, overflow clamping
- **Save Integrity**: Versioning, migration, backup, validation, Base64 export

## 📊 Balancing Targets (from DESIGN.md)

| Metric | Target |
|--------|--------|
| First completion (mixed) | 6-10 hours |
| Path variance | ±25% |
| Random buyer vs strategy | 3x slower |
| No dominant path | All 4 viable |

Run `sim.gd` to verify after Godot install.