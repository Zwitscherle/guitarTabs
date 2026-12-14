# Riffbook

Flutter-App zum Notieren, Abspielen und Drucken sechssaitiger Gitarren-Tabs.
Die Songbibliothek liegt in einer lokalen SQLite-Datenbank. Gitarrenaufnahmen
und PDF-Schrift sind in der App enthalten.

## Starten

Ein Flutter-SDK mit Dart 3.13 oder neuer einrichten. Für den Linux-Build sind
Clang, CMake, Ninja, pkg-config und die GTK-3-Entwicklungspakete erforderlich.
Unter Ubuntu heißt das GTK-Paket `libgtk-3-dev`. Für Android ein Gerät oder
einen Emulator über `flutter devices` auswählen.

```sh
flutter pub get
flutter run -d linux
flutter run -d <android-gerät>
```

## Tabs bearbeiten

Einen Song anlegen, im Raster eine Saite und eine Zeitposition wählen und einen
Bund eintragen. Bund 0 bezeichnet die offene Saite. Mehrere Saiten an derselben
Zeitposition ergeben einen Akkord. Hammer-on und Pull-off werden am Zielton
der Verbindung gesetzt. Die Einstellungen erlauben Änderungen an Titel,
Stimmung, Taktart und Tempo.

Der Stift neben dem Songtitel öffnet die Umbenennung. Wähle die Zielnote, um
einen Haltebogen oder Slide von der vorherigen Note zu setzen. Unter
„Spieltechniken“ findest du Bend, Release, Vibrato, Dead Note, Harmonic und
Tapping. Der Schalter „Zählzeiten“ blendet die Zählhilfe im Editor ein.

Die Teilung gilt für den aktuell gewählten Schlag. Die Option
„Teilungsschritt“ übernimmt die Länge eines Schritts. Die Schaltfläche für den
PDF-Export speichert ein A4-Dokument mit dem Grundtempo. Im Exportdialog ist
„Zählzeiten im PDF“ separat einstellbar. Die App merkt sich die Auswahl
unabhängig vom Editor. Die Zählzeiten erscheinen unter den Rhythmuszeichen,
während die Position der Noten und die Seitenumbrüche gleich bleiben.
Haltebögen werden am Anfang des nächsten Systems fortgeführt, auch über
Seitenwechsel hinweg. Das Übungstempo reicht von 25 bis 200 Prozent.

## Prüfen

```sh
flutter analyze
flutter test
flutter test integration_test -d linux
flutter test integration_test -d <android-gerät>
```

Die zweiminütige Messung am Ausgang des nativen Mischers lässt sich mit
`--dart-define=RIFFBOOK_LONG_SYNC=true` beim Integrationstest einschalten.
Für die Abnahme von Lautsprecher und Anzeige ist zusätzlich eine Messung
am Gerät erforderlich.

Auf Android kann der Test über den nativen Runner gestartet werden, falls
die Verbindung zum Flutter-Debugger instabil ist. Dafür ein Android-Gerät
verbinden oder einen Emulator starten.

```sh
cd android
./gradlew app:connectedDebugAndroidTest -Ptarget="$(pwd)/../integration_test/offline_test.dart"
```

Die Web-Dateiausgabe und Web-Audio sind mit den verwendeten Paketen grundsätzlich
möglich. SQLite im Browser erfordert einen eigenen Datenbankadapter, ein
zusätzliches WebAssembly-Modul, einen Worker und einen Test der
Browser-Persistenz. Die aktuelle App hat deshalb Android und Linux als Ziele.

Die Lizenz der Gitarrenaufnahmen steht in [assets/guitar/LICENSE.txt](assets/guitar/LICENSE.txt).

## Verifizierter Stand

- Integrationstests unter Linux und im Android-Emulator prüften die
  Startansicht, Speichern und Wiederöffnen mit SQLite, die PDF-Erzeugung und
  die Ausgabe im nativen Audiomischer.
- Der native Android-Dateidialog hat ein PDF im Download-Ordner des Emulators
  gespeichert. Das mehrseitige A4-Prüf-PDF wurde am Rechner gerendert und
  kontrolliert.
- Der Linux-Mischer hat zwischen den Einsätzen zu Beginn des Songs und in
  Takt 61 ein Intervall von 120,0000 Sekunden gemessen.
- Der Android-Mischer hat für dieselben Einsätze ebenfalls 120,0000 Sekunden
  gemessen. Mit den vom Audiogerät geschätzten 166 ms Ausgabelatenz lag die
  gemeldete Zeigerposition rund 21 ms vom erwarteten Zeitpunkt entfernt.
