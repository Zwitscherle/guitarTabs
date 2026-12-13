# Spec Delta

## ADDED Requirements

### Requirement: Durchgehende Töne am Haltebogen
Die Wiedergabe MUST eine Kette verbundener Noten auf derselben Saite einmal anschlagen und bis zum Ende der letzten verbundenen Dauer halten. Der Zeiger folgt weiterhin den notierten Zeitpositionen und Taktwechseln.

#### Scenario: Haltebogen beim Taktwechsel
- **WHEN** ein Ton über die Taktgrenze gehalten wird und auf einer anderen Saite im zweiten Takt ein neuer Ton einsetzt
- **THEN** klingt der gebundene Ton ohne erneuten Anschlag weiter und der neue Ton erklingt gleichzeitig dazu
- **AND** der Zeiger wechselt am notierten Zeitpunkt in den Folgetakt

#### Scenario: Langer Haltebogen bei reduziertem Tempo
- **WHEN** ein über mehrere Takte verbundener Ton mit 50 % Übungstempo abläuft
- **THEN** reicht seine klingende Dauer bis zum Ende der verbundenen Noten, auch über die Dauer der ursprünglichen Aufnahme hinaus
- **AND** seine Tonhöhe bleibt gleich

#### Scenario: Haltebogen entfernen
- **WHEN** der Bogen zwischen zwei direkt aufeinanderfolgenden Noten entfernt und der Tab erneut abgespielt wird
- **THEN** erhalten beide Noten ihren eigenen Anschlag
