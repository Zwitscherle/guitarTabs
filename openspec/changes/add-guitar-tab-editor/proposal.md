# Proposal

## Why

Gitarristinnen und Gitarristen möchten Riffs unterwegs festhalten, beim Üben im eigenen Tempo hören und für die Probe ausdrucken. Ein gemeinsamer Song-Tab hält Stimmung, Rhythmus und Spieltechniken in allen drei Ansichten konsistent.

## What Changes

- Eine offline nutzbare Flutter-App für Android und Linux mit Eingabe per Touch oder Maus erstellen.
- Sechs Saiten einzeln stimmen und Bünde, Akkorde, Pausen, Spieltechniken, Taktart und Tempo im Editor erfassen. Punktierungen, Triolen und freie Unterteilungen je Schlag unterstützen.
- Songs lokal anlegen, auflisten, öffnen, ändern, speichern und löschen.
- Gitarrentöne aus den Tabs erzeugen und die aktuelle Position bei regelbarer Geschwindigkeit anzeigen.
- Lesbare, mehrseitige PDF-Dateien zum Drucken erzeugen.

## Capabilities

### New Capabilities

- `tab-editing` – Musikalische Eingabe und Bearbeitung im sechssaitigen Tab.
- `song-library` – Dauerhafte lokale Verwaltung vollständiger Songs.
- `tab-playback` – Vertonung, synchroner Zeiger und Übungstempo.
- `tab-pdf` – Drucklayout und PDF-Ausgabe.

### Modified Capabilities

## Impact

Das Projekt erhält erstmals Flutter-Code und lokale Komponenten für Datenbank, Audio und PDF. Web ist optional, sofern dieselben Komponenten mit geringem Zusatzaufwand funktionieren. Backend, Konten und Synchronisierung bleiben einem späteren Ausbau vorbehalten.
