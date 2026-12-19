# AGENTS.md

HonestTime: macOS-Menüleisten-App (AppKit + SwiftUI, macOS 26, Apple Silicon). Funktionen: `README.md`, Aufbau: Ordner unter `Sources/HonestTime/`.

## Befehle

- Bauen: `scripts/build.sh` (die `ld`-Warnungen zu fehlenden `CommandLineTools`-Suchpfaden sind harmlos)
- Testen: `scripts/test.sh` – nie nacktes `swift test`, sonst fehlt bei inkrementellen Builds das Swift-Testing-Makro-Plugin
- Starten: `scripts/run.sh` (beendet die laufende Instanz, baut, startet neu)
- Paketieren: `scripts/package.sh` (Release-Build als `build/HonestTime-<Version>.zip`)

Vor Abschluss: Build und Tests grün. `README.md` nur bei nutzerrelevanten Änderungen anpassen und kurz halten (keine Struktur- oder Detailbeschreibungen).

## Release

1. Version in `Resources/Info.plist` erhöhen (`CFBundleShortVersionString`, `CFBundleVersion`), committen, pushen.
2. `scripts/package.sh`, dann den ausgegebenen `gh release create`-Befehl ausführen.

Der Tag muss `v<CFBundleShortVersionString>` lauten: Die Update-Prüfung vergleicht ihn mit der laufenden Version.

## Regeln

- Nur umsetzen, was angefordert ist: keine Extra-Features, keine externen Abhängigkeiten.
- Kein Xcode-Projekt anlegen; nur Swift Package Manager.
- Code, Kommentare, Commits auf Englisch; Doku und UI-Texte auf Deutsch.
- Produktprinzip: wenig Aufwand für den Nutzer, viel Output.
- Neue Logik in `Model/` bekommt Tests (Swift Testing, Dateien nur in temporären Verzeichnissen).

## Fallstricke

- **Kein `@State` und keine anderen SwiftUI-Makros**: Das Plugin fehlt in den Command Line Tools. Zustand in `@Observable`-Klassen, Änderungen über Store-Methoden (`Binding(get:set:)`).
- **Hauptmenü** (`MainMenu`) nur mit Bearbeiten-Befehlen, sonst funktionieren ⌘C/⌘V in Textfeldern nicht. Kein „Beenden“ darin: ⌘Q würde die Rückfrage umgehen.
- **Toolbar in jedem Bereich** des Fensters nötig (Element auf Fensterebene in `CockpitView`), sonst springen die Fensterknöpfe.
- **Tick-Reihenfolge** in `StatusItemController.refresh()` ist fachlich relevant: `Heartbeat` → Mitternachts-Teilung → Inaktivität → Anzeige.
- **Nutzerdaten**: Unlesbare Datendateien nie überschreiben (`JSONFile` legt sie beiseite). Formatänderungen müssen alte Dateien weiter lesen.

## Bewusste Entscheidungen

- Die Inaktivitätsmessung ist nicht abschaltbar und nicht einzeln editier- oder löschbar, daher auch kein Import. Löschen nur als Teil von „Alle Daten entfernen“. Nichts hinzufügen, das das umgeht.
- Das Fenster heißt intern `Cockpit`; im UI taucht das Wort nicht auf (Menüeintrag: „HonestTime öffnen“).
- Die Update-Prüfung weist nur hin und öffnet die Release-Übersicht (feste Adresse, nichts aus der Antwort von GitHub). Kein Herunterladen oder Installieren, keine weiteren Netzwerkzugriffe. Ist sie in den Einstellungen ausgeschaltet, darf die App keinerlei Netzwerkverbindung herstellen.
- Die App ist nur ad hoc signiert (kein Apple-Entwicklerkonto), daher der Gatekeeper-Hinweis im `README.md`.
- Design: Systemkomponenten im Liquid-Glass-Stil, Glas nur in Seitenleiste und Toolbar, Diagramme mit Swift Charts.
