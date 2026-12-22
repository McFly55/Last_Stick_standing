# Last Stick Standing

Ein erweiterbarer 2D-Battle-Royale-Prototyp für Linux, entwickelt mit Godot 4. Ein Spieler kann gegen einen Bot antreten; optional spielen zwei Personen lokal gegen einen Bot. Gesammelt werden Waffen, Rüstungen und Granaten; gewonnen hat der letzte überlebende Kämpfer.

## Enthalten im Prototyp

- Side-Scrolling-Level mit einer gemeinsamen, dynamischen Kamera und von unten passierbaren Plattformen
- ein Hauptmenü mit Moduswahl, Steuerungseditor und Beenden-Option
- ein oder zwei lokale Spieler sowie ein Bot mit Loot- und Kampfverhalten
- freie Mausziele mit Fadenkreuz; alternativ vier konfigurierbare Ziel-Tasten pro Spieler
- Ducken/Sliden und richtungsabhängiges Blocken
- separat pro Spieler umbelegbare Tastatur-, Maustasten- und Mausrad-Belegungen mit Speicherung
- Faustkampf, Schwert und Pistole
- leichte und schwere Rüstung mit Schadenreduktion und Haltbarkeit
- Wurfgranaten mit Zündzeit, Explosionsradius und Schaden mit Abstandsdämpfung
- automatisch aufgenommenes Loot, Waffenwechsel und Drops beim Ausscheiden
- Siegbildschirm und Neustart
- datenbasierte Items, Charaktere und Level
- prozedural gezeichnete Grafik ohne externe Asset-Abhängigkeiten

## Unter Arch Linux starten

Voraussetzung ist Godot 4.3 oder neuer:

```bash
sudo pacman -S godot
./run.sh
```

`run.sh` importiert das Projekt vor jedem Start im Headless-Modus. Dadurch wird auch in einem frischen Checkout der von Godot benötigte Cache für globale Skriptklassen erzeugt. Über die Umgebungsvariable `GODOT_BIN` kann ein anderes Godot-Binary angegeben werden. Das Spiel benötigt keine Root-Rechte; starte es daher ohne `sudo`.

Für einen direkten Aufruf ist nach dem Klonen und nach Änderungen an globalen Skriptklassen einmalig dieser Import nötig:

```bash
godot --headless --path . --import
godot --path .
```

## Menü und Steuerung

Beim Start erscheint das Hauptmenü. Dort wählst du **1 Spieler gegen Bot** oder **2 Spieler lokal + Bot**. Über **Steuerung anpassen** öffnest du den Editor. Wähle oben den Spieler und den Zielmodus, klicke eine Belegung an und drücke anschließend die neue Taste, Maustaste oder das Mausrad. **Esc** bricht die Eingabe ab. **Standard für Spieler** und **Alle Standard** stellen die Standardbelegung wieder her. Die Profile werden unter `user://input_settings.cfg` gespeichert und beim nächsten Start geladen.

### Standardbelegung

| Aktion | Spieler 1 | Spieler 2 |
| --- | --- | --- |
| Links / rechts laufen | A / D | J / L |
| Ducken / Sliden | S | K |
| Springen | Leertaste | I |
| Angriff | Linker Mausklick | Enter |
| Blocken / Sekundär | Rechter Mausklick | Shift |
| Waffe wechseln | Mausrad hoch/runter | N / M |
| Direkter Waffen-Slot | 1–6 | F1–F6 |
| Granate werfen | G | O |
| Zielen | Maus mit Fadenkreuz | Pfeiltasten |

Spieler 1 zielt standardmäßig mit der Maus in alle Richtungen; Charakter, Nahkampf und Projektile folgen dem Zielvektor. Spieler 2 nutzt standardmäßig die Pfeiltasten zum Zielen, da nur eine Maus vorhanden ist. Beide Spieler können im Menü zwischen **Maus / Fadenkreuz** und **Ziel-Tasten** wechseln und jede Belegung individuell anpassen. Doppelte Belegungen werden beim Zuweisen getauscht; **R** (Neustart) und **Esc** (Hauptmenü) sind reserviert.

Loot wird bei Berührung automatisch aufgenommen. **R** startet eine neue Runde, **Esc** öffnet das Hauptmenü. Die Pistole hat im Prototyp keine Munitionsbegrenzung.

## Nativen Linux-Export erzeugen

Die Exportvorlagen für die verwendete Godot-Version müssen installiert sein. In Godot lassen sie sich im Exportdialog über **Exportvorlagen verwalten** installieren. Danach:

```bash
./tools/build_linux.sh
./build/last-stick-standing.x86_64
```

Das Skript nutzt `GODOT_BIN`, `godot` oder `godot4` und erzeugt ein eigenständiges x86_64-Binary mit eingebetteter PCK-Datei. Exportierte Dateien liegen im ignorierten Verzeichnis `build/` und werden nicht versioniert.

## Tests

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
```

Der Testrunner lädt Menü und echte Spielszene und prüft unter anderem Standard- und umbelegte Eingaben, Speichern/Laden der Profile, beide Spielmodi, Bewegung, Slide und Blockrichtung, freie Zielvektoren, Waffen-Slots, Plattform-Sprünge, Loot, Rüstung, Nah- und Fernkampf, Granaten, Bot-Verhalten über eine längere Runde sowie die Siegbedingung.

## Inhalte erweitern

### Items und Waffen

1. Eine vorhandene Datei in `resources/items/` als Vorlage kopieren.
2. ID, Namen, Typ und Werte in der neuen `.tres`-Datei anpassen.
3. Die neue Ressource in `resources/items/catalog.tres` registrieren.
4. Für Loot die Item-ID und eine Position in `resources/levels/training_grounds.tres` eintragen.

Die Typen `MELEE`, `RANGED`, `ARMOR` und `GRENADE` verwenden vorhandene Verhaltenslogik. Ein grundlegend neuer Item-Typ benötigt zusätzlich eine eigene Regel in `BattleMatch`.

### Charaktere

In `resources/characters/` bestimmen `.tres`-Dateien Gesundheit, Tempo, Sprungkraft, Startwaffe und Farbe. Die Liste `character_definitions` der Hauptszene legt die teilnehmenden Charaktere fest. Die ersten Einträge erhalten entsprechend der Menü-Moduswahl lokale Eingaben, alle weiteren werden von Bots gesteuert.

### Level

In `resources/levels/` definieren `.tres`-Dateien Weltgröße, solide Rechtecke, Spawnpunkte sowie Item-IDs und Loot-Positionen. Die Listen `loot_item_ids` und `loot_positions` müssen gleich lang sein. Flache Rechtecke innerhalb der Welt werden als von unten passierbare Plattformen behandelt. Eine neue Level-Ressource kann über `level_definition` in der Hauptszene ausgewählt werden.

## Architektur und späterer Netzwerkbetrieb

`PlayerCommand` ist der einzige Eingabetyp für Menschen und Bots und lässt sich über `to_dict()` und `from_dict()` serialisieren. `LocalInputProvider` und `BotController` erzeugen diese Befehle. `InputSettings` verwaltet die persistenten Profile und übersetzt sie in Godot-`InputMap`-Aktionen; `GameSession` hält die Auswahl zwischen Menü und Spielszene. `BattleMatch.simulate()` führt die Befehle zentriert in der festen Physikrate von 60 Hz aus; die Kampfregeln lesen keine Tastatur direkt.

Für einen späteren host-autorativen LAN-/Online-Modus können Clients ihre serialisierten Befehle an einen Host senden. Der Host führt `BattleMatch.simulate()` aus und repliziert anschließend den Spielzustand. Netzwerktransport, Snapshots, Interpolation und Latenzbehandlung sind im Prototyp bewusst noch nicht enthalten; die vorhandene Trennung vermeidet aber, dass Eingabegeräte und Bots direkt in den Kampfregeln verdrahtet sind.

## Projektstruktur

- `scenes/`: Hauptmenü und Spielszene
- `scripts/core/`: Befehle, Eingaben, gespeicherte Steuerungsprofile und Sitzungsauswahl
- `scripts/data/`: Datenmodelle für Items, Charaktere und Level
- `scripts/`: Match-Regeln, Physik, Kamera und HUD
- `resources/`: editierbare Spielinhalte
- `tests/`: automatisierter GDScript-Testrunner
