# Spec Delta

## ADDED Requirements

### Requirement: Grundraster in Notenwerten
Der Editor MUST für den Song und separat für den ausgewählten Takt genau 1/1, 1/2, 1/4, 1/8, 1/16, 1/32 und 1/64 als Abstand zwischen Eingabepositionen anbieten. Das Raster beginnt an jedem Taktanfang und endet vor der nächsten Taktgrenze.

#### Scenario: Neuer Song
- **WHEN** ein neuer 4/4-Song geöffnet wird
- **THEN** ist 1/8 gewählt und jeder Viertelschlag hat zwei Eingabepositionen

#### Scenario: Unterschiedliche Taktarten und Grenzen
- **WHEN** ein leerer 4/4-Takt ohne Ausnahmen alle sieben Raster durchläuft
- **THEN** bietet er entsprechend 1, 2, 4, 8, 16, 32 und 64 Positionen je Saite
- **AND** ein leerer 6/8-Takt bietet bei 1/8 sechs Positionen und bei 1/2 zwei

### Requirement: Raster vererben und zurücksetzen
Der Editor MUST die jeweils wirksame Einstellung zeigen. Freie Schlagteilung hat Vorrang vor Taktwahl, Taktwahl vor Songraster. Beide lokalen Ausnahmen lassen sich einzeln auf Vererbung zurücksetzen. Neue Takte erben das Songraster.

#### Scenario: Nur den zweiten Takt ändern
- **WHEN** bei 1/8 nur Takt zwei auf 1/16 gesetzt und danach der Song auf 1/4 umgestellt wird
- **THEN** bleibt Takt zwei bei 1/16 und die übrigen unveränderten Takte folgen 1/4
- **AND** nach „Songraster übernehmen“ gilt auch in Takt zwei 1/4

#### Scenario: Triolen auf einem Schlag
- **WHEN** im 4/4-Takt mit 1/8 der zweite Schlag dreigeteilt wird
- **THEN** hat nur dieser Schlag drei gleich verteilte Positionen und nach Rücksetzen wieder zwei

### Requirement: Musikalische Zeiten beim Rasterwechsel
Der Editor MUST bei Rasterwechsel sämtliche Einsätze, Dauern, Pausen, Verbindungen und die Wiedergabe erhalten. Vorhandene Einträge zwischen Rasterpunkten bleiben sichtbar und bearbeitbar. Die gewählte Standardnotendauer ist unabhängig vom Raster.

#### Scenario: Genauigkeit erhalten
- **WHEN** nach einer Note auf dem zweiten 64stel und einer Pause auf dem vierten 64stel auf 1/4 gewechselt wird
- **THEN** bleiben beide exakt an ihrer Position auswählbar und löschbar
- **AND** nach dem Löschen bleiben dort keine leeren Zusatzfelder

### Requirement: Kopflose Rhythmuszeichen im Editor
Der Editor MUST unter den Bünden ohne Notenköpfe zeichnen. Hälse verlaufen nach unten, Balken verbinden ihre unteren Enden und einzelne kurze Werte tragen geschwungene Fähnchen. Punktierungen, Pausen, Teilungsziffern und Haltebögen behalten ihre Bedeutung.

#### Scenario: Referenzlauf
- **WHEN** zwei zusammengehörige Achtel, vier Sechzehntel und eine einzelne punktierte Achtel mit anschließender Pause angezeigt werden
- **THEN** erscheinen ein einfacher und ein doppelter Balken, ein gebogenes Fähnchen, ein Verlängerungspunkt und das Pausensymbol jeweils am zugehörigen Einsatz

#### Scenario: Lange Werte und Akkorde
- **WHEN** ganze, halbe und Viertelnoten sowie ein Akkord mit unterschiedlichen Dauern angezeigt werden
- **THEN** sind alle drei langen Werte ohne Kopf unterscheidbar und jede Akkorddauer bleibt den richtigen Saiten zugeordnet
