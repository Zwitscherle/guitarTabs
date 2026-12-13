# Proposal

## Why

Beim Spielen muss der Blick zugleich den Bund und den Rhythmus erfassen können. Ein einheitliches Notenbild erleichtert das Lesen im Editor und auf Papier. Ein sichtbarer Bearbeiten-Zugang am Songtitel macht die vorhandene Umbenennung leichter auffindbar.

## What Changes

- Im Editor und PDF zeigen Noten- und Pausenzeichen unter dem Tab den Rhythmus. Auf den Saiten stehen die Bundnummern. Das angehängte Bild ist die Referenz für die Anordnung.
- Zählzeiten unter der Rhythmuszeile lassen sich für den Editor und den PDF-Export getrennt ein- und ausblenden.
- Palm Mute als kleines, kleingeschriebenes `p.m.` unter der zugehörigen Note kennzeichnen. Hammer-on und Pull-off beibehalten. Slides, Bend mit Release, Vibrato, Dead Notes, Harmonics und Tapping als editierbare Notation ergänzen.
- Haltebögen innerhalb und über Taktgrenzen setzen und beim Abspielen als durchgehenden Ton behandeln.
- Gespeicherte Songs über eine sichtbare Aktion am Titel umbenennen. App und PDF übernehmen den neuen Titel.

## Capabilities

### New Capabilities

### Modified Capabilities

- `tab-editing` – Symbolische Rhythmuszeile, optionale Zählzeiten, Haltebögen und erweiterte Spieltechniken.
- `tab-pdf` – Dasselbe Notenbild im Druck, eigene Zählzeitoption und Fortsetzungen über Umbrüche.
- `song-library` – Sichtbarer Einstieg zum Umbenennen eines bestehenden Songs.
- `tab-playback` – Durchgehender Klang für verbundene Dauern ohne neuen Anschlag am Haltebogen.

## Impact

Betroffen sind Tab-Editor, PDF-Satz, Songformat und Wiedergabe. Da die App noch nicht produktiv im Einsatz war, entfällt die Anforderung zur Unterstützung lokal gespeicherter Songs aus der Vorabversion. Die zusätzlichen Gitarrentechniken sind als Notation vereinbart. Flutter SoLoud bleibt die Audioausgabe. Gitarrentöne verwenden bei Bedarf die Aufnahmen aus dem bereitgestellten FreePats-Paket `EGuitarFSBS-clean-bridge-small-SFZ+FLAC-20260807`.

Die vier Capability-Pfade stammen aus dem noch aktiven Vorgänger-Change [add-guitar-tab-editor](../add-guitar-tab-editor/proposal.md). Dessen Spezifikationen bilden die Grundlage für diese Deltas und müssen vor deren Archivierung in den Hauptspezifikationen vorliegen.
