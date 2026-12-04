# Wall Around the World

Ein Desktop-Idle-/Incremental-Strategiespiel, in dem du eine Mauer einmal um den gesamten Planeten baust (40.000 km).

## 🎮 Spielkonzept

**Ziel:** Baue eine Mauer von 40.000.000 Metern Länge einmal um die Erde.

**Kernmechanik:** Nicht nur "Zahl geht hoch" - echte strategische Tiefe durch:
- **4 verschiedene Pfade** zum Ziel (Handwerk, Industrie, Handel, Technologie)
- **Gegenseitige Ausschlüsse** - du kannst nicht alles gleichzeitig haben
- **Ressourcen-Engpässe** die balanciert werden müssen
- **Qualität vs. Geschwindigkeit** - billig gebaut = hoher Verfall später
- **Zweigende Weltkarte** mit 3 Routen (Nord, Zentral, Süd)
- **Events mit Entscheidungen** die deine Strategie herausfordern
- **Prestige-System** mit 2 Ebenen (Dynastien → Planeten)

## 🛠 Technische Details

- **Engine:** Godot 4.x (Compatibility Renderer für breite Kompatibilität)
- **Sprache:** GDScript mit statischer Typisierung
- **Plattformen:** Windows (x86_64), macOS (Universal)
- **Architektur:** Strenge Trennung Logik (res://core) ↔ UI (res://ui)
- **Datengetrieben:** Alle Inhalte in res://data als .tres Resources
- **Speichern:** JSON in user://, Autosave, Versionierung, Migration, Backup
- **Offline-Fortschritt:** Max 8h, 15% Effizienz
- **Tests:** Headless über `godot --headless --script res://tools/sim.gd`

## 📦 Installation & Build

### Voraussetzungen
- Godot 4.2+ (Stable)
- Export Templates für Windows und macOS (in Godot: Editor → Manage Export Templates)

### Windows Build
```bash
# Über Editor:
# Project → Export → Windows Desktop → Export Project

# Oder Kommandozeile:
godot --headless --export-release "Windows Desktop" builds/WallAroundTheWorld_Windows.exe

# Oder Build-Skript:
./build_windows.bat
```
**Ergebnis:** `builds/WallAroundTheWorld_Windows.exe` + `builds/WallAroundTheWorld_Windows.zip`

### macOS Build
```bash
# Über Editor:
# Project → Export → macOS → Export Project

# Oder Kommandozeile:
godot --headless --export-release "macOS" builds/WallAroundTheWorld_macos.zip

# Oder Build-Skript:
./build_macos.sh
```
**Ergebnis:** `builds/WallAroundTheWorld_macos.zip` (enthält .app)

### Linux Build (Bonus)
```bash
godot --headless --export-release "Linux/X11" builds/WallAroundTheWorld_Linux.x86_64
./build_linux.sh
```

## ⚠️ Bekannte Hürden bei der Auslieferung

### Windows SmartScreen
Ohne Code-Signing zeigt Windows: "Windows hat den Start dieser App verhindert"
**Workaround:** Rechtsklick → "Weitere Informationen" → "Trotzdem ausführen"

**Für echte Verteilung:** Code Signing Zertifikat kaufen (ca. $200-400/Jahr), dann:
```bash
signtool sign /fd sha256 /tr http://timestamp.digicert.com /td sha256 /a WallAroundTheWorld_Windows.exe
```

### macOS Gatekeeper
Ohne Notarisierung blockiert macOS: "'WallAroundTheWorld' kann nicht geöffnet werden"
**Workaround:** Rechtsklick → "Öffnen" → "Öffnen"

**Für echte Verteilung:** Apple Developer Account ($99/Jahr) + Notarisierung:
```bash
codesign --deep --force --verify --verbose --sign "Developer ID Application: Your Name" WallAroundTheWorld_macos.app
xcrun notarytool submit WallAroundTheWorld_macos.zip --apple-id your@email.com --team-id TEAMID --wait
xcrun stapler staple WallAroundTheWorld_macos.app
```

## 🚀 Entwicklung

### Projekt starten
```bash
godot --editor
# oder
godot
```

### Headless Tests & Balancing-Simulation
```bash
# Unit Tests (falls GUT installiert):
godot --headless --script res://tools/test.gd

# Balancing-Simulation (6 Bots, 1000x Speed):
godot --headless --script res://tools/sim.gd
```
Die Simulation testet alle 4 Pfade + Hybrid + Zufall gegen Zielwerte (8h ±25%).

### Projektstruktur
```
res://
├── core/           # Reine Logik (testbar, keine Nodes)
│   ├── game_state.gd
│   ├── buildings.gd
│   ├── workers.gd
│   ├── technology.gd
│   ├── world_map.gd
│   ├── events.gd
│   ├── prestige.gd
│   ├── achievements.gd
│   ├── save_system.gd
│   ├── math_utils.gd
│   └── config.gd
├── data/           # Inhalte als Resources
│   ├── config.tres
│   ├── buildings.tres
│   ├── workers.tres
│   ├── technologies.tres
│   ├── regions.tres
│   ├── events.tres
│   ├── achievements.tres
│   └── prestige.tres
├── ui/             # UI Szenen & Komponenten
│   ├── main_screen.tscn
│   ├── resources_panel.tscn
│   ├── world_view.tscn
│   ├── tabs/
│   └── components/
├── scenes/         # Hauptszenen
│   ├── boot.tscn
│   └── main.tscn
├── tools/          # Development Tools
│   └── sim.gd
├── project.godot
├── export_presets.cfg
└── icon.svg
```

## 🎯 Balancing-Ziele

| Metrik | Ziel |
|--------|------|
| Erstes Durchspielen (Mischspiel) | 6-10 Stunden |
| Pfad-Varianz (Handwerk/Industrie/Handel/Tech) | ±25% um Zielzeit |
| Zufallskäufer vs. Strategie | 3x langsamer |
| Kein dominanter Pfad | Alle 4 spielbar |

## 📝 Neue Inhalte hinzufügen

Alle Inhalte sind datengetrieben in `res://data/`. Neue Gebäude, Arbeiter, Techs, Events etc. einfach als Resource in der entsprechenden `.tres` Datei hinzufügen - **kein Code-Change nötig**.

### Beispiel: Neues Gebäude
```gdscript
# In res://data/buildings.tres eine neue BuildingDefinition Resource hinzufügen
var new_building = BuildingDefinition.new()
new_building.id = "mine"
new_building.display_name = "Mine"
new_building.category = "production"
new_building.base_cost = {"stone": 50, "wood": 20}
new_building.production = {"stone": 1.5}
new_building.worker_slots = 3
new_building.preferred_worker_type = "mason"
# ... zu buildings.tres hinzufügen
```

### Beispiel: Neues Event
```gdscript
# In res://data/events.tres
var new_event = EventDefinition.new()
new_event.id = "meteor_strike"
new_event.display_name = "Meteoriteneinschlag"
new_event.category = "crisis"
new_event.options = [
    {"text": "Trümmer nutzen (Stein +)", "effects": [{"type": "resource", "target": "stone", "value": 5000}]},
    {"text": "Evakuieren (Arbeiter -)", "effects": [{"type": "worker_count", "target": "laborer", "value": -10}]}
]
```

## 🧪 Manuelle QA Checkliste

Vor Release manuell prüfen:

### Windows
- [ ] .exe startet ohne Fehler
- [ ] Fenstergröße 1280x720 Minimum, skalierbar
- [ ] Vollbild-Funktion (F11 oder Menü)
- [ ] HiDPI/Retina: UI scharf, keine verschwommenen Texte
- [ ] Speicherort: `%APPDATA%\Godot\app_userdata\Wall Around the World\saves\`
- [ ] Autosave funktioniert (Datei wird alle 60s aktualisiert)
- [ ] Export/Import Savegame (Base64) funktioniert
- [ ] Tastenkürzel: 1-4 (Kaufmodus), Q-W-E-R-T-Y-U-I-O (Tabs), Space (Klicken), P (Pause)
- [ ] Sound (falls implementiert): Lautstärkeregler funktionieren

### macOS
- [ ] .app Bundle startet (Rechtsklick → Öffnen)
- [ ] Fenstergröße & Skalierung
- [ ] Vollbild (Grüner Button)
- [ ] Retina-Darstellung: UI scharf @2x
- [ ] Speicherort: `~/Library/Application Support/Godot/app_userdata/Wall Around the World/saves/`
- [ ] Alle Tastenkürzel funktionieren (Cmd statt Ctrl wo angebracht)
- [ ] Menüleiste: "Wall Around the World" → Preferences, Quit

### Allgemein
- [ ] Alle 4 Pfade spielbar bis Ende
- [ ] Routenwahl am Start funktioniert
- [ ] Events erscheinen und Optionen haben Konsequenzen
- [ ] Prestige (Dynastie) bei 50%+ und 100% möglich
- [ ] Meta-Baum: Knoten kaufbar, Effekte aktiv
- [ ] Planeten freischaltbar nach 3+ Dynastien
- [ ] Achievements werden freigeschaltet
- [ ] Offline-Fortschritt beim Neustart berechnet
- [ ] Keine Fehler im Output-Log beim Headless-Start

## 📄 Lizenz

Eigenes Projekt. Alle Assets (Code, Icons, UI) selbst erstellt oder Public Domain (DejaVu Font).

## 🤝 Credits

- Engine: Godot Engine (MIT License)
- Font: DejaVu Sans (Bitstream Vera/DejaVu License)
- Inspiration:iverse Incremental Games

---

**Viel Spaß beim Mauerbauen! 🧱🌍**