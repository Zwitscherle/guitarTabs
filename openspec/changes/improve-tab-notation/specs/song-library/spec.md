# Spec Delta

## MODIFIED Requirements

### Requirement: Lokale Songs
Die App MUST auf Android und Linux offline ohne Anmeldung Songs mit Titel anlegen, lokal speichern, auflisten, öffnen und aktualisieren können. Bei einem geöffneten Song MUST die Umbenennung über eine sichtbare Aktion am Titel erreichbar sein.

#### Scenario: Bearbeitung nach Neustart
- **WHEN** ein Song im aktuellen Format angelegt, gespeichert, erneut geöffnet, umbenannt und bearbeitet wird und die App nach dem Speichern offline neu startet
- **THEN** enthält die Liste genau einen Eintrag für diesen Song mit neuem Titel
- **AND** beim Öffnen stimmen Stimmung, Taktart, Tempo, Takte, Unterteilungen, Bünde, Dauern, Pausen und Techniken mit dem letzten Speicherstand überein

#### Scenario: Speichern schlägt fehl
- **WHEN** das Speichern einer Änderung wegen Platzmangels scheitert
- **THEN** bleibt der letzte Speicherstand erhalten und die App zeigt den Fehler und hält den Entwurf für einen erneuten Versuch offen

#### Scenario: Direkte Umbenennung
- **WHEN** ein im aktuellen Format gespeicherter Song über die Aktion am Titel umbenannt und gespeichert wird
- **THEN** erscheint der neue Name im Editor, in der Bibliothek und in anschließend exportierten PDFs
- **AND** die ID, der musikalische Inhalt und andere Songs mit demselben Namen bleiben erhalten

#### Scenario: Ungültiger oder verworfener Titel
- **WHEN** ein leerer Titel eingegeben oder der Dialog abgebrochen wird
- **THEN** behält der Song den vorherigen Titel

## ADDED Requirements

### Requirement: Technikdaten dauerhaft speichern
Die App MUST Technikzeichen und Haltebögen im aktuellen Songformat speichern und nach einem Neustart wieder laden können.

#### Scenario: Gespeicherter Song mit Techniken
- **WHEN** ein Song mit Palm Mute, Hammer-on, Pull-off, einer Pause, einem taktübergreifenden Haltebogen und Vibrato im aktuellen Format gespeichert wird
- **THEN** sind nach einem Neustart alle Einträge mit ihren musikalischen Positionen und Verbindungen wieder vorhanden
- **AND** Palm Mute erscheint als `p.m.`
