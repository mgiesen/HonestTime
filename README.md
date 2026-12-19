# HonestTime

Schlanke macOS-Menüleisten-App, die ehrlich erfasst, wie viel du arbeitest.

## Funktionen

- Menüleiste zeigt die heutige Arbeitszeit. Klick öffnet das Menü, ⌥-Klick startet oder unterbricht eine Arbeitsphase.
- Übersicht mit Tag, Woche, Monat, Soll-Erreichung, Wochendiagramm und Tagesverlauf. Arbeitsphasen lassen sich bearbeiten.
- Inaktivität wird immer gemessen (ab 5 Minuten ohne Eingabe) und neben der Arbeitszeit ausgewiesen. Nicht abschaltbar.
- Optional: Rückfrage bei 10 Minuten Inaktivität, ob die Arbeitsphase rückwirkend enden soll.
- Absturz, Herunterfahren oder leerer Akku: Eine offene Arbeitsphase endet beim letzten Lebenszeichen der App.
- Einstellungen: Start beim Anmelden, Wochenarbeitszeit, Menüleisten-Symbol (auch eigenes SVG), Arbeitslinks im Menü, Hinweis auf neue Versionen, Excel-Export, alle Daten entfernen.
- Neue Versionen: HonestTime fragt beim Start und danach einmal täglich bei GitHub nach. Gibt es eine neuere Version, öffnet ein Klick im Menü oder unter „Über“ die Release-Übersicht. In den Einstellungen abschaltbar, dann arbeitet HonestTime vollständig offline.
- Über: Version, Update-Status und Link zum Quellcode.

## Installation

Voraussetzung: Mac mit Apple Silicon, macOS 26 oder neuer.

1. `HonestTime-x.y.z.zip` aus dem [neuesten Release](https://github.com/mgiesen/HonestTime/releases/latest) laden und entpacken.
2. `HonestTime.app` in den Ordner „Programme“ ziehen und öffnen.
3. Beim ersten Start blockiert macOS die App, weil sie nicht von Apple beglaubigt ist. Freigeben unter Systemeinstellungen → Datenschutz & Sicherheit → „Dennoch öffnen“, oder im Terminal mit `xattr -dr com.apple.quarantine /Applications/HonestTime.app`.

Aktualisieren: neue Version laden und die alte App ersetzen (Schritt 3 wiederholen). Die Daten bleiben erhalten.

## Entwicklung

Benötigt nur die Command Line Tools (`xcode-select --install`), kein Xcode.

```sh
scripts/run.sh       # bauen und (neu) starten
scripts/test.sh      # Tests
scripts/build.sh     # Release-Build nach build/HonestTime.app
scripts/package.sh   # Release-Build als build/HonestTime-<Version>.zip
```

In VS Code stehen dieselben Befehle als Tasks bereit. Hinweise für Coding Agents: `AGENTS.md`.

App-Icon: `Resources/AppIcon.png`, erzeugt mit `swift scripts/render-app-icon.swift Resources/AppIcon.png`; `build.sh` macht daraus die `.icns`.

## Lizenz

MIT, siehe `LICENSE`.

## Daten

Alles bleibt lokal auf dem Mac: `~/Library/Application Support/HonestTime/` (Arbeitsphasen, Inaktivität als JSON) und die App-Einstellungen in `UserDefaults`. Die einzige Netzwerkverbindung ist die Frage nach der neuesten Version bei GitHub; dabei werden keine Daten übertragen. Sie lässt sich in den Einstellungen abschalten.
