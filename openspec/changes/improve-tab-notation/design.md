# Design

## Context

`tab_grid.dart` und `tab_pdf.dart` formatieren Notenwerte heute jeweils über `Rhythm.label`. Das PDF hat zusätzlich eine numerische Positionszeile. Das Songformat v1 enthält exakte Zeitbrüche, ein Palm-Mute-Feld und Legato-Angaben. Der Mixer erzeugt derzeit für jeden Ton einen Anschlag. Die Umbenennung existiert bereits in `_SongSettings`. Das Referenzbild zeigt Rhythmushälse und Balken unter den sechs Saitenlinien.

## Goals / Non-Goals

**Goals**

- Editor und PDF aus denselben musikalischen Zeichen und Verbindungen ableiten.
- Songdaten, Tempo und Zeitposition unabhängig von Layout und Zählzeitanzeige halten.
- Haltebögen und neue Spieltechniken im erweiterten Songformat dauerhaft speichern.

**Non-Goals**

- Eigene Klangsimulation für Slides, Bend mit Release, Vibrato, Dead Notes, Harmonics und Tapping. In dieser Änderung wird für diese Techniken die Schreibweise ergänzt.
- Eine zusätzliche Standardnotenzeile mit Tonhöhen oberhalb der Gitarrentabulatur.
- Migration oder Kompatibilität für lokal gespeicherte Songs aus der Vorabversion.

## Decisions

### Rhythmus und Anordnung

Ein gemeinsames Dart-Modell leitet Zeichen, Balkengruppen und horizontale Anker aus den exakten Zeitbrüchen und den gespeicherten Notationsformen ab. Flutter zeichnet daraus die Editoransicht, der PDF-Satz verwendet dieselben musikalischen Anker in Vektorform. Die sechs Linien zeigen den Bund oder das spieltechnisch bedingte x. Die Rhythmuszeile darunter trägt die Dauerzeichen, Pausen, Balken und Punkte. Technikzeichen erhalten eigene Positionen und teilen den Zeitanker der betroffenen Note. Das kleine `p.m.` steht darunter. Bei einem Akkord mit gemischter Dämpfung kennzeichnet die Zuordnung auch die betroffenen Saiten. Zwei unabhängig gepflegte Zeichenregeln würden bei Sonderfällen auseinanderlaufen.

Bei gleichzeitigen Tönen mit gleicher notierter Dauer reicht ein Rhythmuszeichen. Abweichende Dauern erhalten getrennte, eindeutig zugeordnete Hälse oder Rhythmusebenen. Balkengruppen orientieren sich an der Taktgliederung und enden an Pausen oder Gruppengrenzen. Normale Zweierteilungen verwenden die passenden Notenformen. Triolen und sonstige unregelmäßige Teilungen kombinieren eine lesbare Notenform mit der konventionellen Teilungsziffer oder dem nötigen Verhältnis an der Klammer. Der exakte Zeitwert ist der gespeicherte Bruch. Taktart, Taktzahlen und Teilungsziffern bleiben als musikalische Angaben erkennbar.

PDF-Zeilen und -Seiten werden erst nach dem Messen aller Zeichen vergeben. Umbrüche liegen zwischen Zeitpositionen und Akkorde bleiben zusammen. Bögen und andere positionenübergreifende Zeichen bekommen auf beiden Seiten des Umbruchs passende Fortsetzungen. Die Mindestgröße für Bundzahlen und der Mindestabstand zum Seitenrand gelten auch bei dichten Takten.

### Zählzeiten

Eine separate Zeile unter der Rhythmuszeile verankert die Zählzeiten an den Rasterpositionen. Die Standardmuster sind Viertelzählung, Achtel mit `+`, Sechzehntel mit `e + a`, Triolen mit `tri ol` sowie die Zweiergruppierung aus je drei Achteln in 6/8. Das Muster folgt der angezeigten Unterteilung. Bei freien Teilungen können die Hauptzählzeiten sichtbar bleiben und der Rhythmus wird durch die Teilungsklammer präzisiert. Zählzeiten in einen eigenen Bereich zu setzen hält auch das dichte Notenbild lesbar.

Eine sichtbare Option im Editor und eine Option vor dem PDF-Dateidialog speichern jeweils ihre eigene letzte Wahl als lokale Ansichtseinstellung. Beide starten ausgeblendet. Der Export übernimmt einen Schnappschuss der Exportoption zusammen mit dem aktuellen Song. Umschalten ändert weder Tab-Daten noch den Speicherstatus.

### Spieltechniken und Haltebögen

Lokale Technikattribute wie Vibrato, Harmonic und Tapping bleiben am betreffenden Ereignis. Ein Bend hält das Zielintervall in Halbtönen sowie optional die Rückführung fest. Dead Notes belegen eine rhythmische Position und haben keine eigene Tonhöhe. Richtungsabhängige Slides und Legato verweisen auf beide beteiligten Noten. Haltebögen sind eine eigene Verbindungsart mit stabilen Ereignis-IDs. Gültig sind auf derselben Saite unmittelbar angrenzende Einträge mit gleicher Tonhöhe. Eine Änderung am Takt oder einer Note entfernt gezielt ungültige Verbindungen. Der gespeicherte Bezug auf beide Endpunkte verhindert ungewollte neue Ziele nach Einfügen oder Löschen von Noten.

Die Mixerplanung fasst eine gültige Haltebogenkette zu einem Anschlag mit einer gemeinsamen Dauer zusammen. Die notierten Einzelpositionen stehen dem Editor und dem Zeiger weiterhin zur Verfügung. Für Haltebögen über die Länge einer Aufnahme wird eine geeignete, tonhaltige Passage aus der vorhandenen Aufnahme mit kurzen Überblendungen wiederholt und am notierten Ende ausgeblendet. Wiederholte vollständige Samples würden zusätzliche Anschläge erzeugen. Flutter SoLoud bleibt der Ausgabepfad. Bei Bedarf werden die bereitgestellten FreePats-Aufnahmen verwendet. Die neuen Zeichen lösen keine zusätzlichen Klangeffekte aus.

### Titel

Eine sichtbare Bearbeiten-Aktion am Songtitel öffnet einen kurzen Titeldialog mit dem bisherigen Namen. Sie verwendet denselben Entwurf und Speicherpfad wie die Song-Einstellungen. Die vorhandene Song-ID bleibt der Schlüssel für Aktualisierungen. Der PDF-Kopf und der vorgeschlagene Dateiname stammen aus dem aktuellen Entwurf.

## Risks / Trade-offs

- Dichte Akkorde, Zählzeiten und mehrere Technikzeichen pro Spalte → Mindestabstände pro Zeichen berechnen und den verfügbaren Platz durch Umbrüche oder horizontales Scrollen schaffen.
- Bögen über Seiten-, Zeilen- und Editorgrenzen → gemeinsame Verbindungsdaten behalten und Fortsetzungen in beiden Ansichten testen.
- Lange Haltebögen bei langsamem Übungstempo → mit einem Sample testen, das kürzer als der gebundene Ton ist, und auf hörbare Sprünge an den Überblendungen prüfen.
- Bestehende Spezifikationen sind noch im Vorgänger-Change → dessen Capability-Pfade als Basis verwenden und die Deltas in dieser Reihenfolge archivieren beziehungsweise synchronisieren.

## Lokales Songformat

Die App speichert Songs im erweiterten, versionierten Format mit Rhythmuswerten, Technikdaten und stabilen Verknüpfungen. Beim Öffnen und Exportieren liest die App die Daten. Änderungen werden erst beim erfolgreichen Speichern geschrieben. Bei einem Schreibfehler bleibt der letzte Speicherstand erhalten.
