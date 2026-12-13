# Spec Delta

## MODIFIED Requirements

### Requirement: Vollständiges Druckbild
Die App MUST auf Android und Linux offline aus dem aktuellen Tab ein lokal speicherbares PDF mit Titel, Stimmung aller Saiten, Taktart, Originaltempo, sechs Saitenlinien je System, Taktgrenzen, Bünden und Technikzeichen erzeugen. Noten- und Pausenzeichen stehen unter den Saitenlinien und sind zeitlich an den Bundnummern ausgerichtet. Die numerische Positionszeile und Notenwertbrüche entfallen.

#### Scenario: Ausgabe beim Üben
- **WHEN** ein Drop-D-Song mit 120 BPM bei 50 % Übungstempo mit Triolen, Fünferteilung, punktierter Note, Pause, Palm Mute, Hammer-on und Pull-off exportiert wird
- **THEN** zeigt die PDF-Datei Drop D, 120 BPM und alle genannten Zeichen und Dauern eindeutig zugeordnet ohne Wiedergabezeiger
- **AND** unter dem gedämpften Eintrag steht `p.m.` in kleiner Schrift

#### Scenario: Zeichen für weitere Spieltechniken
- **WHEN** ein Tab mit Slides, Bend mit Release, Vibrato, Dead Notes, Harmonics und Tapping exportiert wird
- **THEN** erscheinen die Technikzeichen mit derselben musikalischen Bedeutung und Zuordnung wie im Editor

## ADDED Requirements

### Requirement: Zählzeiten für den Export
Die PDF-Ausgabe MUST eine eigene Option für Zählzeiten unter der Rhythmuszeile anbieten und die Exportauswahl unabhängig vom Editor merken.

#### Scenario: Dasselbe Stück mit und ohne Zählzeiten
- **WHEN** derselbe 4/4-Tab mit Sechzehntelraster zuerst mit und danach ohne PDF-Zählzeiten exportiert wird
- **THEN** enthält die erste Datei die passend ausgerichteten Zählzeiten einschließlich `1 e + a` und die zweite Datei keine Zählzeitenzeile
- **AND** Rhythmus- und Technikzeichen bleiben in beiden Dateien vollständig sichtbar und die Editor-Einstellung bleibt gleich

### Requirement: Haltebögen bei Umbrüchen
Das PDF MUST Haltebögen auch an System- und Seitenumbrüchen verständlich fortführen. Rhythmus- und Technikzeichen müssen ihren Noten zugeordnet bleiben und dürfen sich mit Zählzeiten, Saiten oder Bundzahlen nicht überlagern.

#### Scenario: Haltebogen über zwei Seiten
- **WHEN** zwei verbundene Zeitpositionen auf verschiedenen A4-Seiten liegen und Zählzeiten eingeschaltet sind
- **THEN** markiert ein ausgehender Haltebogen das Ende des ersten Systems und ein eingehender Haltebogen die Fortsetzung im nächsten
- **AND** alle Bundzahlen bleiben beim Druck in Originalgröße mindestens 11 pt groß und die bestehenden Seitenränder von mindestens 10 mm bleiben erhalten
