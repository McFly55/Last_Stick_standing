# Last Stick Standing

Ein erweiterbarer 2D-Battle-Royale-Prototyp für Linux, entwickelt mit Godot 4. Zwei Personen spielen lokal an einer Tastatur gegen einen Bot. Gesammelt werden Waffen, Rüstungen und Granaten; gewonnen hat der letzte überlebende Kämpfer.

## Enthalten im Prototyp

- Side-Scrolling-Level mit einer gemeinsamen, dynamischen Kamera und von unten passierbaren Plattformen
- zwei unabhängige lokale Tastaturbelegungen und ein Bot mit Loot- und Kampfverhalten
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

## Steuerung

| Aktion | Spieler 1 | Spieler 2 |
| --- | --- | --- |
| Bewegen | A / D | Pfeil links / rechts |
| Springen | W | Pfeil hoch |
| Angreifen | F | K |
| Waffe wechseln | Q | J |
| Granate werfen | G | L |

Loot wird bei Berührung automatisch aufgenommen. **R** startet eine neue Runde, **Esc** beendet das Spiel. Die Pistole hat im Prototyp keine Munitionsbegrenzung.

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

Der Testrunner lädt die echte Hauptszene und prüft unter anderem beide lokalen Eingaben, Bewegung und Plattform-Sprünge, Loot, Rüstung, Nah- und Fernkampf, Granaten, Bot-Verhalten über eine längere Runde sowie die Siegbedingung.

## Inhalte erweitern

### Items und Waffen

1. Eine vorhandene Datei in `resources/items/` als Vorlage kopieren.
2. ID, Namen, Typ und Werte in der neuen `.tres`-Datei anpassen.
3. Die neue Ressource in `resources/items/catalog.tres` registrieren.
4. Für Loot die Item-ID und eine Position in `resources/levels/training_grounds.tres` eintragen.

Die Typen `MELEE`, `RANGED`, `ARMOR` und `GRENADE` verwenden vorhandene Verhaltenslogik. Ein grundlegend neuer Item-Typ benötigt zusätzlich eine eigene Regel in `BattleMatch`.

### Charaktere

In `resources/characters/` bestimmen `.tres`-Dateien Gesundheit, Tempo, Sprungkraft, Startwaffe und Farbe. Die Liste `character_definitions` der Hauptszene legt die teilnehmenden Charaktere fest. Die ersten beiden Einträge erhalten lokale Eingaben, alle weiteren werden von Bots gesteuert.

### Level

In `resources/levels/` definieren `.tres`-Dateien Weltgröße, solide Rechtecke, Spawnpunkte sowie Item-IDs und Loot-Positionen. Die Listen `loot_item_ids` und `loot_positions` müssen gleich lang sein. Flache Rechtecke innerhalb der Welt werden als von unten passierbare Plattformen behandelt. Eine neue Level-Ressource kann über `level_definition` in der Hauptszene ausgewählt werden.

## Architektur und späterer Netzwerkbetrieb

`PlayerCommand` ist der einzige Eingabetyp für Menschen und Bots und lässt sich über `to_dict()` und `from_dict()` serialisieren. `LocalInputProvider` und `BotController` erzeugen diese Befehle. `BattleMatch.simulate()` führt sie zentriert in der festen Physikrate von 60 Hz aus; die Kampfregeln lesen keine Tastatur direkt.

Für einen späteren host-autorativen LAN-/Online-Modus können Clients ihre serialisierten Befehle an einen Host senden. Der Host führt `BattleMatch.simulate()` aus und repliziert anschließend den Spielzustand. Netzwerktransport, Snapshots, Interpolation und Latenzbehandlung sind im Prototyp bewusst noch nicht enthalten; die vorhandene Trennung vermeidet aber, dass Eingabegeräte und Bots direkt in den Kampfregeln verdrahtet sind.

## Projektstruktur

- `scenes/`: aufstartbare Hauptszene
- `scripts/core/`: Befehle und Eingaben von Mensch und Bot
- `scripts/data/`: Datenmodelle für Items, Charaktere und Level
- `scripts/`: Match-Regeln, Physik, Kamera und HUD
- `resources/`: editierbare Spielinhalte
- `tests/`: automatisierter GDScript-Testrunner
