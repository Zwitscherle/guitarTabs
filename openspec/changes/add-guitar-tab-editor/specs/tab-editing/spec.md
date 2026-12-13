# Spec Delta

## Purpose

Der Editor erfasst Gitarrenmusik mit exakter Zeitposition, Stimmung und Spielweise.

## ADDED Requirements

### Requirement: Saitenstimmung
Die App MUST sechs Saiten in Standardstimmung anbieten und pro Song den Leerton jeder Saite samt Oktave unabhängig ändern lassen.

#### Scenario: Drop D
- **WHEN** die tiefste Saite eines neuen Songs auf D2 gesetzt wird
- **THEN** lautet die Stimmung von tief nach hoch D2 A2 D3 G3 B3 E4 und vorhandene Bundnummern bleiben gleich

### Requirement: Tab-Eingabe
Der Editor MUST per Touch und Maus Takte hinzufügen und entfernen sowie an wählbaren Zeitpositionen Bünde ab 0, Akkorde und Pausen eintragen, ändern und löschen lassen.

#### Scenario: Akkord korrigieren
- **WHEN** auf Schlag eins die Bünde 0, 2 und 2 auf drei verschiedenen Saiten eingegeben werden und der letzte Eintrag gelöscht wird
- **THEN** bleiben die ersten beiden Bünde am selben Zeitpunkt sichtbar und der nächste Schlag bleibt unverändert

### Requirement: Takt und Rhythmus
Der Editor MUST Taktart und positives Vierteltempo pro Song sowie für Noten und Pausen ganze bis mindestens zweiunddreißigstel Werte in Zweierpotenzen, Punktierung, Triolen und eine frei eingebbare positive ganzzahlige Zahl gleicher Schritte pro Schlag unterstützen.

#### Scenario: Gemischte Teilungen
- **WHEN** im 4/4-Takt bei 120 BPM der erste Schlag mit drei Achteltriolen und der zweite mit fünf gleich langen Schritten belegt wird
- **THEN** beginnt Schlag drei exakt nach zwei Vierteln und kann mit einer punktierten Viertel und einer Achtelpause bis zum Taktende gefüllt werden

#### Scenario: Taktgrenze
- **WHEN** im letzten Viertel eines 3/4-Takts eine halbe Note eingegeben wird
- **THEN** erklärt die App die Überschreitung und lässt bisherige Einträge unverändert

### Requirement: Spieltechniken
Der Editor MUST Palm Mute für einzelne Anschläge oder Folgen sowie Hammer-on und Pull-off zwischen aufeinanderfolgenden Tönen derselben Saite sichtbar setzen und entfernen lassen.

#### Scenario: Legato und Dämpfung
- **WHEN** auf einer Saite die Folge 5–7–5 mit Hammer-on und Pull-off verbunden und der nächste Anschlag gedämpft wird
- **THEN** erscheinen H und P an den jeweiligen Übergängen und P.M. am gedämpften Anschlag

#### Scenario: Verbindung auflösen
- **WHEN** der mittlere Ton der verbundenen Folge gelöscht wird
- **THEN** verschwinden beide zugehörigen Verbindungen
