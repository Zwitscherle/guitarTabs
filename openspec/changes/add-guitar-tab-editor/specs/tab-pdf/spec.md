# Spec Delta

## Purpose

Ein druckbares PDF erhält die musikalischen Angaben des Tabs auch bei langen oder dicht gesetzten Songs.

## ADDED Requirements

### Requirement: Vollständiges Druckbild
Die App MUST auf Android und Linux offline aus dem aktuellen Tab ein lokal speicherbares PDF mit Titel, Stimmung aller Saiten, Taktart, Originaltempo, sechs Saitenlinien je System, Taktgrenzen, Bünden, rhythmischen Werten, Pausen und Technikzeichen erzeugen.

#### Scenario: Ausgabe beim Üben
- **WHEN** ein Drop-D-Song mit 120 BPM bei 50 % Übungstempo mit Triolen, Fünferteilung, punktierter Note, Pause, Palm Mute, Hammer-on und Pull-off exportiert wird
- **THEN** zeigt die PDF-Datei Drop D, 120 BPM und alle genannten Zeichen und Dauern eindeutig zugeordnet ohne Wiedergabezeiger

### Requirement: Lesbare Seitenumbrüche
Das PDF MUST bei A4-Druck in Originalgröße mindestens 11 pt für Bundzahlen und 10 mm Seitenrand einhalten, Überlagerungen vermeiden und vollständige Systeme zusammenhalten.

#### Scenario: Dichte und lange Passage
- **WHEN** mehrere Seiten mit zweistelligen Bünden und ein für eine Zeile zu breiter Takt exportiert werden
- **THEN** wird der Takt an Zeitpositionen mit Fortsetzungszeichen umgebrochen und jeder Akkord bleibt vollständig zusammen
- **AND** alle Einträge erscheinen ohne Beschnitt und in musikalischer Reihenfolge
