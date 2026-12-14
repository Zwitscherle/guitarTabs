# Proposal

## Why

Die festen Abstände im PDF lassen wenig Platz für mehrere Takte pro Zeile. Im Editor erfordert ein anderes Grundraster bisher viele Änderungen an einzelnen Schlägen.

## What Changes

- **BREAKING** Das neue Songformat setzt keine Kompatibilität mit bisherigen Vorabversionen voraus. Eine Migration entfällt.

- Neue Songs starten mit Achtelnoten als Raster. Für den Song und optional je Takt stehen ganze bis 64stel Noten in Zweierpotenzen zur Wahl. Freie Schlagteilungen bleiben möglich.
- Die App speichert die Rasterwahl und erhält beim Wechsel alle gespielten und notierten Zeiten.
- Editor und PDF zeigen den Rhythmus unter den Bünden ohne Notenköpfe mit abwärts gerichteten Hälsen, Balken und geschwungenen Fähnchen.
- Der Export bietet Skalierung und eine Zielzahl von Takten pro Zeile. Bei Platzmangel passen weniger Takte in die Zeile. Bundzahlen bleiben mindestens 11 pt groß.

## Capabilities

### New Capabilities

### Modified Capabilities

- `tab-editing` – Rasterwahl, Vererbung und kopflose Rhythmuszeichen.
- `song-library` – Songraster und lokale Ausnahmen speichern und wiederherstellen.
- `tab-pdf` – Skalierung, Zeilenbelegung und gemeinsame Rhythmusdarstellung.

## Impact

Betroffen sind Songmodell, lokales Songformat, Eingaberaster, Editor, gemeinsame Notationsgrafik und PDF-Satz. Die Audioausgabe bleibt unverändert. Die Hauptspezifikationen sind noch leer. Die drei Pfade folgen den aktiven Changes `add-guitar-tab-editor` und `improve-tab-notation`. Deren Anforderungen gelten in dieser Reihenfolge als Grundlage.
