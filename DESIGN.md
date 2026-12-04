# Wall Around the World - Design Document

## Overview
**Genre:** Desktop Idle/Incremental Strategy Game  
**Platform:** Windows (x86_64), macOS (Universal)  
**Engine:** Godot 4.x (GDScript with static typing)  
**Target Playtime:** First run 6-10 hours mixed active/idle  
**Core Goal:** Build a wall around the entire planet (40,000 km / 40,000,000 meters)

---

## 1. Architecture & Code Structure

### 1.1 Directory Structure
```
res://
├── core/                    # Pure logic, no Node/UI dependencies
│   ├── game_state.gd        # Central game state container
│   ├── resources.gd         # Resource definitions & calculations
│   ├── buildings.gd         # Building logic, production, costs
│   ├── workers.gd           # Worker types, assignments, efficiency
│   ├── technology.gd        # Tech tree, unlocks, path exclusivity
│   ├── world_map.gd         # Regions, routes, modifiers
│   ├── events.gd            # Event system, decisions, RNG
│   ├── prestige.gd          # Dynasty & planet prestige systems
│   ├── achievements.gd      # Achievement tracking
│   ├── save_system.gd       # Save/load, migration, validation
│   ├── math_utils.gd        # Big number formatting, safe math
│   ├── config.gd            # Central balancing configuration
│   └── simulation.gd        # Headless simulation runner
├── data/                    # Data-driven content (Resources/JSON)
│   ├── resources.tres
│   ├── buildings.tres
│   ├── workers.tres
│   ├── technologies.tres
│   ├── regions.tres
│   ├── events.tres
│   ├── achievements.tres
│   └── config.tres
├── ui/                      # UI scenes & components
│   ├── main_screen.tscn
│   ├── resources_panel.tscn
│   ├── world_view.tscn      # Globe + close-up views
│   ├── tabs/
│   │   ├── build_tab.tscn
│   │   ├── workers_tab.tscn
│   │   ├── research_tab.tscn
│   │   ├── map_tab.tscn
│   │   ├── contracts_tab.tscn
│   │   ├── dynasty_tab.tscn
│   │   ├── stats_tab.tscn
│   │   ├── achievements_tab.tscn
│   │   └── settings_tab.tscn
│   ├── components/
│   │   ├── tooltip.tscn
│   │   ├── number_display.tscn
│   │   ├── progress_bar.tscn
│   │   └── ticker.tscn
│   └── theme.tres
├── scenes/                  # Game scenes
│   ├── main.tscn
│   └── boot.tscn
├── tools/
│   └── sim.gd               # Headless simulation script
├── project.godot
├── export_presets.cfg
└── README.md
```

### 1.2 Core Design Principles
- **Separation of Concerns:** Logic in `core/` is pure GDScript classes (no `Node` inheritance), fully testable headless
- **Data-Driven:** All content in `data/` as `.tres` Resources or JSON; new content without code changes
- **Deterministic Tick:** Fixed timestep (60 Hz) for simulation; UI reads state, sends commands
- **Command Pattern:** UI → `GameState.execute_command(cmd)` → Logic validates & applies

---

## 2. Data Models

### 2.1 Resources (Data-Driven)
```gdscript
# ResourceDefinition (Resource)
class_name ResourceDefinition
var id: String                    # "stone", "wood", "mortar", "food", "gold", "knowledge", "prestige"
var display_name: String          # Localized
var base_format: String           # "integer", "float", "percentage"
var icon_path: String
var can_go_negative: bool = false
var cap: float = 0                # 0 = unlimited
var decay_rate: float = 0         # Per second (for maintenance costs)
```

**Core Resources:**
| ID | Name | Source | Primary Sink |
|---|---|---|---|
| stone | Stein | Quarry | Wall, Mortar |
| wood | Holz | Sawmill | Scaffolding, Fuel, Transport |
| mortar | Mörtel | Lime Kiln (needs wood fuel) | Wall |
| food | Nahrung | Farms/Kitchen | Workers, Housing |
| gold | Gold | Trade, Tourism | Purchases, Upkeep |
| knowledge | Wissen | Research Tower | Technologies |
| prestige | Ruhm | Dynasty completion | Meta-tree |

### 2.2 Buildings (Data-Driven)
```gdscript
# BuildingDefinition (Resource)
class_name BuildingDefinition
var id: String
var display_name: String
var description: String
var category: String              # "production", "housing", "utility", "special"
var base_cost: Dictionary<String, float>  # resource -> amount
var cost_growth: float = 1.15     # Exponential multiplier per level
var cost_growth_curve: Array[float]       # Optional custom curve
var production: Dictionary<String, float> # resource -> per second per level
var consumption: Dictionary<String, float> # resource -> per second per level
var worker_slots: int = 0
var worker_type: String = ""      # Preferred worker type
var unlock_requirement: Dictionary     # tech, building count, etc.
var synergies: Array[Dictionary]    # {target_id, bonus_type, value}
var milestone_bonuses: Dictionary<int, Dictionary>  # count -> {bonus}
var pollution: float = 0            # Environmental impact
var quality_bonus: float = 0        # Wall quality contribution
var max_level: int = 0              # 0 = unlimited
```

**Building Categories & Examples:**
- **Production:** Quarry, Sawmill, LimeKiln, Farm, Kitchen, Market, ResearchTower
- **Housing:** Barracks, GuildHall, Dormitory, AutomatedHabitat
- **Utility:** RoadNetwork, Caravanserai, Warehouse, PowerPlant
- **Special:** Wonder, Spaceport (late game)

### 2.3 Workers (Data-Driven)
```gdscript
# WorkerDefinition (Resource)
class_name WorkerDefinition
var id: String
var display_name: String
var base_cost: Dictionary<String, float>
var cost_growth: float = 1.2
var efficiency: float = 1.0         # Base multiplier
var specialization: String          # "general", "mason", "carpenter", "engineer", "scientist", "operator"
var neighbor_bonus: float = 0       # Boost to adjacent same-type workers
var food_consumption: float = 1.0   # Per second
var housing_requirement: String     # Building ID needed
var unlock_tech: String
var max_count: int = 0
var active_ability: Dictionary      # Click bonus, cooldown, effect
```

**Worker Types:**
| Type | Cost | Efficiency | Specialization | Unlock |
|---|---|---|---|---|
| Laborer | Low | 0.5 | General | Start |
| Mason | Med | 1.5 | Stone | Masonry Tech |
| Carpenter | Med | 1.5 | Wood | Carpentry Tech |
| MasterBuilder | High | 3.0 | All + neighbor boost | Guild Tech |
| MachineOperator | High | 5.0 | Industry | Automation Tech |
| Robot | Very High | 10.0 | All | Robotics Tech |
| Drone | Extreme | 20.0 | Transport/Build | Drone Tech |

### 2.4 Technology Tree (Data-Driven)
```gdscript
# TechnologyDefinition (Resource)
class_name TechnologyDefinition
var id: String
var display_name: String
var description: String
var category: String                # "craft", "industry", "trade", "tech", "hybrid"
var path: String                    # "craft", "industry", "trade", "tech"
var cost_knowledge: float
var prerequisites: Array[String]    # Tech IDs
var excludes: Array[String]         # Mutually exclusive techs
var unlocks: Dictionary             # buildings, workers, bonuses, routes
var modifiers: Dictionary<String, float>  # Global multipliers
var tier: int                       # 1-5, roughly
var is_path_choice: bool = false    # Major branching point
var path_commitment: String = ""    # Locks into path if chosen
```

**Path Structure (40-60 nodes total):**

```
TIER 1 (Start)
├── Masonry Basics → Craft Path
├── Industrial Foundations → Industry Path
├── Trade Basics → Trade Path
└── Scientific Method → Tech Path

TIER 2 (Path Commitment - Choose ONE major)
├── CRAFT: Master Craftsmen (excludes Mass Production)
├── INDUSTRY: Mass Production (excludes Master Craftsmen)
├── TRADE: Merchant Guilds (excludes Self-Sufficiency)
├── TECH: Automation Theory (excludes Traditional Methods)
└── HYBRID: Apprentice System (weaker, allows 2 paths)

TIER 3-5 (Path-specific + Cross-path synergies)
CRAFT:   Artisan Workshops → Guild Halls → Masterpiece Walls → Tourism Boom
INDUSTRY: Steam Power → Assembly Lines → Factories → Pollution Control → Clean Industry
TRADE:   Caravan Routes → Market Manipulation → Futures Trading → Global Network
TECH:    Early Automation → Robotics → AI Management → Orbital Fabrication

HYBRID NODES (costly, combine paths):
- "Industrial Craftsmanship" (Craft + Industry, -20% speed, +30% quality)
- "Tech-Enhanced Trade" (Trade + Tech, requires knowledge upkeep)
- "Sustainable Industry" (Industry + Craft, reduces pollution 50%)
```

### 2.5 World Map / Regions (Data-Driven)
```gdscript
# RegionDefinition (Resource)
class_name RegionDefinition
var id: String
var display_name: String
var description: String
var length_meters: int              # Wall meters in this region
var base_cost_multiplier: float = 1.0
var resource_modifiers: Dictionary<String, float>  # Production bonuses/penalties
var required_tech: String = ""      # Tech to unlock
var environment: String             # "plains", "mountain", "desert", "tundra", "jungle", "ocean"
var modifiers: Dictionary           # Special effects
var branching: Dictionary           # {choice_id: {next_region, cost_mod, length_mod}}
var milestone_reward: Dictionary
var event_weight: float = 1.0       # Event frequency
```

**Route Graph (Branching):**
```
START (Europe)
├── NORTH: Mountains → Tundra → Arctic Ocean → Bering Strait → Alaska → Rockies → Plains
│   Length: ~18,000 km | High stone, low food, cold penalties, bridge costs
├── CENTRAL: Plains → Desert → Jungle → Ocean (ships) → Islands → Coast
│   Length: ~20,000 km | Balanced, heat/water issues, ship building
└── SOUTH: Mediterranean → Sahara → Sahel → Rainforest → Southern Ocean → Antarctica coast → Pacific
    Length: ~22,000 km | Extreme heat, sand, jungle overgrowth, longest but unique rewards
```
*Player chooses at start; can switch at branch points with cost penalty.*

### 2.6 Events (Data-Driven)
```gdscript
# EventDefinition (Resource)
class_name EventDefinition
var id: String
var display_name: String
var description: String
var weight: float = 1.0
var conditions: Dictionary          # Requires region, tech, resources, etc.
var cooldown: float = 300           # Seconds between same event
var options: Array[EventOption]
var category: String                # "random", "region", "path", "crisis", "opportunity"

# EventOption
var text: String
var requirements: Dictionary        # Resources, tech, etc.
var effects: Array[EventEffect]     # Immediate + delayed
var flavor_text: String             # Newspaper result
```

**Event Types:**
- **Random:** Weather, wildlife, minor accidents
- **Region-specific:** Avalanche (mountains), Sandstorm (desert), Flood (jungle)
- **Path-specific:** Guild inspection (craft), Strike (industry), Price crash (trade), Bug (tech)
- **Crisis:** Emperor visit, plague, earthquake, rebellion
- **Opportunity:** Merchant offer, ancient ruins, friendly village, tech breakthrough

### 2.7 Achievements (Data-Driven)
```gdscript
# AchievementDefinition (Resource)
class_name AchievementDefinition
var id: String
var display_name: String
var description: String
var category: String                # "progress", "strategy", "hidden", "fun"
var condition: Dictionary           # Checked each tick
var reward: Dictionary              # Prestige, permanent bonus, cosmetic
var hidden: bool = false
var points: int = 10
```

---

## 3. Core Systems

### 3.1 Game Loop (Fixed Timestep)
```gdscript
# GameState (Core Class)
signal state_changed
signal resource_changed(resource_id, old, new)
signal building_changed(building_id, level)
signal worker_changed(worker_id, count)
var tick_rate: float = 1.0/60.0     # 60 Hz fixed
var accumulated_time: float = 0.0
var game_speed: float = 1.0         # 1x, 2x, 5x, paused
var is_background: bool = false
var background_fps: int = 10        # Reduced when unfocused

func tick(delta: float):
    accumulated_time += delta * game_speed
    while accumulated_time >= tick_rate:
        _process_tick(tick_rate)
        accumulated_time -= tick_rate

func _process_tick(dt: float):
    # 1. Calculate production/consumption
    # 2. Apply worker efficiency
    # 3. Process building synergies
    # 4. Handle wall construction
    # 5. Process maintenance/decay
    # 6. Check events
    # 7. Check achievements
    # 8. Update offline progress tracker
    emit_signal("state_changed")
```

### 3.2 Production Calculation
```gdscript
# Per building per tick:
effective_level = level * (1 + milestone_bonus) * (1 + synergy_bonus) * worker_efficiency * morale

production[resource] = base_production[resource] * effective_level * dt
consumption[resource] = base_consumption[resource] * effective_level * dt

# Worker efficiency:
worker_efficiency = base_efficiency * (1 + neighbor_bonus) * specialization_match * morale * (1 - pollution_penalty)

# Morale: food_satisfaction * housing_satisfaction * (1 - overwork)
```

### 3.3 Wall Construction
```gdscript
# WallSection (per region)
var meters_built: float = 0
var target_meters: int              # From region definition
var quality: float = 1.0            # 0.5 - 2.0, affects decay & tourism
var decay_rate: float = 0.0001      # Per second, quality-dependent

func build(amount_meters: float, resources: Dictionary, quality_factor: float):
    cost = calculate_wall_cost(amount_meters, current_region)
    if can_afford(cost):
        spend(cost)
        meters_built += amount_meters
        quality = lerp(quality, quality_factor, 0.1)  # Blend quality
        check_region_complete()
```

**Wall Cost Formula:**
```gdscript
base_cost_per_meter = {
    "stone": 10,
    "mortar": 5,
    "wood": 2  # Scaffolding/transport
}
# Modified by region, wall type, quality target
```

### 3.4 Quality & Decay System
- **Quality** (0.5 - 2.0): Higher = slower decay, more tourism gold, more prestige
- **Decay:** Meters lost per second = `length * base_decay * (2.0 - quality) * region_harshness`
- **Maintenance:** Workers assigned to repair consume resources to restore meters
- **Strategic Trade-off:** Fast/cheap build → low quality → high maintenance later

### 3.5 Offline Progress
```gdscript
func calculate_offline_progress(offline_seconds: float):
    capped_seconds = min(offline_seconds, config.max_offline_hours * 3600)
    efficiency = config.offline_efficiency  # 0.1 - 0.3
    # Simulate ticks but simplified (no events, no RNG)
    for _ in range(int(capped_seconds / tick_rate)):
        _process_offline_tick(tick_rate * efficiency)
```

### 3.6 Save System
```gdscript
# SaveGame (Resource)
var version: int = SAVE_VERSION
var timestamp: int                  # Unix ms
var game_state: Dictionary          # Serialized GameState
var rng_state: int                  # Seed for reproducibility
var playtime: float                 # Total seconds
var dynasty: int
var planet: int
var statistics: Dictionary

# Migration: version checks + upgrade functions
# Validation: checksum, range checks, NaN/Infinity detection
# Backup: keep previous save as .bak
# Export/Import: Base64 JSON for sharing
```

### 3.7 Number Formatting
```gdscript
func format_number(value: float, precision: int = 2) -> String:
    if value.is_nan() or value.is_infinite(): return "∞"
    if value < 0: return "-" + format_number(-value, precision)
    
    suffixes = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
    # 10^3 steps up to 10^36, then scientific
    if value < 1000: return str(value)
    if value < 1_000_000: return _format_compact(value, 1, precision)
    # ... up to 1e15
    if value >= 1e15: return _format_scientific(value, precision)

func format_rate(value: float) -> String:
    return format_number(value) + "/s"
```

---

## 4. Prestige Systems

### 4.1 Dynasty (Prestige Level 1)
**Trigger:** Complete wall (100%) OR voluntary at 50%+  
**Currency:** Ruhm (Prestige) = `base * (wall_percent/100)^2 * quality_bonus * path_bonus`

**Meta-Tree (Permanent, shared across dynasties):**
```
STARTING BONUSES
├── Ancestral Resources (Start with stone/wood/food)
├── Experienced Workers (Start with 1 Mason/Carpenter)
├── Blueprint Library (Start with 1 tech unlocked)
└── Family Fortune (Start with gold)

EFFICIENCY
├── Bloodline Mastery (+5% all production per dynasty)
├── Institutional Memory (+2% worker efficiency per dynasty)
└── Trade Connections (+3% gold per dynasty)

PATH SPECIALIZATION (choose one per dynasty)
├── Craft Dynasty: +Quality, +Tourism, +Click power
├── Industry Dynasty: +Throughput, -Pollution, +Automation
├── Trade Dynasty: +Market access, +Caravan capacity, +Price stability
├── Tech Dynasty: +Research speed, +Robot efficiency, -Energy cost
└── Hybrid Dynasty: Weaker bonuses but can mix 2 paths

NEW CONTENT
├── New Route: Transatlantic / Silk Road / Polar
├── New Building: Wonder / Spaceport / Academy
└── New Worker: Legendary Master / AI Core / Merchant Prince
```

### 4.2 Planets (Prestige Level 2)
**Unlock:** After 3+ Dynasties or special achievement  
**Planets:**
| Planet | Circumference | Gravity | Atmosphere | New Resources | New Mechanics |
|---|---|---|---|---|---|
| Moon | 10,900 km | 0.16g | None | Regolith, He-3, Water Ice | Vacuum construction, life support |
| Mars | 21,300 km | 0.38g | Thin | Iron, CO2, Perchlorates | Terraforming, radiation |
| Europa | 9,800 km | 0.13g | Tenuous | Water, Salt, Organics | Ice drilling, subsurface |
| Titan | 16,200 km | 0.14g | Thick | Methane, Nitrogen, Tholins | Cryovolcanism, hydrocarbon seas |

Each planet has its own tech tree branch, resources, and win condition (not just wall length).

---

## 5. Balancing Approach

### 5.1 Config-Driven Balancing (data/config.tres)
```gdscript
# Core timing targets
target_first_completion_hours: float = 8.0
target_path_variance: float = 0.25      # ±25%
target_random_buyer_multiplier: float = 3.0  # Random should be 3x slower

# Economy
base_wall_cost_per_meter: Dictionary
cost_growth_base: float = 1.15
milestone_thresholds: Array[int] = [10, 25, 50, 100, 250, 500, 1000]
milestone_bonus_multiplier: float = 2.0

# Workers
base_food_consumption: float = 0.1
morale_food_threshold: float = 1.0      # Food per worker for full morale
housing_capacity_per_level: Dictionary

# Offline
max_offline_hours: float = 8.0
offline_efficiency: float = 0.15

# Events
base_event_chance_per_minute: float = 0.05
event_cooldown_base: float = 300.0

# Prestige
prestige_base_formula: String = "sqrt(wall_meters) * quality * path_multiplier"
dynasty_diminishing_returns: float = 0.95
```

### 5.2 Simulation-Based Balancing
```gdscript
# tools/sim.gd
class BotStrategy:
    enum Type { CRAFT, INDUSTRY, TRADE, TECH, RANDOM, HYBRID }
    var type: Type
    var decision_weights: Dictionary  # Building priorities, tech choices

func run_simulation(bot: BotStrategy, max_hours: float = 20.0) -> Dictionary:
    # Creates headless GameState, runs at 1000x speed
    # Returns: completion_time, resource_history, bottlenecks, prestige_earned

func run_balancing_suite():
    results = {}
    for strategy in [CRAFT, INDUSTRY, TRADE, TECH, RANDOM]:
        times = []
        for run in range(10):  # 10 runs per strategy for variance
            result = run_simulation(BotStrategy.new(strategy), 20.0)
            times.append(result.completion_time)
        results[strategy] = {mean: mean(times), std: stdev(times), min: min(times), max: max(times)}
    
    # Validate: all paths within ±25% of target, random >> others
    # Output CSV for analysis
```

---

## 6. Milestone Plan

### Milestone 1: Foundation (Week 1-2)
- [ ] Project setup, Godot 4.x, export presets
- [ ] Core architecture: `GameState`, `Config`, `MathUtils`
- [ ] Resource system (7 resources, production/consumption)
- [ ] Basic building system (definitions, costs, levels)
- [ ] Click-to-build wall (meters, cost deduction)
- [ ] Save/Load (JSON, versioning, migration stub)
- [ ] Number formatting (K/M/B, scientific)
- [ ] Headless test runner (GUT or custom)
- [ ] Tests: cost formulas, production math, save/load roundtrip

### Milestone 2: Production & Workers (Week 2-3)
- [ ] Full building roster (15+ buildings with data)
- [ ] Worker system (6 types, assignment, efficiency)
- [ ] Cost growth curves + milestone bonuses
- [ ] Synergy system (roads, adjacent buildings)
- [ ] Food/housing/morale mechanics
- [ ] Offline progress calculation
- [ ] Background tick rate reduction
- [ ] Tests: worker efficiency, synergies, morale, offline

### Milestone 3: World Map & Regions (Week 3-4)
- [ ] Region definitions (12+ regions, 3 routes)
- [ ] Globe view (2D rendered globe with wall line)
- [ ] Close-up view (animated workers, building sprites)
- [ ] Route selection at start + branch points
- [ ] Region modifiers (production, cost, events)
- [ ] Region completion milestones + rewards
- [ ] Tests: route costs, region modifiers, completion

### Milestone 4: Technology & Quality (Week 4-5)
- [ ] Tech tree (45 nodes, 4 paths + hybrids)
- [ ] Mutual exclusion logic
- [ ] Path commitment mechanics
- [ ] Wall quality system (build choices affect quality)
- [ ] Decay/maintenance mechanics
- [ ] Quality → tourism gold → prestige
- [ ] Tests: tech unlocks, exclusivity, quality/decay math

### Milestone 5: Events & Contracts (Week 5-6)
- [ ] Event system (weighted RNG, seeded)
- [ ] 30+ events across categories
- [ ] Decision options with real consequences
- [ ] Contract/Quest system (timed, resource investment)
- [ ] Newspaper ticker (flavor + info)
- [ ] Achievement system (50+, hidden + visible)
- [ ] Tests: event triggers, decisions, achievements

### Milestone 6: Prestige Systems (Week 6-7)
- [ ] Dynasty prestige (trigger, currency, meta-tree)
- [ ] Meta-tree persistence across saves
- [ ] Planet prestige (Moon, Mars, Europa, Titan)
- [ ] New resources/mechanics per planet
- [ ] Dynasty-specific bonuses & path locks
- [ ] Tests: prestige calc, meta-tree, planet unlocks

### Milestone 7: Balancing & Polish (Week 7-8)
- [ ] Run balancing simulation suite
- [ ] Adjust config values to hit targets
- [ ] UI polish: tooltips, animations, keyboard shortcuts
- [ ] Settings: volume, fullscreen, UI scale, autosave, background FPS
- [ ] Localization framework (German + English ready)
- [ ] Performance optimization (object pooling, reduced allocations)
- [ ] Anti-exploit validation (save integrity, time jumps, overflow)

### Milestone 8: Build & Release (Week 8)
- [ ] Export presets (Windows, macOS)
- [ ] Build scripts (build_windows.bat/.sh, build_macos.sh)
- [ ] Custom icon, app metadata
- [ ] README: setup, build, run, add content, known issues
- [ ] Manual QA checklist
- [ ] Package: Windows ZIP, macOS DMG/ZIP

---

## 7. Technical Decisions & Assumptions

| Decision | Rationale |
|---|---|
| Godot 4.x Compatibility renderer | Runs on older laptops, no Vulkan requirement |
| Fixed 60Hz tick, variable render | Deterministic simulation, decoupled from FPS |
| No external asset dependencies | Zero licensing risk, fully self-contained |
| `.tres` for data, JSON for saves | Godot-native editing, human-readable saves |
| Single-threaded logic | Simplicity, deterministic, fast enough at 1000x |
| Seedable RNG (Xoshiro256**) | Reproducible simulations, fast, good quality |
| 64-bit float for all numbers | Sufficient to 1e308, simpler than big-int lib |
| German UI, English code | Target audience + dev standard |
| No audio in MVP | Scope control; can add CC0 later |
| GUT for unit tests | Godot-native, runs headless |

---

## 8. Risk Mitigation

| Risk | Mitigation |
|---|---|
| Balancing impossible with 4 paths | Simulation-first: build sim in M1, iterate config |
| Save corruption | Versioning, validation, backup, migration tests |
| Performance at late game | Object pooling, batch UI updates, background tick |
| macOS Gatekeeper | Document workaround, prepare for notarization |
| Scope creep | Fixed milestones, "no placeholder" rule |
| Godot 4.x breaking changes | Pin version, test exports early |

---

## 9. Extension Points (Post-Launch)

- **Mod Support:** Data files in `user://mods/` override `res://data/`
- **Steam Achievements:** Map internal achievements to Steamworks
- **Cloud Save:** Export/import base64 + optional server sync
- **More Planets:** Venus, Mercury, Exoplanets
- **Multiplayer:** Shared dynasty, competitive contracts

---

*This document is the single source of truth for architecture. Update it when decisions change.*