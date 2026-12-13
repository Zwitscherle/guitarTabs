# Spec Delta

## Purpose

Die Bibliothek verwaltet vollständige Song-Tabs auf dem jeweiligen Gerät ohne Netzwerkzugriff.

## ADDED Requirements

### Requirement: Lokale Songs
Die App MUST auf Android und Linux offline ohne Anmeldung Songs mit Titel anlegen, lokal speichern, auflisten, öffnen und aktualisieren können.

#### Scenario: Bearbeitung nach Neustart
- **WHEN** ein Song gespeichert, erneut geöffnet, umbenannt, bearbeitet und gespeichert wird und die App offline neu startet
- **THEN** enthält die Liste genau einen Eintrag für diesen Song mit neuem Titel
- **AND** beim Öffnen stimmen Stimmung, Taktart, Tempo, Takte, Unterteilungen, Bünde, Dauern, Pausen und Techniken mit dem letzten Speicherstand überein

#### Scenario: Speichern schlägt fehl
- **WHEN** das Speichern einer Änderung wegen Platzmangels scheitert
- **THEN** bleibt der letzte Speicherstand erhalten und die App zeigt den Fehler und hält den Entwurf für einen erneuten Versuch offen

### Requirement: Gezieltes Löschen
Die App MUST vor dem dauerhaften Löschen eines ausgewählten Songs eine Bestätigung einholen.

#### Scenario: Abbruch und Bestätigung
- **WHEN** bei zwei gleichnamigen Songs die Löschung des ersten abgebrochen wird
- **THEN** bleiben beide erhalten
- **WHEN** die Löschung des ersten anschließend bestätigt wird
- **THEN** ist nach Neustart nur der zweite dieser Songs vorhanden
