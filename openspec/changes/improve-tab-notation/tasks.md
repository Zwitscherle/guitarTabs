# Tasks

## 1. Songmodell und lokale Speicherung

- [x] 1.1 Ereignis-IDs und Haltebögen modellieren. Unit-Tests für gleiche Saite und Tonhöhe, direkte Nachbarschaft über Taktgrenzen und Entfernen ungültiger Bögen ergänzen.
- [x] 1.2 Slides, Bend mit Release, Vibrato, Dead Notes, Harmonics und Tapping modellieren. Mit Unit-Tests Parameter, gültige Zielnoten und das unabhängige Entfernen von Technikzeichen prüfen.
- [x] 1.3 Das Songformat erweitern und einen im neuen Format angelegten Beispielsong nach dem Speichern und Wiederöffnen vergleichen. Haltebögen und Technikzeichen nach App-Neustart nachweisen und den letzten Speicherstand bei Schreibfehlern prüfen.

## 2. Gemeinsames Notenbild

- [x] 2.1 Die aktuelle numerische Rhythmenbeschriftung durch ein gemeinsames Modell für Notenformen, Pausen, Balken und Platzierung ergänzen. Unit-Tests für ganze bis zweiunddreißigstel Werte, Punktierungen, Triolen, Fünferteilung und die Zuordnung unterschiedlicher Akkorddauern schreiben.
- [x] 2.2 Die Zählzeiten aus Taktart und Teilung ableiten. Ausrichtung für Viertel, Achtel, Sechzehntel, Triolen und 6/8 sowie das Verhalten bei freier Teilung mit exakten Positionen testen.

## 3. Editor

- [x] 3.1 Rhythmuszeichen und kleine `p.m.`-Markierungen unter dem Tab anzeigen. Widget-Tests für schmale und breite Ansichten müssen Pausen, zweistellige Bünde und ausbleibende Überlagerungen abdecken.
- [x] 3.2 Eingabe und Anzeige von Haltebögen und Technikzeichen anbinden. Im Editor eine Note über die Taktgrenze verbinden und nach Änderung der Zielnote den entfernten Bogen prüfen. Für alle neuen Technikzeichen Setzen, Ändern und Entfernen testen.
- [x] 3.3 Den unabhängigen Editor-Schalter für Zählzeiten anbinden und dokumentieren. Mit einem Widget-Test Sichtbarkeit, Ausrichtung, Neustart und einen unveränderten Songentwurf prüfen.
- [x] 3.4 Am Songtitel eine sichtbare Umbenennen-Aktion anbieten und dokumentieren. Mit Widget- und Speichertests Abbruch, leeren Titel, Aktualisierung desselben Songs und Bibliotheksanzeige nach einem Neustart prüfen.

## 4. Wiedergabe

- [x] 4.1 Verbundene Noten zu einem einzigen Anschlag zusammenfassen. Mit einem Mixertest eine über den Taktwechsel gehaltene Saite und einen gleichzeitigen Neuanschlag auf einer anderen Saite prüfen. Nach Entfernen des Bogens zwei getrennte Anschläge nachweisen.
- [x] 4.2 Lange gehaltene Töne mit einem tonhaltigen Sample-Abschnitt und Überblendung ausgeben. Mit einem kürzeren Eingangssample stabile Tonhöhe, Ausklingen am notierten Ende und die unveränderte Zeigerzeit bei 50 Prozent prüfen.

## 5. PDF

- [x] 5.1 Das gemeinsame Notenbild mit Rhythmus-, Pausen- und Technikzeichen als Vektor ausgeben. Eine Fixture wie die Vorlage mit Balken, gemischten Dauern und `p.m.` rendern und auf Ausrichtung und fehlende Positionsbrüche prüfen.
- [x] 5.2 Den separaten Export-Schalter für Zählzeiten anbinden und dokumentieren. Zwei PDFs mit unterschiedlicher Auswahl vergleichen und nachweisen, dass Editor-Einstellung, Rhythmus, Titel und Originaltempo korrekt bleiben.
- [x] 5.3 Umbrüche mit Fortsetzungsbögen setzen und ein dichtes A4-Test-PDF mit eingeschalteten Zählzeiten rasterisieren. Akkorde, beide Bogenenden, mindestens 11 pt große Bundnummern und mindestens 10 mm Seitenrand prüfen.

## 6. Integration

- [ ] 6.1 Auf Android und Linux einen Song im neuen Format anlegen, speichern und erneut öffnen. Den Song umbenennen, mit Haltebogen und Techniken bearbeiten, speichern, abspielen und mit beiden Zählzeitoptionen exportieren. Die App-Abläufe auf beiden Plattformen und die Ergebnisse von `flutter analyze` und `flutter test` festhalten.

## Prüfergebnisse

- Beide PDF-Varianten des Prüfstücks haben acht A4-Seiten mit identischer Notengeometrie, Titel und Originaltempo (120 BPM). Beim Rasterisieren mit 144 dpi wurden sieben vollständige Akkordspalten, 453 Bundnummern in 11 pt, mindestens 12 mm Seitenrand und beide Bogenenden an sechs Seitenwechseln geprüft.
- Flutter 3.47.4 mit dem vorhandenen Lockfile: `flutter analyze` meldete keine Befunde. Alle 28 Tests mit `flutter test` bestanden.
- Linux: Alle drei regulären nativen Integrationstests bestanden. Beim Notationsablauf wurden zwei Noten eingegeben, der Song gespeichert und erneut geöffnet, umbenannt, mit Haltebogen und Techniken bearbeitet, wieder gespeichert, abgespielt und mit beiden Zählzeitoptionen in lokale Dateien exportiert. Der Test verwendete einen virtuellen Audioausgang und ein Test-Dateiziel.
- Android: Der Integrationslauf steht aus. In der Testumgebung war nur Linux als Flutter-Ziel verfügbar.

## Workflow follow-up

- Vor dem Archivieren die Basis-Spezifikationen aus `add-guitar-tab-editor` in den Hauptspezifikationen verfügbar machen und anschließend die Delta-Validierung erneut prüfen.
