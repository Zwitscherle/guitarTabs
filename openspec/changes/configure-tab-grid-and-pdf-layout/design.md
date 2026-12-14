# Design

## Context

Heute liefert Measure.division ohne Ausnahme vier Schritte je Schlag. Das ergibt 1/16 in 4/4 und 1/32 in 6/8. Die Eingabe in tab_grid.dart und die Zählzeiten in notation.dart verwenden diese Schlaglogik. Editor und PDF teilen drawRhythm in notation_ink.dart. Der PDF-Satz reserviert 30 pt je Saitenabstand und mindestens 28 pt je Spalte. Die Bundschrift liegt schon bei 11 pt.

## Goals / Non-Goals

**Goals**

Exakte Eingabepositionen für alle Taktarten und eine gemeinsame Rhythmusgrafik mit messbarem Platzbedarf für beide Ausgaben.

**Non-Goals**

Keine Quantisierung, Änderung des Audiotimings, Migration alter Songs oder Übernahme weiterer Techniken aus dem Referenzbild.

## Decisions

### Raster ab Taktanfang berechnen

Song erhält einen Nenner mit Standard 8, Measure einen optionalen Nenner. Beide akzeptieren nur die sieben erlaubten Werte. Ein explizit gleicher Nenner bleibt gesetzt. Kopier- und Bearbeitungsoperationen übernehmen ihn. Die vorhandene divisions-Map enthält ausschließlich freie Ausnahmen.

Eine gemeinsame Berechnung liefert exakte Beat(k, Nenner) ab k = 0 vor Beat(beats, unit). Eine ganzzahlige Schrittzahl je Schlag könnte keine halben Noten im 4/4-Takt abbilden. Für jeden frei geteilten Schlag ersetzt die App die Punkte im halboffenen Schlagintervall durch seine gleichmäßigen Schritte. Anschließend vereinigt sie das Ergebnis mit den vorhandenen Einsätzen, sortiert und entfernt Duplikate. Die freie Teilung bleibt bei großen Werten wie bisher bedarfsgesteuert.

Editor und Raster verwenden dieselbe Positionsfolge. Die Songauswahl steht bei den Songeinstellungen, die Taktwahl am aktuellen Takt mit „Songraster übernehmen“. Der Schlagdialog bietet „Raster übernehmen“. Bei grobem Raster bleibt jeder Schlag über die Schlagnummer im Dialog erreichbar. Entfällt eine leere Auswahl, springt sie auf den vorherigen gültigen Punkt. „Teilungsschritt“ verwendet die freie Schrittdauer oder den Rasterwert. Die bestehende Taktgrenzenprüfung bleibt aktiv. Zählzeiten berücksichtigen den effektiven Nenner und die Ausnahmen, ohne zusätzliche Eingabefelder zu erzeugen.

### Rhythmus gemeinsam zeichnen

Die gemeinsame Zeichenroutine richtet Hälse mittig unter der Bundspalte aus. Balken und Fähnchen verwenden denselben x-Anker ohne den bisherigen Kopfversatz. Ein einzelnes Achtel trägt ein aufwärts geschwungenes Fähnchen am unteren Ende, 64stel erhalten vier Ebenen. Balkengruppen werden je sichtbarem System berechnet. Pausen, Punktierung, Teilungsziffern und Saitenhinweise bleiben eigenständig. Als Entwurfsentscheidung erhält die Ganze einen kurzen waagerechten Strich, die Halbe einen verkürzten und die Viertel einen vollen Hals. Das vermeidet den Verlust der bisherigen Unterscheidung durch hohle und gefüllte Köpfe.

### Druck anhand der tatsächlichen Maße umbrechen

Der Exportdialog bietet als Startwerte 75 % und vier Takte pro Zeile. Vorgeschlagen sind 60, 75 und 100 % sowie ein positives ganzzahliges Taktziel. Die Wahl gilt je Export. Die vorhandene unabhängige Zählzeitoption bleibt gespeichert.

Ein Layoutobjekt für Messung und Zeichnung skaliert Abstände, Saitenhöhe und Symbolgeometrie. Eine pauschale Seitenskalierung würde die 11-pt-Grenze unterschreiten. Bundzahlen bleiben bei 11 pt, Seitenränder bei 12 mm. Mindestbreiten und Höhen berücksichtigen Schriftmetriken, mehrstimmige Zeichen, Bögen und Techniken. In beiden Zählzeitvarianten dieselben Anker reservieren. Keine leeren 64stel-Rasterfelder drucken.

_lines beendet eine Zeile beim Taktziel oder vor Überschreitung der Nutzbreite. Passt ein einzelner Takt auf keine leere Zeile, greift die bisherige Aufteilung zwischen Spalten mit Fortsetzung. Jedes Fragment zählt in seiner Zeile einmal. Die Seitenplanung verwendet die gemessene Systemhöhe.

## Risks / Trade-offs

- Dichte Passagen erreichen das Taktziel eventuell nicht → die Eingabe „Max. Takte pro Zeile“ macht die Grenze sichtbar.
- Kurze Hälse und mehrere Balken können bei kleiner Skalierung zusammenfallen → Mindestabstände prüfen und Referenzläufe im Editor sowie im gerenderten A4-PDF vergleichen.
- Die Basisspezifikationen liegen in offenen Changes → vor der Archivierung zuerst add-guitar-tab-editor und dann improve-tab-notation synchronisieren.

## Migration Plan

Das Song-JSON in song_library.dart erhält Version 3. Die SQLite-Tabellen bleiben gleich. Alte Formate unterliegen der vorhandenen Versionsprüfung. Es gibt keine Konvertierung und keine automatische Löschung. Ein Rückwechsel auf die Vorgängerversion kann neue Songs unlesbar machen.
