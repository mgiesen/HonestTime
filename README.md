# HonestTime

Schlanke macOS-Menüleisten-App für Apple Silicon zur ehrlichen Erfassung der Arbeitszeit. Gebaut ohne Xcode-IDE: Swift Package Manager plus Shell-Skripte, entwickelt in VS Code.

## Grundidee

Keep it simple: wenig Input, viel Output. Arbeitsphasen werden mit einem ⌥-Klick auf das Menüleisten-Icon (oder über das Menü) gestartet und gestoppt. Unterbrechungen (z. B. Essen) zählen nicht als Arbeitszeit. Die App summiert alle Arbeitsphasen pro Tag, Woche und Monat.

HonestTime ist ehrlich: Die Aktivität am Mac wird dauerhaft gemessen. Inaktive Zeit innerhalb von Arbeitsphasen wird neben der Arbeitszeit ausgewiesen, auch als Anteil in %. Diese Messung lässt sich weder abschalten noch bearbeiten.

## Funktionen (aktueller Stand)

### Menüleiste

- Symbol (Standard: Aktenkoffer, wählbar in den Einstellungen) mit der **Arbeitszeit des heutigen Tages** (`HH:MM`, wahlweise `HH:MM:SS`), kein Dock-Icon.
- Die Zeit zählt innerhalb eines Tages nur nach oben und beginnt um 00:00 Uhr wieder bei null. Eine über Mitternacht laufende Arbeitsphase wird automatisch an der Tagesgrenze geteilt.
- **Klick** (links oder rechts): öffnet sofort das Menü.
- **⌥-Klick** (Option + Klick): Arbeitsphase starten bzw. unterbrechen.
- **Menü**:
  - *Arbeitsphase fortsetzen* / *Arbeitsphase unterbrechen* (jeweils nur der passende Eintrag ist aktiv)
  - Arbeitslinks aus den Einstellungen (abgetrennt, nur wenn vorhanden); ein Klick öffnet den Link im Standardbrowser
  - *HonestTime öffnen*: öffnet das App-Fenster
  - *HonestTime beenden* (⌘Q, abgetrennt): beendet die App nach Bestätigung (*Abbrechen* ist vorausgewählt). Eine laufende Arbeitsphase wird dabei beendet.

### App-Fenster

Ein Fenster im aktuellen macOS-Design (Liquid Glass) mit Seitenleiste (Übersicht, Einstellungen).

In der Toolbar steht in jedem Bereich ganz rechts der Knopf **Fortsetzen** (▶︎, hervorgehoben) bzw. **Unterbrechen** (⏸) zum Starten und Stoppen der Arbeitsphase.


- **Übersicht**:
  - Oben: Gesamtzeit, erreichtes Soll (in % mit Fortschrittsbalken) und längste Arbeitsphase ohne Unterbrechung für heute, diese Woche und diesen Monat.
  - Darunter die Inspektion Tag für Tag:
    - Navigation direkt am Wochendiagramm (‹ *Heute* › als Steuergruppe) oder per Klick auf einen Balken.
    - Wochendiagramm (Swift Charts) mit den Tagessummen der Kalenderwoche und gestrichelter Soll-Linie (tägliche Arbeitszeit).
    - Kennzahlen des Tages: Gesamt mit erreichtem Soll, längste Arbeitsphase, Anzahl Arbeitsphasen, Inaktivität (% und Zeit).
    - Tagesverlauf als Zeitleiste: Arbeitsphasen als Balken, Lücken = Unterbrechungen, inaktive Zeit orange markiert.
    - Liste der Arbeitsphasen mit Dauer und inaktiver Zeit (orange). Standardmäßig nur Ansicht; erst nach Klick auf *Bearbeiten* sind Beginn und Ende editierbar und Phasen per Papierkorb löschbar. *Fertig* oder ein Tageswechsel beendet die Bearbeitung.
- **Einstellungen**:
  - *Wochenarbeitszeit* (Standard 40 h, in Schritten von 0,5 h); daraus wird das tägliche Soll berechnet, siehe unten.
  - *Menüleiste → Sekunden anzeigen* (Standard: aus, dann `HH:MM` auf Minuten gerundet; an: `HH:MM:SS`).
  - *Menüleiste → Symbol*: Aktenkoffer (Standard), Stoppuhr oder eigenes SVG. Das SVG wird geprüft und nach `~/Library/Application Support/HonestTime/menu-bar-icon.svg` kopiert; es wird auf 18 pt Höhe skaliert (sehr breite SVGs auf höchstens 36 pt Breite, Seitenverhältnis bleibt erhalten) und als Vorlagebild automatisch an die Menüleiste angepasst. Zurück zum Standard durch Auswahl von Aktenkoffer oder Stoppuhr; das eigene SVG bleibt gespeichert.
  - *Unterbrechungen automatisch erkennen* (standardmäßig aus), siehe unten.
  - Arbeitslinks (Bezeichnung + Adresse) anlegen, bearbeiten, löschen. Fehlt in der Adresse das Schema, wird `https://` angenommen.
  - *Alle Daten exportieren …*: Excel-Datei (`.xlsx`), siehe unten.

### Datenexport

Exportiert die gesamte Datenbasis als Excel-Datei zur eigenen Auswertung. Datum, Uhrzeiten und Dauern sind echte Excel-Werte (rechenbar), jede Tabelle hat Filter und eine fixierte Kopfzeile.

| Tabellenblatt | Inhalt |
|---|---|
| Arbeitsphasen | Datum, Beginn, Ende (oder „läuft“), Dauer, davon inaktiv (gezählt in 5-min-Blöcken) |
| Inaktivität | Alle gemessenen Zeiträume ohne Eingabe ab 5 min (Beginn, Ende, Dauer), ungerundet |
| Info | Exportzeitpunkt, Wochenarbeitszeit, tägliches Soll, Erläuterungen |

Einen Import gibt es bewusst nicht: Die Inaktivität ist nicht editierbar, ein Rückweg über Excel würde das umgehen.

### Soll-Arbeitszeit

- Tägliches Soll = Wochenarbeitszeit ÷ 5 (Montag bis Freitag). Wochenendtage (laut Regionseinstellung von macOS) haben kein Soll.
- Soll für Woche und Monat = tägliches Soll × Arbeitstage im ganzen Zeitraum. Die Prozentangabe zeigt also den Fortschritt auf das Soll des gesamten Zeitraums.
- Feiertage und Urlaub werden nicht berücksichtigt.

### Inaktivität messen (immer aktiv)

- HonestTime erfasst dauerhaft, auch ohne laufende Arbeitsphase, jede durchgehende Inaktivität (keine Eingabe über Tastatur, Maus, Trackpad) ab 5 Minuten. Ruhezustand (Mac zugeklappt) zählt als inaktiv.
- Gezählt wird nur Inaktivität **innerhalb von Arbeitsphasen**, und zwar in vollen 5-Minuten-Blöcken, gleitend: 13 Minuten Inaktivität zählen als 10 Minuten, 4 Minuten gar nicht.
- Inaktivität in % = gezählte inaktive Zeit / Arbeitszeit.
- Die Messung ist nicht abschaltbar, die Daten sind nicht editierbar. Werden Arbeitsphasen bearbeitet oder gelöscht, ändert sich nur die Zuordnung, nicht die gemessene Inaktivität.
- Läuft HonestTime nicht, wird nichts gemessen.

### Absturz, Herunterfahren, Stromausfall

HonestTime speichert bei jedem Tick (jede Sekunde) einen Zeitstempel. Liegt der letzte Tick beim nächsten Tick mehr als 60 Sekunden zurück und ist eine Arbeitsphase offen, endet sie rückwirkend beim letzten Tick: Zeit, in der HonestTime nicht lief, zählt nicht als Arbeit.

- Die 60 Sekunden Toleranz fangen Verzögerungen ab, mit denen macOS Timer von Hintergrund-Apps bündelt (App Nap). Die Phase endet trotzdem sekundengenau beim letzten Tick.
- Ruhezustand ist kein Ausfall: Wacht derselbe Prozess wieder auf, läuft die Phase weiter (die Zeit zählt als Inaktivität). Startet HonestTime dagegen neu, nachdem der Mac im Ruhezustand war (Neustart, leerer Akku), wird die Phase wie bei einem Absturz beendet.

### Unterbrechungen automatisch erkennen

Ist die Einstellung aktiv und gibt es während einer laufenden Arbeitsphase **10 Minuten** lang keine Eingabe (Tastatur, Maus, Trackpad), erscheint am Menüleisten-Icon ein Popover: *„Seit XX:XX Uhr gab es keine Eingabe am Mac. Wurde die Arbeitsphase ab XX:XX Uhr unterbrochen?“*

- **Ja**: Die Arbeitsphase endet rückwirkend zum Zeitpunkt der letzten Eingabe.
- **Nein**: Die Arbeitsphase gilt als durchgehend gelaufen und läuft weiter (z. B. Telefonat).

Bis zur Antwort läuft die Zeit weiter. Auch Ruhezustand (Mac zugeklappt) wird erkannt: Maßgeblich ist dann die letzte Eingabe vor dem Ruhezustand. Die Leerlaufzeit wird über `CGEventSource` gelesen, eine Bedienungshilfen-Berechtigung ist nicht nötig.

Alle Zeiten werden sekundengenau gemessen und gespeichert. Das App-Fenster zeigt `HH:MM:SS`. Auf Minuten gerundet (`HH:MM`) sind die Menüleiste (Platz; Sekunden einstellbar) und die Inaktivität in den Kacheln.

### Datenspeicherung

| Daten | Ort |
|---|---|
| Arbeitsphasen | `~/Library/Application Support/HonestTime/work-phases.json` (lesbares JSON) |
| Inaktivität | `~/Library/Application Support/HonestTime/inactivity.json` (lesbares JSON, nur ≥ 5 min) |
| Arbeitslinks, Einstellungen | `UserDefaults` (Domain = Bundle-ID) |
| Eigenes Menüleisten-Symbol | `~/Library/Application Support/HonestTime/menu-bar-icon.svg` |
| Letzter Tick (Ausfall-Erkennung) | `~/Library/Application Support/HonestTime/heartbeat.json` |

Ist eine JSON-Datei nicht lesbar, wird sie als `<name>.unreadable-<Zeitstempel>.json` beiseitegelegt statt überschrieben.

## Voraussetzungen

- Mac mit Apple Silicon, macOS 26 (Tahoe) oder neuer
- Command Line Tools (kein vollständiges Xcode nötig): `xcode-select --install`
- Optional: VS Code mit der Erweiterung *Swift* (`swiftlang.swift-vscode`), wird beim Öffnen des Ordners vorgeschlagen

## Bauen und starten

| Zweck | Terminal | VS Code (*Tasks: Run Task*) |
|---|---|---|
| App bauen (`build/HonestTime.app`) | `scripts/build.sh` | *Build App* (Standard-Build, `Cmd+Shift+B`) |
| Tests ausführen | `scripts/test.sh` | *Test* |
| Bauen, alte Instanz beenden, neu starten | `scripts/run.sh` | *Run App* |
| App beenden | `pkill -x HonestTime` | *Quit App* |

`build.sh` baut standardmäßig `release`, `run.sh` standardmäßig `debug`. Beide nehmen `debug` oder `release` als Argument.

Beenden im Alltag über *HonestTime beenden* im Menü. `pkill` bzw. die Task *Quit App* beenden ohne Rückfrage (nur für die Entwicklung). Wird die App innerhalb von 60 Sekunden neu gestartet (wie bei `scripts/run.sh`), läuft eine offene Arbeitsphase weiter; danach endet sie beim letzten Tick.

## Projektstruktur

```
Package.swift                         Swift-Package-Definition (App + Tests, macOS 26)
Sources/HonestTime/
  main.swift                          Einstiegspunkt, startet NSApplication
  AppDelegate.swift                   App-Lebenszyklus, erzeugt AppStores und Menüleisten-Controller
  Model/                              Daten und Logik, ohne UI
    AppStores.swift                   Container aller Stores (einmal beim Start erzeugt)
    WorkPhase.swift                   Arbeitsphase (Beginn, Ende)
    WorkPhaseStore.swift              Arbeitsphasen: Start/Stopp, Bearbeiten, Auswertung, JSON-Speicherung
    InactivityLog.swift               Gemessene Inaktivität (nicht editierbar), Zählung in 5-min-Blöcken
    Heartbeat.swift                   Tick-Zeitstempel, erkennt Absturz/Herunterfahren/Stromausfall
    WorkTarget.swift                  Soll-Arbeitszeit aus der Wochenarbeitszeit
    WorkLink.swift                    Arbeitslink (Bezeichnung, Adresse)
    WorkLinkStore.swift               Arbeitslinks, Speicherung in UserDefaults
    AppSettings.swift                 Einstellungen (UserDefaults)
    MenuBarIcon.swift                 Wählbare Menüleisten-Symbole
    JSONFile.swift                    Gemeinsames Lesen/Schreiben der JSON-Dateien
    Calendar+Intervals.swift          Tag/Woche/Monat als Zeitraum, nächste Mitternacht
    DurationFormat.swift              Anzeigeformate: HH:MM:SS, HH:MM, %, Soll-Erreichung
  Export/
    XLSXWriter.swift                  Schreibt .xlsx ohne Fremdbibliothek (Packen mit dem System-Tool ditto)
    DataExport.swift                  Inhalt des Exports (Tabellenblätter)
  Services/
    ActivityMonitor.swift             Liest die System-Leerlaufzeit, schreibt ins InactivityLog
    CustomMenuBarIcon.swift           Eigenes SVG prüfen, speichern, als Menüleisten-Bild laden
  MenuBar/
    StatusItemController.swift        Menüleisten-Icon, Klick-Logik, Menü, Sekundentakt (Tick: Heartbeat, Mitternacht, Inaktivität, Anzeige)
    InactivityPromptController.swift  Rückfrage-Popover bei vermuteter Unterbrechung
  Cockpit/                            App-Fenster (intern „Cockpit“, für Nutzer „HonestTime öffnen“)
    CockpitWindowController.swift     Fenster (AppKit), SwiftUI-Toolbar/Titel über Scene-Bridging
    CockpitModel.swift                UI-Zustand: gewählter Bereich, Seitenleiste
    CockpitView.swift                 Seitenleiste + Detailbereich, dauerhafte Toolbar
    CockpitComponents.swift           Gemeinsame Bausteine (Kachel, Kachel-Raster, Karte, Kartenüberschrift)
    WorkPhaseToggleButton.swift       Toolbar-Knopf Fortsetzen/Unterbrechen
    SettingsView.swift                Bereich Einstellungen
    DataExportPanel.swift             Speichern-Dialog für den Export
    CustomIconPanel.swift             Dateiauswahl für das eigene SVG
    Overview/                         Bereich Übersicht
      OverviewView.swift              Aufbau und Toolbar
      PeriodTiles.swift               Kacheln Heute / Woche / Monat mit Soll-Erreichung
      DayInspectorModel.swift         UI-Zustand: gewählter Tag, Bearbeitungsmodus
      WeekChartCard.swift             Wochendiagramm (Swift Charts) mit Soll-Linie und Tagesnavigation
      DaySummaryTiles.swift           Kennzahlen des Tages
      DayTimelineCard.swift           Tagesverlauf mit Inaktivität (Swift Charts)
      PhaseListCard.swift             Liste der Arbeitsphasen (Ansicht / Bearbeiten)
Tests/HonestTimeTests/                Tests (Swift Testing) für Model-Logik und Formate
Resources/Info.plist                  Bundle-Metadaten (LSUIElement = keine Dock-Anzeige)
scripts/build.sh                      Baut und verpackt die .app, signiert ad hoc
scripts/run.sh                        Baut und startet die App neu
scripts/test.sh                       Führt die Tests aus (mit Plugin-Pfad für Swift Testing)
.vscode/                              Tasks (Build, Test, Run, Quit) und empfohlene Erweiterung
```

## Offene Punkte

- `CFBundleIdentifier` in `Resources/Info.plist` ist ein Platzhalter (`com.example.HonestTime`) und sollte auf eine eigene ID geändert werden. Achtung: Eine Änderung wechselt die `UserDefaults`-Domain, bestehende Arbeitslinks und Einstellungen wären dann nicht mehr sichtbar.
