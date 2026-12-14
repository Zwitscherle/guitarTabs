# Spec Delta

## ADDED Requirements

### Requirement: Größe und Takte pro Zeile
Der PDF-Export MUST vor dem Speichern die Größe der Tabulatur und die gewünschte Anzahl Takte pro Zeile unabhängig einstellen lassen. Er setzt in Reihenfolge möglichst viele ganze Takte bis zum gewählten Ziel. Auf A4 gelten mindestens 11 pt für Bundzahlen und mindestens 10 mm Seitenrand.

#### Scenario: Zielzahl ändern
- **WHEN** acht kurze, bei gleicher Größe zu viert passende Takte mit Ziel zwei und danach vier exportiert werden
- **THEN** entstehen vier beziehungsweise zwei Tabulaturzeilen

#### Scenario: Kompakter Druck
- **WHEN** dieselben einfachen Takte bei identischer Zielzahl kompakt und in Originalgröße exportiert werden
- **THEN** sind im kompakten PDF die Saitenabstände und die Systemhöhe kleiner und die Bundzahlen mindestens 11 pt groß
- **AND** Eingaberaster, Editorgröße und Song bleiben unverändert

#### Scenario: Dichte Passage
- **WHEN** von vier gewünschten Takten nur die ersten drei mit allen Technikzeichen überlagerungsfrei passen
- **THEN** beginnt der vierte in der nächsten Zeile
- **AND** nur ein allein zu breiter Takt wird zwischen Einsatzpositionen mit Fortsetzungszeichen geteilt, wobei Akkorde zusammenbleiben

### Requirement: Kopflose Rhythmuszeichen im Druck
Das PDF MUST dieselben kopflosen Rhythmuszeichen wie der Editor unter den passenden Bundspalten darstellen. Die Zuordnung bleibt bei jeder Größe und über System- und Seitenwechsel hinweg erhalten.

#### Scenario: Vergleich mit dem Editor
- **WHEN** ein Lauf mit gebalkten Achteln und Sechzehnteln, einzelner punktierter Achtel, Pause und taktübergreifendem Haltebogen mit und ohne Zählzeiten exportiert wird
- **THEN** stimmen abwärts gerichtete Hälse, untere Balken, geschwungene Fähnchen, Punktierung, Pausen und Bogenfortsetzungen mit dem Editor überein
- **AND** keine Notenköpfe erscheinen und weder Technikzeichen noch Zählzeiten verdecken die Rhythmuszeichen
