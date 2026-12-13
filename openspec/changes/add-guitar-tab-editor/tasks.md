# Tasks

## 1. Flutter und Plattformen

- [x] 1.1 Flutter-Projekt für Android und Linux anlegen und die Startansicht auf beiden Plattformen öffnen.
- [x] 1.2 Komponenten für SQLite, Audio mit Positionsrückmeldung, PDF und Dateiauswahl auswählen und mit einem lokalen Schreib-, Ton- und Exporttest auf beiden Zielen prüfen.
- [ ] 1.3 Mit einem einfachen Audiopuls und sichtbaren Markierungen die Synchronität nach 120 Sekunden messen und maximal 50 ms Abweichung auf beiden Zielen belegen.

## 2. Songmodell

- [x] 2.1 Sechs Saiten, Takte, Bünde, Pausen und Bruchrechnung modellieren. Mit Unit-Tests 3/4, 4/4, Punktierung, Triolen und fünf sowie sieben Schritte je Schlag exakt prüfen.
- [x] 2.2 Änderungen samt Überlauf- und Konfliktprüfung implementieren. Tests müssen Akkorde zulassen und ungültige Änderungen ohne Datenverlust ablehnen.
- [x] 2.3 Palm Mute und Legato-Verbindungen modellieren und mit der Folge 5–7–5 einschließlich Löschen des mittleren Tons testen.

## 3. Lokale Bibliothek

- [x] 3.1 Versioniertes Songformat und SQLite-Repository erstellen. Vollständigen Beispielsong nach erneutem Datenbanköffnen vergleichen und unbekannte Versionen sowie Schreibfehler testen.
- [x] 3.2 Liste, Neuanlage, Öffnen, Speichern und Löschdialog umsetzen. Widget-Tests für Umbenennen, gleichnamige Songs, Abbruch, Bestätigung und erneutes Speichern nach Fehler ergänzen.

## 4. Tab-Editor

- [x] 4.1 Songkopf, Stimmung, Taktart und Tempo anbinden. Drop D und unveränderte Bundwerte im Widget-Test nachweisen.
- [x] 4.2 Scrollbare Saitenansicht, Taktverwaltung und Eingabe für Bünde, Akkorde und Pausen erstellen. Touch und Maus bei schmaler und breiter Ansicht testen.
- [x] 4.3 Dauer, Punktierung und freie Schlagteilung einschließlich Triolen anbieten. Das gemischte Beispiel aus tab-editing nachstellen und die Ablehnung eines Taktüberlaufs prüfen.
- [x] 4.4 Technikwerkzeuge und Zeichen ergänzen. Darstellung und Entfernen von P.M., H und P mit Widget-Tests prüfen.

## 5. Wiedergabe

- [x] 5.1 Gitarrenklänge mit dokumentierten Nutzungsrechten bündeln und mehrstimmig abspielen. Drop-D-Akkord E2/A2 und anschließende Stille offline prüfen.
- [x] 5.2 Ereignisse aus absoluten Zeitpositionen planen. 50, 100 und 125 Prozent bei 120 BPM mit simulierter Uhr auf 1000, 500 und 400 ms pro Viertel testen.
- [x] 5.3 Zeiger, automatisches Scrollen und Transport anbinden. Pause, Fortsetzen, Stopp, Songende und Wechsel während eines gehaltenen Tons ohne Tonhöhensprung oder erneuten Anschlag testen.

## 6. PDF-Ausgabe

- [x] 6.1 Vektorsatz mit Songkopf und Rhythmus- und Technikzeichen implementieren. Export bei halbem Übungstempo mit dem Originaltempo und allen Einträgen des Beispielsongs vergleichen.
- [ ] 6.2 Umbrüche und lokale Dateiauswahl umsetzen. Mehrseitige Datei auf beiden Plattformen öffnen und A4-Probedruck mit zweistelligen Bünden auf 11 pt Mindestgröße, 10 mm Rand und vollständige Akkorde prüfen.

## 7. Integration

- [x] 7.1 Android und Linux offline mit demselben Beispielsong vom Anlegen über Neustart, Bearbeiten, Wiedergabe und Export bis zum Löschen prüfen. Synchronität am Beginn von Takt 61 messen und Ergebnisse protokollieren.
- [x] 7.2 Web mit denselben Komponenten prüfen. Bei geringem Konfigurationsaufwand Web aktivieren und Speicherung, Klang und PDF im Browser testen, andernfalls den konkreten Zusatzaufwand dokumentieren.
- [x] 7.3 Gesamte App mit flutter analyze und flutter test prüfen und Fehler bis zum erfolgreichen Durchlauf beheben.
