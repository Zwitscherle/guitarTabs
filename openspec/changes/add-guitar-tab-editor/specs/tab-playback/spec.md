# Spec Delta

## Purpose

Die Wiedergabe macht den aktuellen Tab hörbar und zeigt beim Üben die musikalische Position.

## ADDED Requirements

### Requirement: Gitarrenklang
Die App MUST offline aus dem aktuellen Tab gezupfte Gitarrentöne gemäß Leerton plus Bund in Halbtönen erzeugen und dabei Akkorde, Notendauern und Pausen berücksichtigen.

#### Scenario: Drop D mit Akkord
- **WHEN** bei Drop D die beiden tiefsten Saiten gleichzeitig mit Bund 2 und 0 für ein Viertel vor einer Viertelpause erklingen
- **THEN** starten E2 und A2 gemeinsam und während der Pause verstummen die Saiten

### Requirement: Laufender Zeiger
Die App MUST beim Abspielen die Position auch über Pausen und Taktwechsel sichtbar mitführen, bei Pause Ton und Zeiger anhalten, an gleicher Stelle fortsetzen und bei Stopp zum Anfang zurückkehren.

#### Scenario: Langer Song
- **WHEN** ein Song bei 120 BPM und 100 % über 60 vollständige 4/4-Takte läuft
- **THEN** ist nach 120 Sekunden Spielzeit der Beginn von Takt 61 sichtbar und der Zeiger weicht höchstens 50 ms vom hörbaren Einsatz ab

#### Scenario: Pause und Stopp
- **WHEN** die Wiedergabe mitten im zweiten Takt pausiert wird
- **THEN** bleibt der Zeiger dort stehen und der Ton verstummt
- **WHEN** die Wiedergabe fortgesetzt und anschließend gestoppt wird
- **THEN** läuft sie ab der pausierten Position weiter und endet beim Stopp lautlos am Songanfang

### Requirement: Prozentuales Übungstempo
Die App MUST die Geschwindigkeit ausgehend von 100 % auch während der Wiedergabe prozentual senken und erhöhen können, ohne Positionssprung, Tonhöhenänderung oder Änderung des gespeicherten Tempos.

#### Scenario: Langsam und schnell üben
- **WHEN** bei 120 BPM am Schlaganfang auf 50 % und später auf 125 % gewechselt wird
- **THEN** dauern Viertel zunächst 1000 ms und danach 400 ms für Ton und Zeiger
- **AND** bei Rückkehr zu 100 % dauern sie wieder 500 ms
