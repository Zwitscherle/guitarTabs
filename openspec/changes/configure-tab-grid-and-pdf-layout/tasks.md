# Tasks

## 1. Songmodell und Speicherung

- [x] 1.1 Song- und Taktnenner sowie Rücksetzen in lib/song.dart ergänzen. In song_test.dart alle sieben Werte, ungültige Nenner, Kopieren, Einfügen und Entfernen von Takten prüfen.
- [x] 1.2 Gemeinsame exakte Rasterpositionen mit Schlagteilungs-Ausnahmen und vorhandenen Einsätzen berechnen. Für 4/4, 3/4 und 6/8 Grenzwerte, Triolen und Fünfergruppen testen und in playback_test.dart identische Wiedergabezeiten vor und nach Rasterwechsel prüfen.
- [x] 1.3 Songformat 3 in song_library.dart einführen und den Versionswechsel ohne Migration in README.md nennen. In storage_test.dart explizit gleiche sowie abweichende Taktwerte, freie Teilung und Vererbung nach Neustart prüfen.

## 2. Eingabe und Zählzeiten

- [x] 2.1 Die Positionsberechnung in tab_grid.dart und notation.dart anbinden. Achtel, grobe Raster, große freie Teilungen und editierbare Zwischenpositionen mit und ohne Zählzeiten in Widget- und Notationstests prüfen.
- [x] 2.2 In editor.dart Song- und Taktwahl, Schlagwahl und Rücksetzen einbauen. In widget_test.dart den Standard mit acht Spalten in 4/4, lokale Priorität, Auswahl nach Wechsel sowie unabhängige Notendauer und Teilungsschritt prüfen.
- [x] 2.3 README.md und bestehende Integrationsabläufe anpassen. Das Beispiel mit Songraster 1/8, Takt zwei auf 1/16 und einer Triole durchspielen und beide Ausnahmen zurücksetzen.

## 3. Gemeinsame Rhythmusdarstellung

- [x] 3.1 RhythmGlyph und drawRhythm für kopflose Zeichen und mittige Hälse anpassen. In notation_test.dart die Zeichenbefehle für ganze bis 64stel Werte, Balkengruppen, Fähnchen, Punktierungen und Pausen prüfen.
- [x] 3.2 Platzbedarf für Stimmen und Technikzeichen berücksichtigen. Einen Referenzlauf mit Akkord, Triolen und Haltebogen im Editor visuell prüfen und die Zeichen für lange Werte in README.md erklären.

## 4. PDF-Ausgabe

- [x] 4.1 Messung und Zeichnung in tab_pdf.dart auf gemeinsame skalierte Maße umstellen. In tab_pdf_test.dart sinkende Systemhöhe bei einfachen Takten, 11 pt Mindestschrift und Seitenränder prüfen.
- [x] 4.2 Zeilenbelegung nach Taktziel und Breite implementieren. Mit acht kurzen Takten die Ziele zwei und vier testen. Bei überbreiten Takten vollständige Akkorde, Fortsetzungen und identische Umbrüche beider Zählzeitvarianten prüfen.
- [x] 4.3 Skalierung und positives Taktziel im Exportdialog anbieten und in README.md dokumentieren. Mit Widgettests Startwerte, ungültige Eingaben, Abbruch und Übergabe an den Export prüfen.
- [x] 4.4 A4-Prüfstücke in allen Größen rendern und mit dem Editor vergleichen. Untere Balken, geschwungene Fähnchen, freie Flächen um Technikzeichen und Bogenenden an Seitenumbrüchen kontrollieren.

## 5. Gesamtprüfung

- [x] 5.1 flutter analyze und flutter test ausführen und alle Befunde beheben. Auf Android und Linux einen Song mit Ausnahmen speichern, wieder öffnen, abspielen und in zwei Layouts exportieren. Ergebnisse je Plattform festhalten.

## Prüfergebnisse vom 14.12.2026

- Flutter-Analyse ohne Befunde. Alle 37 Tests bestanden. Linux-Hot-Reload erfolgreich.
- Linux unter Wayland und Android im Emulator Medium_Phone bestanden jeweils alle drei regulären Integrationstests. Auf beiden Plattformen wurden die lokalen Ausnahmen gesetzt und zurückgesetzt, ein Song mit eigenem Taktraster gespeichert, wieder geöffnet und abgespielt sowie zwei PDF-Layouts in temporäre Dateien exportiert. Der optionale zweiminütige Synchronisationstest war deaktiviert.
- Die gerenderte Editoransicht zeigt die getrennten Akkordstimmen, Triole, Haltebogen und punktierte Achtel. Die A4-Prüfstücke wurden in allen drei Größen gerendert. Bei 60 % ergaben sich sechs Seiten, bei 75 und 100 % jeweils acht. Die Textgrenzen halten rund 12 mm Rand ein.
