# Spec Delta

## MODIFIED Requirements

### Requirement: Spieltechniken
Der Editor MUST Palm Mute für einzelne Anschläge oder Folgen sowie Hammer-on und Pull-off zwischen aufeinanderfolgenden Tönen derselben Saite sichtbar setzen und entfernen lassen. Palm Mute erscheint als kleines `p.m.` unter der zugehörigen Note.

#### Scenario: Legato und Dämpfung
- **WHEN** auf einer Saite die Folge 5–7–5 mit Hammer-on und Pull-off verbunden und der nächste Anschlag gedämpft wird
- **THEN** erscheinen H und P an den jeweiligen Übergängen
- **AND** unter dem gedämpften Eintrag steht `p.m.` in kleiner Schrift

#### Scenario: Verbindung auflösen
- **WHEN** der mittlere Ton der verbundenen Folge gelöscht wird
- **THEN** verschwinden beide zugehörigen Verbindungen

## ADDED Requirements

### Requirement: Rhythmuszeichen unter dem Tab
Der Editor MUST Notenwerte und Pausen unter den Saitenlinien durch musikalische Symbole darstellen. Der Einsatz ergibt sich aus der horizontalen Ausrichtung. Sichtbare Zahlen für Bundwerte stehen auf den Saitenlinien. Numerische Positionsangaben und Notenwertbrüche entfallen aus dem Notenbild.

#### Scenario: Gebalkter Lauf mit Pausen
- **WHEN** zwei Achtel, vier Sechzehntel, eine punktierte Note und eine Pause angezeigt werden
- **THEN** erscheinen passende Notenformen, Hälse, Balken oder Fähnchen, Punktierung und Pausenzeichen an den jeweiligen Einsatzpositionen

#### Scenario: Akkord mit unterschiedlichen Dauern
- **WHEN** zwei Saiten gleichzeitig einsetzen und unterschiedlich lang klingen
- **THEN** liegen die Bundnummern in derselben Spalte und die Anzeige ordnet beiden Dauern eindeutige Rhythmuszeichen zu
- **AND** Töne eines Akkords mit gleicher Dauer teilen sich ein Zeichen

#### Scenario: Freie Teilung bleibt lesbar
- **WHEN** ein Takt Triolen und einen Schlag mit fünf gleichen Schritten enthält
- **THEN** markieren Gruppierung und Teilungsziffer beide Gruppen eindeutig
- **AND** der nächste Schlag bleibt an seiner exakten Zeitposition

### Requirement: Optionale Zählzeiten im Editor
Der Editor MUST eine eigene Schaltfläche für Zählzeiten unter der Rhythmuszeile anbieten und die gewählte Sichtbarkeit merken. Die Beschriftung richtet sich nach Takt und Teilung und lässt den Songinhalt unverändert.

#### Scenario: Gebräuchliche Zählmuster
- **WHEN** Zählzeiten für einen 4/4-Takt mit Sechzehntelraster eingeschaltet sind
- **THEN** stehen `1 e + a 2 e + a 3 e + a 4 e + a` an den passenden Rasterpositionen
- **AND** Achtel und Triolen erhalten bei entsprechender Teilung passende Zählmuster und 6/8 kann in zwei Dreiergruppen gelesen werden

#### Scenario: Editor und Export getrennt
- **WHEN** die Zählzeiten im Editor ausgeblendet und die PDF-Zählzeiten eingeschaltet werden
- **THEN** bleibt die Zählzeitenzeile im Editor verborgen und die Einstellung bleibt nach erneutem Start erhalten

### Requirement: Haltebögen
Der Editor MUST direkt angrenzende Einträge derselben Saite mit gleicher Tonhöhe innerhalb oder über die Grenze aufeinanderfolgender Takte verbinden und den Bogen entfernen lassen.

#### Scenario: Ton ins nächste Maß halten
- **WHEN** eine Note auf dem letzten Viertel eines Takts mit derselben Note auf dem ersten Viertel des nächsten Takts verbunden wird
- **THEN** verbindet ein Bogen die beiden Einträge eindeutig über die Taktgrenze

#### Scenario: Ungültige Verbindung
- **WHEN** zwischen Ausgang und Ziel eine Lücke, eine Pause, ein Saitenwechsel oder eine andere Tonhöhe liegt
- **THEN** wird der Haltebogen abgelehnt und die Einträge bleiben erhalten

#### Scenario: Zielnote bearbeiten
- **WHEN** eine Zielnote gelöscht oder geändert wird und die Verbindung dadurch ungültig wird
- **THEN** verschwindet der betroffene Bogen und weitere gültige Verbindungen bleiben erhalten

### Requirement: Weitere Gitarrentechniken
Der Editor MUST Slides, Bends mit optionalem Release, Vibrato, Dead Notes, Harmonics und Tapping eingeben, ändern und entfernen lassen. Parameter und Zielnoten bleiben eindeutig an der Technik.

#### Scenario: Techniken erkennen
- **WHEN** eine Passage einen Slide, einen Bend mit Release, Vibrato, eine Dead Note, einen Harmonic und einen getappten Ton enthält
- **THEN** erscheinen eine gerichtete Slide-Linie, ein Bend-Pfeil mit Zielintervall und Rückführung, eine Wellenlinie, ein x an der Saitenposition, ein Harmonic-Zeichen und ein T am jeweiligen Eintrag

#### Scenario: Unabhängige Markierungen
- **WHEN** an einer Note mit Rhythmuszeichen und Palm Mute ein weiteres einfügbares Technikzeichen gesetzt und wieder entfernt wird
- **THEN** bleiben Bund, Rhythmus und Palm Mute erhalten
