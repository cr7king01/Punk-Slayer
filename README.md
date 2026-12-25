# NACHHALL

Storygetriebenes Souls-like Action-RPG in isometrischer Ansicht mit Roguelite-Struktur. Gekämpft wird nur mit Großschwertern, ergänzt durch Zauber. Projektname im Repository: Punk-Slayer.

**Stand: Etappe 1 von 11 (Kampfgefühl), wartet auf Spieltest.**

## Start

1. [Godot 4.8](https://godotengine.org/download/windows/) laden (Standardversion, nicht .NET), entpacken, starten
2. Im Projektmanager **Importieren** wählen und die Datei `project.godot` aus diesem Ordner öffnen
3. **F5** drücken

## Steuerung

| Aktion | Maus und Tastatur | Xbox-Controller |
|---|---|---|
| Laufen | WASD | linker Stick |
| Leichter Schlag (3er-Kombo) | Linksklick | RB |
| Schwerer Schlag (halten = aufladen) | Rechtsklick | RT |
| Dash | Leertaste | B |
| Block (halten) | Shift | LB |
| Parade | E | LT |
| Ziel erfassen | Tab oder Mausrad drücken | rechten Stick drücken |
| Testmenü | F1 | - |

Runa schlägt zum Mauszeiger, mit Controller in Stickrichtung, bei erfasstem Ziel immer zum Ziel. Ändern lässt sich das unter *Projekt > Projekteinstellungen > Eingabe-Zuordnung*.

Fünfmal schnell Shift öffnet in Windows die Einrastfunktion. Abschalten: *Windows-Einstellungen > Barrierefreiheit > Tastatur*.

## Was Etappe 1 enthält

- Testraum mit einem Gegner (Schlackenknecht, 3 Angriffe), der nach seinem Tod neu erscheint
- Bewegung, Ausdauer, Dash, Block mit Blockbruch, Parade, Eingabepuffer, Zielerfassung
- Schwert Erstguss: Kombo, aufladbarer schwerer Schlag, Glockenschlag bei gebrochener Haltung
- Zurückschlagen: Eigene Treffer holen verlorenes Leben teilweise zurück
- Hitstop, Kamerawackeln, Schwertspur, Funken, Druckwellen, Schadenszahlen, Platzhaltersounds
- Testmenü: unverwundbar, endlose Ausdauer, friedlicher Gegner, Zeitlupe, Haltung brechen, Raum zurücksetzen

## Balance

Alle Werte liegen in `data/` und lassen sich in Godot per Doppelklick im Inspektor ändern.

| Datei | Inhalt |
|---|---|
| `data/player_stats.tres` | Leben, Ausdauer, Dash, Block, Parade |
| `data/weapons/erstguss.tres` | Schläge, Schaden, Aufladen |
| `data/enemies/schlackenknecht.tres` | Leben, Haltung, Angriffe, Verhalten |

**Nicht im Designdokument festgelegt, also nur Vorschläge:** Schaden und Reichweite aller Schläge, aktive Phasen und Erholung, alle Gegnerwerte, Aufladebonus (x1,6 Schaden, x1,8 Haltung), Rückgewinnung (40 % des eigenen Schadens), Paradeschaden (45 Haltung), Blockwinkel, Taumelzeiten, Unverwundbarkeit nach Treffern (0,6 s). Eine Aktion braucht die volle Ausdauer, sonst passiert nichts.

## Ordner

| Ordner | Inhalt |
|---|---|
| `core/` | Schalter des Testmenüs, später Spielzustand und Speichern |
| `player/` | Runa: Eingabe, Zustandsautomat, Werte, Waffen |
| `combat/` | Schadensberechnung, Vitalwerte, Schlagablauf, Trefferprüfung |
| `enemies/` | Basisgegner, ein Ordner je Gegner |
| `rooms/` | Testraum |
| `vfx/` | Shader, Partikel, Kamera, Hitstop, Figurenanimation |
| `audio/` | Sounds und das Skript, das sie erzeugt |
| `ui/` | Anzeige, Testmenü |
| `data/` | alle Balancewerte |
| `tests/` | automatische Tests |
| `bosses/ upgrades/ spells/ story/ rpg/ hub/` | noch leer, für spätere Etappen |

Eingabe (`PlayerInput`), Spielerzustand (`Vitals`) und Schadensberechnung (`DamageResolver`) sind getrennt, damit Koop später möglich bleibt.

## Tests

In Godot `tests/test_runner.tscn` öffnen und **F6** drücken, das Ergebnis steht unten in der Ausgabe. Schneller geht es ohne Fenster:

```bash
godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

## Bekannte Lücken

- Controller, Bildrate und Klang sind nur im Code geprüft, nicht an echter Hardware
- Figuren bestehen aus einfachen Formen und werden per Code bewegt
- Es fehlen noch: Funken an Wänden, Bodenkrater, Musik, Optionen für Effektstärke
- Wodurch sich Resonanz auflädt, ist noch nicht festgelegt (nötig für das Finale der Schwerter)
- Die Tests melden beim Beenden nicht freigegebene Objekte, ohne Einfluss auf das Ergebnis

## Nächste Schritte

1. Spieltest und Feinabstimmung von Etappe 1
2. Etappe 2: Mana, 2 Zauber, beide Tränke, Anzeige

Vereinbart: Etappen 1 bis 5 ergeben zuerst ein kleines vollständiges Spiel, danach wird über den Rest entschieden.
