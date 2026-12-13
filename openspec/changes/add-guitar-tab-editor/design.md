# Design

## Context

Das Repository enthält bisher nur die OpenSpec-Konfiguration. Android und Linux sind die Abnahmeplattformen. Der Editor, die Klangerzeugung und das Drucklayout müssen denselben Song auch ohne Netz interpretieren.

## Goals / Non-Goals

**Goals**

Ein gemeinsames Dart-Modell liefert exakte Zeitpositionen und reproduzierbare Ansichten. Plattformabhängige Ein- und Ausgabe bleiben austauschbar.

**Non-Goals**

Die erste Fassung hat eine Gitarrenspur, ein Grundtempo und eine Taktart pro Song. Aufnahmen, Audiotranskription und Serverprotokolle sind ausgeklammert. Spieltechniken sind verbindlich für Darstellung und Druck. Eine klanggetreue Simulation der einzelnen Techniken ist vorerst optional.

## Decisions

### Zeit und Notation

Ein Song enthält ID, Titel, sechs absolute Leertöne, Viertel-BPM, Taktart und geordnete Takte. Start und Dauer sind gekürzte Brüche einer ganzen Note. Ein Takt mit Zähler Z und Nenner N dauert Z/N, ein Rasterschlag 1/N und ein Schritt bei k Unterteilungen 1/(N·k). Ein fixes Tickraster würde manche Teilungen runden. Notationsform, Punktierung und Teilungsgruppe bleiben zusätzlich erhalten, damit der Druck musikalisch gleich lange Werte unterscheiden kann.

Pro Saite und Zeitpunkt ist ein Bund möglich. Gleichzeitige Einsätze bilden einen Akkord. Explizite Pausen und unbelegte Zeit ergeben Stille. Überlappungen auf derselben Saite sowie Taktüberläufe werden vor einer Änderung geprüft. Bei Taktartwechsel mit Konflikten bleibt der Entwurf erhalten. Palm Mute markiert Anschläge, H und P verbinden Ton-IDs derselben Saite aufwärts bzw. abwärts. Änderungen prüfen betroffene Verbindungen erneut.

### Bedienung

Eine Songliste öffnet den Editor. Oben stehen Songdaten und Transport, darunter sechs Linien mit hoher E-Saite oben. Antippen oder Anklicken wählt Saite und Zeitpunkt. Ein Eingabefeld für Bünde und eine Werkzeugleiste für Dauer, Teilung, Pause und Technik bearbeiten die Auswahl. Auf schmalen Geräten liegt die Leiste unten, auf breiten seitlich. Dichte Takte scrollen horizontal, damit die Trefferflächen bedienbar bleiben. Ein Rasterwechsel verändert keine vorhandenen Noten.

### Lokale Daten

Ein Repository kapselt SQLite. Pro Song werden ID, Listentitel und ein versioniertes Dokument mit allen musikalischen Daten atomar geschrieben. Brüche erhalten ganzzahlige Komponenten. Das Dokument passt zum vollständigen Laden und Speichern und vermeidet eine Vielzahl von Tabellen für einzelne Noten. Bei Schreibfehlern bleibt der Entwurf im Speicher. Spätere Synchronisierung kann an der Repository-Grenze ansetzen.

### Ton und Zeiger

Ein lokaler Sampler mischt mitgelieferte, für die Weitergabe freigegebene Gitarrenaufnahmen mehrstimmig. Tonhöhe folgt Leerton plus Bund, Ausblendung folgt Notenende. Ein einfacher Sinus verfehlt den gewünschten Klang. Die Audioausgabe liefert die abgespielte Position unter Berücksichtigung der Ausgabelatenz. Der Zeiger interpoliert daraus bei jedem Bild die Position zwischen den sichtbaren Zeitmarken. Unabhängige periodische Timer könnten auseinanderlaufen.

Für eine Dauer d in ganzen Noten gilt in Sekunden 240·d/(BPM·Faktor). Bei Tempowechsel die aktuelle musikalische Position als neuen Bezugspunkt sichern, ausstehende Audioereignisse neu planen und laufende Stimmen ohne erneuten Anschlag anpassen. Pause speichert die Position, Stopp verwirft den Puffer. Beim Songende verstummen alle Stimmen. Bearbeiten während der Wiedergabe stoppt den Transport vor der Änderung.

### PDF und Plattformen

Editor und PDF teilen zeitlich geordnete Notationsdaten. Ein eigener Vektorsatz misst Bundzahlen, Rhythmusgruppen und Technikzeichen mit eingebetteter Schrift. Ein Bildschirmfoto wäre vom Gerätezoom abhängig. Ganze Takte möglichst zusammen platzieren, überbreite Takte zwischen Einsätzen teilen, Fortsetzungen markieren und komplette Sechsersysteme paginieren. Speichern über die jeweilige Dateiauswahl, Druck über den PDF-Betrachter.

Web nur aufnehmen, wenn Datenbank, Audio und Dateiausgabe mit denselben Komponenten und geringfügiger Konfiguration funktionieren. Bei eigenem Plattformadapter oder zusätzlicher Infrastruktur Web zurückstellen.

## Risks / Trade-offs

- Audioverzögerung → vor Ausbau auf beiden Zielen einen zweiminütigen Test mit hörbaren Einsätzen und sichtbarem Zeiger messen.
- Sehr feine Teilungen → nur sichtbare Rasterabschnitte zeichnen und Ereignisse aus absoluten Positionen berechnen.
- Zu dichte Technikzeichen → Mindestbreiten vor Umbruch messen und einen A4-Probedruck prüfen.
- Datenverlust bei Formatwechsel → Dokumentversion prüfen, unbekannte Versionen vor Überschreiben schützen.

## Migration Plan

Beim ersten Start Datenbank und Schema in einer Transaktion anlegen. Es gibt keine Altdaten zu übernehmen. Bei fehlgeschlagener Initialisierung Änderungen zurückrollen und erneuten Start ermöglichen. Vor Freigabe den vollständigen Offline-Ablauf auf beiden Zielplattformen testen.
