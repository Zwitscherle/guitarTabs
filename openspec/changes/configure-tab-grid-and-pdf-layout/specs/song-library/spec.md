# Spec Delta

## ADDED Requirements

### Requirement: Rasterwahl dauerhaft speichern
Die App MUST Songraster, ausdrücklich gesetzte Taktraster und freie Schlagteilungen getrennt speichern. Im aktuellen Format gilt bei fehlender Taktwahl das Songraster.

#### Scenario: Gleicher Wert mit unterschiedlicher Herkunft
- **WHEN** bei Songraster 1/8 Takt zwei ausdrücklich auf 1/8 gesetzt, Schlag drei dort fünffach geteilt, gespeichert, neu geöffnet und das Songraster auf 1/16 geändert wird
- **THEN** folgt Takt eins dem neuen Wert und Takt zwei bleibt bei 1/8 mit fünf Schritten auf Schlag drei
- **AND** nach Zurücksetzen beider Ausnahmen, Speichern und Neustart folgt der gesamte zweite Takt dem Songraster
