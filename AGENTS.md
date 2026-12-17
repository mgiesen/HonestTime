# AGENTS.md

HonestTime: macOS-Menüleisten-App (AppKit + SwiftUI, macOS 26, Apple Silicon). Funktionen und Struktur: `README.md`.

## Befehle

- Bauen: `scripts/build.sh` (die `ld`-Warnungen zu fehlenden `CommandLineTools`-Suchpfaden sind harmlos)
- Testen: `scripts/test.sh` – nie nacktes `swift test`, sonst fehlt bei inkrementellen Builds das Swift-Testing-Makro-Plugin
- Starten: `scripts/run.sh` (beendet die laufende Instanz, baut, startet neu)

Vor Abschluss: Build und Tests grün, `README.md` bei geänderten Funktionen oder Struktur nachgezogen.

## Regeln

- Nur umsetzen, was angefordert ist: keine Extra-Features, keine externen Abhängigkeiten.
- Kein Xcode-Projekt anlegen; nur Swift Package Manager.
- Code, Kommentare, Commits auf Englisch; Doku und UI-Texte auf Deutsch.
- Produktprinzip: wenig Aufwand für den Nutzer, viel Output.
- Neue Logik in `Model/` bekommt Tests (Swift Testing, Dateien nur in temporären Verzeichnissen).

## Fallstricke

- **Kein `@State` und keine anderen SwiftUI-Makros**: Das Plugin fehlt in den Command Line Tools. Zustand in `@Observable`-Klassen, Änderungen über Store-Methoden (`Binding(get:set:)`).
- **Toolbar in jedem Bereich** des Fensters nötig (Element auf Fensterebene in `CockpitView`), sonst springen die Fensterknöpfe.
- **Tick-Reihenfolge** in `StatusItemController.refresh()` ist fachlich relevant: `Heartbeat` → Mitternachts-Teilung → Inaktivität → Anzeige.
- **Nutzerdaten**: Unlesbare Datendateien nie überschreiben (`JSONFile` legt sie beiseite). Formatänderungen müssen alte Dateien weiter lesen.

## Bewusste Entscheidungen

- Die Inaktivitätsmessung ist nicht abschaltbar und nicht editierbar, daher auch kein Import. Nichts hinzufügen, das das umgeht.
- Das Fenster heißt intern `Cockpit`; im UI taucht das Wort nicht auf (Menüeintrag: „HonestTime öffnen“).
- Design: Systemkomponenten im Liquid-Glass-Stil, Glas nur in Seitenleiste und Toolbar, Diagramme mit Swift Charts.
